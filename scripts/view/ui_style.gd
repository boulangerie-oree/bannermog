class_name UiStyle
extends RefCounted
## Habillage commun : acier sombre et bleu nuit, filets d'or, titres gravés (Cinzel), texte Garamond.

const GOLD := Color("c9a45a")
const PALE := Color("ffe9b0")
const INK := Color("ece4d0")
const NIGHT := Color(0.055, 0.07, 0.12, 0.92)

static var title: Font
static var body: Font
static var theme: Theme


static func setup(window: Window) -> void:
	title = load("res://assets/fonts/Cinzel-Bold.ttf")
	body = load("res://assets/fonts/EBGaramond-SemiBold.ttf")
	ThemeDB.fallback_font = body
	var t := Theme.new()
	t.default_font = body
	t.default_font_size = 19
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("normal", "Button", box(Color(0.10, 0.13, 0.22, 0.9), Color(GOLD, 0.28), 1))
	t.set_stylebox("hover", "Button", box(Color(0.17, 0.21, 0.33, 0.95), Color(GOLD, 0.8), 1))
	t.set_stylebox("pressed", "Button", box(Color(0.32, 0.25, 0.11, 0.95), GOLD, 2))
	t.set_stylebox("hover_pressed", "Button", box(Color(0.38, 0.30, 0.14, 0.95), PALE, 2))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", PALE)
	t.set_color("font_pressed_color", "Button", PALE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_stylebox("normal", "LineEdit", box(Color(0.03, 0.04, 0.08, 0.9), Color(GOLD, 0.45), 1))
	t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0), PALE, 1))
	t.set_stylebox("read_only", "LineEdit", box(Color(0.03, 0.04, 0.08, 0.5), Color(GOLD, 0.2), 1))
	t.set_color("font_color", "LineEdit", INK)
	t.set_stylebox("panel", "PanelContainer", panel())
	t.set_stylebox("panel", "TabContainer", StyleBoxEmpty.new())
	t.set_stylebox("tabbar_background", "TabContainer", StyleBoxEmpty.new())
	t.set_stylebox("tab_selected", "TabContainer", underline(GOLD, 3))
	t.set_stylebox("tab_unselected", "TabContainer", underline(Color(GOLD, 0.2), 1))
	t.set_stylebox("tab_hovered", "TabContainer", underline(Color(GOLD, 0.6), 2))
	t.set_stylebox("tab_focus", "TabContainer", StyleBoxEmpty.new())
	t.set_font("font", "TabContainer", title)
	t.set_color("font_selected_color", "TabContainer", PALE)
	t.set_color("font_unselected_color", "TabContainer", Color(INK, 0.55))
	theme = t
	window.theme = t


static func box(fill: Color, edge: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(width)
	s.set_corner_radius_all(3)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 4
	s.content_margin_bottom = 5
	return s


static func panel() -> StyleBoxFlat:
	var s: StyleBoxFlat = box(NIGHT, Color(GOLD, 0.75), 2)
	s.set_content_margin_all(28)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 18
	return s


static func underline(color: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color.TRANSPARENT
	s.border_color = color
	s.border_width_bottom = width
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 6
	return s


## Cadre sombre à filet d'or, pour l'interface de combat.
static func frame(on: Control, rect: Rect2, alpha: float = 0.62) -> void:
	on.draw_rect(rect, Color(0.04, 0.05, 0.09, alpha))
	on.draw_rect(rect, Color(GOLD, 0.65), false, 1.5)


## Bords rougis quand le joueur est touché : un dégradé, pas un cadre.
static func wound(on: Control, strength: float) -> void:
	for i in 24:
		var k: float = float(i) * 5.0
		on.draw_rect(Rect2(Vector2(k, k), on.size - Vector2(k, k) * 2.0), Color(0.55, 0.02, 0.02, strength * pow(1.0 - i / 24.0, 2.0)), false, 5.5)


## Texte posé sur le décor : une ombre douce décalée, pas un cerne épais.
static func write(on: CanvasItem, font: Font, at: Vector2, text: String, px: int, color: Color, weight: float = 1.0) -> void:
	on.draw_string_outline(font, at + Vector2(0, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(7 * weight), Color(0, 0, 0, 0.16 * weight * color.a))
	on.draw_string_outline(font, at + Vector2(0, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3, Color(0, 0, 0, minf(0.9, 0.45 * weight) * color.a))
	on.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
