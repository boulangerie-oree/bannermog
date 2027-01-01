class_name Mats
extends RefCounted
## Matières réalistes (textures photo CC0, voir CREDITS.md). Les UV des modèles sont en mètres.

static var _cache: Dictionary = {}

## nom : [texture, taille du motif en mètres, teinte, métal, rugosité, force du relief]
const TABLE: Dictionary = {
	"steel": ["acier", 0.5, Color(0.80, 0.82, 0.85), 1.0, 1.25, 0.5],
	"iron": ["fer", 0.5, Color(1.25, 1.2, 1.2), 0.9, 1.1, 0.8],
	"brass": ["laiton", 0.3, Color(0.95, 0.85, 0.7), 1.0, 1.1, 0.5],
	"mail": ["mailles", 0.14, Color(0.8, 0.82, 0.86), 0.8, 1.0, 1.0],
	"leather": ["cuir", 0.35, Color(0.50, 0.38, 0.30), 0.0, 1.5, 1.0],
	"leather_dark": ["cuir", 0.35, Color(0.24, 0.19, 0.17), 0.0, 1.5, 1.0],
	"cloth": ["lin", 0.28, Color(1, 1, 1), 0.0, 1.0, 1.0],
	"cloth2": ["lin", 0.28, Color(1, 1, 1), 0.0, 1.0, 1.0],
	"skin": ["peau", 0.30, Color("c08a6b"), 0.0, 1.0, 0.5],
	"orc_skin": ["peau", 0.30, Color("66703f"), 0.0, 1.0, 0.9],
	"embroidery": ["lin", 0.28, Color("d9b45a"), 0.0, 1.0, 1.0],
	"wood": ["bois", 0.6, Color(0.85, 0.78, 0.7), 0.0, 1.0, 1.0],
	"blade": ["acier", 0.6, Color(0.95, 0.96, 1.0), 1.0, 0.75, 0.25],
	"blade_dark": ["fer", 0.5, Color(1.25, 1.22, 1.2), 1.0, 0.8, 0.5],
	"linen": ["toile", 0.25, Color(1.25, 1.18, 1.02), 0.0, 1.0, 1.0],
	"padding": ["toile", 0.25, Color(0.62, 0.60, 0.56), 0.0, 1.0, 1.0],
}


static func texture(name: String) -> Texture2D:
	return load("res://assets/textures/%s.jpg" % name)


## Variantes d'un soldat à l'autre : teint, cheveux, drap délavé, métal plus ou moins terni.
const SKINS: Array[Color] = [Color("c08a6b"), Color("b47a5c"), Color("d09c7e"), Color("8a5a40")]
const ORC_SKINS: Array[Color] = [Color("66703f"), Color("56663c"), Color("767446"), Color("586050")]
const HAIRS: Array[Color] = [Color("3a2618"), Color("15100c"), Color("7a5a30"), Color("6a625a")]
const FADE: Array[float] = [0.0, 0.12, -0.14, -0.06]
const WORN: Array[float] = [1.0, 1.25, 1.1, 1.45]


static func get_mat(name: String, tint: Color = Color.WHITE, variant: int = 0) -> Material:
	var varies: bool = name.begins_with("cloth") or name.begins_with("leather") or name in ["skin", "orc_skin", "hair", "steel", "iron"]
	var v: int = variant % 4 if varies else 0
	var key: String = name + (tint.to_html() if name.begins_with("cloth") else "") + str(v)
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	if name.begins_with("emblem_"):
		m.albedo_texture = load("res://assets/textures/embleme_%s.png" % name.trim_prefix("emblem_"))
		m.albedo_color = Color("c9a24a")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		m.roughness = 0.75
		m.metallic = 0.25
	elif TABLE.has(name):
		var t: Array = TABLE[name]
		m.albedo_texture = texture(t[0] + "_couleur")
		m.albedo_color = t[2]
		if name == "embroidery":
			m.albedo_texture = texture("toile_couleur")
			m.albedo_color = (t[2] as Color) * 2.2
		if name.begins_with("cloth"):
			# Le lin photographié est bleu : on garde sa trame et on applique la couleur de l'armée.
			m.albedo_texture = texture("toile_couleur")
			# cloth2 : seconde moitié du mi-parti, plus sombre et tirant vers l'acier.
			m.albedo_color = (tint if name == "cloth" else tint.lerp(Color("50555f"), 0.55).darkened(0.25)) * 1.6
			m.albedo_color.a = 1.0
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.normal_enabled = true
		m.normal_texture = texture(t[0] + "_relief")
		m.normal_scale = t[5]
		m.roughness_texture = texture(t[0] + "_orm")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.roughness = t[4]
		m.metallic = t[3]
		m.metallic_specular = 0.5
		if t[3] > 0.0:
			m.metallic_texture = texture(t[0] + "_orm")
			m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.uv1_scale = Vector3.ONE / float(t[1])
	else:
		match name:
			"dark":
				m.albedo_color = Color("0a0a0c")
				m.roughness = 1.0
			"bone":
				m.albedo_color = Color("d8caa4")
				m.roughness = 0.45
			"eye":
				m.albedo_color = Color("e9e4da")
				m.roughness = 0.15
			"hair_grey":
				m.albedo_color = Color("8d8880")
				m.roughness = 0.75
			"hair":
				m.albedo_color = Color("3a2618")
				m.roughness = 0.7
			_:
				m.albedo_color = Color.MAGENTA
	if v > 0:
		var fade: float = FADE[v]
		if name == "skin":
			m.albedo_color = SKINS[v]
		elif name == "orc_skin":
			m.albedo_color = ORC_SKINS[v]
		elif name == "hair":
			m.albedo_color = HAIRS[v]
		elif name == "steel" or name == "iron":
			m.roughness *= WORN[v]
		else:
			m.albedo_color = m.albedo_color.lightened(fade) if fade > 0.0 else m.albedo_color.darkened(-fade)
	_cache[key] = m
	return m


## Remplace les matières d'un modèle importé d'après leur nom.
static func dress(model: Node, tint: Color, variant: int = 0) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var source: Material = mesh.surface_get_material(i)
			(node as MeshInstance3D).set_surface_override_material(i, get_mat(source.resource_name if source != null else "", tint, variant))
