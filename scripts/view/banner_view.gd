class_name BannerView
extends Node3D
## L'étendard d'une armée : porté dans le dos, planté au sol, ou à terre. Le mog brille tant qu'il tient.

var team: Team
var _mog: Node3D
var _flag: MeshInstance3D
var _ring: Decal
var _light: OmniLight3D
var _t: float = 0.0
var _fall: float = 0.0

const GLOW: Dictionary = {"fer": Color("9fc4ff"), "braise": Color("ff9a4a"), "vigie": Color("7dffc0")}


static var _wave: Shader


## Toile pendue par le haut, qui ondule au vent. Origine : milieu du bord haut.
static func cloth(tint: Color, emblem: String, size: Vector2) -> MeshInstance3D:
	if _wave == null:
		_wave = Shader.new()
		_wave.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sign : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform vec2 size;
// Plis tombant de la hampe, puis ondes du vent qui descendent, plus amples vers le bas.
float swell(vec2 uv, vec3 o) {
	float down = uv.y;
	float a = TIME * 3.0 - down * 5.0 + uv.x * 2.2 + o.x * 0.7 + o.z;
	float gust = sin(TIME * 0.7 + o.x * 0.09 + o.z * 0.07) * 0.5 + 0.6;
	float pleat = sin(uv.x * 20.0 + sin(down * 3.0 + o.x) * 0.9 + sin(TIME * 0.9) * 0.4) * 0.014 + sin(uv.x * 9.0 + 1.0 - down * 2.0) * 0.016;
	float wave = (sin(a) + 0.5 * sin(a * 1.9 + 1.0) + 0.25 * sin(a * 3.1 + uv.x * 5.0)) * 0.060 * (0.5 + gust * 0.6);
	return pleat * smoothstep(0.0, 0.15, down) + (wave + gust * 0.16 * down) * down * size.y * 0.6;
}
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float z = swell(UV, o);
	float zx = (swell(UV + vec2(0.01, 0.0), o) - z) / (0.01 * size.x);
	float zy = (swell(UV + vec2(0.0, 0.01), o) - z) / (-0.01 * size.y);
	VERTEX.z += z;
	VERTEX.y += (sin(TIME * 0.7 + o.x * 0.09 + o.z * 0.07) * 0.5 + 0.6) * 0.04 * UV.y * size.y;
	NORMAL = normalize(vec3(-zx, -zy, 1.0));
	TANGENT = normalize(vec3(1.0, 0.0, zx));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}
void fragment() {
	vec2 m = UV * size;
	// Bas en queue d'aronde, bordé d'un galon puis d'une frange de fils d'or.
	float foot = (0.80 + abs(UV.x - 0.5) * 0.30 - UV.y) * size.y;
	float strand = abs(fract(m.x / 0.022 + sin(m.y * 30.0 + m.x * 90.0) * 0.12) - 0.5) * 2.0;
	float far = smoothstep(0.25, 0.9, fwidth(m.x) / 0.022);
	if (foot < 0.0 && (foot < -0.085 + 0.02 * sin(m.x * 210.0) || mix(strand, 0.5, far) > 0.72)) discard;
	vec3 c = tint * texture(weave, m / 0.3).rgb * 1.9;
	float rim = min(min(min(m.x, size.x - m.x), m.y), foot);
	float aa = max(fwidth(rim), 0.001);
	float border = 1.0 - smoothstep(0.042 - aa, 0.042 + aa, rim);
	float line = (1.0 - smoothstep(0.006, 0.006 + aa, abs(rim - 0.062))) * 0.8;
	vec2 e = (m - vec2(size.x * 0.5, size.y * 0.40)) / (size.x * 0.74) + 0.5;
	float sign_a = (e.x > 0.0 && e.y > 0.0 && e.x < 1.0 && e.y < 1.0) ? texture(sign, e).a : 0.0;
	float mark = smoothstep(0.35, 0.65, sign_a);
	float gold = max(max(border, line), mark);
	// Point de broderie : des fils couchés en biais, qui se perdent au loin.
	float thread = mix(0.5 + 0.5 * sin((m.x * (mark > 0.5 ? 0.6 : 1.0) + m.y) * 620.0), 0.6, smoothstep(0.3, 1.0, fwidth(m.x + m.y) * 200.0));
	c *= 1.0 - 0.45 * smoothstep(0.05, 0.35, sign_a) * (1.0 - mark);
	vec3 silk = vec3(0.60, 0.40, 0.12) * mix(0.55, 1.15, thread) * (foot < 0.0 ? mix(0.75, strand * 0.5 + 0.55, 1.0 - far) : 1.0);
	ALBEDO = mix(c, silk, gold);
	NORMAL_MAP = mix(texture(weave_n, m / 0.3).rgb, vec3(0.5 + 0.12 * (thread - 0.5), 0.5 + 0.12 * (thread - 0.5), 1.0), gold);
	ROUGHNESS = mix(0.88, 0.48, gold);
	METALLIC = 0.35 * gold;
	BACKLIGHT = ALBEDO * 0.5 * (1.0 - 0.6 * gold);
}"""
	var plane := QuadMesh.new()
	plane.size = size
	plane.subdivide_width = 26
	plane.subdivide_depth = 26
	plane.center_offset = Vector3(0, -size.y * 0.5, 0)
	var m := ShaderMaterial.new()
	m.shader = _wave
	m.set_shader_parameter("weave", Mats.texture("toile_couleur"))
	m.set_shader_parameter("weave_n", Mats.texture("lin_relief"))
	m.set_shader_parameter("sign", load("res://assets/textures/embleme_%s.png" % emblem))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("size", size)
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = m
	node.custom_aabb = AABB(Vector3(-size.x, -size.y * 1.1, -size.y * 0.6), Vector3(size.x * 2.0, size.y * 1.3, size.y * 1.2))
	return node


## Cristal de mog taillé à facettes.
static func crystal(glow: Color, size: float) -> Node3D:
	var node := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = glow.darkened(0.3)
	m.metallic = 0.2
	m.roughness = 0.08
	m.emission_enabled = true
	m.emission = glow
	m.emission_energy_multiplier = 1.6
	m.rim_enabled = true
	MeshKit.cyl(node, 0.0, size * 0.5, size * 1.3, m, Vector3(0, size * 0.65, 0), Vector3.ZERO, 6)
	MeshKit.cyl(node, size * 0.5, 0.0, size * 0.75, m, Vector3(0, -size * 0.37, 0), Vector3.ZERO, 6)
	return node


func setup(t: Team) -> void:
	team = t
	var glow: Color = GLOW[t.boon]
	var brass: Material = Mats.get_mat("brass")
	MeshKit.cyl(self, 0.024, 0.032, 3.7, Nature.photo("bois", 0.8, Color(0.5, 0.38, 0.28)), Vector3(0, 1.85, 0), Vector3.ZERO, 10)
	MeshKit.cyl(self, 0.02, 0.02, 1.12, brass, Vector3(0, 3.35, 0), Vector3(0, 0, PI / 2.0), 10)
	for side: float in [-1.0, 1.0]:
		MeshKit.ball(self, 0.04, brass, Vector3(0.57 * side, 3.35, 0), 12)
	_flag = cloth(t.color, t.emblem, Vector2(1.0, 1.7))
	_flag.position = Vector3(0, 3.33, 0.03)
	add_child(_flag)
	_mog = Node3D.new()
	_mog.position = Vector3(0, 3.86, 0)
	add_child(_mog)
	_mog.add_child(crystal(glow, 0.2))
	_light = OmniLight3D.new()
	_light.light_color = glow
	_light.omni_range = 7.0
	_light.visible = false
	_mog.add_child(_light)
	# Cercle au sol : portée de l'aura.
	_ring = Decal.new()
	_ring.texture_albedo = _halo()
	_ring.texture_emission = _halo()
	_ring.modulate = glow
	_ring.albedo_mix = 0.0
	_ring.emission_energy = 0.5
	_ring.size = Vector3(t.aura_radius * 2.08, 1.0, t.aura_radius * 2.08)
	_ring.visible = false
	add_child(_ring)


static var _ring_image: ImageTexture


## Halo au sol : un liseré doux, et une lueur qui s'efface vers le milieu.
static func _halo() -> ImageTexture:
	if _ring_image == null:
		var n: int = 512
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var r: float = Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length() / (n * 0.5)
				var edge: float = smoothstep(0.935, 0.958, r) * smoothstep(0.982, 0.960, r)
				var inner: float = smoothstep(0.55, 0.955, r) * 0.16 * float(r < 0.96)
				var k: float = maxf(edge * 0.6, inner)
				img.set_pixel(x, y, Color(k, k, k, k))
		img.generate_mipmaps()
		_ring_image = ImageTexture.create_from_image(img)
	return _ring_image


func update_banner(dt: float, chief: Unit) -> void:
	_t += dt
	_mog.rotation.y += dt
	_light.visible = team.banner == Team.Banner.PLANTED
	_ring.visible = _light.visible
	var low: float = Battlefield.walls.height(team.banner_pos) if Battlefield.walls != null else 0.0
	var ground := Vector3(team.banner_pos.x, low, team.banner_pos.y)
	# Porté, il est replié en fanion pour ne pas boucher la vue.
	var carried: bool = team.banner == Team.Banner.CARRIED and team.planting <= 0.0
	_flag.scale = Vector3(0.6, 0.48, 1.0) if carried else Vector3.ONE
	match team.banner:
		Team.Banner.CARRIED:
			# Dans le dos du chef ; il le brandit pendant qu'il le plante.
			var back: Vector2 = chief.forward() * (-0.44 if team.planting <= 0.0 else 0.7)
			if team.planting <= 0.0:
				back += chief.forward().orthogonal() * -0.28
			if chief.mounted():
				low += 0.62
			position = Vector3(chief.pos.x + back.x, low + (0.35 if team.planting <= 0.0 else team.planting * 1.2), chief.pos.y + back.y)
			rotation = Vector3(-0.12, chief.yaw, 0) if team.planting <= 0.0 else Vector3(0, chief.yaw, 0)
			scale = Vector3.ONE * 0.85
		Team.Banner.PLANTED:
			position = ground
			rotation.x = sin(_t * 30.0) * 0.03 if team.banner_health < 99.0 and fmod(_t, 1.0) < 0.3 else 0.0
			scale = Vector3.ONE * 1.1
		Team.Banner.FALLEN:
			_fall = minf(1.0, _fall + dt * 1.6)
			position = ground + Vector3(0, 0.08, 0)
			rotation.x = PI / 2.0 * _fall * _fall
