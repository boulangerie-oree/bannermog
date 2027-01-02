class_name Nature
extends RefCounted
## Végétation et roches : maillages fabriqués au chargement, textures photo ou calculées, vent dans les shaders.

const WIND: String = """
uniform float wind = 1.0;
vec3 sway(vec3 world, float amount) {
	float gust = sin(TIME * 0.7 + world.x * 0.09 + world.z * 0.07) * 0.5 + 0.5;
	float fine = sin(TIME * 3.1 + world.x * 1.7 + world.z * 1.3);
	return vec3(gust * 0.8 + fine * 0.25, 0.0, gust * 0.35 + fine * 0.18) * amount * wind;
}
"""

static var _mats: Dictionary = {}


## Matière photo simple : répétée en mètres, ou projetée sur les trois axes.
static func photo(name: String, metres: float, tint: Color = Color.WHITE, triplanar: bool = false, bump: float = 1.0) -> StandardMaterial3D:
	var key: String = "%s%.2f%s%s" % [name, metres, tint.to_html(), triplanar]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = Mats.texture(name + "_couleur")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = Mats.texture(name + "_relief")
	m.normal_scale = bump
	m.roughness_texture = Mats.texture(name + "_orm")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.ao_enabled = true
	m.ao_texture = Mats.texture(name + "_orm")
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.vertex_color_use_as_albedo = true
	m.uv1_scale = Vector3.ONE / metres
	m.uv1_triplanar = triplanar
	m.uv1_world_triplanar = triplanar
	_mats[key] = m
	return m


static func leaves(name: String) -> ShaderMaterial:
	if _mats.has(name):
		return _mats[name]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_disabled;
uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic;
varying vec3 tone;
""" + WIND + """
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * sway(w, 0.16 * UV2.x));
	float id = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 437.5);
	tone = COLOR.rgb * mix(vec3(0.92, 1.0, 0.95), vec3(1.25, 1.02, 0.72), id * id);
}
void fragment() {
	vec4 c = texture(leaf, UV);
	ALBEDO = c.rgb * tone;
	ALPHA = clamp((c.a - 0.45) * 3.0 + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.8;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(mix(NORMAL, NORMALIZED_UP_VIEW, 0.0));
	BACKLIGHT = c.rgb * vec3(0.55, 0.6, 0.25);
}""".replace("	if (!FRONT_FACING) NORMAL = -NORMAL;\n	NORMAL = normalize(mix(NORMAL, NORMALIZED_UP_VIEW, 0.0));\n", "")
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("leaf", load("res://assets/textures/%s.png" % name))
	_mats[name] = m
	return m


## Vrais arbres et plantes (tools/build_trees.py, build_village.py) : `res://assets/nature/<name>.glb`.
## Les matières portent le nom de leurs textures ; celles en « rameau_ » sont du feuillage découpé.
static var _models: Dictionary = {}


static func model(name: String) -> Mesh:
	if _models.has(name):
		return _models[name]
	var scene: Node = (load("res://assets/nature/%s.glb" % name) as PackedScene).instantiate()
	var mesh: Mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	for i in mesh.get_surface_count():
		var material: String = mesh.surface_get_material(i).resource_name
		mesh.surface_set_material(i, foliage(material) if material.begins_with("rameau_") else (skin(material) if material.begins_with("ecorce_") else molten() if material == "fonte" else stained() if material == "loge" else wax() if material == "cire" else cold_flame() if material == "flamme" else cold_pane() if material == "vitre_froide" else matter(material)))
	scene.free()
	_models[name] = mesh
	return mesh


## Matières du village (tools/build_village.py) : photo, teinte, rugosité, relief, métal. Couleurs de sommets à moitié : teinte doublée.
const MATTERS: Dictionary = {
	"chene": ["chene", Color(1.0, 0.92, 0.84), 1.0, 1.6, 0.0],
	"planche": ["planche", Color(1.3, 1.25, 1.2), 1.0, 1.0, 0.0],
	"torchis": ["torchis", Color(0.90, 0.80, 0.72), 1.0, 1.6, 0.0],
	"moellon": ["moellon", Color(0.95, 0.93, 0.90), 1.0, 1.3, 0.0],
	"roseau": ["roseau", Color(0.95, 0.90, 0.80), 1.0, 1.8, 0.0],
	"granit": ["granit", Color(0.46, 0.47, 0.47), 1.0, 2.0, 0.0],
	"dalles": ["dalles", Color(0.85, 0.83, 0.80), 1.0, 1.0, 0.0],
	"fer": ["fer", Color(0.9, 0.88, 0.88), 1.0, 0.8, 0.85],
	"toile": ["toile", Color(1.0, 1.0, 1.0), 1.0, 1.0, 0.0],
	"cuir": ["cuir", Color(1.15, 1.05, 0.95), 1.0, 1.2, 0.0],
	"ardoise": ["granit", Color(0.20, 0.265, 0.40), 0.85, 1.2, 0.0],
	"or": ["laiton", Color(0.95, 0.72, 0.32), 0.8, 0.4, 1.0],
	"os": ["torchis", Color(0.80, 0.71, 0.58), 0.8, 1.0, 0.0],
	"bois_vif": ["ecorce", Color(1.9, 2.0, 2.35), 0.9, 1.5, 0.0],
	"basalte": ["granit", Color(0.33, 0.325, 0.35), 0.95, 1.5, 0.0],
	"bronze": ["acier", Color(0.84, 0.50, 0.265), 1.0, 0.8, 0.85],
	"vert_de_gris": ["torchis", Color(0.30, 0.58, 0.50), 0.8, 0.7, 0.25],
	"bois_noir": ["ecorce", Color(0.62, 0.58, 0.66), 0.9, 1.5, 0.0],
	"terre_cuite": ["torchis", Color(0.62, 0.35, 0.20), 0.9, 1.1, 0.0],
	"boue": ["boue", Color(0.9, 0.8, 0.7), 1.0, 1.0, 0.0],
	"email": ["torchis", Color(1.0, 1.0, 1.0), 0.28, 0.25, 0.0],
	"chapeau": ["torchis", Color(1.05, 1.0, 1.0), 0.62, 0.9, 0.0],
	"mousse": ["boue", Color(0.62, 0.86, 0.24), 1.0, 2.2, 0.0],
	"fer_noir": ["fer", Color(0.50, 0.48, 0.50), 0.85, 1.0, 0.8],
}


static var _wet: float = 0.0


## Sous la pluie, le bois, la pierre et le chaume foncent et luisent un peu.
static func soaked() -> bool:
	return _wet > 0.5


static func soak(wet: float) -> void:
	_wet = wet
	grass_material().set_shader_parameter("wet", wet)
	for name: String in MATTERS:
		if _mats.has("village_" + name):
			_soak(name, _mats["village_" + name])


static func _soak(name: String, m: StandardMaterial3D) -> void:
	var t: Array = MATTERS[name]
	var k: float = 2.0 * (1.0 - 0.34 * _wet)
	m.albedo_color = Color(t[1].r * k, t[1].g * k, t[1].b * k)
	m.roughness = t[2] * (1.0 - 0.35 * _wet)


static func matter(name: String) -> StandardMaterial3D:
	var key: String = "village_" + name
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(2, 2, 2)
	m.roughness = 0.9
	if MATTERS.has(name):
		var t: Array = MATTERS[name]
		m.albedo_texture = Mats.texture(t[0] + "_couleur")
		m.normal_enabled = true
		m.normal_texture = Mats.texture(t[0] + "_relief")
		m.normal_scale = t[3]
		m.roughness_texture = Mats.texture(t[0] + "_orm")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		_soak(name, m)
		m.metallic = t[4]
		m.ao_enabled = true
		m.ao_texture = m.roughness_texture
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if name == "toile":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true
			m.backlight = Color(0.25, 0.2, 0.14)
		elif name == "torchis" or name == "roseau":
			m.metallic_specular = 0.2
	match name:
		"noir":
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color(0.008, 0.007, 0.006)
		"carreau":
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color(0.02, 0.022, 0.025)
			m.roughness = 0.12
		"frise":
			# Frises des hommes-taureaux (tools/build_frises.py) : la terre est mate, l'émail luit.
			m.albedo_color = Color(1.45, 1.42, 1.38)
			m.albedo_texture = load("res://assets/textures/frises_couleur.png")
			m.roughness_texture = load("res://assets/textures/frises_orm.png")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.roughness = 1.0
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		"braise":
			m.albedo_color = Color(2.0, 1.2, 0.5)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.50, 0.14)
			m.emission_energy_multiplier = 1.8
		"eau_claire":
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color(0.10, 0.30, 0.34)
			m.roughness = 0.05
			m.metallic_specular = 0.8
		"vitrail":
			m.albedo_color = Color(0.25, 0.25, 0.25)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.56, 0.20)
			m.emission_energy_multiplier = 0.5
			m.roughness = 0.15
		"mog", "mog_rouge":
			# Éclat de lune : il éclaire tout seul.
			m.albedo_color = Color(0.45, 0.85, 1.3) if name == "mog" else Color(1.5, 0.22, 0.10)
			m.emission_enabled = true
			m.emission = Color(0.22, 0.58, 1.0) if name == "mog" else Color(1.0, 0.16, 0.05)
			m.emission_energy_multiplier = 0.75
			m.roughness = 0.08
			m.rim_enabled = true
			m.rim = 0.8
		"feuille", "petale":
			# Feuilles géantes et pétales : la lumière passe au travers.
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color(1.25, 1.25, 1.25) if name == "feuille" else Color(1.05, 1.15, 1.08)
			m.roughness = 0.5
			m.backlight_enabled = true
			if name == "petale":
				m.emission_enabled = true
				m.emission = Color(0.55, 0.95, 0.60)
				m.emission_energy_multiplier = 0.20
			m.backlight = Color(0.30, 0.42, 0.14) if name == "feuille" else Color(0.55, 0.60, 0.50)
		"lueur":
			# Cœur des fleurs-lanternes.
			m.albedo_color = Color(0.9, 1.3, 0.7)
			m.emission_enabled = true
			m.emission = Color(0.62, 1.0, 0.42)
			m.emission_energy_multiplier = 1.6
		"creux":
			# Dedans de l'arbre-cœur : vif au fond, presque noir contre l'écorce.
			var glow := GradientTexture2D.new()
			glow.fill = GradientTexture2D.FILL_RADIAL
			glow.fill_from = Vector2(0.5, 0.62)
			glow.fill_to = Vector2(0.5, 0.04)
			glow.gradient = Gradient.new()
			glow.gradient.colors = PackedColorArray([Color(1.0, 0.90, 0.58), Color(0.80, 0.66, 0.30), Color(0.16, 0.17, 0.06), Color(0.02, 0.03, 0.02)])
			glow.gradient.offsets = PackedFloat32Array([0.0, 0.34, 0.80, 1.0])
			m.albedo_color = Color(0.02, 0.03, 0.02)
			m.emission_enabled = true
			m.emission = Color.WHITE
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission_texture = glow
			m.emission_energy_multiplier = 1.3
		"eau_elfe":
			m.albedo_color = Color(0.10, 0.35, 0.28)
			m.emission_enabled = true
			m.emission = Color(0.20, 0.75, 0.50)
			m.emission_energy_multiplier = 0.35
			m.roughness = 0.03
		"verre_elfe":
			m.albedo_color = Color(0.9, 0.9, 0.9)
			m.roughness = 0.08
			m.rim_enabled = true
			m.rim = 0.7
		"nacre", "robe_0", "robe_1", "robe_2", "robe_3", "robe_4", "robe_5":
			# Coquille polie : vernis net par-dessus, un peu de rose sur les bords.
			m.albedo_color = Color(0.92, 0.90, 0.88)
			m.roughness = 0.42
			m.clearcoat_enabled = true
			m.clearcoat = 0.7
			m.clearcoat_roughness = 0.12
			m.rim_enabled = true
			m.rim = 0.25
			m.rim_tint = 0.6
			if name != "nacre":
				m.albedo_texture = load("res://assets/textures/coquille_%s.png" % name.right(1))
				m.albedo_color = Color(1.12, 1.10, 1.06)
				if name == "robe_5":
					m.clearcoat_enabled = false
					m.roughness = 0.8
		"bocal":
			# Verre mince plein de lumière de lucioles.
			m.albedo_color = Color(0.75, 0.95, 0.45, 0.30)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.05
			m.emission_enabled = true
			m.emission = Color(0.55, 0.85, 0.15)
			m.emission_energy_multiplier = 0.55
		"luciole":
			m.albedo_color = Color(0.9, 1.1, 0.4)
			m.emission_enabled = true
			m.emission = Color(0.95, 1.0, 0.30)
			m.emission_energy_multiplier = 3.2
		"vitre":
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color(0.05, 0.035, 0.02)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.52, 0.18)
			m.emission_energy_multiplier = 0.55
			m.roughness = 0.25
		"braise":
			m.albedo_color = Color(0.3, 0.06, 0.02)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.26, 0.04)
			m.emission_energy_multiplier = 5.0
		"eau":
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color(0.02, 0.025, 0.02)
			m.roughness = 0.04
		"terre_cuite":
			m.albedo_color = Color(0.9, 0.42, 0.22)
			m.roughness = 0.6
		"bete":
			m.roughness = 0.92
			m.metallic_specular = 0.25
		"lisse":
			m.roughness = 0.55
			m.backlight_enabled = true
			m.backlight = Color(0.05, 0.05, 0.03)
	_mats[key] = m
	return m


## Cire des morts-vivants : douce, un peu translucide ; UV.x dit combien la flamme l'éclaire par dedans.
## `tint` : celle des personnages, dont les sommets ne portent que l'ombre ; leur grain ne flotte pas.
static func wax(tint: Color = Color.WHITE) -> ShaderMaterial:
	var key: String = "cire" if tint == Color.WHITE else "cire" + tint.to_html()
	if _mats.has(key):
		return _mats[key]
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform vec3 tint = vec3(1.0);
uniform float grain = 1.0;
varying vec3 at;
varying float beat;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 4375.5); }
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = dot(MODEL_MATRIX[3].xyz, vec3(1.7, 0.3, 2.3));
	beat = 0.88 + 0.08 * sin(TIME * 5.3 + s) + 0.06 * sin(TIME * 11.7 + s * 2.1);
}
void fragment() {
	float n = grain < 0.5 ? 0.62 : noise(at * vec3(2.1, 0.9, 2.1)) * 0.6 + noise(at * 7.0) * 0.25 + noise(at * 23.0) * 0.15;
	vec3 c = COLOR.rgb * tint * (0.58 + 0.42 * n);
	ALBEDO = c;
	ROUGHNESS = 0.36 + 0.22 * n;
	SPECULAR = 0.42;
	BACKLIGHT = c * vec3(0.26, 0.17, 0.10);
	float g = clamp(UV.x, 0.0, 1.3) * beat;
	EMISSION = c * (mix(vec3(0.30, 0.16, 0.50), vec3(0.62, 0.70, 1.25), g) * g * g * 1.15);
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	if tint != Color.WHITE:
		m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		m.set_shader_parameter("grain", 0.0)
	_mats[key] = m
	return m


## Carreaux de Mille-Veilles : verre fumé, une flamme froide qui tremble derrière.
static func cold_pane() -> ShaderMaterial:
	if _mats.has("vitre_froide"):
		return _mats["vitre_froide"]
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform float lit = 0.8;
void fragment() {
	// Losanges sertis de plomb.
	vec2 u = vec2(UV.x * 1.5 + UV.y, UV.x * 1.5 - UV.y) * 2.6;
	vec2 cell = fract(u) - 0.5;
	float lead = smoothstep(0.50, 0.44, max(abs(cell.x), abs(cell.y)));
	float tone = 0.72 + 0.45 * fract(sin(dot(floor(u), vec2(12.9, 78.2))) * 437.5);
	float s = dot(MODEL_MATRIX[3].xyz, vec3(1.7, 0.3, 2.3));
	float beat = 0.9 + 0.07 * sin(TIME * 4.7 + s) + 0.05 * sin(TIME * 10.9 + s * 2.0);
	float g = pow(COLOR.r, 2.4) * beat * tone;
	vec3 c = mix(vec3(0.05, 0.04, 0.20), vec3(0.34, 0.42, 1.1), g) + vec3(0.55, 0.55, 0.45) * pow(g, 4.0);
	ALBEDO = vec3(0.02, 0.02, 0.035);
	ROUGHNESS = 0.15;
	EMISSION = c * lit * mix(0.06, 1.0, lead);
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	_mats["vitre_froide"] = m
	return m


## Flamme froide : une goutte qui ondule, blanche au cœur, bleue puis violette en haut. UV.y : hauteur dans la flamme ; UV.x : sa taille en mètres.
static func cold_flame() -> ShaderMaterial:
	if _mats.has("flamme"):
		return _mats["flamme"]
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, blend_add, depth_draw_never;
void vertex() {
	float s = dot(MODEL_MATRIX[3].xyz, vec3(1.7, 0.3, 2.3)) + dot(floor(VERTEX.xz * 1.5), vec2(2.1, 3.7)) * 0.0;
	float q = UV.y * UV.y * min(UV.x, 2.5) * 2.0;
	VERTEX.x += (sin(TIME * 4.1 + s - UV.y * 3.0) * 0.06 + sin(TIME * 9.3 + s) * 0.025) * q;
	VERTEX.z += sin(TIME * 5.2 + s * 1.3 - UV.y * 2.6) * 0.05 * q;
}
void fragment() {
	float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float y = UV.y;
	float core = smoothstep(0.35, 1.0, f) * smoothstep(0.02, 0.22, y) * (1.0 - smoothstep(0.35, 0.95, y));
	vec3 c = mix(vec3(0.10, 0.20, 1.0), vec3(0.50, 0.22, 1.0), smoothstep(0.25, 1.0, y));
	c = mix(c * 1.25, vec3(1.9, 2.0, 2.5), core);
	ALBEDO = c * (0.55 + 0.9 * f);
	ALPHA = clamp(pow(f, 1.3) * smoothstep(0.0, 0.08, y) * (1.0 - 0.55 * y), 0.0, 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	_mats["flamme"] = m
	return m


## Vitraux des loges du Grand Nautile : chacun éclaire de sa couleur (celle des sommets).
static func stained() -> ShaderMaterial:
	if _mats.has("loge"):
		return _mats["loge"]
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform float lit = 0.75;
void fragment() {
	vec3 c = COLOR.rgb;
	float ripple = 0.92 + 0.08 * sin(UV.x * 31.0 + sin(UV.y * 17.0) * 2.0);
	ALBEDO = c * 0.30 * ripple;
	ROUGHNESS = 0.12;
	EMISSION = c * c * lit * ripple;
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	_mats["loge"] = m
	return m


## Métal fondu : blanc de chaleur là où la couleur des sommets est claire, croûte sombre ailleurs, et qui bouge lentement.
static func molten() -> ShaderMaterial:
	if _mats.has("fonte"):
		return _mats["fonte"]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 at;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 4375.5); }
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 p = at * 2.2 + vec3(0.0, TIME * 1.1, TIME * 0.12);
	float n = noise(p) * 0.6 + noise(p * 2.7 + 5.0) * 0.4;
	float heat = clamp(COLOR.r * 1.55 + (n - 0.5) * 1.1, 0.0, 1.25);
	vec3 c = mix(vec3(0.05, 0.012, 0.006), vec3(1.0, 0.14, 0.015), smoothstep(0.12, 0.5, heat));
	c = mix(c, vec3(1.0, 0.52, 0.12), smoothstep(0.5, 0.95, heat));
	ALBEDO = vec3(0.04, 0.03, 0.03);
	ROUGHNESS = 0.6;
	EMISSION = c * (0.35 + 2.1 * heat * heat);
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	_mats["fonte"] = m
	return m


## Matière d'un objet scanné : ses propres textures, dépliées sur lui.
static func skin(name: String) -> StandardMaterial3D:
	if _mats.has(name):
		return _mats[name]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Mats.texture(name + "_couleur")
	m.normal_enabled = true
	m.normal_texture = Mats.texture(name + "_relief")
	m.roughness_texture = Mats.texture(name + "_orm")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = m.roughness_texture
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.ao_enabled = true
	m.ao_texture = m.roughness_texture
	_mats[name] = m
	return m


## Feuillage en cartes : lumière à travers les feuilles, teinte propre à chaque arbre, balancement au vent.
static func foliage(name: String) -> ShaderMaterial:
	if _mats.has(name):
		return _mats[name]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, alpha_to_coverage, diffuse_burley, specular_schlick_ggx;
uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float gain = 1.0;
varying vec3 tone;
varying vec3 puff;
""" + WIND + """
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * sway(w, 0.14 * UV2.x);
	// Normale en boule autour du houppier : le soleil éclaire l'arbre comme un volume, pas carte par carte.
	puff = (MODELVIEW_MATRIX * vec4(normalize(vec3(VERTEX.x, max(VERTEX.y - 3.0, 0.0) * 0.45, VERTEX.z) + vec3(0.0, 0.3, 0.0)), 0.0)).xyz;
	float id = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 437.5);
	tone = COLOR.rgb * mix(vec3(0.90, 1.0, 0.92), vec3(1.22, 1.02, 0.70), id * id);
}
void fragment() {
	// Images réduites plus fines au loin, et découpe adoucie sur la largeur d'un pixel : des feuilles, pas des taches.
	vec4 c = texture(leaf, UV, -1.0);
	float mip = max(0.0, 0.5 * log2(max(dot(dFdx(UV), dFdx(UV)), dot(dFdy(UV), dFdy(UV))) * 1048576.0));
	c.a *= 1.0 + mip * 0.10;
	ALBEDO = c.rgb * tone * tint * gain;
	// Une carte vue par la tranche s'efface : pas de traits dans le feuillage.
	vec3 plane = cross(dFdx(VERTEX), dFdy(VERTEX));
	float side = abs(dot(plane, normalize(VERTEX))) / max(length(plane), 1e-9);
	float a = c.a * smoothstep(0.05, 0.35, side);
	ALPHA = clamp((a - 0.45) / max(fwidth(a), 0.15) + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.25;
	ALPHA_ANTIALIASING_EDGE = 0.0;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(leaf, 0));
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(mix(NORMAL, normalize(puff), 0.25 + 0.5 * smoothstep(15.0, 60.0, -VERTEX.z)));
	ROUGHNESS = 0.62;
	SPECULAR = 0.25;
	BACKLIGHT = ALBEDO * vec3(1.1, 1.15, 0.5);
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("leaf", load("res://assets/textures/%s.png" % name))
	m.set_shader_parameter("relief", Mats.texture(name + "_relief"))
	if name.contains("chene"):
		m.set_shader_parameter("tint", Color(0.97, 1.0, 0.92))
	if name == "rameau_bruyere":
		m.set_shader_parameter("tint", Color(0.80, 0.84, 1.0))    # mauve : la lumière rasante la tirait au rouge
	m.set_shader_parameter("gain", {"rameau_chene_a": 1.0, "rameau_chene_b": 1.0}.get(name, 0.85))
	_mats[name] = m
	return m


## Accumulateur de triangles avec normales libres.
class Builder:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

	func vert(p: Vector3, normal: Vector3, color: Color, t: Vector2, bend: float = 0.0) -> int:
		v.append(p)
		n.append(normal)
		c.append(color)
		uv.append(t)
		uv2.append(Vector2(bend, 0))
		return v.size() - 1

	func quad(a: int, b: int, e: int, d: int) -> void:
		idx.append_array(PackedInt32Array([a, b, e, a, e, d]))

	func commit(mesh: ArrayMesh, material: Material) -> void:
		if v.is_empty():
			return
		var out: Array = []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = v
		out[Mesh.ARRAY_NORMAL] = n
		out[Mesh.ARRAY_COLOR] = c
		out[Mesh.ARRAY_TEX_UV] = uv
		out[Mesh.ARRAY_TEX_UV2] = uv2
		out[Mesh.ARRAY_INDEX] = idx
		var st := SurfaceTool.new()
		st.create_from_arrays(out)
		st.generate_tangents()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)


## Branche ou tronc : tube effilé le long d'une ligne brisée.
static func _limb(b: Builder, pts: Array[Vector3], r0: float, r1: float, sides: int = 7) -> void:
	var first: int = b.v.size()
	var length: float = 0.0
	for i in pts.size():
		var t: float = float(i) / (pts.size() - 1)
		var dir: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x: Vector3 = dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
		var z: Vector3 = dir.cross(x)
		if i > 0:
			length += pts[i].distance_to(pts[i - 1])
		var r: float = lerpf(r0, r1, t)
		for s in sides + 1:
			var a: float = TAU * s / sides
			var out: Vector3 = x * cos(a) + z * sin(a)
			b.vert(pts[i] + out * r, out, Color(0.9, 0.9, 0.9), Vector2(float(s) / sides * maxf(1.0, roundf(r0 * 5.0)), length * 0.8), t * 0.3 * float(r0 < 0.15))
	for i in pts.size() - 1:
		for s in sides:
			var q: int = first + i * (sides + 1) + s
			b.quad(q, q + sides + 1, q + sides + 2, q + 1)


## Une carte de feuillage, normale soufflée depuis le cœur du houppier : lumière douce et volume.
static func _card(b: Builder, at: Vector3, basis: Basis, size: Vector2, heart: Vector3, radius: float) -> void:
	var ids: Array[int] = []
	for o: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]:
		var p: Vector3 = at + basis * Vector3(o.x * size.x, o.y * size.y, 0)
		var out: Vector3 = (p - heart)
		var depth: float = clampf(out.length() / radius, 0.0, 1.0)
		var shade: float = lerpf(0.42, 1.08, depth * depth) * lerpf(0.72, 1.08, clampf(out.y / radius * 0.5 + 0.5, 0.0, 1.0))
		ids.append(b.vert(p, (out.normalized() + Vector3(0, 0.35, 0)).normalized(), Color(shade, shade, shade), Vector2(o.x + 0.5, 1.0 - o.y), 0.5 + o.y * 0.5))
	b.quad(ids[0], ids[3], ids[2], ids[1])


static func oak(rng: RandomNumberGenerator, height: float = 7.5) -> ArrayMesh:
	var bark := Builder.new()
	var leaf := Builder.new()
	var heart := Vector3(0, height * 0.66, 0)
	var radius: float = height * 0.42
	var trunk: Array[Vector3] = []
	var p := Vector3(0, -0.3, 0)
	for i in 7:
		trunk.append(p)
		p += Vector3(rng.randf_range(-0.14, 0.14), height * 0.085, rng.randf_range(-0.14, 0.14))
	_limb(bark, trunk, height * 0.045, height * 0.026, 10)
	var tips: Array[Vector3] = []
	var limbs: int = 8
	for i in limbs:
		var a: float = TAU * i / limbs + rng.randf_range(-0.3, 0.3)
		var from: Vector3 = trunk[rng.randi_range(3, 6)]
		var rise: float = rng.randf_range(0.15, 1.1)
		var line: Array[Vector3] = [from]
		var d := Vector3(cos(a), rise, sin(a)).normalized()
		var long: float = radius * rng.randf_range(0.75, 1.0)
		for k in 4:
			line.append(line[-1] + d * long * 0.25)
			d = (d + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.05, 0.3), rng.randf_range(-0.3, 0.3))).normalized()
			if k > 0:
				tips.append(line[-1])
		_limb(bark, line, height * 0.018, height * 0.005, 5)
	for k in 9:
		tips.append(heart + Vector3(rng.randfn(0, 0.35), rng.randf_range(0.1, 0.85), rng.randfn(0, 0.35)) * radius)
	for t in tips:
		for k in 7:
			var at: Vector3 = t + Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()) * radius * 0.17
			var out: Vector3 = (at - heart).normalized()
			var basis := Basis.looking_at(Vector3(rng.randfn(), rng.randfn() * 0.5, rng.randfn()).normalized(), (out + Vector3(0, 0.5, 0) + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.5).normalized())
			var s: float = radius * rng.randf_range(0.34, 0.5)
			_card(leaf, at - basis.y * s * 0.5, basis, Vector2(s, s), heart, radius * 1.15)
	var mesh := ArrayMesh.new()
	bark.commit(mesh, photo("ecorce", 1.0, Color(0.85, 0.8, 0.75)))
	leaf.commit(mesh, leaves("feuillage_chene"))
	return mesh


static func fir(rng: RandomNumberGenerator, height: float = 10.0) -> ArrayMesh:
	var bark := Builder.new()
	var leaf := Builder.new()
	var trunk: Array[Vector3] = [Vector3(0, -0.3, 0), Vector3(0, height * 0.5, 0), Vector3(0, height * 0.97, 0)]
	_limb(bark, trunk, height * 0.022, 0.02, 7)
	var rows: int = 17
	for i in rows:
		var t: float = float(i) / (rows - 1)
		var y: float = height * lerpf(0.10, 0.95, t)
		var long: float = height * 0.25 * pow(1.0 - t, 0.85) + 0.25
		var count: int = 8 if t < 0.6 else 6
		for k in count:
			var a: float = TAU * k / count + i * 0.7 + rng.randf_range(-0.2, 0.2)
			var out := Vector3(cos(a), 0, sin(a))
			var droop: float = lerpf(-0.42, 0.25, t) + rng.randf_range(-0.1, 0.1)
			var dir: Vector3 = (out + Vector3(0, droop, 0)).normalized()
			var side: Vector3 = Vector3.UP.cross(out)
			var l: float = long * rng.randf_range(0.85, 1.12)
			# Deux pans en toit : la branche a du volume vue de côté.
			for roll: float in [-0.45, 0.45]:
				var flat: Vector3 = side.rotated(dir, roll)
				_card(leaf, Vector3(0, y, 0), Basis(flat, dir, flat.cross(dir)), Vector2(l * 0.85, l), Vector3(0, y - long * 0.45, 0), long * 1.1)
	var mesh := ArrayMesh.new()
	bark.commit(mesh, photo("ecorce", 1.0, Color(0.7, 0.62, 0.55)))
	leaf.commit(mesh, leaves("feuillage_sapin"))
	return mesh


static func bush(rng: RandomNumberGenerator) -> ArrayMesh:
	var leaf := Builder.new()
	for k in 34:
		var a: float = rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * rng.randf() * 0.65 + Vector3(0, rng.randf() * 0.5 - 0.1, 0)
		var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randfn() * 0.35)
		_card(leaf, at, basis, Vector2(0.95, 0.95) * rng.randf_range(0.7, 1.1), Vector3(0, 0.2, 0), 1.1)
	var mesh := ArrayMesh.new()
	leaf.commit(mesh, leaves("feuillage_chene"))
	return mesh


static func rock(rng: RandomNumberGenerator) -> ArrayMesh:
	var s := SphereMesh.new()
	s.radial_segments = 20
	s.rings = 12
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.9
	var a: Array = s.get_mesh_arrays()
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray()
	var cuts: Array[Vector3] = []
	for i in 7:
		cuts.append(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized())
	for i in vs.size():
		var d: Vector3 = vs[i].normalized()
		var r: float = 1.0
		for c in cuts:
			r = minf(r, 0.72 / maxf(d.dot(c), 0.05))
		vs[i] = d * r * (0.5 + 0.12 * noise.get_noise_3dv(d * 2.0)) * Vector3(1.2, 0.8, 1.0)
		cols.append(Color.WHITE * clampf(0.75 + vs[i].y, 0.35, 1.0))
	a[Mesh.ARRAY_VERTEX] = vs
	a[Mesh.ARRAY_COLOR] = cols
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	st.generate_normals()
	st.generate_tangents()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, photo("roche", 1.6, Color(0.95, 0.95, 0.92), true))
	return mesh


## Lierre sur un pan de mur : seules restent les feuilles qui ont de la pierre derrière elles.
static func climb(ruin: MeshInstance3D, kind: String, x: float, other_side: bool) -> void:
	const CELL := 0.22
	var side: float = -1.0 if other_side else 1.0
	var stone: Dictionary = {}
	var face: float = 0.0
	for s in ruin.mesh.get_surface_count():
		for v: Vector3 in ruin.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var cell := Vector2i(floori(v.x * side / CELL), floori(v.y / CELL))
			stone[cell] = maxf(stone.get(cell, -9.0), v.z * side)
	var ivy: Mesh = model(kind)
	var out: Array = ivy.surface_get_arrays(0)
	var v: PackedVector3Array = out[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = out[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for q in range(0, idx.size(), 6):
		var mid: Vector3 = (v[idx[q]] + v[idx[q + 2]]) * 0.5
		var cell := Vector2i(floori((mid.x + x) / CELL), floori(mid.y / CELL))
		if stone.has(cell) and stone.has(cell + Vector2i.UP * -1) or (stone.has(cell) and mid.y < 0.5):
			kept.append_array(idx.slice(q, q + 6))
			face = maxf(face, minf(stone[cell], 0.45))
	if kept.is_empty():
		return
	out[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	mesh.surface_set_material(0, ivy.surface_get_material(0))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = Vector3(x * side, 0.0, (face - 0.04) * side)
	node.rotation.y = PI if other_side else 0.0
	ruin.add_child(node)


## Galet roulé : sphère aplatie et cabossée.
static func pebble(rng: RandomNumberGenerator) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 14
	ball.rings = 7
	var arrays: Array = ball.get_mesh_arrays()
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var ph := Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
	var squash := Vector3(1.0, rng.randf_range(0.42, 0.60), rng.randf_range(0.65, 0.9))
	for i in v.size():
		var d: Vector3 = v[i]
		v[i] = d * (1.0 + 0.10 * sin(d.x * 2.6 + ph.x) + 0.08 * sin(d.z * 3.1 + ph.y) + 0.05 * sin(d.y * 4.0 + d.x * 3.0 + ph.z)) * squash
		n[i] = (d / squash).normalized()
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, photo("granit", 0.9, Color(0.78, 0.74, 0.68), true))
	return mesh


## Touffe d'herbe : brins courbés en vraie géométrie.
static func tuft(rng: RandomNumberGenerator, blades: int, spread: float, thick: float = 1.0) -> ArrayMesh:
	var b := Builder.new()
	for i in blades:
		var a: float = rng.randf() * TAU
		var root := Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * spread
		var face: float = rng.randf() * TAU
		var side := Vector3(cos(face), 0, sin(face))
		# La touffe est ensuite écrasée en hauteur : pencher peu ici, c'est déjà retomber beaucoup dans le pré.
		var lean: Vector3 = side.cross(Vector3.UP) * (rng.randf_range(0.03, 0.22) if rng.randf() < 0.8 else rng.randf_range(0.25, 0.5))
		var h: float = rng.randf_range(0.35, 1.0)
		var w: float = lerpf(0.0042, 0.0105, pow(rng.randf(), 1.6)) * thick
		var dry: float = rng.randf()
		var ids: Array[int] = []
		for t: float in [0.0, 0.45, 0.8]:
			var p: Vector3 = root + Vector3(0, h * t, 0) + lean * h * t * t
			for s: float in [-1.0, 1.0]:
				ids.append(b.vert(p + side * w * s * (1.0 - t * 0.55), (Vector3.UP * 1.4 + side * s * 0.35 + lean * 0.3).normalized(), Color(dry, t, 0), Vector2(s, t), t * t))
		var tip: int = b.vert(root + Vector3(0, h * 0.97, 0) + lean * h, Vector3.UP, Color(dry, 1, 0), Vector2(0, 1), 1.0)
		for q: int in [0, 2]:
			b.idx.append_array(PackedInt32Array([ids[q], ids[q + 1], ids[q + 3], ids[q], ids[q + 3], ids[q + 2]]))
		b.idx.append_array(PackedInt32Array([ids[4], ids[5], tip]))
	var mesh := ArrayMesh.new()
	b.commit(mesh, grass_material())
	return mesh


## Petite plante à larges feuilles, au ras du sol : rosette dans le pré, tige feuillue sous les arbres.
static func herb(rng: RandomNumberGenerator, leaves_: int, tall: float) -> ArrayMesh:
	var b := Builder.new()
	for i in leaves_:
		var a: float = i * 2.4 + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var k: float = float(i) / leaves_
		var foot := Vector3(0, tall * (0.25 + 0.75 * k), 0) + out * 0.02
		var long: float = rng.randf_range(0.075, 0.125) * (1.15 - 0.45 * k)
		var up: float = lerpf(0.15, 0.75, k)
		var tone: float = rng.randf() * 0.5
		var spine: Array[int] = []
		var rims: Array[int] = []
		for t: float in [0.0, 0.35, 0.72, 1.0]:
			var p: Vector3 = foot + out * long * t + Vector3(0, long * (up * t - 0.55 * t * t), 0)
			var wide: float = long * 0.34 * [0.12, 0.95, 0.72, 0.0][spine.size()]
			var shade_: float = 0.35 + 0.35 * k + 0.25 * t
			spine.append(b.vert(p, (Vector3.UP + out * 0.2).normalized(), Color(tone, shade_, 0), Vector2(0, t), t * 0.3))
			for s: float in [-1.0, 1.0]:
				rims.append(b.vert(p + side * s * wide + Vector3(0, wide * 0.35, 0), (Vector3.UP - side * s * 0.45).normalized(), Color(tone, shade_, 0), Vector2(s, t), t * 0.3))
		for q in 3:
			b.quad(rims[q * 2], spine[q], spine[q + 1], rims[q * 2 + 2])
			b.quad(spine[q], rims[q * 2 + 1], rims[q * 2 + 3], spine[q + 1])
	var mesh := ArrayMesh.new()
	b.commit(mesh, grass_material())
	return mesh


## Pied de culture, un mètre de haut : tiges fines, avec un épi au bout pour le blé.
static func crop(rng: RandomNumberGenerator, low: Color, high: Color, ear: bool) -> ArrayMesh:
	var b := Builder.new()
	for i in 7:
		var root := Vector3(rng.randf_range(-0.34, 0.34), 0, rng.randf_range(-0.34, 0.34))
		var a: float = rng.randf() * TAU
		var side := Vector3(cos(a), 0, sin(a))
		var top: Vector3 = root + side.cross(Vector3.UP) * rng.randf_range(0.05, 0.35) + Vector3(0, rng.randf_range(0.75, 1.0), 0)
		var tone: float = rng.randf_range(0.8, 1.2)
		var steps: Array = [[0.0, 0.035, 0.0], [0.62, 0.030, 0.6], [0.72, 0.085, 1.0], [1.0, 0.02, 1.15]] if ear else [[0.0, 0.05, 0.0], [0.5, 0.11, 0.6], [1.0, 0.01, 1.0]]
		var q: Array[int] = []
		for s: Array in steps:
			for e: float in [-1.0, 1.0]:
				q.append(b.vert(root.lerp(top, s[0]) + side * e * float(s[1]), (Vector3.UP * 1.3 + side * e * 0.5).normalized(), (low.lerp(high, minf(1.0, s[2])) * tone * maxf(1.0, s[2])).clamp(), Vector2.ZERO))
		for k in steps.size() - 1:
			b.quad(q[k * 2], q[k * 2 + 1], q[k * 2 + 3], q[k * 2 + 2])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.85
	m.backlight_enabled = true
	m.backlight = high * 0.4
	var mesh := ArrayMesh.new()
	b.commit(mesh, m)
	return mesh


## Petite plante fleurie : tiges fines, corolles de quelques pétales.
static func flower(rng: RandomNumberGenerator, color: Color) -> ArrayMesh:
	var b := Builder.new()
	for i in 3:
		var root := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
		var top: Vector3 = root + Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(0.26, 0.42), rng.randf_range(-0.08, 0.08))
		var green := Color(0.10, 0.16, 0.05)
		var q: Array[int] = []
		for p: Vector3 in [root, top]:
			for s: float in [-0.0022, 0.0022]:
				q.append(b.vert(p + Vector3(s, 0, s), Vector3.UP, green, Vector2.ZERO))
		b.quad(q[0], q[1], q[3], q[2])
		for k in 6:
			var a: float = TAU * k / 6.0
			var d := Vector3(cos(a), 0.35, sin(a)) * 0.040
			var e := Vector3(-sin(a), 0, cos(a)) * 0.019
			var c0: int = b.vert(top, Vector3.UP, color.darkened(0.45), Vector2.ZERO)
			var c1: int = b.vert(top + d + e, Vector3.UP, color, Vector2.ZERO)
			var c2: int = b.vert(top + d - e, Vector3.UP, color, Vector2.ZERO)
			b.idx.append_array(PackedInt32Array([c0, c1, c2]))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.8
	m.backlight_enabled = true
	m.backlight = Color(0.3, 0.3, 0.2)
	var mesh := ArrayMesh.new()
	b.commit(mesh, m)
	return mesh


static func grass_material() -> ShaderMaterial:
	if _mats.has("grass"):
		return _mats["grass"]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 tone;
varying float high;
uniform float dry_add = 0.0;
uniform float wet = 0.0;
uniform sampler2D trample : hint_default_black, filter_linear, repeat_disable;
""" + WIND + """
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float patch = sin(w.x * 0.21 + sin(w.z * 0.13) * 2.0) * sin(w.z * 0.17 + 1.3) * 0.5 + 0.5;
	high = COLOR.g;
	vec3 fresh = mix(vec3(0.050, 0.090, 0.032), vec3(0.112, 0.172, 0.062), COLOR.g);
	vec3 dry = mix(vec3(0.092, 0.086, 0.046), vec3(0.275, 0.248, 0.140), COLOR.g);
	// Trois essences qui se partagent le pré : herbe grasse et sombre, herbe claire, graminées blondes.
	float drift = sin(w.x * 0.083 + sin(w.z * 0.061 + 0.7) * 2.3) * sin(w.z * 0.071 + sin(w.x * 0.047) * 1.9);
	fresh *= mix(vec3(0.62, 0.78, 0.80), vec3(1.30, 1.16, 0.80), smoothstep(-0.55, 0.55, drift + (patch - 0.5) * 0.6));
	tone = mix(fresh, dry, smoothstep(0.58, 1.02, COLOR.r * 0.58 + patch * 0.42 + drift * 0.16 + dry_add));
	vec2 worn = textureLod(trample, w.xz / 160.0 + 0.5, 0.0).rg;
	float flat_ = worn.r;
	VERTEX.xz *= 1.0 + flat_ * 0.35;
	VERTEX.y *= (1.0 - flat_ * 0.72) * (1.0 - 0.9 * smoothstep(0.25, 0.9, worn.g + (fract(w.x * 3.7 + w.z * 5.3) - 0.5) * 0.5));
	tone = mix(tone, tone * vec3(0.8, 0.74, 0.62), flat_);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * sway(w, 0.13 * UV2.x * (1.0 - flat_));
}
void fragment() {
	// Pli au milieu du brin, pied jauni dans l'ombre de la touffe.
	float fold = 1.0 - 0.30 * (1.0 - smoothstep(0.0, 0.35, abs(UV.x)));
	ALBEDO = mix(tone * vec3(0.95, 0.80, 0.60), tone, smoothstep(0.0, 0.5, high)) * fold * mix(0.5, 1.12, high) * mix(vec3(1.0), vec3(0.66, 0.60, 0.56), wet);
	ROUGHNESS = mix(0.75, 0.5, wet);
	SPECULAR = 0.14;
	BACKLIGHT = tone * 0.7;
	AO = mix(0.4, 1.0, high);
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	_mats["grass"] = m
	return m
