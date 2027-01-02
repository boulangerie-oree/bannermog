class_name MapView
extends Control
## La carte de Valbrume : dessin, clics et panneau d'actions. Chaque joueur peut diriger.

signal go_to(at: Vector2)            ## point de la carte
signal action(id: String)            ## fight, flee, recrues, vivres, grades, points, matériel, leave

var campaign: Campaign
var shared: bool = false
var me: String = "Joueur"            ## nom du joueur de cet ordinateur
var _sheet: Label
var scene: MapScene
var _port: SubViewport
var _info: Label
var _news: Label
var _buttons: Dictionary = {}
var _font: Font
var _wait: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiStyle.theme
	_font = UiStyle.body
	# La vallée en relief, dans son propre monde : le village et la bataille ne s'y mélangent pas.
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.show_behind_parent = true
	add_child(frame)
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.msaa_3d = Viewport.MSAA_4X
	_port.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	frame.add_child(_port)
	scene = MapScene.new()
	_port.add_child(scene)
	scene.build(campaign)

	# En haut, l'état de la troupe sur un mince bandeau ; en bas, ce qu'on peut faire ici.
	var top := PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_stylebox_override("panel", _strip(true))
	add_child(top)
	_info = _text(19, UiStyle.PALE)
	top.add_child(_info)
	var bar := PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.add_theme_stylebox_override("panel", _strip(false))
	add_child(bar)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	bar.add_child(box)
	_news = _text(19, UiStyle.INK)
	box.add_child(_news)
	_add_buttons(_row(box), ["visit", "tilt", "fight", "flee", "melee", "ranged", "riders", "food", "ransom", "enlist"])
	_add_buttons(_row(box), ["up_melee", "up_ranged", "up_riders"])
	_sheet = _text(17, Color(UiStyle.PALE, 0.85))
	box.add_child(_sheet)
	_add_buttons(_row(box), ["vig", "end", "cmd", "weapon", "armor", "leave"])
	_refresh()


func _row(box: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	return row


## Bandeau translucide, filet d'or du côté de la carte.
func _strip(at_top: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(UiStyle.NIGHT, 0.80)
	s.border_color = Color(UiStyle.GOLD, 0.6)
	s.border_width_bottom = 1 if at_top else 0
	s.border_width_top = 0 if at_top else 1
	s.content_margin_top = 7
	s.content_margin_bottom = 8
	return s


func _add_buttons(row: HBoxContainer, ids: Array) -> void:
	for id: String in ids:
		var b := Button.new()
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func() -> void: action.emit(id))
		row.add_child(b)
		_buttons[id] = b


func _text(px: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	return l


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.1
		_refresh()
	if is_visible_in_tree():
		_port.msaa_3d = get_viewport().msaa_3d
		scene.update_scene(delta)
	queue_redraw()


func _refresh() -> void:
	var c: Campaign = campaign
	var grades: PackedStringArray = []
	for kind: String in ["melee", "ranged", "riders"]:
		for tier in 3:
			if int(c.troops[kind][tier]) > 0:
				grades.append("%d × %s" % [int(c.troops[kind][tier]), c.rules["tiers"][kind][tier]])
	_info.text = "Jour %d  ·  %d pièces  ·  vivres %d  ·  solde %d par jour  ·  moral %d  ·  renommée %d\n%d hommes sur %d : %s%s" % [int(c.day), c.gold, int(c.food), ceili(c.soldiers() * float(c.rules["wage_per_soldier"])), int(c.morale), c.renown, c.soldiers(), c.max_soldiers(), ", ".join(grades), "  ·  %d prisonniers" % c.prisoners if c.prisoners > 0 else ""]
	var here: Dictionary = c.place_here()
	var where: String = ""
	var feast: bool = c.tilt < 0 and c.can_tilt()
	if c.meet < 0 and not here.is_empty():
		where = "  (%s)" % here["name"]
	_news.text = c.news + where + ("\nOn a dressé la lice : trois joutes, 220 pièces à gagner." if feast else "") + ("\n" + c.quest_line() if c.quest >= 0 else "")
	var village: bool = c.meet < 0 and here.get("kind", "") == "village"
	_show("visit", village, true, "ENTRER DANS LE VILLAGE")
	_show("tilt", c.can_tilt(), true, "JOUTE SUIVANTE (%d sur 3)" % (c.tilt + 1) if c.tilt >= 0 else "TOURNOI : COURIR LA JOUTE")
	_show("fight", c.meet >= 0, true, "LIVRER BATAILLE")
	_show("flee", c.meet >= 0, true, "Rompre (25 pièces)")
	for kind: String in ["melee", "ranged", "riders"]:
		var r: Dictionary = c.rules["recruit"][kind]
		_show(kind, village, c.can_recruit(kind), "+%d %s (%d p.)" % [r["count"], Campaign.KINDS[kind], r["price"]])
		var tier: int = c.promotable(kind)
		var up: Dictionary = c.rules["upgrade"]
		_show("up_" + kind, c.meet < 0 and tier >= 0 and int(c.troop_xp[kind]) > 0, c.can_upgrade(kind),
			"" if tier < 0 else "Promouvoir en %s (%d p., exp. %d/%d)" % [c.rules["tiers"][kind][tier + 1], up["price"], c.troop_xp[kind], int(up["xp"]) * mini(int(up["count"]), int(c.troops[kind][tier]))])
	_show("food", village, c.can_buy_food(), "+%d vivres (%d p.)" % [c.rules["food"]["count"], c.rules["food"]["price"]])

	_show("ransom", village and c.prisoners > 0, true, "Rançonner (%d p.)" % (c.prisoners * int(c.rules["prisoners"]["ransom"])))
	_show("enlist", village and c.prisoners > 0, c.can_enlist(), "Enrôler les prisonniers")

	var h: Dictionary = c.hero(me)
	var points: int = c.free_points(me)
	var others: PackedStringArray = []
	for player: String in c.party:
		if player != me:
			others.append("%s niv. %d" % [player, c.level_of(player)])
	_sheet.text = "%s, niveau %d (%d/%d)   ·   une main %d, deux mains %d   ·   arme %d, armure %d%s%s" % [me, c.level_of(me), int(h["xp"]) % Campaign.XP_PER_LEVEL, Campaign.XP_PER_LEVEL, h["one"], h["two"], int(h["weapon"]) + 1, int(h["armor"]) + 1,
		"   ·   %d point(s) à placer" % points if points > 0 else "", "   ·   " + ", ".join(others) if not others.is_empty() else ""]
	for a: Array in [["vig", "Vigueur"], ["end", "Endurance"], ["cmd", "Commandement"]]:
		_show(a[0], true, points > 0 and int(h[a[0]]) < Campaign.ATTRIBUTE_MAX, "%s %d%s" % [a[1], h[a[0]], " +" if points > 0 else ""])
	for a: Array in [["weapon", "Meilleure arme"], ["armor", "Meilleure armure"]]:
		var price: int = c.gear_price(me, a[0])
		_show(a[0], village and price >= 0, c.can_buy_gear(me, a[0]), "%s (%d p.)" % [a[1], price])
	_show("leave", true, true, "Quitter la carte")


func _show(id: String, visible_: bool, enabled: bool, text: String) -> void:
	var b: Button = _buttons[id]
	b.visible = visible_
	b.disabled = not enabled
	b.text = text


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				scene.pan = Vector2.ZERO
				go_to.emit(scene.pick(event.position).clamp(Vector2.ZERO, Vector2(campaign.rules["map"][0], campaign.rules["map"][1])))
			MOUSE_BUTTON_WHEEL_UP:
				scene.zoom = maxf(22.0, scene.zoom * 0.88)
			MOUSE_BUTTON_WHEEL_DOWN:
				scene.zoom = minf(118.0, scene.zoom * 1.14)
	elif event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
		# Glisser la vue avec le bouton droit.
		scene.pan -= event.relative * scene.zoom * 0.0011


func _draw() -> void:
	var c: Campaign = campaign
	for p: Dictionary in c.rules["places"]:
		var fort: bool = p["kind"] == "fort"
		_label(scene.spot(Vector2(p["at"][0], p["at"][1]), 6.4 if fort else 4.0), p["name"], 20 if fort else 19, UiStyle.PALE, true)
		if p["kind"] == "village" and c.feast(p["name"]) != "" and c.feast(p["name"]) != c.tilted:
			_label(scene.spot(Vector2(p["at"][0], p["at"][1]), 4.0) + Vector2(0, 20), "jour de tournoi", 16, Color("ffd98a"))
	for b in c.bands:
		if b["beaten"] or not c.seen(b):
			continue
		var r: Dictionary = c.band_rules(b["id"])
		var at: Vector2 = scene.spot(b["at"] + (Vector2(0, 48) if r.get("boss", false) else Vector2.ZERO), 5.6)
		if at == Vector2.INF:
			continue
		_label(at, "%s  ·  %d" % [r["name"], c.band_size(b["id"]) + 1], 17, Color("ffab95") if r["army"] == "bandits" else Color("cfe0a0"))
	_label(scene.spot(c.pos, 5.6), "%d" % (c.soldiers() + c.party.size()), 20, Color("b9d2ff"))
	if c.moving():
		# Le trajet : des points qui épousent le relief.
		var way: Vector2 = c.goal - c.pos
		var n: int = clampi(int(way.length() / 16.0), 1, 70)
		for i in range(1, n + 1):
			var dot: Vector2 = scene.spot(c.pos + way * i / n, 0.12)
			if dot != Vector2.INF:
				draw_circle(dot, 5.0 if i == n else 2.4, Color(0, 0, 0, 0.25))
				draw_circle(dot, 3.6 if i == n else 1.7, Color(UiStyle.PALE, 0.9))
	if shared:
		_label(Vector2(size.x * 0.5, 26), "Carte partagée : chacun peut diriger, le dernier clic l'emporte", 16, UiStyle.PALE)


func _label(at: Vector2, text: String, px: int, color: Color, engraved: bool = false) -> void:
	if at == Vector2.INF:
		return
	var font: Font = UiStyle.title if engraved else _font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	UiStyle.write(self, font, at - Vector2(w * 0.5, 0), text, px, color, 1.9)
