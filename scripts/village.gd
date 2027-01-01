class_name VillageVisit
extends Node3D
## Un village visité à pied : on marche jusqu'au recruteur, au marchand ou au forgeron
## et on leur parle. Chacun visite de son côté ; les achats sont ceux de la carte.

const WALK: float = 3.2
const RUN: float = 5.6
const LIMIT: float = 17.0
const TALK: float = 2.4
## Qui, où, ce qu'il dit, ce qu'on peut faire avec lui.
const PEOPLE: Array = [
	{"name": "Le recruteur", "at": Vector2(-6.5, 5.0), "line": "Des bras, j'en ai. Des vétérans, ça se forme.", "ids": ["melee", "ranged", "enlist", "up_melee", "up_ranged"]},
	{"name": "La marchande", "at": Vector2(6.5, 5.0), "line": "Du pain pour la route ? Je rachète aussi la liberté de vos prisonniers.", "ids": ["food", "ransom"]},
	{"name": "L'ancienne", "at": Vector2(-7.5, -2.0), "line": "La vallée a la mémoire longue. Aidez-nous et on s'en souviendra.", "ids": ["take_quest", "finish_quest"]},
	{"name": "Le forgeron", "at": Vector2(0.0, 11.0), "line": "Une bonne lame et des mailles serrées, voilà ce qui ramène un homme.", "ids": ["weapon", "armor"]},
]

var host: Node                ## main.gd : caméra, clavier, ordres de campagne
var me: Unit
var campaign: Campaign
var player_name: String
var talking: int = -1         ## personne à qui l'on parle, -1 sinon
var _views: Array[FighterView] = []
var _folk: Array[Unit] = []
var _title: Label
var _prompt: Label
var _panel: PanelContainer
var _line: Label
var _buttons: Dictionary = {}
var _ui: Control


func start(c: Campaign, who: String) -> void:
	campaign = c
	player_name = who
	var ground := Battlefield.new()
	add_child(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c.place_here().get("name", "Orée"))
	Arena.add_sky(ground, rng, 60.0, 0.002)
	ground.build_meadow(LIMIT + 3.0, rng, 10.0)
	_houses(ground, rng)
	_props()

	# Les personnages viennent des règles de bataille : mêmes corps, mêmes tenues.
	var crowd := Battle.new([{"army": c.army, "count": 3, "ranged": 1}, {"army": "bandits", "count": 2}], 7)
	me = crowd.units[crowd.teams[0].heroes[0]]
	me.pos = Vector2(0, -9)
	me.yaw = 0.0
	_add_view(me)
	var cast: Array[Unit] = []
	for u in crowd.units:
		if u.group != "hero":
			cast.append(u)
	for i in PEOPLE.size():
		var u: Unit = cast[[1, 3, 0, 2][i] % cast.size()]
		u.pos = PEOPLE[i]["at"]
		u.yaw = atan2(-u.pos.x, -4.0 - u.pos.y)
		_folk.append(u)
		_add_view(u)
	_build_ui()
	host.player.cam_yaw = 0.0
	host.player.cam_pitch = -0.22
	host.player.lock_on = false
	_capture(true)
	_camera(1.0)


func _add_view(u: Unit) -> void:
	u.velocity = Vector2.ZERO
	var v := FighterView.new()
	add_child(v)
	v.setup(u, Color("2c437c"), false)
	v.rest()
	v.update_view(0.0)
	_views.append(v)


func _exit_tree() -> void:
	if _ui != null:
		_ui.queue_free()
		_ui = null


# --- Décor --------------------------------------------------------------------

func _houses(ground: Battlefield, rng: RandomNumberGenerator) -> void:
	var wall := Nature.photo("rempart", 2.6, Color(1.0, 0.95, 0.86), true)
	var beam := Nature.photo("bois", 1.5, Color(0.42, 0.34, 0.27), true)
	var roof := Nature.photo("chaume", 1.6, Color(1.5, 1.3, 1.0))
	for i in 7:
		var a: float = TAU * (i + 0.5) / 7.0 + rng.randf_range(-0.12, 0.12)
		var at := Vector3(sin(a), 0, cos(a)) * (LIMIT - 0.5 + rng.randf_range(0.0, 2.0))
		# Une ouverture au sud : le chemin d'arrivée.
		if at.z < -LIMIT * 0.8:
			continue
		var house := Node3D.new()
		house.position = at
		house.rotation.y = atan2(-at.x, -at.z)
		add_child(house)
		var size := Vector3(rng.randf_range(5.0, 7.5), rng.randf_range(2.4, 3.0), rng.randf_range(4.0, 5.0))
		ground._house(house, Vector3.ZERO, size, wall, beam, roof)
		if i % 2 == 0:
			MeshKit.box(house, Vector3(0.7, 1.5, 0.7), wall, Vector3(-1.6, size.y + 2.2, 0))
			ground._smoke(house, Vector3(-1.6, size.y + 3.1, 0))


func _props() -> void:
	var wood := Nature.photo("bois", 1.2, Color(0.55, 0.45, 0.35), true)
	var straw := Nature.photo("chaume", 0.8, Color(2.0, 1.6, 0.9))
	var iron := MeshKit.mat(Color("3a3c40"), 0.8, 0.45)
	# Le puits, au milieu de la place.
	MeshKit.cyl(self, 1.0, 1.1, 0.8, Nature.photo("rempart", 1.4, Color.WHITE, true), Vector3(0, 0.4, 2.0), Vector3.ZERO, 18)
	for x: float in [-0.9, 0.9]:
		MeshKit.box(self, Vector3(0.14, 2.2, 0.14), wood, Vector3(x, 1.1, 2.0))
	MeshKit.box(self, Vector3(2.3, 0.14, 0.9), straw, Vector3(0, 2.25, 2.0))
	# Étal de la marchande : table, auvent, sacs et tonneaux.
	var stall := Vector3(7.6, 0, 5.4)
	MeshKit.box(self, Vector3(0.8, 0.9, 2.2), wood, stall + Vector3(0, 0.45, 0))
	MeshKit.box(self, Vector3(1.8, 0.1, 2.8), straw, stall + Vector3(0, 2.4, 0), Vector3(0, 0, -0.18))
	for z: float in [-1.3, 1.3]:
		MeshKit.box(self, Vector3(0.1, 2.4, 0.1), wood, stall + Vector3(0.7, 1.2, z))
		MeshKit.cyl(self, 0.34, 0.34, 0.85, wood, stall + Vector3(0.2, 0.42, z * 1.5), Vector3.ZERO, 14)
	for z: float in [-0.7, 0.0, 0.7]:
		MeshKit.ball(self, 0.2, straw, stall + Vector3(0, 1.05, z))
	# Enclume et foyer du forgeron.
	var forge := Vector3(1.6, 0, 11.6)
	MeshKit.cyl(self, 0.22, 0.3, 0.6, wood, forge + Vector3(0, 0.3, 0), Vector3.ZERO, 10)
	MeshKit.box(self, Vector3(0.7, 0.22, 0.3), iron, forge + Vector3(0, 0.71, 0))
	MeshKit.cyl(self, 0.6, 0.7, 0.8, Nature.photo("rempart", 1.0, Color(0.7, 0.65, 0.6), true), forge + Vector3(1.4, 0.4, 0.2), Vector3.ZERO, 14)
	MeshKit.cyl(self, 0.42, 0.42, 0.1, MeshKit.mat(Color("ff6a1e"), 0.0, 0.9, 2.5), forge + Vector3(1.4, 0.84, 0.2), Vector3.ZERO, 14)
	# Bannière et cibles du recruteur.
	var muster := Vector3(-8.0, 0, 5.4)
	MeshKit.box(self, Vector3(0.12, 3.4, 0.12), wood, muster + Vector3(0, 1.7, 0))
	MeshKit.box(self, Vector3(0.06, 1.2, 0.8), MeshKit.mat(Color("2c437c")), muster + Vector3(0, 2.7, 0.45))
	for z: float in [-1.6, 1.8]:
		MeshKit.box(self, Vector3(0.12, 1.4, 0.12), wood, muster + Vector3(0, 0.7, z))
		MeshKit.cyl(self, 0.32, 0.32, 0.5, straw, muster + Vector3(0, 1.35, z), Vector3.ZERO, 12)


# --- Interface ----------------------------------------------------------------

func _build_ui() -> void:
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.ui.add_child(_ui)
	_title = _text(24, UiStyle.PALE)
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 14
	_ui.add_child(_title)
	_prompt = _text(22, Color.WHITE)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt.offset_top = -80
	_ui.add_child(_prompt)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -24
	_panel.visible = false
	_ui.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	_line = _text(20, UiStyle.PALE)
	box.add_child(_line)
	for id: String in ["melee", "ranged", "enlist", "up_melee", "up_ranged", "food", "ransom", "take_quest", "finish_quest", "weapon", "armor"]:
		var b := Button.new()
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func() -> void: host._steer(id))
		box.add_child(b)
		_buttons[id] = b
	var bye := Button.new()
	bye.text = "Au revoir (E)"
	bye.pressed.connect(func() -> void: talk(-1))
	box.add_child(bye)
	_refresh()


func _text(px: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _refresh() -> void:
	var c: Campaign = campaign
	_title.text = "%s   ·   %d pièces   ·   vivres %d   ·   %d hommes sur %d" % [c.place_here().get("name", ""), c.gold, int(c.food), c.soldiers(), c.max_soldiers()]
	var near: int = nearest()
	_prompt.visible = talking < 0
	_prompt.text = "E : parler à %s" % PEOPLE[near]["name"].to_lower() if near >= 0 else "ZQSD marcher, Maj courir   ·   Échap : retour à la carte"
	_panel.visible = talking >= 0
	if talking < 0:
		return
	var said: String = PEOPLE[talking]["line"]
	var last: String = c.news
	if "take_quest" in PEOPLE[talking]["ids"]:
		var q: int = c.quest if c.quest >= 0 else c.quest_here()
		if q >= 0 and c.rules["quests"][q]["village"] == c.place_here().get("name", ""):
			said = c.rules["quests"][q]["text"]
		elif c.quest >= 0:
			said = "Vous avez déjà donné votre parole ailleurs. Tenez-la d'abord."
		elif c.quest_here() < 0:
			said = "Vous avez fait assez pour nous. Bonne route."
		if c.quest >= 0:
			last = c.quest_line()
	_line.text = "%s : « %s »\n%s" % [PEOPLE[talking]["name"], said, last]
	var ids: Array = PEOPLE[talking]["ids"]
	for id: String in _buttons:
		var state: Array = offer(c, player_name, id)
		var b: Button = _buttons[id]
		b.visible = id in ids and state[0] != ""
		b.text = state[0]
		b.disabled = not state[1]


## Texte d'une offre et si on peut la prendre ; texte vide : rien à proposer.
static func offer(c: Campaign, who: String, id: String) -> Array:
	match id:
		"melee", "ranged":
			var r: Dictionary = c.rules["recruit"][id]
			return ["Engager %d %s (%d pièces)" % [r["count"], "fantassins" if id == "melee" else "tireurs", r["price"]], c.can_recruit(id)]
		"up_melee", "up_ranged":
			var kind: String = id.trim_prefix("up_")
			var tier: int = c.promotable(kind)
			if tier < 0:
				return ["", false]
			var u: Dictionary = c.rules["upgrade"]
			return ["Promouvoir en %s (%d pièces, expérience %d/%d)" % [c.rules["tiers"][kind][tier + 1], u["price"], c.troop_xp[kind], int(u["xp"]) * mini(int(u["count"]), int(c.troops[kind][tier]))], c.can_upgrade(kind)]
		"enlist":
			return ["Enrôler les prisonniers (%d)" % c.prisoners if c.prisoners > 0 else "", c.can_enlist()]
		"ransom":
			return ["Rançonner les prisonniers (%d pièces)" % (c.prisoners * int(c.rules["prisoners"]["ransom"])) if c.prisoners > 0 else "", true]
		"food":
			return ["Acheter %d vivres (%d pièces)" % [c.rules["food"]["count"], c.rules["food"]["price"]], c.can_buy_food()]
		"weapon", "armor":
			var price: int = c.gear_price(who, id)
			if price < 0:
				return ["", false]
			return ["%s (%d pièces)" % ["Meilleure arme" if id == "weapon" else "Meilleure armure", price], c.can_buy_gear(who, id)]
		"take_quest":
			var q: int = c.quest_here()
			if c.quest >= 0 or q < 0:
				return ["", false]
			return ["Accepter (%d pièces, renommée +%d)" % [c.rules["quests"][q]["gold"], c.rules["quests"][q]["renown"]], c.can_take_quest()]
		"finish_quest":
			if c.quest < 0 or c.rules["quests"][c.quest]["village"] != c.place_here().get("name", ""):
				return ["", false]
			return ["Réclamer la récompense", c.can_finish_quest()]
	return ["", false]


# --- Jeu ----------------------------------------------------------------------

func nearest() -> int:
	for i in _folk.size():
		if me.pos.distance_to(_folk[i].pos) < TALK:
			return i
	return -1


func talk(who: int) -> void:
	talking = who
	_capture(who < 0)
	me.velocity = Vector2.ZERO
	_refresh()


func _capture(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_E:
			talk(-1 if talking >= 0 else nearest())
		KEY_ESCAPE:
			if talking >= 0:
				talk(-1)
			else:
				host.leave_village.call_deferred()


func _process(delta: float) -> void:
	if talking < 0:
		var cmd: Command = host.player.command(me, null, delta)
		walk(cmd.move, cmd.sprint, delta)
	for v in _views:
		v.update_view(delta)
	_camera(delta)
	_refresh()


func walk(move: Vector2, sprint: bool, delta: float) -> void:
	me.velocity = move * (RUN if sprint else WALK)
	me.pos = (me.pos + me.velocity * delta).limit_length(LIMIT - 3.5)
	# On contourne le puits et les gens.
	for block: Array in [[Vector2(0, 2), 1.5]] + _folk.map(func(u: Unit) -> Array: return [u.pos, 0.8]):
		var away: Vector2 = me.pos - block[0]
		if away.length() < block[1]:
			me.pos = block[0] + away.normalized() * block[1]
	if move.length() > 0.1:
		me.yaw = lerp_angle(me.yaw, atan2(move.x, move.y), minf(1.0, 12.0 * delta))


func _camera(delta: float) -> void:
	var yaw: float = host.player.cam_yaw
	var pitch: float = host.player.cam_pitch
	var forward := Vector3(sin(yaw), 0, cos(yaw))
	var pivot := Vector3(me.pos.x, 2.0, me.pos.y)
	var wanted: Vector3 = pivot - forward * 4.0 * cos(pitch) + Vector3(0, -sin(pitch) * 4.0 + 0.4, 0)
	var camera: Camera3D = host.camera
	camera.position = wanted if delta >= 1.0 else camera.position.lerp(wanted, 1.0 - exp(-18.0 * delta))
	camera.look_at(pivot + forward * 2.0 + Vector3(0, sin(pitch) * 2.0, 0))
	camera.h_offset = 0.0
	camera.v_offset = 0.0
