class_name Shard
extends Node3D
## Éclat de lune qui flotte : il monte, descend, tourne sur lui-même et éclaire autour de lui. Modèles : tools/build_peoples.py.

## Modèles qui en portent un : [éclat, place, taille, couleur, portée de la lumière, force].
const HOLDERS: Dictionary = {
	"clocher": ["eclat", Vector3(0.72, 22.3, 0), 1.0, Color("8fd0ff"), 16.0, 5.0],
	"tour_fourneau": ["eclat_rouge", Vector3(-0.38, 15.2, 0), 1.15, Color("ff5a2c"), 18.0, 6.0],
	"reverbere": ["eclat_petit", Vector3(0, 2.70, 0.62), 1.0, Color("9fd6ff"), 6.0, 1.3],
	"borne_lune": ["eclat_petit", Vector3(0.05, 2.52, 0.03), 0.9, Color("9fd6ff"), 5.0, 1.0],
	"arche_brisee": ["eclat", Vector3(0, 9.5, 0), 0.72, Color("8fd0ff"), 14.0, 4.0],
	"monolithe": ["eclat_rouge", Vector3(0, 6.3, 0), 0.55, Color("ff5a2c"), 14.0, 4.5],
}
var _seed: float = 0.0
var _t: float = 0.0
var _rest: float = 0.0
var _sway: float = 0.0
var _light: OmniLight3D
var _force: float = 0.0


## Accroche l'éclat du modèle qu'on vient de poser, s'il en a un. `lit` : avec sa lumière (pas au loin ni sur la carte).
static func hang(model: String, node: Node3D, lit: bool = true) -> void:
	var h: Array = HOLDERS.get(model.trim_suffix("_loin"), [])
	if h.is_empty():
		return
	var s := Shard.new()
	s.position = h[1]
	s._rest = h[1].y
	s._sway = 0.22 if h[4] > 10.0 else 0.035
	s._seed = fposmod(node.position.x * 1.37 + node.position.z * 2.11, TAU)
	var body := MeshInstance3D.new()
	body.mesh = Nature.model(h[0])
	body.scale = Vector3.ONE * float(h[2])
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(body)
	s.add_child(_halo(h[3], 5.2 if h[4] > 10.0 else 0.85))
	if lit:
		s._light = OmniLight3D.new()
		s._light.light_color = h[3]
		s._light.omni_range = h[4]
		s._light.light_energy = h[5]
		s._light.light_volumetric_fog_energy = 1.5
		s._force = h[5]
		s.add_child(s._light)
	node.add_child(s)


static var _glow: GradientTexture2D


## Lueur douce autour de l'éclat, toujours face à l'œil.
static func _halo(color: Color, size: float) -> MeshInstance3D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = _glow
	m.albedo_color = color
	m.disable_fog = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = m
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _process(delta: float) -> void:
	_t += delta
	position.y = _rest + sin(_t * 0.9 + _seed) * _sway
	rotation.y = _t * 0.35 + _seed
	if _light != null:
		_light.light_energy = _force * (1.0 + 0.10 * sin(_t * 1.7 + _seed) + 0.05 * sin(_t * 4.3))
