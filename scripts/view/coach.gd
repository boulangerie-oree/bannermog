class_name Coach
extends PanelContainer
## Conseils de la première bataille : un geste à la fois, coché quand le joueur l'a fait. H les range.

## [titre, explication]. L'ordre est celui où l'on en a besoin.
const LESSONS: Array = [
	["Avance", "ZQSD pour bouger, Maj pour aller plus vite. La souris tourne la vue."],
	["Lance tes hommes", "3 : chargez. 1 les rappelle derrière toi, 2 leur fait tenir la place."],
	["Frappe", "Maintiens le clic gauche pour armer, relâche pour frapper. Le mouvement de la souris choisit le côté."],
	["Pare", "Maintiens le clic droit, du côté que montre la flèche rouge de l'ennemi."],
	["Ton étendard", "G, tout près de lui : le prendre ou le planter. Tes hommes se battent mieux autour."],
]

var game: BattleGame
var step: int = 0
var _start: Vector2
var _held: float = 0.0
var _pause: float = 1.5
var _title: Label
var _text: Label
var _dots: Label
var _orders: Dictionary
var _banner: int


func setup(g: BattleGame) -> void:
	game = g
	theme = UiStyle.theme
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	offset_left = 28
	offset_top = 92
	custom_minimum_size.x = 340
	var look: StyleBoxFlat = UiStyle.box(Color(UiStyle.NIGHT, 0.80), Color(UiStyle.GOLD, 0.6), 1)
	look.set_content_margin_all(14)
	add_theme_stylebox_override("panel", look)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_title = _label(box, 20, UiStyle.PALE)
	_title.add_theme_font_override("font", UiStyle.title)
	_text = _label(box, 18, UiStyle.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 312
	_dots = _label(box, 15, Color("9fb4d8"))
	_start = g.me.pos
	_orders = g.battle.teams[0].orders.duplicate()
	_banner = g.battle.teams[0].banner
	_write()


func _label(box: Control, px: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l


func _write() -> void:
	_title.text = LESSONS[step][0]
	_title.add_theme_color_override("font_color", UiStyle.PALE)
	_text.text = LESSONS[step][1]
	_dots.text = "Conseil %d sur %d   ·   H : ranger les conseils" % [step + 1, LESSONS.size()]


func _process(delta: float) -> void:
	if game.ended:
		visible = false
		return
	if _pause > 0.0:
		# Le geste vient d'être réussi : on le montre un instant avant le suivant.
		_pause -= delta
		if _pause <= 0.0 and _title.text.begins_with("✓"):
			step += 1
			if step >= LESSONS.size():
				finish()
			else:
				_orders = game.battle.teams[0].orders.duplicate()
				_banner = game.battle.teams[0].banner
				_write()
		return
	if _done(delta):
		_held = 0.0
		_title.text = "✓  " + LESSONS[step][0]
		_title.add_theme_color_override("font_color", Color("a8d08a"))
		_pause = 1.2


func _done(delta: float) -> bool:
	var me: Unit = game.me
	match step:
		0:
			return me.pos.distance_to(_start) > 4.0
		1:
			return game.battle.teams[0].orders != _orders
		2:
			return me.state == Fighter.State.RELEASE
		3:
			_held = _held + delta if me.state == Fighter.State.BLOCK else 0.0
			return _held > 0.35
		4:
			return game.battle.teams[0].banner != _banner
	return false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_H:
		finish()


## Appris, ou rangé : on ne les remontre plus (Réglages permet de les revoir).
func finish() -> void:
	game.host.learned = true
	game.host._save_settings()
	queue_free()
