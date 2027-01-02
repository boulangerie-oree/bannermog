class_name Trample
extends RefCounted
## L'herbe se couche là où les soldats passent, puis s'arrache : une image au sol (1 m par point), lue par l'herbe et le terrain.
## Rouge : couchée (en deux secondes). Vert : usée jusqu'à la terre (une vingtaine de passages).

const SIZE: int = 160
const STEP: float = 0.25       ## secondes entre deux relevés

var _image := Image.create(SIZE, SIZE, false, Image.FORMAT_RG8)
var _texture: ImageTexture
var _wait: float = 0.0

static var ground: ShaderMaterial   ## terrain du champ de bataille en cours


func _init() -> void:
	_texture = ImageTexture.create_from_image(_image)
	Nature.grass_material().set_shader_parameter("trample", _texture)
	if ground != null:
		ground.set_shader_parameter("trample", _texture)


func update(dt: float, units: Array[Unit]) -> void:
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = STEP
	for u in units:
		if u.fled or (not u.alive() and u.state_time > 2.5):
			continue
		var at := Vector2i((u.pos + Vector2(SIZE, SIZE) * 0.5).floor())
		for x in range(at.x - 1, at.x + 2):
			for y in range(at.y - 1, at.y + 2):
				if x < 0 or y < 0 or x >= SIZE or y >= SIZE:
					continue
				var add: float = 0.12 if Vector2i(x, y) == at else 0.03
				var was: Color = _image.get_pixel(x, y)
				# Ceux qui bougent et se battent creusent plus que ceux qui attendent.
				var dig: float = add * (0.34 if u.velocity.length() > 0.4 else 0.10)
				_image.set_pixel(x, y, Color(minf(1.0, was.r + add), minf(1.0, was.g + dig), 0))
	_texture.update(_image)


## L'herbe se relève (retour au menu, nouvelle partie).
static func reset() -> void:
	ground = null
	Nature.grass_material().set_shader_parameter("trample", null)
