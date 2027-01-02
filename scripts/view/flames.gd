class_name Flames
## Feu vivant : langues dessinées par un shader sur des plans tournés vers l'œil, et quelques étincelles.

## Modèles qui brûlent : largeur, hauteur, place du feu.
const HEARTHS: Dictionary = {
	"brasero": [0.55, 0.85, Vector3(0, 1.0, 0)], "forge": [0.85, 0.55, Vector3(0, 0.86, -0.42)], "forge_orc": [0.85, 0.55, Vector3(0, 0.86, -0.42)], "forge_elfe": [0.85, 0.55, Vector3(0, 0.86, -0.42)], "forge_nain": [0.85, 0.55, Vector3(0, 0.86, -0.42)], "forge_camp": [0.85, 0.55, Vector3(0, 0.86, -0.42)], "foyer": [1.25, 1.25, Vector3(0, 0.08, 0)],
}

static var _shader: Shader
static var _grain: NoiseTexture2D
static var _spark: StandardMaterial3D


## Allume le modèle qu'on vient de poser, si c'en est un qui brûle.
static func light(model: String, node: Node3D) -> void:
	if HEARTHS.has(model):
		var h: Array = HEARTHS[model]
		var fire: Node3D = make(h[0], h[1])
		fire.position = h[2]
		node.add_child(fire)


## Flambeau tenu en main : [noeud, lumière].
static func brand() -> Array:
	var node := Node3D.new()
	MeshKit.cyl(node, 0.02, 0.028, 0.62, Nature.photo("bois", 0.5, Color(0.35, 0.25, 0.18)), Vector3(0, 0.12, 0), Vector3.ZERO, 8)
	var fire: Node3D = make(0.20, 0.42, 2)
	fire.position.y = 0.42
	node.add_child(fire)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff9440")
	glow.light_energy = 3.2
	glow.omni_range = 9.0
	glow.omni_attenuation = 1.3
	glow.position = Vector3(0, 0.75, 0)
	node.add_child(glow)
	return [node, glow]


## `wide`, `tall` : taille du feu en mètres ; `tongues` : nombre de foyers qui se recouvrent.
static func make(wide: float, tall: float, tongues: int = 3, sparks: bool = true) -> Node3D:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
uniform sampler2D grain : filter_linear, repeat_enable;
uniform float seed = 0.0;
void vertex() {
	// Debout, mais toujours face à l'œil.
	vec3 eye = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	vec2 to = normalize(eye.xz + vec2(1e-4, 0.0));
	vec3 side = vec3(to.y, 0.0, -to.x);
	VERTEX *= length(MODEL_MATRIX[1].xyz);
	vec3 at = MODEL_MATRIX[3].xyz + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0) + vec3(to.x, 0.0, to.y) * VERTEX.z;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}
void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME + seed * 7.0;
	float n = texture(grain, vec2(UV.x * 0.55 + seed, UV.y * 0.42 + t * 0.62)).r;
	float f = texture(grain, vec2(UV.x * 1.25 - seed, UV.y * 0.85 + t * 1.05)).r;
	float x = (UV.x - 0.5) * 2.0 + (n - 0.5) * 0.95 * y + sin(t * 3.1 + y * 4.0) * 0.07 * y;
	// Ventre large en bas, pointe qui se déchire en haut.
	float body = 1.0 - abs(x) / (0.66 * pow(1.0 - y, 0.62) * (0.75 + 0.5 * smoothstep(0.0, 0.22, y)) + 0.001);
	float heat = body * 0.95 + (n * 0.75 + f * 0.55 - 0.72) * (0.55 + 1.5 * y) - y * 0.16;
	float a = smoothstep(0.02, 0.34, heat) * smoothstep(0.0, 0.10, y) * smoothstep(1.0, 0.86, y) * smoothstep(1.0, 0.8, abs(UV.x - 0.5) * 2.0);
	vec3 c = mix(vec3(0.95, 0.10, 0.01), vec3(1.0, 0.36, 0.05), smoothstep(0.05, 0.45, heat));
	c = mix(c, vec3(1.0, 0.78, 0.34), smoothstep(0.42, 0.95, heat - y * 0.25));
	ALBEDO = c * mix(1.5, 3.2, smoothstep(0.2, 0.9, heat));
	ALPHA = a * 0.88;
}"""
		var soft := FastNoiseLite.new()
		soft.frequency = 0.022
		soft.fractal_octaves = 3
		_grain = NoiseTexture2D.new()
		_grain.noise = soft
		_grain.seamless = true
		_grain.width = 128
		_grain.height = 128
	var out := Node3D.new()
	for i in tongues:
		var quad := QuadMesh.new()
		var k: float = 1.0 - 0.22 * i
		quad.size = Vector2(wide * k, tall * k)
		quad.center_offset = Vector3((i % 2 - 0.5) * wide * 0.34 * signf(i), tall * k * 0.5, 0.06 * (i - 1))
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("grain", _grain)
		m.set_shader_parameter("seed", 0.37 * i + fposmod(wide * 3.7, 1.0))
		quad.material = m
		var node := MeshInstance3D.new()
		node.mesh = quad
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-wide, 0, -wide), Vector3(wide * 2.0, tall, wide * 2.0))
		out.add_child(node)
	if sparks:
		out.add_child(_sparks(wide, tall))
	return out


static func _sparks(wide: float, tall: float) -> CPUParticles3D:
	if _spark == null:
		_spark = StandardMaterial3D.new()
		_spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_spark.albedo_color = Color(1.9, 0.62, 0.12)
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 1.9
	p.preprocess = 1.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = wide * 0.25
	p.direction = Vector3.UP
	p.spread = 22.0
	p.initial_velocity_min = tall * 0.7
	p.initial_velocity_max = tall * 1.5
	p.gravity = Vector3(0.25, 0.15, 0.1)
	p.position.y = tall * 0.35
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	p.scale_amount_curve = fade
	var dot := QuadMesh.new()
	dot.size = Vector2(0.013, 0.013)
	dot.material = _spark
	p.mesh = dot
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
