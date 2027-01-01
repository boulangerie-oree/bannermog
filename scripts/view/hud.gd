class_name Hud
extends Control
## Barres de vie et d'endurance, flèches de direction, messages.

const ARROWS: Array = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]

var duel: Duel
var me: int = 0
var input: PlayerInput
var camera: Camera3D
var message: String = ""
var message_time: float = 0.0
var _hurt: float = 0.0
var training_text: String = ""


func say(text: String, seconds: float = 0.9) -> void:
	message = text
	message_time = seconds


func hurt() -> void:
	_hurt = 0.35


func _process(delta: float) -> void:
	message_time -= delta
	_hurt = maxf(0.0, _hurt - delta)
	queue_redraw()


func _draw() -> void:
	if duel == null:
		return
	var font: Font = ThemeDB.fallback_font
	var w: float = size.x
	var h: float = size.y
	if _hurt > 0.0:
		UiStyle.wound(self, _hurt * 1.2)
	var mine: Fighter = duel.fighters[me]
	var foe: Fighter = duel.fighters[1 - me]
	_bars(Vector2(40, h - 86), 420.0, mine, font)
	_bars(Vector2(w * 0.5 - 260, 44), 520.0, foe, font)

	# Direction choisie (moi) au centre de l'écran.
	var center := Vector2(w * 0.5, h * 0.56)
	var active_dir: int = mine.dir if mine.state in [Fighter.State.WINDUP, Fighter.State.RELEASE] else input.dir
	var color := Color("ffcc55") if mine.state != Fighter.State.BLOCK else Color("6fd0ff")
	for d in 4:
		_arrow(center, d, 54.0, color if d == active_dir else Color(1, 1, 1, 0.22), 13.0 if d == active_dir else 8.0)

	# Coup adverse annoncé au-dessus de sa tête : la flèche montre OÙ placer la parade.
	if foe.state == Fighter.State.WINDUP or foe.state == Fighter.State.RELEASE:
		var at := Vector3(foe.pos.x, 2.25, foe.pos.y)
		if not camera.is_position_behind(at):
			var screen: Vector2 = camera.unproject_position(at) * (size / get_viewport_rect().size)
			screen.y = maxf(screen.y, 150.0)
			var need: int = Duel.block_needed(foe.dir)
			draw_circle(screen, 30.0, Color(0, 0, 0, 0.4))
			_arrow(screen - ARROWS[need] * 12.0, need, 24.0, Color("ff5a48"), 15.0)

	if training_text != "":
		var tw: float = font.get_string_size(training_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_string_outline(font, Vector2((w - tw) * 0.5, 110), training_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2((w - tw) * 0.5, 110), training_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("9fe8ff"))
	if message_time > 0.0:
		var ts: Vector2 = UiStyle.title.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 40)
		var pos := Vector2((w - ts.x) * 0.5, h * 0.24)
		draw_string_outline(UiStyle.title, pos, message, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 8, Color(0, 0, 0, 0.8))
		draw_string(UiStyle.title, pos, message, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, UiStyle.PALE)
	var help: String = "ZQSD bouger · Maj courir · Espace esquiver · Clic gauche frapper · Clic droit parer · Souris : direction · Tab caméra libre · Échap pause"
	var hs: Vector2 = font.get_string_size(help, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	draw_string(font, Vector2(w - hs.x - 24, h - 14), help, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.7))


## Chevron fin, cerné de sombre : lisible sans masquer le combat.
func _arrow(center: Vector2, d: int, distance: float, color: Color, s: float) -> void:
	var out: Vector2 = ARROWS[d]
	var side: Vector2 = out.orthogonal()
	var tip: Vector2 = center + out * (distance + s * 0.7)
	var base: Vector2 = center + out * (distance - s * 0.3)
	var line := PackedVector2Array([base + side * s, tip, base - side * s])
	draw_polyline(line, Color(0, 0, 0, color.a * 0.55), s * 0.55 + 2.0, true)
	draw_polyline(line, color, s * 0.38, true)


func _bars(at: Vector2, width: float, f: Fighter, font: Font) -> void:
	draw_string_outline(font, at + Vector2(0, -8), f.stats["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0, 0, 0, 0.8))
	draw_string(font, at + Vector2(0, -8), f.stats["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("f0ead8"))
	UiStyle.frame(self, Rect2(at - Vector2(5, 5), Vector2(width + 10, 35)))
	var health: float = width * f.health / float(f.stats["health"])
	draw_rect(Rect2(at, Vector2(health, 16)), Color("8f2620"))
	draw_rect(Rect2(at, Vector2(health, 6)), Color("b23a30"))
	draw_rect(Rect2(at + Vector2(0, 20), Vector2(width * f.stamina / float(f.stats["stamina"]), 5)), Color(UiStyle.GOLD, 0.95))
