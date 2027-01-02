class_name Net
extends Node
## Partie à 2 ou 3 : un joueur héberge et fait tourner les règles, les autres envoient leurs intentions.

signal changed                     ## salon modifié
signal started(setups: Array, seed_value: int, mine: int, names: Dictionary)
signal stopped                     ## l'hôte ramène tout le monde au salon
signal lost(reason: String)
signal finished(winner: int)
signal map_state(data: Dictionary)    ## chez un invité : la carte de l'hôte
signal map_closed
signal map_wished(player: String, kind: String, a: int, b: int)   ## chez l'hôte : un ami dirige

const PORT: int = 24565
const MAX_PLAYERS: int = 3
const SNAP_EVERY: int = 3          ## un état toutes les 3 images de calcul : 20 par seconde
const LOAD_LIMIT: float = 25.0
const JOIN_LIMIT: float = 12.0     ## au-delà, le code est faux ou la box ferme la porte
const SILENCE: int = 45            ## pas de calcul sans nouvelle d'un ami avant que l'ordinateur mène son capitaine

var active: bool = false
var hosting: bool = false
var my_name: String = "Joueur"
var names: Dictionary = {}         ## joueur -> nom
var my_color: String = ""          ## couleur de mon capitaine ("" : celle de l'armée)
var colors: Dictionary = {}        ## hôte : joueur -> couleur
var my_weapon: String = "longue"
var my_folk: String = "humain"      ## race de mon personnage, pour une nouvelle campagne
var folks: Dictionary = {}          ## chez l'hôte : race demandée par chaque invité
var my_head: String = ""            ## apparence : "" heaume, camail, nu, dame
var weapons: Dictionary = {}       ## hôte : joueur -> arme
var lan_code: String = ""
var vpn_code: String = ""          ## réseau privé entre amis (Tailscale et semblables)
var busy: bool = false             ## l'hôte est en pleine bataille : un nouvel arrivant attend la suivante
var web_code: String = ""
var web_state: String = ""
var puppet: Puppet
var version: String = ProjectSettings.get_setting("application/config/version")
var lag: float = 0.0               ## pour les tests : aller simple, en secondes
var loss: float = 0.0
var _round: int = 0
var _seats: Dictionary = {}        ## joueur -> index d'unité
var _waiting: Dictionary = {}
var _load_time: float = 0.0
var _queues: Dictionary = {}       ## joueur -> commandes reçues
var _last: Dictionary = {}         ## joueur -> dernière commande appliquée
var _acks: Dictionary = {}
var _quiet: Dictionary = {}        ## joueur -> pas de calcul sans commande
var _tries: int = 0
var _seen: Dictionary = {}
var _sent: Array = []
var _upnp_thread: Thread
var _upnp: UPNP


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_disconnected.connect(_on_left)
	multiplayer.connected_to_server.connect(func() -> void: _hello.rpc_id(1, version, my_name, my_color, "%s:%s:%s" % [my_weapon, my_head, my_folk]))
	multiplayer.connection_failed.connect(func() -> void: _drop("Connexion impossible. Vérifie le code, et que l'hôte a bien ouvert sa partie."))
	multiplayer.server_disconnected.connect(func() -> void: _drop("L'hôte a quitté la partie."))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--net-lag="):
			lag = float(a.trim_prefix("--net-lag=")) / 1000.0
		elif a.begins_with("--net-loss="):
			loss = float(a.trim_prefix("--net-loss="))


func _exit_tree() -> void:
	close()
	if _upnp_thread != null:
		_upnp_thread.wait_to_finish()


# --- Ouvrir, rejoindre, quitter -----------------------------------------------

func host() -> bool:
	close()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_PLAYERS + 2, 4) != OK:
		lost.emit("Impossible d'ouvrir la partie : le jeu est peut-être déjà ouvert deux fois.")
		return false
	multiplayer.multiplayer_peer = peer
	active = true
	hosting = true
	names = {1: my_name}
	colors = {}
	weapons = {}
	folks = {}
	lan_code = ""
	vpn_code = ""
	busy = false
	_find_addresses(IP.get_local_interfaces())
	web_code = ""
	web_state = "recherche…"
	if DisplayServer.get_name() != "headless" and _upnp_thread == null:
		_upnp_thread = Thread.new()
		_upnp_thread.start(_open_router)
	changed.emit()
	return true


## Adresse de ce PC chez lui, et sur un réseau privé entre amis s'il y en a un.
## Les cartes réseau virtuelles de Windows (Hyper-V, WSL, VirtualBox…) ont aussi une adresse, où personne ne peut entrer.
func _find_addresses(cards: Array) -> void:
	var spare: String = ""
	for card: Dictionary in cards:
		var label: String = (str(card.get("friendly", "")) + " " + str(card.get("name", ""))).to_lower()
		var fake: bool = ["virtual", "vmware", "vethernet", "hyper-v", "wsl", "docker", "vbox", "bluetooth"].any(func(w: String) -> bool: return label.contains(w))
		for ip: String in card.get("addresses", []):
			if ip.contains(":") or not ip.is_valid_ip_address():
				continue
			if ip.begins_with("100.") and _is_private(ip):
				vpn_code = Wire.code_of(ip)
			elif _is_private(ip):
				if fake or ip.ends_with(".1"):
					spare = ip if spare == "" else spare
				elif lan_code == "" or (ip.begins_with("192.168.") and not Wire.address_of(lan_code).begins_with("192.168.")):
					lan_code = Wire.code_of(ip)
	if lan_code == "" and spare != "":
		lan_code = Wire.code_of(spare)


## Demande à la box d'ouvrir le port (UPnP). Lent : dans un fil à part.
func _open_router() -> void:
	var u := UPNP.new()
	var ip: String = ""
	if u.discover(2500, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() != null and u.get_gateway().is_valid_gateway():
		if u.add_port_mapping(PORT, PORT, "BannerMog", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS:
			ip = u.query_external_address()
	_router_done.call_deferred(u, ip)


func _router_done(u: UPNP, ip: String) -> void:
	_upnp_thread.wait_to_finish()
	_upnp_thread = null
	var open: bool = ip.is_valid_ip_address() and not _is_private(ip)
	if ip != "":
		_upnp = u
	if not hosting:
		_close_router()
		return
	web_code = Wire.code_of(ip) if open else ""
	web_state = "" if open else "ta box n'a pas ouvert l'accès"
	changed.emit()


## Adresse partagée par l'opérateur : personne ne peut y entrer depuis internet.
func _is_private(ip: String) -> bool:
	var p: PackedStringArray = ip.split(".")
	return ip.begins_with("192.168.") or ip.begins_with("10.") or (p[0] == "172" and int(p[1]) in range(16, 32)) or (p[0] == "100" and int(p[1]) in range(64, 128))


func _close_router() -> void:
	if _upnp != null:
		_upnp.delete_port_mapping(PORT, "UDP")
		_upnp = null


func join(text: String) -> bool:
	close()
	var ip: String = Wire.address_of(text)
	if ip == "":
		lost.emit("Ce code n'est pas valable : il compte 7 lettres ou chiffres.")
		return false
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, PORT, 4) != OK:
		lost.emit("Connexion impossible.")
		return false
	multiplayer.multiplayer_peer = peer
	active = true
	hosting = false
	changed.emit()
	_tries += 1
	var mine: int = _tries
	get_tree().create_timer(JOIN_LIMIT).timeout.connect(func() -> void:
		if mine == _tries and active and not hosting and names.is_empty():
			_drop("Personne ne répond à ce code. Vérifie les 7 caractères, que l'hôte a bien ouvert sa partie, et que son pare-feu Windows autorise BannerMog."))
	return true


func close() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_close_router()
	active = false
	hosting = false
	names = {}
	busy = false
	_tries += 1
	puppet = null
	_seats = {}
	_waiting = {}


func _drop(reason: String) -> void:
	close()
	lost.emit(reason)


func _on_left(id: int) -> void:
	if not hosting:
		return
	# Son capitaine continue seul, mené par l'ordinateur.
	names.erase(id)
	for table: Dictionary in [_seats, _waiting, _queues, _last, _acks, _seen, _quiet, colors, weapons, folks]:
		table.erase(id)
	_roster.rpc(names, busy)
	changed.emit()


## Arme et apparence du joueur, telles qu'elles voyagent vers l'hôte : « longue:nu ».
func my_loadout() -> String:
	return my_weapon + (":" + my_head if my_head != "" else "")


@rpc("any_peer", "call_remote", "reliable")
func _hello(their_version: String, their_name: String, their_color: String, their_weapon: String) -> void:
	if not hosting:
		return
	var id: int = multiplayer.get_remote_sender_id()
	if their_version != version:
		_refuse(id, "Vous n'avez pas la même version du jeu (l'hôte a la %s)." % version)
		return
	if names.size() >= MAX_PLAYERS:
		_refuse(id, "La partie est complète (3 joueurs).")
		return
	# Deux joueurs ne portent pas le même nom : chacun a sa fiche de personnage.
	var wanted: String = clean_name(their_name)
	var n: int = 2
	while wanted in names.values():
		wanted = "%s %d" % [clean_name(their_name).left(14), n]
		n += 1
	names[id] = wanted
	colors[id] = their_color if their_color.length() == 6 and their_color.is_valid_hex_number() else ""
	# « arme:tête:race »
	var parts: PackedStringArray = their_weapon.left(40).split(":")
	weapons[id] = parts[0] + (":" + parts[1] if parts.size() > 1 and parts[1] != "" else "")
	folks[id] = parts[2] if parts.size() > 2 else ""
	_roster.rpc(names, busy)
	changed.emit()


func _refuse(id: int, reason: String) -> void:
	_refused.rpc_id(id, reason)
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if hosting and multiplayer.get_peers().has(id):
			multiplayer.multiplayer_peer.disconnect_peer(id))


static func clean_name(text: String) -> String:
	var out: String = ""
	for c in text.strip_edges().left(16):
		if c.unicode_at(0) >= 32:
			out += c
	return out if out != "" else "Joueur"


@rpc("authority", "call_remote", "reliable")
func _refused(reason: String) -> void:
	_drop(reason)


@rpc("authority", "call_remote", "reliable")
func _roster(list: Dictionary, in_battle: bool) -> void:
	names = list
	busy = in_battle
	changed.emit()


## L'hôte entre en bataille ou en sort : ceux qui attendent au salon le savent.
func set_busy(on: bool) -> void:
	if hosting and busy != on:
		busy = on
		_roster.rpc(names, busy)


# --- Hôte ----------------------------------------------------------------------

func guests() -> Array:
	var list: Array = names.keys()
	list.erase(1)
	list.sort()
	return list


## Tout le monde construit la même bataille à partir des mêmes réglages.
func launch(setups: Array, seed_value: int) -> void:
	_round = (_round + 1) % 250
	_seats = {}
	_queues = {}
	_last = {}
	_acks = {}
	_seen = {}
	_quiet = {}
	_waiting = {}
	_load_time = 0.0
	# Le chef est l'unité 0, les capitaines le suivent.
	var by_unit: Dictionary = {0: names[1]}
	var i: int = 1
	for id: int in guests():
		_seats[id] = i
		_queues[id] = []
		_acks[id] = 0
		_seen[id] = 0
		_waiting[id] = true
		by_unit[i] = names[id]
		i += 1
	var tints: Dictionary = {}
	for id: int in _seats:
		if colors.get(id, "") != "":
			tints[_seats[id]] = colors[id]
	# En duel, l'ami est le chef de l'autre camp.
	var side: int = 1 if setups[0].get("duel", false) and not setups[0].has("champion") else 0
	setups[side]["tints"] = tints
	var loadouts: Array = [my_loadout()]
	for id: int in guests():
		loadouts.append(weapons.get(id, "longue"))
	if side == 1:
		setups[1]["loadouts"] = [loadouts.pop_back()]
	setups[0]["loadouts"] = loadouts
	for id: int in _seats:
		_start.rpc_id(id, _round, setups, seed_value, _seats[id], by_unit)
	started.emit(setups, seed_value, 0, by_unit)


## Faux tant qu'un invité charge encore la bataille.
func everyone_ready(dt: float) -> bool:
	_load_time += dt
	return _waiting.is_empty() or _load_time > LOAD_LIMIT


@rpc("any_peer", "call_remote", "reliable")
func _loaded(round_: int) -> void:
	if hosting and round_ == _round:
		_waiting.erase(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "unreliable", 1)
func _wants(round_: int, bytes: PackedByteArray) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not hosting or round_ != _round or not _queues.has(id) or bytes.size() % Wire.CMD_BYTES != 0 or bytes.size() > Wire.CMD_BYTES * 4:
		return
	for o in range(0, bytes.size(), Wire.CMD_BYTES):
		var seq: int = bytes.decode_u32(o)
		if seq > _seen[id] and seq < _seen[id] + 600:
			_seen[id] = seq
			_queues[id].append([seq, Wire.read_cmd(bytes, o)])


## Les commandes des invités pour ce pas : index d'unité -> Command.
func take() -> Dictionary:
	var out: Dictionary = {}
	for id: int in _seats:
		var q: Array = _queues[id]
		var dodge: bool = false
		# Trop d'avance accumulée : on rattrape sans perdre une esquive.
		while q.size() > 6:
			dodge = dodge or q[0][1].dodge
			q.pop_front()
		if not q.is_empty():
			var next: Array = q.pop_front()
			_acks[id] = next[0]
			_last[id] = next[1]
			_quiet[id] = 0
			if dodge:
				next[1].dodge = true
		else:
			_quiet[id] = _quiet.get(id, 0) + 1
			if _last.has(id):
				_last[id].dodge = false
			if _quiet[id] > SILENCE:
				# Plus de nouvelles (coupure, chargement trop long) : l'ordinateur mène son capitaine en attendant.
				_last.erase(id)
				continue
		out[_seats[id]] = _last.get(id, Command.new())
	return out


## Envoie l'état de la bataille et ce qui vient de se passer.
func broadcast(battle: Battle) -> void:
	if _seats.is_empty():
		return
	var list: Array = []
	for e in battle.events:
		if e["kind"] in ["miss", "fled"]:
			continue
		var copy: Dictionary = e.duplicate()
		if e["kind"] == "shot":
			for a in battle.arrows:
				if a["id"] == e["arrow"]:
					copy["pos"] = a["pos"]
					copy["vel"] = a["vel"]
					copy["shape"] = a["kind"]
			if not copy.has("pos"):
				continue
		list.append(copy)
	if not list.is_empty():
		for id: int in _seats:
			_news.rpc_id(id, _round, battle.time, list)
	if battle.tick % SNAP_EVERY != 0:
		return
	var parts: Array[PackedByteArray] = [Wire.header(battle, _acks)]
	parts.append_array(Wire.unit_parts(battle))
	for id: int in _seats:
		for i in parts.size():
			_snap.rpc_id(id, _round, battle.tick, i, parts.size(), parts[i])


func announce_end(winner: int) -> void:
	for id: int in _seats:
		_end.rpc_id(id, _round, winner)


func back_to_lobby() -> void:
	for id: int in _seats:
		_stop.rpc_id(id)
	_seats = {}
	_waiting = {}


@rpc("any_peer", "call_remote", "reliable")
func _wish(round_: int, kind: String, a: int, b: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if hosting and round_ == _round and _seats.has(id):
		wished.emit(_seats[id], kind, a, b)

signal wished(unit: int, kind: String, a: int, b: int)


# --- Carte partagée ------------------------------------------------------------

func send_map(data: Dictionary) -> void:
	for id: int in names:
		if id != 1:
			_map.rpc_id(id, data)


func close_map() -> void:
	for id: int in names:
		if id != 1:
			_map_off.rpc_id(id)


func wish_map(kind: String, a: int = 0, b: int = 0) -> void:
	_later(func() -> void: _map_wish.rpc_id(1, kind, a, b))


@rpc("authority", "call_remote", "reliable")
func _map(data: Dictionary) -> void:
	map_state.emit(data)


@rpc("authority", "call_remote", "reliable")
func _map_off() -> void:
	map_closed.emit()


@rpc("any_peer", "call_remote", "reliable")
func _map_wish(kind: String, a: int, b: int) -> void:
	if hosting and names.has(multiplayer.get_remote_sender_id()):
		map_wished.emit(names[multiplayer.get_remote_sender_id()], kind, a, b)


# --- Invité --------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _start(round_: int, setups: Array, seed_value: int, mine: int, by_unit: Dictionary) -> void:
	_round = round_
	puppet = null
	_sent = []
	started.emit(setups, seed_value, mine, by_unit)


func say_loaded() -> void:
	_loaded.rpc_id(1, _round)


func send_input(seq: int, cmd: Command) -> void:
	_sent.append([seq, cmd])
	if _sent.size() > 3:
		_sent.pop_front()
	# Les trois dernières commandes à chaque envoi : un paquet perdu ne se sent pas.
	var bytes := PackedByteArray()
	bytes.resize(_sent.size() * Wire.CMD_BYTES)
	for i in _sent.size():
		Wire.write_cmd(bytes, i * Wire.CMD_BYTES, _sent[i][0], _sent[i][1])
	if loss > 0.0 and randf() < loss:
		return
	_later(func() -> void: _wants.rpc_id(1, _round, bytes))


func wish(kind: String, a: int = 0, b: int = 0) -> void:
	_later(func() -> void: _wish.rpc_id(1, _round, kind, a, b))


func _later(what: Callable) -> void:
	if lag > 0.0:
		await get_tree().create_timer(lag).timeout
		if not active:
			return
	what.call()


@rpc("authority", "call_remote", "unreliable", 2)
func _snap(round_: int, tick: int, part: int, parts: int, bytes: PackedByteArray) -> void:
	if round_ != _round or (loss > 0.0 and randf() < loss):
		return
	_later(func() -> void:
		if puppet != null and round_ == _round:
			puppet.add_part(tick, part, parts, bytes))


@rpc("authority", "call_remote", "reliable", 3)
func _news(round_: int, time: float, list: Array) -> void:
	_later(func() -> void:
		if puppet != null and round_ == _round:
			puppet.add_events(time, list))


@rpc("authority", "call_remote", "reliable", 3)
func _end(round_: int, winner: int) -> void:
	if round_ == _round:
		finished.emit(winner)


@rpc("authority", "call_remote", "reliable")
func _stop() -> void:
	puppet = null
	stopped.emit()
