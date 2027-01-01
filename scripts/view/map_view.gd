class_name MapView
extends Control
## La carte de Valbrume : dessin, clics et panneau d'actions. Chaque joueur peut diriger.

signal go_to(at: Vector2)            ## point de la carte
signal action(id: String)            ## fight, flee, recrues, vivres, grades, points, matériel, leave

var campaign: Campaign
var shared: bool = false
var me: String = "Joueur"            ## nom du joueur de cet ordinateur
var _sheet: Label
var _soft: GradientTexture2D           ## tache douce pour le relief
var _scenery: Array[Vector3] = []    ## x, y, sorte (0 sapin, 1 feuillu, 2 colline)
var _info: Label
var _news: Label
var _buttons: Dictionary = {}
var _font: Font
var _wait: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiStyle.theme
	_font = UiStyle.body
	_soft = GradientTexture2D.new()
	_soft.gradient = Gradient.new()
	_soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var size_: Vector2 = Vector2(campaign.rules["map"][0], campaign.rules["map"][1])
	for i in 520:
		var at := Vector2(rng.randf() * size_.x, rng.randf() * size_.y)
		# Des bosquets plutôt qu'un semis régulier, et rien sur les villages.
		if sin(at.x * 0.011) * cos(at.y * 0.014) + rng.randf() * 0.5 < 0.35:
			continue
		var free: bool = _river_gap(at) > 26.0
		for p: Dictionary in campaign.rules["places"]:
			free = free and at.distance_to(Vector2(p["at"][0], p["at"][1])) > 55.0
		if free:
			_scenery.append(Vector3(at.x, at.y, 2 if rng.randf() < 0.1 else rng.randi() % 2))
	_scenery.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)

	var bar := PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(bar)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	bar.add_child(box)
	_info = _text(22, UiStyle.PALE)
	box.add_child(_info)
	_news = _text(18, UiStyle.INK)
	box.add_child(_news)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_add_buttons(row, ["visit", "fight", "flee", "melee", "ranged", "food", "ransom", "enlist"])
	var ranks := HBoxContainer.new()
	ranks.alignment = BoxContainer.ALIGNMENT_CENTER
	ranks.add_theme_constant_override("separation", 12)
	box.add_child(ranks)
	_add_buttons(ranks, ["up_melee", "up_ranged"])
	_sheet = _text(18, UiStyle.PALE)
	box.add_child(_sheet)
	var mine := HBoxContainer.new()
	mine.alignment = BoxContainer.ALIGNMENT_CENTER
	mine.add_theme_constant_override("separation", 12)
	box.add_child(mine)
	_add_buttons(mine, ["vig", "end", "cmd", "weapon", "armor", "leave"])
	_refresh()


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
	queue_redraw()


func _refresh() -> void:
	var c: Campaign = campaign
	var grades: PackedStringArray = []
	for kind: String in ["melee", "ranged"]:
		for tier in 3:
			if int(c.troops[kind][tier]) > 0:
				grades.append("%d × %s" % [int(c.troops[kind][tier]), c.rules["tiers"][kind][tier]])
	_info.text = "Jour %d  ·  %d pièces  ·  vivres %d  ·  solde %d par jour  ·  moral %d  ·  renommée %d\n%d hommes sur %d : %s%s" % [int(c.day), c.gold, int(c.food), ceili(c.soldiers() * float(c.rules["wage_per_soldier"])), int(c.morale), c.renown, c.soldiers(), c.max_soldiers(), ", ".join(grades), "  ·  %d prisonniers" % c.prisoners if c.prisoners > 0 else ""]
	var here: Dictionary = c.place_here()
	var where: String = ""
	if c.meet < 0 and not here.is_empty():
		where = "  (%s)" % here["name"]
	_news.text = c.news + where + ("\n" + c.quest_line() if c.quest >= 0 else "")
	var village: bool = c.meet < 0 and here.get("kind", "") == "village"
	_show("visit", village, true, "ENTRER DANS LE VILLAGE")
	_show("fight", c.meet >= 0, true, "LIVRER BATAILLE")
	_show("flee", c.meet >= 0, true, "Rompre (25 pièces)")
	for kind: String in ["melee", "ranged"]:
		var r: Dictionary = c.rules["recruit"][kind]
		_show(kind, village, c.can_recruit(kind), "+%d %s (%d p.)" % [r["count"], "fantassins" if kind == "melee" else "tireurs", r["price"]])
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


## Échelle et décalage pour que toute la carte tienne à l'écran.
func _fit() -> Transform2D:
	var map := Vector2(campaign.rules["map"][0], campaign.rules["map"][1])
	var room: Vector2 = size - Vector2(40, 320)
	var k: float = minf(room.x / map.x, room.y / map.y)
	return Transform2D(0.0, Vector2(k, k), 0.0, Vector2(20, 20) + (room - map * k) * 0.5)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		go_to.emit(_fit().affine_inverse() * event.position)


func _river(x: float) -> float:
	return 420.0 + sin(x * 0.006) * 130.0 + sin(x * 0.017) * 30.0


func _river_gap(at: Vector2) -> float:
	return absf(at.y - _river(at.x))


func _draw() -> void:
	var c: Campaign = campaign
	var map := Vector2(c.rules["map"][0], c.rules["map"][1])
	draw_rect(Rect2(Vector2.ZERO, size), Color("10141f"))
	draw_set_transform_matrix(_fit())
	# Parchemin, rivière, chemins.
	draw_rect(Rect2(Vector2.ZERO, map), Color("cdbd94"))
	draw_rect(Rect2(Vector2.ZERO, map), Color("5a4a30"), false, 5.0)
	# Relief et sous-bois : de grandes taches douces sous le dessin, puis une rose des vents.
	var shade := RandomNumberGenerator.new()
	shade.seed = 9
	for i in 46:
		var at := Vector2(shade.randf() * map.x, shade.randf() * map.y)
		var r: float = shade.randf_range(40.0, 120.0)
		var tone: Color = [Color(0.36, 0.44, 0.24, 0.07), Color(0.55, 0.40, 0.20, 0.07), Color(1.0, 0.95, 0.75, 0.10)][i % 3]
		draw_texture_rect(_soft, Rect2(at.clamp(Vector2(r, r), map - Vector2(r, r)) - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(tone, tone.a * 2.6))
	var rose := Vector2(map.x - 90.0, map.y - 90.0)
	for i in 8:
		var way := Vector2.from_angle(TAU * i / 8.0)
		var tip: float = 56.0 if i % 2 == 0 else 30.0
		draw_colored_polygon(PackedVector2Array([rose + way * tip, rose + way.orthogonal() * 8.0, rose - way.orthogonal() * 8.0]), Color("6a5432") if i % 2 == 0 else Color("8a744c"))
	_label(rose + Vector2(0, -60), "N", 22, Color("2a2014"))
	var water := PackedVector2Array()
	for i in 81:
		var x: float = map.x * i / 80.0
		water.append(Vector2(x, _river(x)))
	draw_polyline(water, Color("6d8a93"), 16.0, true)
	var places: Array = c.rules["places"]
	for pair: Array in c.rules["roads"]:
		var a := Vector2(places[pair[0]]["at"][0], places[pair[0]]["at"][1])
		var b := Vector2(places[pair[1]]["at"][0], places[pair[1]]["at"][1])
		draw_dashed_line(a, b, Color("8a744c"), 4.0, 14.0)
	for s in _scenery:
		var at := Vector2(s.x, s.y)
		if int(s.z) == 2:
			draw_polyline(PackedVector2Array([at + Vector2(-22, 6), at + Vector2(-6, -10), at + Vector2(6, -4), at + Vector2(22, 6)]), Color("8a744c"), 3.0, true)
		elif int(s.z) == 0:
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -14), at + Vector2(8, 5), at + Vector2(-8, 5)]), Color("57694a"))
		else:
			draw_circle(at + Vector2(0, -4), 8.0, Color("6f7f4e"))
	for p: Dictionary in places:
		var at := Vector2(p["at"][0], p["at"][1])
		if p["kind"] == "fort":
			draw_rect(Rect2(at - Vector2(22, 14), Vector2(44, 28)), Color("4a3b34"))
			for x: float in [-22.0, -4.0, 14.0]:
				draw_rect(Rect2(at + Vector2(x, -24), Vector2(8, 10)), Color("4a3b34"))
		else:
			for off: Vector2 in [Vector2(-13, 2), Vector2(11, 6), Vector2(0, -9)]:
				draw_rect(Rect2(at + off - Vector2(8, 4), Vector2(16, 11)), Color("efe6cf"))
				draw_colored_polygon(PackedVector2Array([at + off + Vector2(-11, -4), at + off + Vector2(0, -14), at + off + Vector2(11, -4)]), Color("8a3d2a"))
		_label(at + Vector2(0, 40), p["name"], 22, Color("2a2014"))
	for b in c.bands:
		if b["beaten"]:
			continue
		var r: Dictionary = c.band_rules(b["id"])
		var at: Vector2 = b["at"] + (Vector2(0, -40) if r.get("boss", false) else Vector2.ZERO)
		var color: Color = Color("6e1f18") if r["army"] == "bandits" else Color("2f3a22")
		draw_circle(at, 17.0, color)
		draw_arc(at, 17.0, 0, TAU, 32, Color("1a120c"), 3.0, true)
		_label(at + Vector2(0, 7), str(c.band_size(b["id"]) + 1), 20, Color("f3e7c4"))
		_label(at + Vector2(0, -24), r["name"], 18, color)
	if c.moving():
		draw_dashed_line(c.pos, c.goal, Color("1f2f5c"), 3.0, 10.0)
		draw_arc(c.goal, 10.0, 0, TAU, 24, Color("1f2f5c"), 3.0)
	# La troupe : la bannière de la couronne.
	var p: Vector2 = c.pos
	draw_circle(p, 9.0, Color(0, 0, 0, 0.3))
	draw_line(p, p + Vector2(0, -46), Color("3a2a18"), 4.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(2, -46), p + Vector2(34, -46), p + Vector2(34, -20), p + Vector2(18, -27), p + Vector2(2, -20)]), Color("1f2f5c") if c.army == "valbrume" else Color("7a2a20"))
	draw_circle(p + Vector2(18, -36), 5.0, UiStyle.GOLD)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if shared:
		_label(Vector2(size.x * 0.5, 16), "Carte partagée : chacun peut diriger, le dernier clic l'emporte", 16, UiStyle.PALE)


func _label(at: Vector2, text: String, px: int, color: Color) -> void:
	var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string_outline(_font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, Color("cdbd94") if color.v < 0.5 else Color(0, 0, 0, 0.7))
	draw_string(_font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
