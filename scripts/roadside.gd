class_name Roadside
extends Node3D
## Rencontre sur la route : quelques personnes au bord du chemin, une phrase, un choix.

var host: Node                ## main.gd
var campaign: Campaign
var _views: Array[FighterView] = []
var _ui: Control
var _who: Label
var _line: Label
var _purse: Label
var _buttons: Array[Button] = []
var _tails: Array[Label] = []
var _go: Button
var _t: float = 0.0
var _fov: float = 70.0

const TINTS: Array[String] = ["5a4632", "4c4a55", "6b5a34"]
const SPOTS: Array[Vector2] = [Vector2(0, 0), Vector2(-1.25, 0.95), Vector2(1.05, 1.35)]

## Ce que chacun a avec lui : [modèle, à droite, derrière, angle]. Dans l'ordre des rencontres (data/campaign.json).
const THINGS: Array[Array] = [
	[["charrette_vide", 1.9, 3.3, 1.15], ["sac", -0.75, 0.55, 0.4], ["sac", -1.15, 0.85, 1.9], ["panier_pommes", -0.62, 0.05, 0.0], ["tonneau", -1.6, 1.5, 0.0]],
	[["balluchon", -0.7, 0.4, 0.5]],
	[["balluchon", 0.85, 0.15, 0.3], ["panier", -0.62, 0.35, 0.0]],
	[["balluchon", -0.8, 0.5, 0.7], ["cheval", -2.3, 2.6, -2.2]],
	[["muret", -1.6, 2.6, 0.5], ["caisse", 1.5, 2.6, 0.5], ["tonneau", 2.3, 2.9, 0.0]],
	[["panier", -0.6, 0.25, 0.0]],
	[["charrette", -2.6, 3.4, -1.0], ["sac", 0.75, 0.9, 0.4], ["cheval", -0.6, 5.0, -1.9]],
	[["balluchon", -0.75, 0.45, 0.5], ["panier", 0.7, 0.3, 0.0]],
	[["balluchon", -0.75, 0.5, 0.2], ["banc", -2.0, 2.2, 0.4]],
	[["brasero", -1.5, 1.2, 0.0], ["caisse", -0.95, 0.5, 0.4], ["charrette_vide", -2.9, 3.6, -0.9]],
	[["cheval", 0.5, 3.6, -1.9], ["cheval", -1.5, 7.0, -1.2], ["sac", 0.8, 0.5, 0.0]],
	[["charrette_vide", -2.6, 4.8, -1.1], ["menhir", 1.0, 7.5, 0.3]],
]
const STAFF: Array[int] = [2, 10, 11]        ## rencontres où la première personne s'appuie sur un bâton
var _staff: Node3D
var _glows: Array[OmniLight3D] = []
var _horses: Array[HorseView] = []


func start(c: Campaign) -> void:
	campaign = c
	var rule: Dictionary = c.rules["encounters"][c.met]
	var seed_value: int = int(c.pos.x) * 31 + int(c.pos.y)
	# Le lieu et l'heure viennent de la carte.
	var place: String = "foret" if Campaign.woods(c.pos) > 0.05 else ("landes" if c.pos.y < 420.0 else "champs")
	var hour: float = c.light_hour()
	var site: Dictionary = {"place": place, "hour": "nuit" if c.dark() or rule.get("night", false) else "soir" if hour > 0.72 or hour < 0.05 else ("matin" if hour < 0.25 else "jour")}
	var grove := Grove.new(seed_value, 60.0, place)
	# Personne dans un tronc : la scène se pose dans la première clairière.
	var at := Vector2.ZERO
	for k in 200:
		at = Vector2.from_angle(k * 2.4) * sqrt(k) * 1.4
		if grove.near(at, 3.2) <= 0.0:
			break
	Battlefield.woods = grove
	Battlefield.walls = null
	var field := Battlefield.new()
	add_child(field)
	field.build(60.0, site)
	host.sfx.weather(field.hour, place == "landes")
	position = Vector3.ZERO
	for i in rule["cast"].size():
		var crowd := Battle.new([{"horses": false, "army": "bandits", "count": 2}, {"horses": false, "army": "bandits", "count": 2}], 21 + i)
		var u: Unit = crowd.units[0]
		u.stats = u.stats.duplicate()
		u.stats["look"] = {"model": rule["cast"][i], "weapon": "axe" if (rule["cast"][i] as String).begins_with("brigand") else "sword", "item": "hache" if (rule["cast"][i] as String).begins_with("brigand") else "epee", "shield": "", "variant": (c.met + i * 2 + 2) % 4}
		u.pos = at + SPOTS[i]
		u.yaw = PI + [0.15, 0.45, -0.35][i]
		u.velocity = Vector2.ZERO
		var v := FighterView.new()
		add_child(v)
		v.setup(u, Color("2c437c") if (rule["cast"][i] as String).begins_with("homme_armes") or rule["cast"][i] == "sergente" or i == 0 and rule.has("bond") else Color(TINTS[i]), false)
		v.rest((rule["cast"][i] as String).begins_with("brigand") or (rule["cast"][i] as String).begins_with("homme_armes"))
		v.update_view(0.0)
		_views.append(v)
	for t: Array in rule.get("with", THINGS[c.met] if c.met < THINGS.size() else []):
		var spot: Vector2 = at + Vector2(t[1], t[2])
		if t[0] == "cheval":
			var h := HorseView.new()
			add_child(h)
			# Le maquignon mène des bêtes sans selle.
			h.setup(Color("2c437c"), (c.met + _horses.size() * 2) % 5, c.met != 10, 0.4 + _horses.size() * 0.3)
			h.graze = float(_horses.size())
			_horses.append(h)
			h.position = Vector3(spot.x, field.height(spot.x, spot.y), spot.y)
			h.rotation.y = t[3]
			continue
		var thing: MeshInstance3D = _thing(t[0])
		thing.position = Vector3(spot.x, field.height(spot.x, spot.y), spot.y)
		thing.rotation.y = t[3]
		if t[0] == "lanterne":
			var glow := OmniLight3D.new()
			glow.light_color = Color("ffa858")
			glow.light_energy = 2.2
			glow.omni_range = 7.0
			glow.position.y = 0.35
			thing.add_child(glow)
			_glows.append(glow)
		if (t[0] as String).begins_with("panier"):
			thing.scale = Vector3.ONE * 0.72
	if c.met in STAFF or rule.get("staff", false):
		_staff = _thing("baton")
	# De nuit, chacun a sa lumière : une lanterne au pied, à défaut de celles de la scène.
	if site["hour"] == "nuit" and _glows.is_empty() and not rule.get("with", []).any(func(t: Array) -> bool: return t[0] == "brasero"):
		var lamp: MeshInstance3D = _thing("lanterne")
		lamp.position = Vector3(at.x - 0.7, field.height(at.x - 0.7, at.y - 0.2), at.y - 0.2)
		var glow := OmniLight3D.new()
		glow.light_color = Color("ffa858")
		glow.light_energy = 2.2
		glow.omni_range = 7.0
		glow.position.y = 0.35
		lamp.add_child(glow)
		_glows.append(glow)
	var fill := OmniLight3D.new()
	fill.light_color = Color("ffe0c0")
	fill.light_energy = 1.1
	if site["hour"] == "nuit":
		# Le flambeau de celui qui parle pour nous, juste derrière l'épaule.
		fill.light_color = Color("ffab66")
		fill.light_energy = 2.4
		fill.omni_range = 7.0
	fill.omni_range = 5.0
	fill.light_specular = 0.3
	fill.position = Vector3(at.x + 0.6, 2.3, at.y - 2.6)
	add_child(fill)
	_fov = host.camera.fov
	_build_ui(rule)
	_camera()


func _thing(model: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Nature.model(model)
	add_child(node)
	Flames.light(model, node)
	return node


func _exit_tree() -> void:
	Battlefield.woods = null
	if is_instance_valid(host) and is_instance_valid(host.camera):
		host.camera.fov = _fov
		host.camera.h_offset = 0.0
	if _ui != null:
		_ui.queue_free()
		_ui = null


func _build_ui(rule: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ui = Control.new()
	_ui.theme = UiStyle.theme
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.ui.add_child(_ui)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.offset_left = 48
	_ui.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_who = _text(23, UiStyle.PALE)
	_who.add_theme_font_override("font", UiStyle.title)
	_who.text = rule["who"]
	box.add_child(_who)
	_line = _text(20, UiStyle.INK)
	box.add_child(_line)
	for i in rule["choices"].size():
		# « Titre (effets) » : le titre en haut, ce que ça coûte et rapporte dessous.
		var parts: PackedStringArray = (rule["choices"][i]["text"] as String).trim_suffix(")").split(" (", true, 1)
		var b := _button(parts[0])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if parts.size() > 1:
			var tail := _text(16, Color("ffd98a"))
			tail.text = _effects(rule["choices"][i], parts[1])
			b.text += "\n "
			tail.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			tail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tail.offset_left = 14
			tail.offset_bottom = -6
			tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(tail)
			_tails.append(tail)
		else:
			_tails.append(null)
		b.pressed.connect(func() -> void: host._steer("choose", i))
		box.add_child(b)
		_buttons.append(b)
	_go = _button("Reprendre la route")
	_go.pressed.connect(func() -> void: host._steer("choose", -1))
	box.add_child(_go)
	_purse = _text(16, Color("9fb4d8"))
	box.add_child(_purse)
	_refresh()


## Les nombres du texte, avec leur signe : on lit d'un coup d'œil ce qu'on donne et ce qu'on reçoit.
func _effects(o: Dictionary, text: String) -> String:
	var out: PackedStringArray = []
	for bit in text.split(", "):
		for pair: Array in [["pièces", "gold"], ["vivres", "food"]]:
			if bit.ends_with(pair[0]) and o.has(pair[1]):
				bit = ("+" if float(o[pair[1]]) > 0.0 else "\u2212") + bit
		out.append(bit.replace("-", "\u2212") if bit.contains(" -") else bit)
	return "   ·   ".join(out)


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 18)
	return b


func _text(px: int, color: Color) -> Label:
	var l := Label.new()
	l.custom_minimum_size.x = 470
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	return l


func _refresh() -> void:
	var c: Campaign = campaign
	if c.met < 0:
		return
	var done: bool = c.reply != ""
	var rule: Dictionary = c.rules["encounters"][c.met]
	_line.text = "« %s »" % (c.reply if done else rule["line"])
	for i in _buttons.size():
		_buttons[i].visible = not done
		_buttons[i].disabled = not c.can_choose(i)
		if _tails[i] != null:
			_tails[i].modulate.a = 1.0 if c.can_choose(i) else 0.45
	_go.visible = done
	_go.text = "Aux armes !" if c.fight >= 0 else "Reprendre la route"
	_purse.text = "%d pièces · vivres %d · %d/%d hommes · moral %d · renommée %d" % [c.gold, int(c.food), c.soldiers(), c.max_soldiers(), int(c.morale), c.renown]


func _process(delta: float) -> void:
	_t += delta
	_refresh()
	_camera()
	var eye: Vector3 = host.camera.position + host.camera.basis.x * host.camera.h_offset
	for i in _views.size():
		var v: FighterView = _views[i]
		var way: Vector2 = Vector2(eye.x, eye.z) - v.fighter.pos
		v.gaze = wrapf(atan2(way.x, way.y) - v.fighter.yaw, -PI, PI)
		v.chat = 1.0 if i == 0 else 0.0
		v.update_view(delta)
	for h in _horses:
		h.pose(delta)
	for i in _glows.size():
		_glows[i].light_energy = 2.2 + sin(_t * 7.0 + i * 2.1) * 0.12 + sin(_t * 17.0 + i) * 0.10
	if _staff != null:
		# Planté au sol, tenu dans la main gauche.
		var hand: Vector3 = _views[0].hand_at("L")
		_staff.position = Vector3(hand.x, _views[0].global_position.y, hand.z)


## Plan fixe à hauteur d'yeux, qui respire à peine.
func _camera() -> void:
	var camera: Camera3D = host.camera
	var head: Vector3 = _views[0].head_at()
	camera.fov = 42.0
	camera.position = head + Vector3(0.35 + 0.05 * sin(_t * 0.4), 0.02, -2.5)
	camera.look_at(head + Vector3(0.15, -0.30, 0))
	camera.h_offset = 0.55 * -1.0
	camera.v_offset = 0.0
