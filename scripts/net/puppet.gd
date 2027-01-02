class_name Puppet
extends RefCounted
## Côté invité : rejoue les états envoyés par l'hôte avec un léger retard, et fait bouger son propre
## personnage tout de suite (prédiction), puis le recale doucement sur ce que dit l'hôte.

const DELAY: float = 0.1          ## retard d'affichage des autres, en secondes
const HISTORY: int = 240

var battle: Battle
var me: Unit
var corrections: float = 0.0      ## plus grand écart corrigé, pour les tests
var received: int = 0
var _pending: Dictionary = {}     ## tick -> morceaux reçus
var _snaps: Array[Dictionary] = []
var _last_tick: int = -1
var _since: float = 0.0
var _clock: float = -1.0
var _events: Array[Dictionary] = []
var _seq: int = 0
var _past: Dictionary = {}        ## numéro de commande -> [position, état]
var _wrong: int = 0
var _lag: float = 0.0             ## aller et retour jusqu'à l'hôte, en secondes, lissé


func _init(b: Battle, mine: Unit) -> void:
	battle = b
	me = mine
	battle.puppet = true


func add_part(tick: int, part: int, parts: int, bytes: PackedByteArray) -> void:
	if tick <= _last_tick or parts < 2 or parts > 12 or part < 0 or part >= parts:
		return
	if not _pending.has(tick):
		_pending[tick] = {}
	_pending[tick][part] = bytes
	if _pending[tick].size() < parts:
		return
	var head: Variant = bytes_to_var(_pending[tick][0])
	var body := PackedByteArray()
	for i in range(1, parts):
		body.append_array(_pending[tick][i])
	_last_tick = tick
	for old: int in _pending.keys():
		if old <= tick:
			_pending.erase(old)
	if not head is Array or (head as Array).size() != 5 or body.size() != battle.units.size() * Wire.UNIT_BYTES:
		return
	received += 1
	_since = 0.0
	_snaps.append({"time": float(head[0]), "stamina": head[2], "teams": head[3], "fort": head[4], "units": body})
	if _snaps.size() > 12:
		_snaps.pop_front()
	_recall(head[1].get(me_peer, 0), _snaps[-1])


var me_peer: int = 0


func add_events(time: float, list: Array) -> void:
	for e: Dictionary in list:
		e["time"] = time
		_events.append(e)


## Un pas d'affichage. `cmd` : intention du joueur (nulle s'il est mort). Renvoie le numéro de la commande.
func step(cmd: Command, dt: float) -> int:
	battle.events.clear()
	_since += dt
	if _snaps.is_empty():
		return 0
	var goal: float = _snaps[-1]["time"] + _since - DELAY
	_clock = goal if absf(goal - _clock) > 0.5 else _clock + dt + clampf((goal - _clock) * 0.08, -dt * 0.5, dt * 0.5)
	battle.time = maxf(_clock, 0.0)
	battle.tick += 1
	_show(dt)
	if cmd != null and me.alive():
		_seq += 1
		_predict(cmd, dt)
	_play_events()
	battle._step_arrows(dt)
	return _seq


func _show(dt: float) -> void:
	while _snaps.size() > 2 and _snaps[1]["time"] <= _clock:
		_snaps.pop_front()
	var a: Dictionary = _snaps[0]
	var b: Dictionary = _snaps[1] if _snaps.size() > 1 else a
	if b["time"] <= _clock:
		a = b
	var span: float = b["time"] - a["time"]
	var k: float = clampf((_clock - a["time"]) / span, 0.0, 1.0) if span > 0.0 else 0.0
	Wire.read_teams(battle, a["teams"])
	if battle.fort != null:
		var f: Array = a["fort"]
		var g: Array = b["fort"]
		battle.fort.gate = f[0]
		battle.fort.ram = lerpf(f[1], g[1], k)
		battle.fort.swing = f[2] + (g[2] - f[2]) * k if g[2] >= f[2] else f[2]
		battle.fort.pushers = f[3]
	var from: PackedByteArray = a["units"]
	var to: PackedByteArray = b["units"]
	for u in battle.units:
		if u == me and me.alive():
			continue
		var o: int = u.index * Wire.UNIT_BYTES
		var p0: Vector2 = Wire.pos(from, u.index)
		var p1: Vector2 = Wire.pos(to, u.index)
		u.pos = p0.lerp(p1, k)
		u.velocity = (p1 - p0) / span if span > 0.0 else u.velocity * 0.9
		u.yaw = lerp_angle(from.decode_u16(o + 4) / 65535.0 * TAU, to.decode_u16(o + 4) / 65535.0 * TAU, k)
		u.course = lerp_angle(from.decode_u16(o + 15) / 65535.0 * TAU, to.decode_u16(o + 15) / 65535.0 * TAU, k)
		# Le geste change à l'instant exact où il a changé chez l'hôte.
		var began: float = b["time"] - to.decode_u16(o + 8) * 0.001
		var use: PackedByteArray = to if _clock >= began else from
		var at: float = b["time"] if _clock >= began else a["time"]
		if battle.joust and u.mounted():
			# À vingt mètres par seconde d'approche, le retard fausserait le coup : on montre le cheval là où il sera
			# quand notre geste arrivera chez l'hôte. À la joute, on galope droit : la prévision est sûre.
			u.pos += u.velocity.limit_length(11.0) * (DELAY + _lag)
			u.pos.y = clampf(u.pos.y, -Battle.RAIL - 9.0, Battle.RAIL + 9.0)
		_read(u, use, maxf(0.0, _clock - at + use.decode_u16(o + 8) * 0.001))


func _read(u: Unit, b: PackedByteArray, state_time: float) -> void:
	var o: int = u.index * Wire.UNIT_BYTES
	u.state = (b.decode_u8(o + 6) & 15) as Fighter.State
	u.dir = b.decode_u8(o + 6) >> 4
	var flags: int = b.decode_u8(o + 7)
	u.routed = flags & 1 != 0
	u.fled = flags & 2 != 0
	u.shooting = flags & 4 != 0
	_steed(u, b)
	u.stats = u.ranged_stats if u.shooting and not u.ranged_stats.is_empty() else u.melee_stats
	u.state_time = state_time
	u.state_length = b.decode_u16(o + 10) * 0.001
	u.health = b.decode_u16(o + 12) * 0.01
	var target: int = b.decode_u8(o + 14)
	u.target = target if target < battle.units.size() else -1
	if u.state == Fighter.State.DODGE and u.velocity.length() > 0.5:
		u.dodge_dir = u.velocity.normalized()


## En selle, à pied, cheval abattu : l'animal reste là où on l'a quitté.
func _steed(u: Unit, b: PackedByteArray) -> void:
	var o: int = u.index * Wire.UNIT_BYTES
	var now: int = (b.decode_u8(o + 7) >> 3) & 3
	if u.mounted() and now != Fighter.Steed.RIDDEN:
		u.steed_pos = u.pos
	u.steed = now
	u.steed_health = b.decode_u8(o + 17)


# --- Le personnage de l'invité ------------------------------------------------

func _predict(cmd: Command, dt: float) -> void:
	var was: Vector2 = me.pos
	me.step(cmd, dt, battle.balance)
	for o in battle.units:
		if o == me or not o.present():
			continue
		var away: Vector2 = me.pos - o.pos
		var d: float = away.length()
		var room: float = 1.15 if o.team == me.team else 1.35
		if me.mounted() and not o.mounted():
			continue
		if o.mounted():
			room = 1.7 if me.mounted() else 1.3
		if d < room and d > 0.001:
			me.pos += away / d * (room - d) * 0.35
	me.pos = me.pos.limit_length(battle.rules["battle"]["radius"])
	if battle.joust and absf(me.pos.y) < Battle.RAIL + 0.6 and absf(me.pos.x) < 0.8:
		me.pos.x = 0.8 * signf(me.pos.x)
	if battle.grove != null:
		me.pos = battle.grove.detour(me)
	if battle.fort != null:
		if me.pos.y > battle.fort.at.y + battle.fort.ram - 1.0:
			me.pos = battle.fort.skirt(me.pos)
		me.pos = battle.fort.confine(was, me.pos)
	_past[_seq] = [me.pos, me.state, me.course]
	_past.erase(_seq - HISTORY)


## Compare ce que l'hôte a calculé à ce que l'on avait prévu pour la même commande.
func _recall(ack: int, snap: Dictionary) -> void:
	_lag = lerpf(_lag, clampf((_seq - ack) / 60.0, 0.0, 0.4), 0.1)
	var b: PackedByteArray = snap["units"]
	var o: int = me.index * Wire.UNIT_BYTES
	var state: int = b.decode_u8(o + 6) & 15
	var state_time: float = b.decode_u16(o + 8) * 0.001
	var length: float = b.decode_u16(o + 10) * 0.001
	var truth: Vector2 = Wire.pos(b, me.index)
	var rode: bool = me.mounted()
	_steed(me, b)
	if me.mounted() != rode:
		# Monté ou descendu : on repart de ce que dit l'hôte.
		me.pos = truth
		me.course = b.decode_u16(o + 15) / 65535.0 * TAU
		me.velocity = Vector2.ZERO
		_past.clear()
	if not me.alive():
		# Un ami nous a relevé.
		if state != Fighter.State.DEAD:
			me.pos = truth
			me.health = b.decode_u16(o + 12) * 0.01
			me.set_state(state as Fighter.State, length)
			me.state_time = state_time
			_past.clear()
		return
	me.health = b.decode_u16(o + 12) * 0.01
	if state == Fighter.State.DEAD:
		me.pos = truth
		me.set_state(Fighter.State.DEAD)
		return
	me.stamina = lerpf(me.stamina, float(snap["stamina"].get(me.index, me.stamina)), 0.2)
	if not _past.has(ack):
		if ack == 0:
			me.pos = truth
		return
	var error: Vector2 = truth - (_past[ack][0] as Vector2)
	corrections = maxf(corrections, error.length())
	var fix: Vector2 = error if error.length() > 2.5 else error * 0.2
	me.pos += fix
	if me.mounted():
		var slip: float = angle_difference(_past[ack][2], b.decode_u16(o + 15) / 65535.0 * TAU) * 0.2
		me.course += slip
		for seq: int in _past:
			_past[seq][2] += slip
	for seq: int in _past.keys():
		if seq < ack:
			_past.erase(seq)
		else:
			_past[seq][0] += fix
	var expected: int = _past[ack][1]
	if state == Fighter.State.STAGGER and me.state != Fighter.State.STAGGER:
		if length - state_time > 0.1 and expected != Fighter.State.STAGGER:
			me.set_state(Fighter.State.STAGGER, length)
			me.state_time = state_time
		return
	# Un désaccord qui dure : l'hôte a raison.
	_wrong = _wrong + 1 if state != expected else 0
	if _wrong >= 4:
		_wrong = 0
		me.set_state(state as Fighter.State, length)
		me.state_time = state_time


func _play_events() -> void:
	var later: Array[Dictionary] = []
	for e in _events:
		var mine: bool = e["attacker"] == me.index or e["target"] == me.index
		if e["time"] > _clock and not mine:
			later.append(e)
			continue
		if e["kind"] == "shot":
			battle.arrows.append({"id": e["arrow"], "pos": e["pos"], "vel": e["vel"], "team": battle.units[e["attacker"]].team, "from": e["attacker"], "kind": battle.units[e["attacker"]].melee_stats["look"]["weapon"], "stuck": -1.0, "high": battle.fort != null and battle.fort.above(battle.units[e["attacker"]].pos)})
		elif e["arrow"] > 0:
			for i in battle.arrows.size():
				if battle.arrows[i]["id"] == e["arrow"]:
					battle.arrows.remove_at(i)
					break
		if e["kind"] == "kill":
			battle.units[e["attacker"]].kills += 1
		battle.events.append(e)
	_events = later
