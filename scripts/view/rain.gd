class_name Rain
extends MultiMeshInstance3D
## Pluie : des traits fins qui tombent dans une boîte accrochée à la caméra. Tout se passe sur la carte graphique.

const DROPS: int = 2600


func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.006, 0.55)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix;
const vec3 BOX = vec3(22.0, 12.0, 22.0);
varying float fade;
void vertex() {
	vec3 seed = MODEL_MATRIX[3].xyz;
	vec3 fall = vec3(1.6, -11.0 - 3.0 * fract(seed.x * 7.3), 0.9);
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 at = mod(seed + fall * TIME - eye, BOX) - BOX * 0.5;
	vec3 down = normalize(fall);
	vec3 side = normalize(cross(down, at));
	VERTEX = (VIEW_MATRIX * vec4(eye + at + side * VERTEX.x * (0.7 + length(at) * 0.12) + down * VERTEX.y, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	fade = smoothstep(11.0, 5.0, length(at)) * smoothstep(1.5, 4.0, length(at));
}
void fragment() {
	ALBEDO = vec3(0.62, 0.68, 0.74);
	ALPHA = 0.30 * fade * smoothstep(0.0, 0.4, UV.y) * smoothstep(1.0, 0.6, UV.y);
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	quad.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = DROPS
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for i in DROPS:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rng.randf() * 22.0, rng.randf() * 12.0, rng.randf() * 22.0)))
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_splashes(rng)
	custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))


## Au sol : petites couronnes d'eau qui s'ouvrent et disparaissent, autour de la caméra.
func _splashes(rng: RandomNumberGenerator) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.11, 0.11)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix;
varying float age;
varying float fade;
void vertex() {
	vec3 seed = MODEL_MATRIX[3].xyz;
	float beat = TIME * 2.6 + seed.y * 91.0;
	age = fract(beat);
	// Nouvel endroit à chaque goutte.
	vec2 hop = fract(sin(floor(beat) * vec2(12.9, 78.2) + seed.xz) * 4375.5) * 16.0;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec2 at = mod(seed.xz + hop - eye.xz, 16.0) - 8.0;
	vec3 w = vec3(eye.x + at.x, 0.0, eye.z + at.y);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	w += right * VERTEX.x * (0.4 + age) + vec3(0.0, (VERTEX.y + 0.055) * (0.5 + 0.8 * sin(age * 3.14)), 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	fade = smoothstep(8.0, 4.0, length(at));
}
void fragment() {
	// Gerbe : des gouttelettes qui s'écartent en éventail.
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float a = atan(p.x, p.y + 0.02);
	float r = length(p);
	float drops = smoothstep(0.35, 0.9, sin(a * 11.0) * 0.5 + 0.5) * smoothstep(0.14, 0.02, abs(r - 0.2 - age * 0.55));
	ALBEDO = vec3(0.75, 0.80, 0.86);
	ALPHA = clamp(drops, 0.0, 1.0) * (1.0 - age) * 0.55 * fade;
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	quad.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = 900
	for i in 900:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rng.randf() * 16.0, rng.randf(), rng.randf() * 16.0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
	add_child(node)


static var _drop: QuadMesh


## Gouttelette des gerbes d'eau au gué.
static func drop_mesh() -> QuadMesh:
	if _drop == null:
		_drop = QuadMesh.new()
		_drop.size = Vector2(0.38, 0.38)
		var m := StandardMaterial3D.new()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_fog = true
		# Une giclée : une vingtaine de gouttes de tailles diverses sur la même image.
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
		img.fill(Color(0.86, 0.91, 0.95, 0.0))
		for k in 60:
			var at: Vector2 = Vector2(32, 32) + Vector2.from_angle(rng.randf() * TAU) * 27.0 * rng.randf()
			var r: float = 0.5 + 1.5 * pow(rng.randf(), 3.0)
			for y in range(maxi(0, int(at.y - r)), mini(64, int(at.y + r) + 2)):
				for x in range(maxi(0, int(at.x - r)), mini(64, int(at.x + r) + 2)):
					var soft: float = clampf(r + 0.5 - Vector2(x, y).distance_to(at), 0.0, 1.0)
					img.set_pixel(x, y, Color(0.86, 0.91, 0.95, maxf(img.get_pixel(x, y).a, soft * 0.6)))
		img.generate_mipmaps()
		m.albedo_texture = ImageTexture.create_from_image(img)
		_drop.material = m
	return _drop


static var _ring: PlaneMesh


## Remous autour des jambes au gué : collier d'écume, et un sillage quand on avance.
static func ripple() -> MeshInstance3D:
	if _ring == null:
		_ring = PlaneMesh.new()
		_ring.size = Vector2(2.4, 2.4)
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
instance uniform float stir = 0.0;
varying vec2 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	// L'avant du corps est du côté +y ; le sillage s'ouvre en V derrière.
	vec2 q = (UV - 0.5) * 2.4;
	float n = texture(grain, w * vec2(0.9, 1.4) + vec2(-TIME * 0.2, 0.0)).r;
	float d = length(q * vec2(1.25, 1.0)) + (n - 0.5) * 0.22;
	float collar = smoothstep(0.17, 0.25, d) * smoothstep(0.46 + stir * 0.10, 0.28, d);
	float waves = (0.5 + 0.5 * sin(d * 26.0 - TIME * 5.0)) * smoothstep(1.15, 0.35, d) * 0.20;
	float back = max(-q.y, 0.0);
	float wake = smoothstep(0.17, 0.0, abs(abs(q.x) - 0.16 - back * 0.42) + (n - 0.5) * 0.10) * smoothstep(1.15, 0.2, back) * step(0.01, back) * stir;
	float foam = (collar * (0.30 + 0.35 * stir) + wake * 0.45) * smoothstep(0.30, 0.62, n + 0.12 * stir);
	ALBEDO = vec3(0.66, 0.70, 0.70);
	ROUGHNESS = 0.5;
	ALPHA = clamp(foam + waves * (0.25 + 0.5 * stir), 0.0, 0.85);
}"""
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("grain", Mats.texture("boue_hauteur"))
		_ring.material = m
	var node := MeshInstance3D.new()
	node.mesh = _ring
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
