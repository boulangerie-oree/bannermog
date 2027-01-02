class_name Triumph
extends Node3D
## Le fort est pris : la troupe dans la cour, les gens de la vallée, et le Percepteur à juger.
## La même scène chez tous les joueurs ; le premier qui choisit décide pour tous.

const KEEP := Vector2(-5.2, 11.6)      ## où se tient le capitaine, dans le repère du fort
const CRANE: float = 7.0               ## secondes de la vue d'ensemble avant le jugement
## Gens de la vallée : modèle, à droite, en profondeur, angle.
const FOLK: Array[Array] = [["ancienne", 5.0, 0.6, 0.75], ["garcon", 4.2, 1.5, 0.6], ["villageoise", 5.5, 2.2, 0.8], ["paysan", 6.5, 1.0, 0.9], ["marchande", 6.9, 2.9, 0.8], ["fillette", 5.9, -0.2, 1.0], ["vieux", 7.6, 0.2, 1.0], ["forgeron", 8.1, 2.0, 0.9], ["paysan", 4.6, 3.2, 0.5]]

var host: Node                ## main.gd
var campaign: Campaign
var _field: Battlefield
var _views: Array[FighterView] = []
var _first: FighterView       ## le capitaine
var _culprit: FighterView
var _ui: Control
var _panel: PanelContainer
var _who: Label
var _line: Label
var _tally: Label
var _buttons: Array[Button] = []
var _go: Button
var _t: float = 0.0
var _fov: float = 70.0
var _elder: FighterView
var _veil: ColorRect
var _dark: float = -1.0        ## secondes depuis le verdict : un fondu, et l'ancienne a pris la place du Percepteur
var _hailed: bool = false


func start(c: Campaign) -> void:
	campaign = c
	_fov = host.camera.fov
	Battlefield.woods = null
	Battlefield.walls = null
	Battlefield.taken = true
	_field = Battlefield.new()
	add_child(_field)
	_field.build(60.0, {"place": "fort", "hour": "soir"})
	host.sfx.weather("soir")
	_line_up()
	var fill := OmniLight3D.new()
	fill.light_color = Color("ffe0c0")
	fill.light_energy = 1.2
	fill.omni_range = 9.0
	fill.omni_attenuation = 0.7
	fill.light_specular = 0.3
	var at: Vector2 = Battlefield.FORT + KEEP
	fill.position = Vector3(at.x + 1.0, 3.0, at.y - 5.0)
	add_child(fill)
	_build_ui()
	_camera()


## Les capitaines devant, leurs hommes derrière en rangs, les villageois sur le côté.
func _line_up() -> void:
	var ours: Dictionary = campaign.muster()
	ours["loadouts"] = [host.net.my_loadout()]
	ours["horses"] = false
	ours["riders"] = 0
	var crowd := Battle.new([ours, {"horses": false, "army": "bandits", "count": 1}], 5)
	var row: int = 0
	var heroes: Array = crowd.teams[0].heroes
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for u in crowd.units:
		if u.team != 0:
			continue
		var at: Vector2
		if u.index in heroes:
			var k: int = heroes.find(u.index)
			at = Vector2([0.0, -1.5, -2.9][mini(k, 2)], [0.0, 0.5, 0.2][mini(k, 2)])
		else:
			if row >= 30:
				continue
			at = Vector2(-5.0 + (row % 10) * 1.02 + rng.randf_range(-0.16, 0.16), 2.5 + row / 10 * 1.15 + rng.randf_range(-0.15, 0.15))
			row += 1
		var v: FighterView = _stand(u, at, PI + rng.randf_range(-0.12, 0.12), crowd.teams[0].color)
		v.at_ease = u.index in heroes
		if u.index == heroes[0]:
			_first = v
	for i in FOLK.size():
		var f: Array = FOLK[i]
		var v: FighterView = _extra(VillageVisit.double(f[0], campaign.origin) if campaign.is_left() else f[0], "epee", Vector2(f[1] - 1.5, f[2]), PI + f[3], Color(Roadside.TINTS[i % 3]), i)
		v.rest()
		if i == 0:
			_elder = v
	_culprit = _extra("percepteur", "epee", Vector2(1.75, -1.1), PI + 0.75, Color("5f5a3c"), 1)
	_culprit.rest()


func _stand(u: Unit, local: Vector2, yaw: float, tint: Color) -> FighterView:
	u.pos = Battlefield.FORT + KEEP + local
	u.yaw = yaw
	u.velocity = Vector2.ZERO
	var v := FighterView.new()
	add_child(v)
	v.setup(u, tint, false)
	v.position.y = _field.level(u.pos.x, u.pos.y)
	_views.append(v)
	return v


func _extra(model: String, item: String, local: Vector2, yaw: float, tint: Color, variant: int) -> FighterView:
	var crowd := Battle.new([{"horses": false, "army": "bandits", "count": 2}, {"horses": false, "army": "bandits", "count": 2}], 21 + _views.size())
	var u: Unit = crowd.units[0]
	u.stats = u.stats.duplicate()
	u.stats["look"] = {"model": model, "weapon": "sword", "item": item, "shield": "", "variant": variant % 4}
	return _stand(u, local, yaw, tint)


func _exit_tree() -> void:
	Battlefield.taken = false
	if is_instance_valid(host) and is_instance_valid(host.camera):
		host.camera.fov = _fov
		host.camera.h_offset = 0.0
	if _ui != null:
		_ui.queue_free()
		_ui = null


func _build_ui() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ui = Control.new()
	_ui.theme = UiStyle.theme
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.ui.add_child(_ui)
	_veil = ColorRect.new()
	_veil.color = Color(0.02, 0.02, 0.03, 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_veil)
	var title := _text(44, UiStyle.PALE)
	title.name = "Titre"
	title.add_theme_font_override("font", UiStyle.title)
	title.text = "La vallée est libre"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 64
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.add_theme_constant_override("shadow_outline_size", 8)
	_ui.add_child(title)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_right = -48
	_ui.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	_who = _text(23, UiStyle.PALE)
	_who.add_theme_font_override("font", UiStyle.title)
	box.add_child(_who)
	_line = _text(20, UiStyle.INK)
	box.add_child(_line)
	var rule: Dictionary = campaign.rules["free"]
	for i in rule["verdicts"].size():
		var b := Button.new()
		b.text = "%s\n%s" % [rule["verdicts"][i]["text"], rule["verdicts"][i]["gives"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func() -> void: host._steer("judge", i))
		box.add_child(b)
		_buttons.append(b)
	_go = Button.new()
	_go.add_theme_font_size_override("font_size", 18)
	_go.text = "Reprendre la route"
	_go.pressed.connect(func() -> void: host._steer("onward"))
	box.add_child(_go)
	_tally = _text(16, Color("9fb4d8"))
	box.add_child(_tally)
	_refresh()


func _text(px: int, color: Color) -> Label:
	var l := Label.new()
	l.custom_minimum_size.x = 430
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	return l


func _refresh() -> void:
	var c: Campaign = campaign
	var rule: Dictionary = c.rules["free"]
	var judged: bool = c.verdict >= 0
	_who.text = str(rule.get("judge", "L'ancienne d'Orée")) if judged else "Mordrac le Percepteur"
	_line.text = "« %s »" % (rule["verdicts"][c.verdict]["said"] if judged else rule["line"])
	for b in _buttons:
		b.visible = not judged
	_go.visible = judged
	var names: String = ", ".join(c.party.map(func(p: String) -> String: return "%s (niveau %d)" % [p, c.level_of(p)]))
	_tally.text = "%s\n%d jours de campagne · %d hommes debout · %d blessés · renommée %d" % [names, int(c.day), c.soldiers(), c.hurt.size(), c.renown]
	if judged:
		_tally.text += "\n" + rule["next"]


## Un clic ou une touche abrège la vue d'ensemble.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and _t < CRANE and _t > 0.6:
		_t = CRANE


func _process(delta: float) -> void:
	_t += delta
	_refresh()
	if campaign.verdict >= 0:
		_t = maxf(_t, CRANE)
		_dark = maxf(0.0, _dark) + delta
		_veil.color.a = smoothstep(0.0, 0.5, _dark) * (1.0 - smoothstep(0.8, 1.5, _dark))
		if _dark > 0.65 and _culprit.visible:
			_culprit.visible = false
			_elder.fighter.pos = _culprit.fighter.pos + Vector2(-0.35, 0.35)
			_elder.fighter.yaw = _culprit.fighter.yaw
			_elder.position.y = _field.level(_elder.fighter.pos.x, _elder.fighter.pos.y)
	_panel.visible = _t > CRANE and (_dark < 0.0 or _dark > 1.2)
	var title: Label = _ui.get_node("Titre")
	title.modulate.a = smoothstep(1.0, 2.2, _t) * (1.0 - smoothstep(CRANE - 1.0, CRANE, _t))
	if not _hailed:
		_hailed = true
		host.sfx.play("triumph", 1.0, -3.0)
		host.sfx.play("cheer", 1.0, -3.0)
		for i in _views.size():
			if _views[i] != _culprit and _views[i] != _first and i % 4 != 3:
				_views[i].cheer = CRANE - 1.5 + fmod(i * 0.37, 1.6)
	_camera()
	var eye: Vector3 = host.camera.position
	var judged: bool = _dark > 0.65
	var speaker: FighterView = _elder if judged else _culprit
	for v in _views:
		var to: Vector2 = Vector2(eye.x, eye.z)
		if v != speaker and _t > CRANE:
			to = speaker.fighter.pos
		var way: Vector2 = to - v.fighter.pos
		v.gaze = wrapf(atan2(way.x, way.y) - v.fighter.yaw, -PI, PI)
		v.chat = 1.0 if _t > CRANE and v == speaker else 0.0
		v.update_view(delta)


## D'abord la cour vue du châtelet, puis la caméra descend jusqu'aux visages.
func _camera() -> void:
	var camera: Camera3D = host.camera
	var base: Vector2 = Battlefield.FORT + KEEP
	var k: float = smoothstep(0.0, 1.0, clampf(_t / CRANE, 0.0, 1.0))
	var high := Vector3(base.x + 13.5, 6.4, base.y - 5.0)
	var low := Vector3(base.x + 0.9 + 0.05 * sin(_t * 0.4), 1.75, base.y - 5.2)
	camera.fov = lerpf(58.0, 44.0, k)
	camera.position = high.lerp(low, k)
	camera.look_at(Vector3(base.x, 2.6, base.y + 2.0).lerp(Vector3(base.x + 0.75, 1.45, base.y), k))
	camera.h_offset = 0.95 * k
	camera.v_offset = 0.0
