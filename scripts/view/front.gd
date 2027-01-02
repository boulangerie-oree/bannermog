class_name Front
extends Control
## L'écran d'entrée : l'accueil (campagne solo ou à plusieurs), la création du personnage, les réglages.
## Le décor et le personnage derrière sont ceux de `Showcase` ; glisser la souris le fait tourner.

const HOME: int = 0
const SOLO: int = 1
const SHARED: int = 2
const SETTINGS: int = 3
const DIM := Color("9fb4d8")
## Teinte de chaque camp, pour ses titres et ses filets.
const CAMP: Dictionary = {"droite": Color("7fa4e8"), "gauche": Color("e0705c")}

var main: Node
var net: Net
var page: int = HOME
var _home: Control
var _maker: Control
var _settings: Control
var _solo: VBoxContainer
var _lobby: Lobby
var _resume: Button
var _fresh: Button
var _sure: bool = false
var _folks: Dictionary = {}      ## race -> bouton
var _weapons: HBoxContainer
var _heads: HBoxContainer
var _colors: Control
var _name: LineEdit
var _folk_name: Label
var _folk_text: Label


func build(from: Node) -> void:
	main = from
	net = main.net
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UiStyle.theme
	_build_home()
	_build_maker()
	_build_settings()
	net.changed.connect(refresh)
	open(HOME)


func open(to: int) -> void:
	page = to
	_sure = false
	_home.visible = to == HOME
	_maker.visible = to in [SOLO, SHARED]
	_settings.visible = to == SETTINGS
	_solo.visible = to == SOLO
	_lobby.visible = to == SHARED
	refresh()
	if _maker.visible:
		main.pick_folk(net.my_folk)    # le personnage se choisit toujours dans sa ville
	main.aim_menu()


func refresh() -> void:
	var saved: bool = Campaign.has_save()
	_resume.visible = saved
	_fresh.text = "EFFACER L'ANCIENNE ET PARTIR" if _sure else ("NOUVELLE CAMPAGNE" if saved else "PARTIR EN CAMPAGNE")
	# Un invité a envoyé son personnage en entrant ; l'hôte peut encore changer le sien.
	var fixed: bool = net.active and not net.hosting
	for b: Button in _weapons.get_children() + _heads.get_children() + _folks.values():
		b.disabled = fixed
	for b: Button in _colors.get_child(1).get_children():
		b.disabled = net.active
	_colors.visible = page == SHARED and not net.active
	_name.editable = not net.active
	_lobby.refresh()


# --- Accueil -------------------------------------------------------------------
func _build_home() -> void:
	_home = _layer()
	# Un voile en haut : le titre reste lisible sur un ciel clair.
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.02, 0.03, 0.08, 0.85), Color(0.02, 0.03, 0.08, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	var veil := TextureRect.new()
	veil.texture = t
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	veil.offset_bottom = 260
	_home.add_child(veil)
	var head := VBoxContainer.new()
	head.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	head.grow_horizontal = GROW_DIRECTION_BOTH
	head.offset_top = 16
	head.add_theme_constant_override("separation", -4)
	_home.add_child(head)
	head.add_child(_sign("BANNERMOG", 92, UiStyle.PALE))
	var under: Label = _sign("Batailles sous la lune brisée", 27, UiStyle.PALE.lerp(UiStyle.GOLD, 0.4))
	under.add_theme_font_override("font", UiStyle.body)
	head.add_child(under)

	var foot := VBoxContainer.new()
	foot.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	foot.grow_horizontal = GROW_DIRECTION_BOTH
	foot.grow_vertical = GROW_DIRECTION_BEGIN
	foot.offset_bottom = -26
	foot.add_theme_constant_override("separation", 14)
	_home.add_child(foot)
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override("separation", 26)
	foot.add_child(ways)
	ways.add_child(_way("CAMPAGNE SOLO", "Ta troupe, ta carte, à ton rythme", SOLO))
	ways.add_child(_way("CAMPAGNE À PLUSIEURS", "Une seule troupe, chacun son personnage", SHARED))
	var small := HBoxContainer.new()
	small.alignment = BoxContainer.ALIGNMENT_CENTER
	small.add_theme_constant_override("separation", 14)
	foot.add_child(small)
	small.add_child(_plain("Réglages", func() -> void: open(SETTINGS), 170))
	small.add_child(_plain("Quitter", main.leave_game, 170))


func _way(title: String, line: String, to: int) -> Button:
	var b: Button = main.main_button("", open.bind(to))
	b.custom_minimum_size = Vector2(470, 96)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	b.add_child(box)
	box.add_child(_sign(title, 29, UiStyle.PALE))
	box.add_child(main._label(line, 19, UiStyle.INK))
	return b


# --- Création du personnage ----------------------------------------------------
func _build_maker() -> void:
	_maker = _layer()
	# À gauche : les deux camps, leurs peuples.
	var left: VBoxContainer = _board(PRESET_CENTER_LEFT, 480)
	var rules: Dictionary = Campaign.load_rules()
	var known: Dictionary = Battle.load_rules()
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 18)
	left.add_child(sides)
	for side: String in ["droite", "gauche"]:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		column.custom_minimum_size.x = 205
		column.add_theme_constant_override("separation", 10)
		sides.add_child(column)
		column.add_child(_sign(str(known["camps"][side]["name"]).to_upper(), 25, CAMP[side]))
		var line := ColorRect.new()
		line.color = Color(CAMP[side], 0.7)
		line.custom_minimum_size.y = 2
		column.add_child(line)
		for folk: String in rules["folks"]:
			var f: Dictionary = rules["folks"][folk]
			if f["side"] == side:
				var b: Button = _people(f["name"], Battle.EMBLEMS[f["army"]], side)
				b.pressed.connect(main.pick_folk.bind(folk))
				column.add_child(b)
				_folks[folk] = b
		for who: String in rules["soon"].get(side, []):
			var b: Button = _people(who, "", side)
			b.disabled = true
			b.tooltip_text = "Bientôt, avec sa propre ville"
			column.add_child(b)

	# À droite : ce peuple, puis l'équipement.
	var right: VBoxContainer = _board(PRESET_CENTER_RIGHT, 430)
	_folk_name = _sign("", 34, UiStyle.PALE)
	right.add_child(_folk_name)
	_folk_text = main._label("", 19, UiStyle.INK)
	_folk_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_folk_text.custom_minimum_size.y = 150
	right.add_child(_folk_text)
	_heads = main.head_choice()
	right.add_child(_stack("Allure", _heads))
	_weapons = main.weapon_choice()
	right.add_child(_stack("Arme", _weapons))
	_colors = _stack("Ta couleur chez un ami", main._choice([["", "D'armée"], ["6b2f6e", "Pourpre"], ["2f6b4a", "Émeraude"], ["b8862d", "Or"], ["c9c4b4", "Ivoire"]], net.my_color, func(v: String) -> void:
		net.my_color = v
		main._save_settings()))
	right.add_child(_colors)

	# En bas : le nom, puis le départ.
	var foot := VBoxContainer.new()
	foot.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	foot.grow_horizontal = GROW_DIRECTION_BOTH
	foot.grow_vertical = GROW_DIRECTION_BEGIN
	foot.offset_bottom = -30
	foot.custom_minimum_size.x = 540
	foot.add_theme_constant_override("separation", 10)
	_maker.add_child(foot)
	_name = LineEdit.new()
	_name.placeholder_text = "Ton nom"
	_name.text = net.my_name
	_name.max_length = 16
	_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 25)
	_name.text_changed.connect(func(t: String) -> void:
		net.my_name = Net.clean_name(t)
		main._save_settings())
	foot.add_child(_name)
	_solo = VBoxContainer.new()
	_solo.add_theme_constant_override("separation", 10)
	foot.add_child(_solo)
	_resume = main.main_button("CONTINUER MA CAMPAGNE", func() -> void: main.open_campaign(Campaign.restore()))
	_solo.add_child(_resume)
	_fresh = main.main_button("", _leave)
	_solo.add_child(_fresh)
	_lobby = Lobby.new()
	_lobby.build(main)
	foot.add_child(_lobby)

	var back: Button = _plain("Retour", _back, 150)
	back.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	back.grow_vertical = GROW_DIRECTION_BEGIN
	back.offset_left = 34
	back.offset_bottom = -30
	_maker.add_child(back)


## Partir pour de bon. Une campagne déjà commencée serait remplacée : on le demande d'abord.
func _leave() -> void:
	if Campaign.has_save() and not _sure:
		_sure = true
		refresh()
		return
	_sure = false
	main.open_campaign(Campaign.new("", randi(), net.my_folk))


func _back() -> void:
	if net.active:
		net.close()
	open(HOME)


## La race, l'allure ou l'arme ont changé.
func sync(folk: Dictionary) -> void:
	if _folk_name == null:
		return
	for id: String in _folks:
		(_folks[id] as Button).set_pressed_no_signal(id == net.my_folk)
	_folk_name.text = str(folk["name"]).to_upper()
	_folk_name.add_theme_color_override("font_color", CAMP[folk["side"]].lerp(UiStyle.PALE, 0.55))
	_folk_text.text = folk["say"]


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and main.showcase != null:
		main.showcase.turn(event.relative.x * 0.011)


# --- Réglages ------------------------------------------------------------------
func _build_settings() -> void:
	_settings = _layer()
	var box: VBoxContainer = _board(PRESET_CENTER, 760, _settings)
	box.add_theme_constant_override("separation", 16)
	box.add_child(_sign("RÉGLAGES", 34, UiStyle.PALE))
	main.fill_settings(box)
	box.add_child(_plain("Retour", func() -> void: open(HOME), 150))


# --- Briques -------------------------------------------------------------------
func _layer() -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _board(where: LayoutPreset, wide: float, on: Control = null) -> VBoxContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = wide
	(on if on != null else _maker).add_child(p)
	p.set_anchors_and_offsets_preset(where)
	p.grow_vertical = GROW_DIRECTION_BOTH
	p.grow_horizontal = {PRESET_CENTER_LEFT: GROW_DIRECTION_END, PRESET_CENTER_RIGHT: GROW_DIRECTION_BEGIN}.get(where, GROW_DIRECTION_BOTH)
	if where == PRESET_CENTER_LEFT:
		p.offset_left = 34
	elif where == PRESET_CENTER_RIGHT:
		p.offset_right = -34
	if where != PRESET_CENTER:
		p.offset_top = -50
		p.offset_bottom = -50
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	p.add_child(box)
	return box


## Un peuple : son emblème et son nom.
func _people(title: String, emblem: String, side: String) -> Button:
	var b := Button.new()
	b.text = title
	b.toggle_mode = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 62
	b.add_theme_constant_override("icon_max_width", 40)
	b.add_theme_constant_override("h_separation", 10)
	b.add_theme_stylebox_override("pressed", UiStyle.box(Color(CAMP[side].darkened(0.5), 0.95), UiStyle.PALE, 2))
	b.add_theme_stylebox_override("hover_pressed", UiStyle.box(Color(CAMP[side].darkened(0.4), 0.95), UiStyle.PALE, 2))
	if emblem != "":
		b.icon = load("res://assets/textures/embleme_%s.png" % emblem)
		for state: String in ["normal", "pressed", "hover", "hover_pressed"]:
			b.add_theme_color_override("icon_%s_color" % state, UiStyle.GOLD)
	return b


func _stack(title: String, what: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.add_child(main._label(title, 18, UiStyle.GOLD))
	box.add_child(what)
	return box


func _plain(text: String, pressed: Callable, wide: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(wide, 40)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	b.pressed.connect(pressed)
	return b


## Titre gravé, lisible sur n'importe quel décor.
func _sign(text: String, px: int, color: Color) -> Label:
	var l: Label = main._label(text, px, color)
	l.add_theme_font_override("font", UiStyle.title)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.5))
	l.add_theme_constant_override("outline_size", clampi(px / 8, 3, 9))
	return l
