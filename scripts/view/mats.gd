class_name Mats
extends RefCounted
## Matières réalistes (textures photo CC0, voir CREDITS.md). Les UV des modèles sont en mètres.

static var _cache: Dictionary = {}

## nom : [texture, taille du motif en mètres, teinte, métal, rugosité, force du relief]
const TABLE: Dictionary = {
	"steel": ["acier", 0.5, Color(0.80, 0.82, 0.85), 1.0, 1.25, 0.5],
	"iron": ["fer", 0.5, Color(1.25, 1.2, 1.2), 0.9, 1.1, 0.8],
	"cuivre": ["laiton", 0.3, Color(0.66, 0.42, 0.31), 1.0, 1.1, 0.5],
	"brass": ["laiton", 0.3, Color(0.72, 0.62, 0.48), 1.0, 1.1, 0.5],
	"mail": ["mailles", 0.118, Color(0.8, 0.82, 0.86), 0.8, 1.0, 1.0],
	"leather": ["cuir", 0.35, Color(0.50, 0.38, 0.30), 0.0, 1.5, 1.0],
	"leather_dark": ["cuir", 0.35, Color(0.24, 0.19, 0.17), 0.0, 1.5, 1.0],
	"cloth": ["lin", 0.20, Color(1, 1, 1), 0.0, 1.0, 1.0],
	"cloth2": ["lin", 0.20, Color(1, 1, 1), 0.0, 1.0, 1.0],
	"skin": ["peau", 0.30, Color("c2947d"), 0.0, 1.0, 0.5],
	"soft_skin": ["peau", 0.30, Color("c2947d"), 0.0, 0.95, 0.28],   # femmes et enfants
	"orc_skin": ["peau", 0.30, Color("66703f"), 0.0, 1.0, 0.9],
	"embroidery": ["lin", 0.20, Color("a98a48"), 0.0, 1.0, 1.0],
	"wood_dark": ["bois", 0.5, Color(0.40, 0.32, 0.25), 0.0, 1.3, 1.0],
	"wood": ["bois", 0.6, Color(0.85, 0.78, 0.7), 0.0, 1.0, 1.0],
	"blade": ["acier", 0.6, Color(0.95, 0.96, 1.0), 1.0, 0.75, 0.25],
	"blade_dark": ["fer", 0.5, Color(1.25, 1.22, 1.2), 1.0, 0.8, 0.5],
	"linen": ["lin", 0.20, Color(1.02, 0.92, 0.74), 0.0, 1.0, 1.0],
	# Elfes : métal vert pâle, cuir teint, feuilles cousues, bois clair.
	"jade": ["acier", 0.5, Color(0.72, 0.93, 0.83), 1.0, 0.9, 0.35],
	"leather_leaf": ["cuir", 0.35, Color(0.30, 0.38, 0.26), 0.0, 1.4, 1.0],
	"leaf": ["cuir", 0.5, Color(0.34, 0.43, 0.25), 0.0, 1.2, 0.8],
	"wood_pale": ["bois", 0.5, Color(1.25, 1.2, 1.1), 0.0, 0.9, 0.6],
	"bronze": ["acier", 0.5, Color(0.80, 0.49, 0.27), 1.0, 1.0, 0.45],
	# Morts-vivants : vieil os, peau séchée, fer de fosse, linceul.
	"old_bone": ["torchis", 0.45, Color(0.74, 0.665, 0.53), 0.0, 0.9, 0.75],
	"dry": ["peau", 0.22, Color("3d2f26"), 0.0, 1.6, 0.8],
	"rust": ["fer", 0.45, Color(0.92, 0.70, 0.58), 0.55, 1.6, 1.3],
	"mail_rust": ["mailles", 0.16, Color(0.72, 0.52, 0.42), 0.8, 1.2, 1.1],
	"shroud": ["lin", 0.20, Color(0.86, 0.80, 0.68), 0.0, 1.0, 1.0],
	# Trolls : peau de pierre, écorce, corde, bois flotté.
	"troll_skin": ["peau", 0.34, Color("6f6c78"), 0.0, 1.5, 0.95],
	"ecorce": ["bois", 0.7, Color(1.15, 1.08, 0.98), 0.0, 1.5, 1.2],
	"rope": ["lin", 0.09, Color(0.60, 0.44, 0.27), 0.0, 1.0, 1.0],
	"galet": ["granit", 0.30, Color(0.43, 0.48, 0.46), 0.0, 1.2, 1.1],
	"bordage": ["bois", 0.6, Color(0.60, 0.16, 0.10), 0.0, 1.2, 1.0],
	"bordage_ocre": ["bois", 0.6, Color(0.74, 0.50, 0.20), 0.0, 1.2, 1.0],
	"derive": ["bois", 0.6, Color(0.72, 0.70, 0.66), 0.0, 1.4, 1.1],
	"padding": ["lin", 0.20, Color(0.58, 0.54, 0.46), 0.0, 1.0, 1.0],
}


static func texture(name: String) -> Texture2D:
	return load("res://assets/textures/%s.jpg" % name)


## Variantes d'un soldat à l'autre : teint, cheveux, drap délavé, métal plus ou moins terni.
const SKINS: Array[Color] = [Color("c2947d"), Color("bb8d77"), Color("cfa58e"), Color("936d57")]
const ORC_SKINS: Array[Color] = [Color("5f6c3e"), Color("4f6340"), Color("6f7040"), Color("4b5f48")]
const HAIRS: Array[Color] = [Color("3a2618"), Color("15100c"), Color("9a7440"), Color("6a4a30")]
## Elfes : argent, blond de lune, cuivre, nuit.
const ELF_HAIRS: Array[Color] = [Color("cfc9b8"), Color("c2a66a"), Color("8a4a26"), Color("2a2630")]
## Nains : roux, brun, noir de charbon, cendre.
const DWARF_HAIRS: Array[Color] = [Color("8f3d16"), Color("4a2a17"), Color("1b1512"), Color("7d6a55")]
## Gnomes : paille, menthe, lilas, corail.
const GNOME_HAIRS: Array[Color] = [Color("c9ab62"), Color("7aa892"), Color("9482b0"), Color("c0785f")]
## Hommes-taureaux : roux, noir fumé, crème, brun brûlé. La mèche claire va avec.
const HIDES: Array[Color] = [Color("7d3a16"), Color("231a17"), Color("b08a5c"), Color("4c2a18")]
const HIDES_PALE: Array[Color] = [Color("b0602a"), Color("4a3526"), Color("d2b387"), Color("80502c")]
## Trolls : ardoise mauve, granit vert-de-gris, tourbe, craie bleue.
const TROLL_SKINS: Array[Color] = [Color("706a7c"), Color("66716a"), Color("6a5a50"), Color("7c8490")]
const MOSSES: Array[Color] = [Color("5d6a24"), Color("7a7a2c"), Color("3f5a2e"), Color("8a6a2a")]
const FADE: Array[float] = [0.0, 0.12, -0.14, -0.06]
const WORN: Array[float] = [1.0, 1.25, 1.1, 1.45]


static func get_mat(name: String, tint: Color = Color.WHITE, variant: int = 0, atlas: String = "") -> Material:
	var varies: bool = name.begins_with("cloth") or name.begins_with("leather") or name in ["skin", "soft_skin", "orc_skin", "hair", "hair_elfe", "hair_nain", "hair_gnome", "steel", "iron", "pelage", "pelage_clair", "mufle", "troll_skin", "mousse", "mousse_claire", "jonc"]
	var v: int = variant % 4 if varies else 0
	var key: String = name + (tint.to_html() if name.begins_with("cloth") else "") + str(v) + atlas
	if not _cache.has(key):
		_cache[key] = _worn(name, tint, v, atlas) if TABLE.has(name) else _plain(name, v)
	return _cache[key]


const HAIR_CODE: String = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D stain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint;
uniform vec4 grain = vec4(5.0, 0.5, 23.0, 1.1);
uniform vec2 depth = vec2(0.28, 1.45);
global uniform float rain;
void fragment() {
	// Mèches : le grain étiré de la racine à la pointe.
	float lock = texture(stain, UV * grain.xy).r;
	float strand = texture(stain, UV * grain.zw + vec2(0.0, 0.3)).r;
	float v = smoothstep(0.25, 0.75, lock * 0.45 + strand * 0.55);
	ALBEDO = tint * mix(depth.x, depth.y, v) * COLOR.r * (1.0 - 0.35 * rain);
	ROUGHNESS = mix(0.75, 0.48, v) * (1.0 - 0.4 * rain);
	SPECULAR = 0.35;
	AO = mix(0.5, 1.0, v) * COLOR.r;
	AO_LIGHT_AFFECT = 0.4;
}"""
static var _hair_shader: Shader


static func _hair(color: Color) -> ShaderMaterial:
	if _hair_shader == null:
		_hair_shader = Shader.new()
		_hair_shader.code = HAIR_CODE
	var m := ShaderMaterial.new()
	m.shader = _hair_shader
	var c: Color = color.srgb_to_linear()
	m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("stain", texture("boue_hauteur"))
	return m


static func _plain(name: String, v: int) -> Material:
	if name.begins_with("hair"):
		return _hair(Color("8d8880") if name == "hair_grey" else (ELF_HAIRS[v] if name == "hair_elfe" else DWARF_HAIRS[v] if name == "hair_nain" else GNOME_HAIRS[v] if name == "hair_gnome" else HAIRS[v]))
	if name.begins_with("pelage"):
		var hide: ShaderMaterial = _hair(HIDES_PALE[v] if name == "pelage_clair" else HIDES[v])
		hide.set_shader_parameter("grain", Vector4(7.0, 2.2, 46.0, 5.5))
		hide.set_shader_parameter("depth", Vector2(0.48, 1.28))
		return hide
	if name in ["mousse", "mousse_claire", "jonc"]:
		var green: Color = MOSSES[v].lightened(0.18) if name == "mousse_claire" else Color("9c8550").lerp(MOSSES[v], 0.3) if name == "jonc" else MOSSES[v]
		var tuft: ShaderMaterial = _hair(green)
		tuft.set_shader_parameter("grain", Vector4(6.0, 1.4, 34.0, 3.5))
		tuft.set_shader_parameter("depth", Vector2(0.40, 1.35))
		return tuft
	if name == "frise":
		# La même peinture que les jarres, moins claire : près du corps, le blanc brûlait au soleil.
		var paint: StandardMaterial3D = Nature.matter("frise").duplicate()
		paint.albedo_color = Color(0.80, 0.77, 0.72)
		return paint
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	if name.begins_with("emblem_"):
		m.albedo_texture = load("res://assets/textures/embleme_%s.png" % name.trim_prefix("emblem_"))
		m.albedo_color = Color("b08c40")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		m.roughness = 0.85
		m.metallic = 0.1
		return m
	match name:
		"cire":
			return Nature.wax(Color(0.66, 0.545, 0.37))
		"cire_rouge":
			return Nature.wax(Color(0.30, 0.022, 0.025))
		"flamme":
			return Nature.cold_flame()
		"cold":
			# Le regard des morts-vivants.
			m.albedo_color = Color(0.05, 0.10, 0.5)
			m.emission_enabled = true
			m.emission = Color(0.16, 0.42, 1.0)
			m.emission_energy_multiplier = 1.9
		"dark":
			m.albedo_color = Color("0a0a0c")
			m.roughness = 1.0
		"ember":
			m.albedo_color = Color(0.3, 0.1, 0.03)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.42, 0.10)
			m.emission_energy_multiplier = 3.0
		"shell", "shell_b", "nacre":
			# Coquille polie, rayée comme les maisons de Tournecoque.
			if name != "nacre":
				m.albedo_texture = load("res://assets/textures/coquille_%d.png" % (0 if name == "shell" else 1))
			m.albedo_color = Color(0.66, 0.57, 0.49) if name == "nacre" else Color(0.74, 0.71, 0.68)
			m.roughness = 0.4
			m.clearcoat_enabled = true
			m.clearcoat = 0.7
			m.clearcoat_roughness = 0.15
		"firefly":
			m.albedo_color = Color(0.9, 1.0, 0.4)
			m.emission_enabled = true
			m.emission = Color(0.9, 1.0, 0.3)
			m.emission_energy_multiplier = 2.5
		"glaze", "glaze_noir", "glaze_ocre", "clay":
			# Terre vernissée de Hautes-Jarres.
			m.albedo_color = {"glaze": Color(0.035, 0.30, 0.31), "glaze_noir": Color(0.03, 0.025, 0.03), "glaze_ocre": Color(0.62, 0.34, 0.08), "clay": Color(0.52, 0.22, 0.11)}[name]
			m.roughness = 0.75 if name == "clay" else 0.3
			if name != "clay":
				m.clearcoat_enabled = true
				m.clearcoat = 0.8
				m.clearcoat_roughness = 0.12
		"amanite", "champi", "champi_bleu":
			m.albedo_color = {"amanite": Color(0.56, 0.085, 0.025), "champi": Color(0.72, 0.64, 0.50), "champi_bleu": Color(0.05, 0.22, 0.34)}[name]
			m.roughness = 0.7 if name == "champi" else 0.34
			if name == "champi_bleu":
				m.emission_enabled = true
				m.emission = Color(0.05, 0.45, 0.62)
				m.emission_energy_multiplier = 0.55
		"email_bleu":
			m.albedo_color = Color(0.02, 0.10, 0.42)
			m.roughness = 0.12
			m.emission_enabled = true
			m.emission = Color(0.02, 0.10, 0.45)
			m.emission_energy_multiplier = 0.35
		"ongle":
			m.albedo_color = Color("3a3a42")
			m.roughness = 0.4
		"mufle":
			m.albedo_color = [Color("6b463c"), Color("2b2322"), Color("a5766a"), Color("4a3029")][v]
			m.roughness = 0.34
		"corne":
			m.albedo_color = Color("b9a47c")
			m.roughness = 0.38
		"sabot":
			m.albedo_color = Color("2e241e")
			m.roughness = 0.45
		"eye_bull":
			m.albedo_color = Color(0.030, 0.014, 0.008)
			m.roughness = 0.06
			m.clearcoat_enabled = true
		"bone":
			m.albedo_color = Color("d8caa4")
			m.roughness = 0.45
		"tooth":
			m.albedo_color = Color("b39f6c")
			m.roughness = 0.35
		"tusk":
			m.albedo_color = Color("a8935f")
			m.roughness = 0.38
		"eye", "eye_orc", "eye_troll":
			return _eye(v, name != "eye", name == "eye_troll")
		_:
			m.albedo_color = Color.MAGENTA
	return m


const IRISES: Array[Color] = [Color("5a3a1c"), Color("4a5c66"), Color("3a2412"), Color("5c5a2c")]


## Oeil : blanc veiné, iris strié cerné de sombre, pupille. UV = globe vu de face.
static func _eye(variant: int, orc: bool, troll: bool = false) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform vec3 iris : source_color;
uniform vec3 lid : source_color;
instance uniform float seed = 0.0;      // chacun cligne à son heure
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float a = atan(p.y, p.x);
	float ray = 0.5 + 0.25 * sin(a * 23.0) + 0.25 * sin(a * 41.0 + 1.7);
	float soft = max(fwidth(d), 0.02);
	vec3 white = mix(vec3(0.62, 0.57, 0.52), vec3(0.50, 0.30, 0.26), smoothstep(0.55, 1.0, d));
	vec3 ring = iris * mix(0.65, 1.7, ray * smoothstep(0.50, 0.20, d)) * (1.0 - 0.7 * smoothstep(0.38, 0.50, d));
	vec3 c = mix(ring, white, smoothstep(0.50 - soft, 0.50 + soft, d));
	c = mix(vec3(0.004), c, smoothstep(0.19 - soft, 0.19 + soft, d));
	// Clignement : la paupière tombe en un dixième de seconde, toutes les trois à cinq secondes.
	float t = fract(TIME / 3.7 + seed) * 3.7 + 0.4 * sin(floor(TIME / 3.7 + seed) * 7.0);
	float shut = smoothstep(0.0, 0.07, t - 1.0) * (1.0 - smoothstep(0.12, 0.24, t - 1.0));
	float skin = step(1.0 - 1.9 * shut, p.y + 0.15);
	ALBEDO = mix(c * COLOR.rgb, lid * (0.75 + 0.25 * COLOR.r), skin);
	ROUGHNESS = mix(0.12, 0.6, skin);
	SPECULAR = 0.55;
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("iris", Color("a8741a") if orc else IRISES[variant % IRISES.size()])
	m.set_shader_parameter("lid", Color("5f6a48") if orc else SKINS[variant % SKINS.size()].darkened(0.12))
	if troll:
		m.set_shader_parameter("iris", Color("e8a81e"))
		m.set_shader_parameter("lid", Color("5e5a66"))
	return m


## Matière usée : photo, puis boue en bas du corps, crasse dans les creux, arêtes polies, et sang (variable d'instance `gore`).
## UV2, écrit par tools/charkit.py : hauteur au repos / 2,5 m, et arête (1) ou creux (0).
static var _worn_shader: Dictionary = {}

const WORN_CODE: String = """
shader_type spatial;
render_mode CULL;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stain : filter_linear_mipmap, repeat_enable;
uniform vec3 tint;
uniform float metal;
uniform float rough;
uniform float depth;
uniform float tile;
uniform int kind;      // 0 métal, 1 tissu, 2 cuir, 3 peau
uniform float age = 1.0;
uniform vec3 beard = vec3(0.04, 0.02, 0.01);
uniform vec3 grey = vec3(0.21, 0.20, 0.185);
uniform sampler2D hairs : filter_linear_mipmap_anisotropic, repeat_enable;   // barbe, sourcils, racine des cheveux
uniform sampler2D blood : filter_linear_mipmap_anisotropic, repeat_enable;   // lèvres, rougeurs, cernes
global uniform float rain;
instance uniform float gore = 0.0;
instance uniform float mire = 0.0;      // boue ramassée en courant, de 0 à 1
instance uniform float soak = 0.0;      // hauteur trempée, même échelle que UV2.x
#ifdef CISELE
uniform sampler2D carve : hint_normal, filter_linear_mipmap_anisotropic;      // relief fin, propre au personnage (tools/ciselure.py)
uniform sampler2D traits : filter_linear_mipmap_anisotropic;                    // creux, arête, or, crasse
varying vec2 atlas;
void vertex() { atlas = CUSTOM0.xy; }
#endif

void fragment() {
	vec2 uv = UV * tile;
	vec3 o = texture(orm, uv).rgb;
	vec3 col = texture(tex, uv).rgb * tint;
	float ao = COLOR.r;
	// Taches larges et fines, en mètres.
	float big = texture(stain, UV * 0.9 + 0.37).r;
	float fine = texture(stain, UV * 4.3).r;
	float edge = smoothstep(0.58, 0.86, UV2.y + (fine - 0.5) * 0.35);
#ifdef CISELE
	vec4 cut_ = texture(traits, atlas).rgab;
	ao *= cut_.r;
	edge = clamp(edge * 0.35 + (cut_.g - 0.5) * 1.5, -0.3, 1.0);
	if (kind == 0) col *= 0.80;
#endif
	float hollow = clamp(1.0 - ao, 0.0, 1.0);
	float r = o.g * rough;
	float me = metal * mix(1.0, o.b, step(0.001, metal));
	float mud = 0.0;
	if (kind != 3) mud = smoothstep(0.24 + mire * 0.20, mire * 0.10, UV2.x + (big - 0.5) * 0.30 + (fine - 0.5) * 0.22) * (0.55 + mire * 0.30);
	if (kind == 0) {
		// Le métal se ternit dans les creux et brille sur les arêtes frottées.
		float dull = clamp(hollow * 1.1 + smoothstep(0.50, 0.68, big * 0.6 + fine * 0.4) * 0.45, 0.0, 0.85) * age;
		col *= mix(vec3(1.0), vec3(0.42, 0.36, 0.30), dull);
		r = clamp(r + dull * 0.28 - edge * 0.16, 0.12, 1.0);
		col *= 1.0 + edge * 0.35;
		me *= 1.0 - dull * 0.25;
	} else if (kind == 1) {
		// Tissu : délavé sur les plis saillants, sombre dans les creux, bords effrangés.
		float lum = dot(col, vec3(0.3, 0.6, 0.1));
		col = mix(col, vec3(lum) * vec3(1.06, 1.0, 0.92), 0.34 + 0.24 * smoothstep(0.42, 0.62, big));
		col *= 0.78 + 0.42 * fine;
		col *= mix(1.0, 1.35, edge * 0.5) * mix(1.0, 0.70, hollow);
		// Les étoffes sombres gardent leur couleur à contre-jour.
		col = col * 1.22 + vec3(0.004);
		r = 0.95;
	} else if (kind == 2) {
		col *= 1.12 + 0.65 * big;
		col = mix(col, col * 1.9 + vec3(0.02, 0.012, 0.006), edge * 0.55);
		r = clamp(r - edge * 0.2, 0.3, 1.0);
	} else {
		// Peau : sang sous la surface dans les creux, traces de terre.
		col *= mix(vec3(1.0), vec3(0.86, 0.64, 0.56), hollow * 0.7);
		// La photo de peau est marbrée : on l'adoucit, et la crasse reste légère.
		col = mix(col, tint * mix(0.80, 0.72, age), mix(0.80, 0.55, age));
		col *= 1.0 - 0.14 * age * smoothstep(0.50, 0.70, big * 0.65 + fine * 0.35);
		// Visage : lèvres et rougeurs, puis poils un à un (tools/make_face.py). UV2.y = barbe + cheveux peints (+4 : gris).
		vec3 hair = texture(hairs, UV).rgb;
		vec3 warm = texture(blood, UV).rgb;
		float code = floor(UV2.y + 0.002);
		float amount = clamp((UV2.y - code) / 0.9, 0.0, 1.0);
		float crown = mod(code, 4.0) / 3.0;
		vec3 pelt = mix(beard, grey, step(3.5, code));
		col *= mix(vec3(1.0), vec3(1.04, 0.80, 0.75), warm.g * 0.75);
		col *= mix(vec3(1.0), vec3(0.82, 0.74, 0.76), warm.b * 0.6);
		col = mix(col, col * vec3(0.86, 0.52, 0.50), warm.r * 0.75);
		float hairy = smoothstep(1.0 - amount * 0.75, 1.30 - amount * 0.75, hair.r) * step(0.01, amount) * 0.62 + smoothstep(0.0, 0.7, hair.r) * amount * 0.50;
		pelt *= 1.0 - 0.40 * smoothstep(0.1, 0.4, hair.b);
		hairy = max(hairy, max(smoothstep(0.15, 0.60, hair.b) * crown * 0.92, hair.g * 0.75 * min(crown * 2.0, 1.0)));
		col = mix(col, pelt * 1.25, clamp(hairy, 0.0, 0.94));
		r = clamp(r * (0.95 + 0.3 * fine) + 0.10 - warm.r * 0.12 + hairy * 0.15, 0.38, 1.0);
	}
#ifdef CISELE
	// Crasse et rouille au fond des gravures, or ou fil d'or par-dessus.
	if (kind == 0) {
		float foul = cut_.a * (0.75 + 0.5 * fine);
		col = mix(col, col * vec3(0.30, 0.21, 0.14) + vec3(0.012, 0.006, 0.002), clamp(foul * 0.85, 0.0, 0.9));
		me *= 1.0 - foul * 0.55;
		r = mix(r, 0.78, foul * 0.8);
		vec3 gilt = vec3(0.78, 0.50, 0.17) * (0.80 + 0.35 * fine) * (1.0 + edge * 0.3);
		col = mix(col, gilt, cut_.b * (1.0 - foul * 0.5));
		r = mix(r, 0.33, cut_.b * 0.8);
	} else {
		col *= 1.0 - cut_.a * 0.45;
		if (kind == 1) {
			vec3 thread = vec3(0.42, 0.25, 0.062) * (0.75 + 0.5 * fine);
			col = mix(col, thread, cut_.b);
			r = mix(r, 0.48, cut_.b);
			me = 0.35 * cut_.b;
		}
	}
#endif
	vec3 dirt = vec3(0.050, 0.035, 0.022) * (0.7 + 0.6 * fine);
	col = mix(col, dirt, mud);
	r = mix(r, 0.92, mud);
	me *= 1.0 - mud;
	if (gore > 0.0) {
		float splash = smoothstep(0.68 - gore * 0.17, 0.72 - gore * 0.14, big * 0.55 + fine * 0.45) * smoothstep(0.15, 0.45, UV2.x);
		col = mix(col, vec3(0.085, 0.006, 0.004), splash * 0.9);
		r = mix(r, 0.32, splash * 0.8);
		me *= 1.0 - splash;
	}
	if (gore > 0.0 && kind == 0) {
		// Entailles : traits de métal nu, de plus en plus nombreux.
		float cut = smoothstep(0.655 - gore * 0.06, 0.68 - gore * 0.06, texture(stain, UV * vec2(1.3, 17.0) + UV.yx * 2.1).r);
		cut *= smoothstep(0.50, 0.60, texture(stain, UV * 2.7 + 0.13).r);
		col = mix(col, vec3(0.75, 0.74, 0.72), cut * 0.7);
		r = mix(r, 0.28, cut);
	}
	if (soak > 0.0 && kind != 3) {
		float wet = smoothstep(soak + 0.03, soak - 0.03, UV2.x + (fine - 0.5) * 0.10);
		col *= 1.0 - wet * (kind == 0 ? 0.15 : 0.45);
		r = mix(r, r * 0.45, wet);
	}
	// Sous la pluie : tissu assombri, métal et cuir ruisselants.
	col *= 1.0 - rain * (kind == 1 ? 0.38 : (kind == 0 ? 0.08 : 0.20));
	r = mix(r, r * (kind == 1 ? 0.75 : 0.45), rain);
	ALBEDO = col * mix(1.0, ao, kind == 1 ? 0.4 : 0.65);
	METALLIC = me;
	ROUGHNESS = r;
	SPECULAR = kind == 1 ? 0.25 : 0.5;
	AO = mix(1.0, ao, 0.7);
	AO_LIGHT_AFFECT = 0.25;
	NORMAL_MAP = texture(relief, uv).rgb;
	NORMAL_MAP_DEPTH = depth;
#ifdef CISELE
	// Les deux reliefs partagent le même repère (UV en mètres) : leurs pentes s'ajoutent.
	vec2 broad = texture(carve, atlas).rg * 2.0 - 1.0;
	vec2 grain_ = (NORMAL_MAP.rg * 2.0 - 1.0) * depth * (kind == 0 ? 0.45 : 0.9) * (1.0 - cut_.b * 0.7);
	vec2 slope = broad / max(sqrt(max(1.0 - dot(broad, broad), 0.0)), 0.25) + grain_;
	vec3 nn = normalize(vec3(slope, 1.0));
	NORMAL_MAP = nn * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
#endif
	EXTRA
}"""


static func _worn(name: String, tint: Color, v: int, atlas: String = "") -> ShaderMaterial:
	var t: Array = TABLE[name]
	var cloth: bool = name.begins_with("cloth") or name in ["linen", "padding", "embroidery", "shroud"]
	var kind: int = 1 if cloth else (2 if name.begins_with("leather") or name.begins_with("wood") or name == "leaf" else (3 if name.ends_with("skin") else 0))
	var plan: String = str(kind) + ("c" if atlas != "" else "")
	if not _worn_shader.has(plan):
		var shader := Shader.new()
		shader.code = ("" if atlas == "" else "#define CISELE\n") + WORN_CODE.replace("CULL", "cull_disabled" if kind == 1 else "cull_back").replace("EXTRA", "RIM = 0.35; RIM_TINT = 0.6;" if kind == 1 else "")
		_worn_shader[plan] = shader
	var m := ShaderMaterial.new()
	m.shader = _worn_shader[plan]
	if atlas != "":
		m.set_shader_parameter("carve", load("res://assets/textures/%s_cisele_relief.png" % atlas))
		m.set_shader_parameter("traits", load("res://assets/textures/%s_cisele_masque.png" % atlas))
	var color: Color = t[2]
	var photo: String = t[0]
	if name == "embroidery" or name in ["linen", "padding", "shroud", "leaf", "leather_leaf"]:
		photo = "drap"
	if name.begins_with("cloth"):
		# Le lin photographié est bleu : on garde sa trame et on applique la couleur de l'armée.
		photo = "drap"
		# cloth2 : seconde moitié du mi-parti, plus sombre et tirant vers l'acier.
		color = (tint if name == "cloth" else tint.lerp(Color("50555f"), 0.55).darkened(0.25)) * 1.25
	if name in ["skin", "soft_skin"]:
		color = SKINS[v]
	elif name == "troll_skin":
		var hide: Color = TROLL_SKINS[v].srgb_to_linear()
		m.set_shader_parameter("tint", Vector3(hide.r, hide.g, hide.b))
	elif name == "orc_skin":
		color = ORC_SKINS[v]
	elif cloth or kind == 2:
		color = color.lightened(FADE[v]) if FADE[v] > 0.0 else color.darkened(-FADE[v])
	# La teinte est donnée en couleur d'écran, comme dans les matières de Godot.
	var linear: Color = color.srgb_to_linear()
	m.set_shader_parameter("tint", Vector3(linear.r, linear.g, linear.b))
	m.set_shader_parameter("tex", texture(photo + "_couleur"))
	m.set_shader_parameter("relief", texture(t[0] + "_relief"))
	m.set_shader_parameter("orm", texture(t[0] + "_orm"))
	m.set_shader_parameter("stain", texture("boue_hauteur"))
	m.set_shader_parameter("metal", t[3])
	m.set_shader_parameter("rough", t[4] * (WORN[v] if name in ["steel", "iron"] else 1.0))
	m.set_shader_parameter("depth", t[5])
	m.set_shader_parameter("tile", 1.0 / float(t[1]))
	m.set_shader_parameter("kind", kind)
	if kind == 3:
		var hair: Color = HAIRS[v].srgb_to_linear()
		m.set_shader_parameter("hairs", texture("visage_poil"))
		m.set_shader_parameter("blood", texture("visage_teint"))
		m.set_shader_parameter("beard", Vector3(hair.r, hair.g, hair.b) * (0.35 if name == "orc_skin" else 1.0))
	m.set_shader_parameter("age", 0.35 if name.begins_with("blade") else (0.15 if name == "soft_skin" else 1.0))
	return m


## Personnages ciselés : leur atlas de relief fin.
const CISELES: Dictionary = {"chevalier": "chevalier"}


## Remplace les matières d'un modèle importé d'après leur nom.
static func dress(model: Node, tint: Color, variant: int = 0, soft: bool = false) -> void:
	var atlas: String = CISELES.get(model.scene_file_path.get_file().get_basename(), "") if OS.get_environment("BRUT") == "" else ""
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var source: Material = mesh.surface_get_material(i)
			var name: String = source.resource_name if source != null else ""
			(node as MeshInstance3D).set_surface_override_material(i, get_mat("soft_skin" if soft and name == "skin" else name, tint, variant, atlas if mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_CUSTOM0 else ""))
