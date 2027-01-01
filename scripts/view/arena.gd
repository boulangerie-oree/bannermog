class_name Arena
extends Node3D
## Décor de duel : cour impériale en ruine sous la lune brisée.

const SUN_FROM := Vector3(-0.80, 0.46, -0.42)   ## direction d'où vient le soleil
const SKY_SUN: float = 2.277                     ## azimut du soleil dans l'image du ciel

var _shard: Node3D
var _t: float = 0.0


## Ambiance du soir doré : soleil bas devant le visiteur, brume dans la vallée.
const GOLDEN: Dictionary = {
	"from": Vector3(-0.26, 0.36, 0.90), "sky": "soir_dore", "azimuth": 2.538, "gain": Vector3(0.80, 0.60, 0.44), "clip": 2.6,
	"color": Color("ff9f4e"), "energy": 3.2, "ambient": 1.2, "exposure": 0.86, "fog": Color("b98a62"), "mist": 0.006, "moon": false,
}
## Ambiance des batailles : même soir que le duel, plus chaud, lointains bleutés par l'air.
const FIELD: Dictionary = {
	"from": SUN_FROM, "sky": "soir_orageux", "azimuth": SKY_SUN, "gain": Vector3(2.3, 2.05, 1.8), "clip": 10.0,
	"color": Color("ffc98a"), "energy": 2.7, "ambient": 0.95, "exposure": 0.90, "fog": Color("9fa3a6"), "mist": 0.0, "haze": 0.45, "moon": true,
}
## Carte de campagne : fin d'après-midi, soleil de côté pour modeler le relief.
const VALLEY: Dictionary = {
	"from": Vector3(-0.72, 0.55, 0.28), "sky": "soir_orageux", "azimuth": SKY_SUN, "gain": Vector3(2.2, 2.0, 1.8), "clip": 8.0,
	"color": Color("ffd09a"), "energy": 2.5, "ambient": 0.8, "exposure": 0.95, "fog": Color("a8adb2"), "mist": 0.0, "haze": 0.3, "moon": false,
}
const STORM: Dictionary = {
	"from": SUN_FROM, "sky": "soir_orageux", "azimuth": SKY_SUN, "gain": Vector3(2.5, 2.35, 2.2), "clip": 14.0,
	"color": Color("ffdcae"), "energy": 2.4, "ambient": 1.0, "exposure": 0.95, "fog": Color("8f99a6"), "mist": 0.0, "moon": true,
}


## Ciel photographié, soleil du soir et lune brisée, communs à tous les décors.
static func add_sky(parent: Node3D, _rng: RandomNumberGenerator, shadow_distance: float, fog: float, mood: Dictionary = STORM) -> void:
	var env := Environment.new()
	var shader := Shader.new()
	shader.code = """
shader_type sky;
uniform sampler2D pano : filter_linear, source_color, hint_default_black;
uniform vec3 gain;
uniform float clip;
void sky() {
	vec2 uv = vec2(atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5, acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI);
	uv.y = min(uv.y, 0.497);
	// Le soleil est rendu par la lumière du décor : on écrête celui de la photo.
	vec3 c = min(textureLod(pano, uv, 0.0).rgb * gain, vec3(clip));
	COLOR = mix(c, vec3(0.10, 0.11, 0.065), smoothstep(0.02, -0.05, EYEDIR.y));
}"""
	var dome := ShaderMaterial.new()
	dome.shader = shader
	dome.set_shader_parameter("pano", load("res://assets/sky/%s.hdr" % mood["sky"]))
	dome.set_shader_parameter("gain", mood["gain"])
	dome.set_shader_parameter("clip", mood["clip"])
	var sky := Sky.new()
	sky.sky_material = dome
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0, atan2(mood["from"].x, mood["from"].z) - float(mood["azimuth"]), 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = mood["ambient"]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = mood["exposure"]
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 1.4
	env.fog_enabled = fog > 0.0
	env.fog_light_color = mood["fog"]
	env.fog_light_energy = 0.7
	env.fog_sun_scatter = 0.25
	env.fog_density = fog
	env.fog_sky_affect = 0.15
	env.fog_aerial_perspective = mood.get("haze", 0.0)
	if mood["mist"] > 0.0:
		# Brume basse, traversée par les rayons ; reflets des flaques (coupés en qualité moindre : quality.gd).
		env.fog_aerial_perspective = 0.35
		env.fog_sky_affect = 0.0
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = mood["mist"]
		env.volumetric_fog_albedo = Color(1.0, 0.93, 0.84)
		env.volumetric_fog_anisotropy = 0.55
		env.volumetric_fog_length = 90.0
		env.volumetric_fog_ambient_inject = 0.35
		env.volumetric_fog_sky_affect = 0.0
		env.ssr_enabled = true
		env.ssr_max_steps = 48
		env.set_meta("rich", true)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	var world := WorldEnvironment.new()
	world.environment = env
	world.add_to_group("sky")
	parent.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(-(mood["from"] as Vector3).normalized(), Vector3.UP)
	sun.light_color = mood["color"]
	sun.light_energy = mood["energy"]
	sun.light_angular_distance = 0.5
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = shadow_distance
	sun.set_meta("distance", shadow_distance)
	sun.add_to_group("sun")
	sun.directional_shadow_blend_splits = true
	parent.add_child(sun)
	if mood["moon"]:
		_moon(parent)


## La lune brisée, pâle en plein jour : une grande image très loin.
static func _moon(parent: Node3D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(330, 330)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load("res://assets/textures/lune_brisee.png")
	m.albedo_color = Color(1.25, 1.28, 1.35, 0.62)
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var moon := MeshInstance3D.new()
	moon.mesh = quad
	moon.material_override = m
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.position = Vector3(330, 420, 900)
	moon.basis = Basis.looking_at(moon.position, Vector3.UP) * Basis(Vector3.BACK, 0.35)
	parent.add_child(moon)


## Pavé de pierre ou poutre dont la texture se projette d'elle-même.
static func block(parent: Node3D, size: Vector3, material: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	return MeshKit.box(parent, size, material, at, rot)


func build(radius: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	add_sky(self, rng, 45.0, 0.004)
	var ground := Battlefield.new()
	add_child(ground)
	ground.build_meadow(radius + 3.0, rng, radius + 0.5)
	var floor_ := MeshKit.cyl(self, radius + 0.4, radius + 0.6, 0.3, Nature.photo("dalles", 3.0, Color(0.72, 0.70, 0.66), true), Vector3(0, -0.145, 0), Vector3.ZERO, 64)
	floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wall := Nature.photo("rempart", 2.6, Color(0.92, 0.9, 0.86), true)
	var wood := Nature.photo("bois", 1.5, Color(0.55, 0.44, 0.34), true)
	# Mur d'enceinte écroulé : hauteur irrégulière, brèches.
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.16
	var count: int = 72
	for i in count:
		var a: float = TAU * i / count
		var h: float = clampf(1.5 + noise.get_noise_1d(i * 1.6) * 4.5, 0.25, 4.0) + rng.randf_range(0.0, 0.22)
		block(self, Vector3(TAU * (radius + 1.0) / count + 0.1, h, 0.85), wall, Vector3(cos(a) * (radius + 1.0), h * 0.5 - 0.1, sin(a) * (radius + 1.0)), Vector3(0, -a + PI / 2.0, 0))
		if h < 1.2 and rng.randf() < 0.7:
			for k in 3:
				var at := Vector3(cos(a), 0, sin(a)) * (radius + rng.randf_range(-0.5, 2.6))
				var s: float = rng.randf_range(0.2, 0.55)
				block(self, Vector3(s * 1.5, s, s), wall, at + Vector3(0, s * 0.3, 0), Vector3(rng.randf(), rng.randf() * TAU, rng.randf()) * 0.5)
	for i in 8:
		var a: float = TAU * (i + 0.5) / 8.0
		var at := Vector3(cos(a), 0, sin(a)) * (radius - 0.4)
		if i % 2 == 0:
			var h: float = rng.randf_range(2.4, 5.2)
			block(self, Vector3(1.15, 0.35, 1.15), wall, at + Vector3(0, 0.15, 0), Vector3(0, -a, 0))
			MeshKit.cyl(self, 0.38, 0.44, h, wall, at + Vector3(0, h * 0.5 + 0.3, 0), Vector3.ZERO, 20)
			block(self, Vector3(1.0, 0.28, 1.0), wall, at + Vector3(0, h + 0.4, 0), Vector3(0.05, -a, 0.06))
		else:
			MeshKit.cyl(self, 0.05, 0.065, 4.6, wood, at + Vector3(0, 2.3, 0), Vector3.ZERO, 10)
			var flag := BannerView.cloth(Color("2c437c") if i % 4 == 1 else Color("8a2f26"), "couronne" if i % 4 == 1 else "anneau", Vector2(1.1, 2.2))
			flag.position = at + Vector3(0, 4.35, 0)
			flag.rotation.y = -a - PI / 2.0
			add_child(flag)
			MeshKit.cyl(self, 0.03, 0.03, 1.3, wood, at + Vector3(0, 4.38, 0), Vector3(0, -a + PI / 2.0, PI / 2.0), 8)
	# L'éclat de mog qui veille sur la cour.
	_shard = Node3D.new()
	_shard.position = Vector3(0, 3.4, radius + 1.0)
	add_child(_shard)
	_shard.add_child(BannerView.crystal(Color("6fe3ff"), 0.55))
	var glow := OmniLight3D.new()
	glow.light_color = Color("6fe3ff")
	glow.omni_range = 7.0
	glow.light_energy = 2.0
	_shard.add_child(glow)


func _process(delta: float) -> void:
	if _shard == null:
		return
	_t += delta
	_shard.rotation.y = _t * 0.6
	_shard.position.y = 3.4 + sin(_t * 1.3) * 0.2
