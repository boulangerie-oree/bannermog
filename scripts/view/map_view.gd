class_name MapView
extends Control
## La carte de Valbrume : dessin, clics et panneau d'actions. Chaque joueur peut diriger.

signal go_to(at: Vector2)            ## point de la carte
signal action(id: String)            ## fight, flee, recrues, vivres, grades, points, matériel, leave

const ATTRIBUTES: Array[Array] = [["vig", "Vigueur", "Plus de vie et de force"], ["end", "Endurance", "Plus de souffle"], ["cmd", "Commandement", "Plus d'hommes et de moral"]]


## Jauge fine à filet d'or ; `steps` : autant de cases plutôt qu'une barre.
class Gauge extends Control:
	var steps: int = 0
	var _part: float = 0.0

	func fill(part: float) -> void:
		part = clampf(part, 0.0, 1.0)
		if not is_equal_approx(part, _part):
			_part = part
			queue_redraw()

	func _draw() -> void:
		if steps == 0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.5))
			draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * _part, size.y)), UiStyle.GOLD)
			return
		var w: float = size.x / steps
		for i in steps:
			var at := Vector2(w * (i + 0.5), size.y * 0.5)
			var lit: bool = i < roundi(_part * steps)
			var d := PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0), at + Vector2(0, -5)])
			if lit:
				draw_colored_polygon(d.slice(0, 4), UiStyle.PALE)
			draw_polyline(d, Color(UiStyle.GOLD, 0.9 if lit else 0.5), 1.2, true)


var campaign: Campaign
var shared: bool = false
var me: String = "Joueur"            ## nom du joueur de cet ordinateur
var scene: MapScene
var _port: SubViewport
var _news: Label
var _where: Label
var _stats: Dictionary = {}          ## nom -> étiquette du bandeau
var _titles: Dictionary = {}
var _open: Dictionary = {}           ## panneau -> ouvert, une fois que le joueur a choisi
var _troop_body: VBoxContainer
var _groups: Dictionary = {}
var _captives: Label
var _mates: Label
var _self_body: VBoxContainer
var _xp: Gauge
var _points: Label
var _marks: Dictionary = {}
var _skills: Label
var _friends: Label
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

	_build_top()
	_build_place()
	_build_troop()
	_build_self()
	_refresh()


## En haut : l'état de la troupe, chiffres en clair et légende dessous.
func _build_top() -> void:
	var top := PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(UiStyle.NIGHT, 0.80)
	s.border_color = Color(UiStyle.GOLD, 0.6)
	s.border_width_bottom = 1
	s.content_margin_top = 4
	s.content_margin_bottom = 5
	s.content_margin_left = 14
	s.content_margin_right = 14
	top.add_theme_stylebox_override("panel", s)
	add_child(top)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 44)
	top.add_child(row)
	for id: String in ["jour", "pièces", "vivres", "solde par jour", "moral", "renommée"]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -5)
		row.add_child(cell)
		var value := _text(23, UiStyle.PALE)
		cell.add_child(value)
		var under := _text(14, Color(UiStyle.INK, 0.6))
		under.text = id
		cell.add_child(under)
		_stats[id] = value
	var leave := _button("leave", 15)
	leave.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(hold)
	hold.add_child(leave)
	leave.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	leave.grow_vertical = Control.GROW_DIRECTION_BOTH


## En bas, au milieu : où l'on est, ce qui se passe, ce qu'on peut y faire.
func _build_place() -> void:
	var card: VBoxContainer = _card(Control.PRESET_CENTER_BOTTOM, 620.0)
	_where = _text(23, UiStyle.PALE)
	_where.add_theme_font_override("font", UiStyle.title)
	card.add_child(_where)
	_news = _text(18, UiStyle.INK)
	card.add_child(_news)
	card.add_child(_row(["visit", "hear", "tilt", "fight", "challenge", "flee", "camp", "guard"], 19))
	card.add_child(_row(["melee", "ranged", "riders", "orcs", "food"], 16))


## À gauche : la troupe, un groupe par ligne, avec son expérience.
func _build_troop() -> void:
	var card: VBoxContainer = _card(Control.PRESET_TOP_LEFT, 292.0)
	_troop_body = _fold(card, "troupe", "[T]")
	for kind: String in ["melee", "ranged", "riders"]:
		var head := HBoxContainer.new()
		_troop_body.add_child(head)
		var name_ := _text(18, UiStyle.PALE, HORIZONTAL_ALIGNMENT_LEFT)
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_)
		var xp := Gauge.new()
		xp.custom_minimum_size = Vector2(84, 6)
		xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		xp.tooltip_text = "Expérience avant la prochaine promotion"
		head.add_child(xp)
		var ranks := _text(16, Color(UiStyle.INK, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
		_troop_body.add_child(ranks)
		_troop_body.add_child(_button("up_" + kind, 15))
		_groups[kind] = {"name": name_, "xp": xp, "ranks": ranks, "head": head}
	_mates = _text(15, Color("ffd98a"), HORIZONTAL_ALIGNMENT_LEFT)
	_mates.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mates.custom_minimum_size.x = 264
	_troop_body.add_child(_mates)
	_captives = _text(16, Color(UiStyle.INK, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	_troop_body.add_child(_captives)
	_troop_body.add_child(_row(["ransom", "enlist"], 15))


## À droite : son propre personnage.
func _build_self() -> void:
	var card: VBoxContainer = _card(Control.PRESET_TOP_RIGHT, 268.0)
	_self_body = _fold(card, "soi", "[C]")
	_xp = Gauge.new()
	_xp.custom_minimum_size = Vector2(0, 7)
	_self_body.add_child(_xp)
	_points = _text(16, Color("ffd98a"), HORIZONTAL_ALIGNMENT_LEFT)
	_self_body.add_child(_points)
	for a: Array in ATTRIBUTES:
		var line := HBoxContainer.new()
		line.tooltip_text = a[2]
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		_self_body.add_child(line)
		var label := _text(18, UiStyle.INK, HORIZONTAL_ALIGNMENT_LEFT)
		label.text = a[1]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(label)
		var pips := Gauge.new()
		pips.steps = Campaign.ATTRIBUTE_MAX
		pips.custom_minimum_size = Vector2(Campaign.ATTRIBUTE_MAX * 15, 12)
		pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(pips)
		line.add_child(_button(a[0], 16))
		_marks[a[0]] = pips
	_skills = _text(16, Color(UiStyle.INK, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	_self_body.add_child(_skills)
	_self_body.add_child(_button("claim", 15))
	_self_body.add_child(_button("weapon", 15))
	_self_body.add_child(_button("armor", 15))
	_friends = _text(16, Color(UiStyle.PALE, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	_self_body.add_child(_friends)


func _card(place: int, wide: float) -> VBoxContainer:
	var card := PanelContainer.new()
	var s: StyleBoxFlat = UiStyle.box(Color(UiStyle.NIGHT, 0.84), Color(UiStyle.GOLD, 0.55), 1)
	s.content_margin_top = 9
	s.content_margin_bottom = 11
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 10
	card.add_theme_stylebox_override("panel", s)
	card.custom_minimum_size.x = wide
	add_child(card)
	card.set_anchors_and_offsets_preset(place as Control.LayoutPreset)
	if place == Control.PRESET_CENTER_BOTTOM:
		card.grow_horizontal = Control.GROW_DIRECTION_BOTH
		card.grow_vertical = Control.GROW_DIRECTION_BEGIN
		card.offset_bottom = -16
	else:
		card.offset_top = 72
		if place == Control.PRESET_TOP_LEFT:
			card.offset_left = 16
		else:
			card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			card.offset_right = -16
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	return box


## Titre cliquable d'un panneau, et le contenu qu'il ouvre ou ferme.
func _fold(card: VBoxContainer, id: String, key: String) -> VBoxContainer:
	var b := Button.new()
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", UiStyle.title)
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", UiStyle.PALE)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.tooltip_text = "Ouvrir ou fermer " + key
	b.pressed.connect(func() -> void: _toggle(id))
	card.add_child(b)
	_titles[id] = b
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	card.add_child(body)
	return body


func _toggle(id: String) -> void:
	_open[id] = not _is_open(id)


## Tant que le joueur n'a pas choisi : ouverts au village, repliés en chemin pour laisser voir la carte.
func _is_open(id: String) -> bool:
	return _open.get(id, campaign.meet < 0 and campaign.place_here().get("kind", "") == "village")


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).keycode:
			KEY_T: _toggle("troupe")
			KEY_C: _toggle("soi")


func _button(id: String, px: int) -> Button:
	var b := Button.new()
	b.add_theme_font_size_override("font_size", px)
	b.pressed.connect(func() -> void: action.emit(id))
	_buttons[id] = b
	return b


func _row(ids: Array, px: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	for id: String in ids:
		row.add_child(_button(id, px))
	return row


func _text(px: int, color: Color, side: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.horizontal_alignment = side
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
	var wage: int = ceili((c.soldiers() + c.hurt.size()) * float(c.rules["wage_per_soldier"]))
	var stats: Dictionary = {"jour": int(c.day), "pièces": c.gold, "vivres": int(c.food), "solde par jour": wage, "moral": int(c.morale), "renommée": c.renown}
	for id: String in stats:
		_stats[id].text = str(stats[id])
	# En rouge, ce qui va manquer sous trois jours ou fait déserter.
	_warn("pièces", c.gold < wage * 3)
	_warn("vivres", c.food < 5.0)
	_warn("moral", c.morale < 35.0)

	var here: Dictionary = c.place_here()
	var village: bool = c.meet < 0 and here.get("kind", "") == "village"
	_where.text = "Ennemi en vue" if c.meet >= 0 else c.name_of(here) if not here.is_empty() else "En chemin" if c.moving() else ("Au fort" if c.at_home() else "Campement") if c.camping else "Halte"
	var lines: PackedStringArray = [c.news]
	if c.meet >= 0 and c.greeting(c.meet) != "":
		var who: String = c.chief_of(c.meet)["name"]
		lines.append("%s%s : « %s »" % [who.left(1).to_upper(), who.substr(1), c.greeting(c.meet)])
	if village:
		lines.append("Ici, vous êtes %s." % c.rank_text(here["name"]))
	if c.tilt < 0 and c.can_tilt():
		lines.append("On a dressé la lice : trois joutes, 220 pièces à gagner.")
	if c.meet < 0 and c.ready_for_fort():
		lines.append("Ta troupe est assez forte pour attaquer le fort du Percepteur, au nord-est.")
	if c.holds_fort() and not c.news.begins_with("Le fort est à vous") and (here.get("kind", "") == "fort" or c.meet < 0 and not village and not c.moving()):
		lines.append("Le fort est à vous : la vallée verse %d pièces par jour." % c.tribute())
		if not c.bands[-1]["beaten"]:
			lines.append("La Cohorte marche sur lui : attends-la au fort, derrière tes murs." if c.pos.distance_to(c.fort_at()) > Campaign.WALLS else "%d hommes de la Cohorte approchent. Prends tes quartiers au fort pour les attendre derrière tes murs." % c.band_size(c.bands[-1]["id"]))
	elif c.lost_fort:
		lines.append("La Cohorte du Fer-Serment tient votre fort, au nord-est : reprenez-le.")
	if c.quest >= 0:
		lines.append(c.quest_line())
	_news.text = "\n".join(lines)
	_news.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_show("visit", village or c.camping, true, "Entrer dans le village" if village else "Parcourir le fort" if c.at_home() else "Parcourir le camp")
	var host_: String = c.waiting()
	_show("hear", host_ != "", true, "" if host_ == "" else "Écouter %s" % c.rules["companions"][host_]["name"])
	_show("tilt", c.can_tilt(), true, "Joute suivante (%d sur 3)" % (c.tilt + 1) if c.tilt >= 0 else "Courir la joute")
	_show("fight", c.meet >= 0, true, "Livrer bataille")
	_show("challenge", c.can_challenge(), true, "Défier le chef")
	_show("camp", c.camping or c.can_camp(), true, ("Quitter le fort" if c.camping else "Prendre ses quartiers au fort") if c.at_home() else "Lever le camp" if c.camping else "Monter le camp")
	_show("guard", c.camping and not c.at_home(), true, "Laisser dormir tout le monde" if c.guard else "Poster des sentinelles")
	_show("flee", c.meet >= 0 and not c.raid, true, "Rompre (25 pièces)")

	_titles["troupe"].text = "Troupe  %d / %d" % [c.soldiers(), c.max_soldiers()]
	_troop_body.visible = _is_open("troupe")
	for kind: String in ["melee", "ranged", "riders"]:
		var r: Dictionary = c.rules["recruit"][kind]
		_show(kind, village, c.can_recruit(kind), "+%d %s  (%d p.)" % [r["count"], Campaign.KINDS[kind], c.fare(r["price"])])
		var g: Dictionary = _groups[kind]
		var count: int = 0
		var ranks: PackedStringArray = []
		for t in 3:
			var n: int = int(c.troops[kind][t])
			count += n
			if n > 0:
				ranks.append("%d %s" % [n, _many(str(c.rules["tiers"][kind][t]).to_lower(), n)])
		if kind == "melee" and mini(c.orcs, count) > 0:
			ranks.append("dont %d orc%s" % [mini(c.orcs, count), "s" if c.orcs > 1 else ""])
		g["name"].text = "%d %s" % [count, Campaign.KINDS[kind]]
		g["ranks"].text = ", ".join(ranks)
		for node: Control in [g["head"], g["ranks"]]:
			node.visible = count > 0
		var tier: int = c.promotable(kind)
		var up: Dictionary = c.rules["upgrade"]
		var need: int = 0 if tier < 0 else int(up["xp"]) * mini(int(up["count"]), int(c.troops[kind][tier]))
		(g["xp"] as Gauge).fill(float(c.troop_xp[kind]) / need if need > 0 else 0.0)
		g["xp"].visible = need > 0
		_show("up_" + kind, c.meet < 0 and need > 0 and int(c.troop_xp[kind]) >= need, c.can_upgrade(kind),
			"" if tier < 0 else "Promouvoir : %s  (%d p.)" % [str(c.rules["tiers"][kind][tier + 1]).to_lower(), up["price"]])
	_show("orcs", village and c.place_here().get("folk", "") == "orc" and c.army != "fer_serment", c.can_recruit("orcs"), "+%d orcs  (%d p.)" % [c.rules["recruit"]["orcs"]["count"], c.fare(c.rules["recruit"]["orcs"]["price"])])
	_show("food", village, c.can_buy_food(), "+%d vivres  (%d p.)" % [c.rules["food"]["count"], c.fare(c.rules["food"]["price"])])
	var carts: PackedStringArray = []
	if c.hurt.size() > 0:
		carts.append("%d blessé%s" % [c.hurt.size(), "s" if c.hurt.size() > 1 else ""])
	if c.prisoners > 0:
		carts.append("%d prisonnier%s" % [c.prisoners, "s" if c.prisoners > 1 else ""])
	var mates: PackedStringArray = []
	for id: String in c.company:
		var m: Dictionary = c.rules["companions"][id]
		if c.company[id].get("gone", false):
			mates.append("%s %s." % [m["name"], m["home"]])
			continue
		mates.append("%s, %s : %s." % [m["name"], m["trade"], m["bonus"][c.bond(id)] if c.fit(id) else "au chariot, blessure"])
	_mates.text = "\n".join(mates)
	_mates.visible = not mates.is_empty()
	_captives.text = "   ·   ".join(carts)
	_captives.visible = not carts.is_empty()
	_show("ransom", village and c.prisoners > 0, true, "Rançonner  (+%d p.)" % (c.prisoners * int(c.rules["prisoners"]["ransom"])))
	_show("enlist", village and c.prisoners > 0, c.can_enlist(), "Enrôler")

	var h: Dictionary = c.hero(me)
	var points: int = c.free_points(me)
	_titles["soi"].text = "%s  ·  niveau %d%s" % [me, c.level_of(me), "  +" if points > 0 else ""]
	_self_body.visible = _is_open("soi")
	_xp.fill(float(int(h["xp"]) % Campaign.XP_PER_LEVEL) / Campaign.XP_PER_LEVEL)
	_points.visible = points > 0
	_points.text = "%d point%s à placer" % [points, "s" if points > 1 else ""]
	for a: Array in ATTRIBUTES:
		(_marks[a[0]] as Gauge).fill(float(h[a[0]]) / Campaign.ATTRIBUTE_MAX)
		_show(a[0], points > 0, int(h[a[0]]) < Campaign.ATTRIBUTE_MAX, "+")
	_skills.text = "Une main %d  ·  deux mains %d\nArme de rang %d  ·  armure de rang %d" % [h["one"], h["two"], int(h["weapon"]) + 1, int(h["armor"]) + 1]
	for i: int in h.get("trophies", []):
		_skills.text += "\n%s : %s" % [str(c.trophy(i)["name"]).get_slice(",", 0), c.trophy(i)["say"]]
	_show("claim", not c.spoils.is_empty(), true, "" if c.spoils.is_empty() else "Prendre : %s" % str(c.trophy(int(c.spoils[0]))["name"]).get_slice(",", 0))
	_buttons["claim"].tooltip_text = "" if c.spoils.is_empty() else "%s (%s)" % [c.trophy(int(c.spoils[0]))["name"], c.trophy(int(c.spoils[0]))["say"]]
	for a: Array in [["weapon", "Meilleure arme"], ["armor", "Meilleure armure"]]:
		var price: int = c.gear_price(me, a[0])
		_show(a[0], village and price >= 0, c.can_buy_gear(me, a[0]), "%s  (%d p.)" % [a[1], price])
	var others: PackedStringArray = []
	for player: String in c.party:
		if player != me:
			others.append("%s, niveau %d" % [player, c.level_of(player)])
	_friends.text = "\n".join(others)
	_friends.visible = not others.is_empty()
	_show("leave", true, true, "Quitter la carte")
	# Les panneaux se resserrent sur ce qu'ils montrent.
	for body: Control in [_troop_body, _self_body, _news]:
		var card: Control = body.get_parent().get_parent()
		card.reset_size()


## Pluriel : « homme d'armes » donne « hommes d'armes ».
func _many(what: String, n: int) -> String:
	if n < 2:
		return what
	var words: PackedStringArray = what.split(" ")
	for i in words.size():
		if words[i].contains("'") or words[i] in ["de", "à", "du"]:
			break
		if not words[i].ends_with("s"):
			words[i] += "s"
	return " ".join(words)


func _warn(id: String, low: bool) -> void:
	_stats[id].add_theme_color_override("font_color", Color("ff9a80") if low else UiStyle.PALE)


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
		if p["name"] == c.place_here().get("name", ""):
			continue    # son nom est déjà en titre, en bas
		_label(scene.spot(Vector2(p["at"][0], p["at"][1]), 6.4 if fort else 4.0), c.name_of(p), 20 if fort else 19, UiStyle.PALE, true)
		if p["kind"] == "village" and not p.has("folk") and c.feast(p["name"]) != "" and c.feast(p["name"]) != c.tilted:
			_label(scene.spot(Vector2(p["at"][0], p["at"][1]), 4.0) + Vector2(0, 20), "jour de tournoi", 16, Color("ffd98a"))
	for b in c.bands:
		if b["beaten"] or not c.seen(b):
			continue
		var r: Dictionary = c.band_rules(b["id"])
		var at: Vector2 = scene.spot(b["at"] + (Vector2(0, 48) if r.get("boss", false) else Vector2.ZERO), 6.7)
		if at == Vector2.INF:
			continue
		_label(at, "%s  ·  %d" % [r["name"], c.band_size(b["id"]) + 1], 17, Color("ffab95") if r["army"] == "bandits" else Color("cfe0a0"))
	_label(scene.spot(c.pos, 6.7), "%d" % (c.soldiers() + c.party.size()), 20, Color("b9d2ff"))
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
		_label(Vector2(size.x * 0.5, 84), "Carte partagée : chacun peut diriger, le dernier clic l'emporte", 16, UiStyle.PALE)


func _label(at: Vector2, text: String, px: int, color: Color, engraved: bool = false) -> void:
	if at == Vector2.INF:
		return
	var font: Font = UiStyle.title if engraved else _font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	UiStyle.write(self, font, at - Vector2(w * 0.5, 0), text, px, color, 1.9)
