class_name Battlefield
extends Node3D
## Décor de bataille : pré de Valbrume, chemin de terre, lisière, ferme et moulin.

const CHUNK: float = 9.0
const GRASS_FAR: float = 38.0

var grass_density: float = 1.0
var _sails: Node3D
var _radius: float
var _bare: float = 0.0        ## rayon sans herbe au centre (cour dallée)
var lay: Texture2D             ## sol peint du village (tools/build_ground.py) : relief, hauteur, boue
const LAY: float = 48.0        ## côté du carré qu'il couvre
var _relief := FastNoiseLite.new()


func build(radius: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	Arena.add_sky(self, rng, 75.0, 0.0022)
	build_meadow(radius, rng)
	_fence(radius, rng)
	_farm(Vector3(radius * 0.72, 0, radius * 0.95))
	_mill(Vector3(-radius * 0.62, 0, radius * 1.12))


## Terrain, herbe et arbres autour d'un espace de jeu plat de rayon donné.
func build_meadow(radius: float, rng: RandomNumberGenerator, bare: float = 0.0) -> void:
	_radius = radius
	_bare = bare
	_relief.seed = 12
	_relief.frequency = 0.011
	_ground()
	_grass(rng)
	var field: Callable = func() -> Vector2: return Vector2.from_angle(rng.randf() * TAU) * (_bare + (radius + 8.0 - _bare) * sqrt(rng.randf()))
	# La forêt se resserre avec la distance, avec des bosquets.
	var edge: Callable = func() -> Vector2:
		for k in 12:
			var at: Vector2 = Vector2.from_angle(rng.randf() * TAU) * (radius + 7.0 + 75.0 * sqrt(rng.randf()))
			if _relief.get_noise_2d(at.x * 2.4, at.y * 2.4) > rng.randf_range(-0.25, 0.25) and absf(at.x - path_x(at.y)) > 5.0 and (lay == null or absf(at.x + 1.0) > 6.0 + at.y * 0.12 or at.y < 0.0):
				return at
		return Vector2.from_angle(rng.randf() * TAU) * (radius + 80.0)
	for tree: Array in [["chene_a_loin", 75], ["chene_b_loin", 50], ["sapin_a_loin", 65], ["sapin_b_loin", 45]]:
		_scatter(Nature.model(tree[0]), tree[1], edge, 0.8, 1.3, rng, true)
	for i in 2:
		_scatter(Nature.model(["buisson_a", "buisson_b"][i]), 60, edge, 0.8, 1.7, rng, false)
		_scatter(Nature.rock(rng), 26, field, 0.2, 0.75, rng, false)


static func path_x(z: float) -> float:
	return sin(z * 0.04) * 9.0


func height(x: float, z: float) -> float:
	var d: float = maxf(0.0, Vector2(x, z).length() - _radius - 4.0)
	# Bosses minuscules sur le pré (purement visuelles), collines autour.
	return smoothstep(0.0, 45.0, d) * (_relief.get_noise_2d(x, z) * 16.0 + 5.0 + d * 0.03)


func _ground() -> void:
	var step: float = 3.5
	var half: int = 60
	var side: int = half * 2 + 1
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for iz in side:
		for ix in side:
			# Maille plus large au loin.
			var x: float = (ix - half) * step
			var z: float = (iz - half) * step
			x *= 1.0 + absf(x) * 0.0015
			z *= 1.0 + absf(z) * 0.0015
			# Sous le sol fin du village, le terrain grossier s'efface.
			v.append(Vector3(x, height(x, z) - (0.5 if lay != null and maxf(absf(x), absf(z)) < 20.0 else 0.0), z))
			n.append(Vector3(height(x - 1.0, z) - height(x + 1.0, z), 2.0, height(x, z - 1.0) - height(x, z + 1.0)).normalized())
			uv.append(Vector2(x, z))
	for iz in side - 1:
		for ix in side - 1:
			var q: int = iz * side + ix
			idx.append_array(PackedInt32Array([q, q + 1, q + side + 1, q, q + side + 1, q + side]))
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_INDEX] = idx
	var st := SurfaceTool.new()
	st.create_from_arrays(out)
	st.generate_tangents()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform sampler2D grass_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dry_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blot : filter_linear_mipmap, repeat_enable;
uniform float bare;
uniform bool village;
uniform float lift;
uniform sampler2D lay : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mud_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_h : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 w;
void vertex() {
	w = VERTEX;
	if (lift > 0.0) VERTEX.y += (textureLod(lay, w.xz / 48.0 + 0.5, 1.0).b - 0.6) * 0.30 * lift * smoothstep(24.0, 21.0, max(abs(w.x), abs(w.z)));
}
void fragment() {
	vec2 p = w.xz;
	float big = texture(blot, p * 0.011).r;
	float mid = texture(blot, p * 0.07).r;
	float small = texture(blot, p * 0.45).r;
	// Deux échelles mélangées : la répétition ne se voit plus.
	vec3 g = mix(texture(grass_c, p / 2.3).rgb, texture(grass_c, p.yx / 5.9 + 0.37).rgb, 0.45);
	vec3 d = texture(dry_c, p / 2.9).rgb * 1.7;
	float lum = dot(g, vec3(0.33));
	vec3 green = mix(g, lum * vec3(0.62, 0.86, 0.26), 0.70) * 0.50;
	vec3 col = mix(green, mix(d, lum * vec3(0.95, 0.78, 0.40), 0.5) * 0.45, smoothstep(0.42, 0.75, big * 0.6 + mid * 0.4));
	// Chemin de terre : deux ornières et une bande d'herbe au milieu.
	float off = abs(p.x - sin(p.y * 0.04) * 9.0);
	float ruts = smoothstep(0.95, 0.35, abs(off - 1.05)) + smoothstep(2.6, 1.2, off) * 0.35;
	float dirt = bare > 0.0 ? smoothstep(bare + 2.5, bare, length(p) + (small - 0.5) * 2.0) : ruts;
	// Usure au centre du pré, là où les armées piétinent.
	if (village) dirt = 0.0;
	dirt = clamp(dirt + smoothstep(0.62, 0.78, mid * 0.55 + small * 0.45) * 0.7 * smoothstep(60.0, 20.0, length(p)), 0.0, 1.0);
	dirt = smoothstep(0.35, 0.75, dirt + (small - 0.5) * 0.5);
	vec3 mud = texture(dirt_c, p / 2.6).rgb;
	ALBEDO = mix(col, mud * vec3(1.0, 1.02, 1.0), dirt);
	NORMAL_MAP = mix(texture(grass_n, p / 2.3).rgb, texture(dirt_n, p / 2.6).rgb, dirt);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(0.95, texture(dirt_r, p / 2.6).g, dirt);
	SPECULAR = 0.3;
	vec2 q = p / 48.0 + 0.5;
	if (village && max(abs(p.x), abs(p.y)) < 23.9) {
		vec4 L = texture(lay, q);
		float fine = texture(mud_h, p / 1.9).r;
		float h = (L.b - 0.6) * 0.30 + (fine - 0.5) * 0.022;
		float m = smoothstep(0.35, 0.65, L.a + (small - 0.5) * 0.35 + (fine - 0.5) * 0.3);
		vec3 earth = mix(texture(mud_c, p / 1.9).rgb, texture(mud_c, p.yx / 4.7 + 0.3).rgb, 0.35);
		// Sec et paillé sur les hauteurs, sombre et luisant près de l'eau.
		float wet = smoothstep(0.012, -0.045, h);
		vec3 straw = lum * vec3(1.25, 0.98, 0.58);
		earth = mix(earth * vec3(1.15, 1.0, 0.84), straw, smoothstep(0.50, 0.72, mid * 0.6 + small * 0.4) * 0.55 * (1.0 - wet));
		earth *= mix(1.0, 0.42, wet);
		float pool = smoothstep(-0.052, -0.060, h) * m;
		vec2 slope = (L.rg - 0.5) * 2.0;
		vec3 t = texture(mud_n, p / 1.9).rgb * 2.0 - 1.0;
		vec3 nw = normalize(vec3(slope.x + t.x * 0.8, 1.0, slope.y - t.y * 0.8));
		vec2 rip = vec2(sin(p.x * 21.0 + TIME * 1.7 + p.y * 9.0), sin(p.y * 24.0 - TIME * 1.4 + p.x * 7.0)) * 0.004;
		nw = normalize(mix(nw, vec3(rip.x, 1.0, rip.y), pool));
		vec3 nv = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		ALBEDO = mix(ALBEDO, mix(earth, vec3(0.030, 0.022, 0.014), pool), m);
		ROUGHNESS = mix(ROUGHNESS, mix(mix(0.9, 0.38, wet), 0.03, pool), m);
		SPECULAR = mix(0.3, mix(0.45, 0.65, pool), m);
		NORMAL = normalize(mix(NORMAL, nv, m));
		NORMAL_MAP = mix(NORMAL_MAP, vec3(0.5, 0.5, 1.0), m);
	}
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	var noise := FastNoiseLite.new()
	noise.frequency = 0.016
	noise.fractal_octaves = 4
	var blot := NoiseTexture2D.new()
	blot.noise = noise
	blot.seamless = true
	blot.width = 256
	blot.height = 256
	m.set_shader_parameter("blot", blot)
	m.set_shader_parameter("grass_c", Mats.texture("herbe_couleur"))
	m.set_shader_parameter("grass_n", Mats.texture("herbe_relief"))
	m.set_shader_parameter("dry_c", Mats.texture("pre_couleur"))
	m.set_shader_parameter("dirt_c", Mats.texture("terre_couleur"))
	m.set_shader_parameter("dirt_n", Mats.texture("terre_relief"))
	m.set_shader_parameter("dirt_r", Mats.texture("terre_orm"))
	m.set_shader_parameter("bare", _bare)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = m
	add_child(node)
	if lay == null:
		return
	m.set_shader_parameter("village", true)
	m.set_shader_parameter("lay", lay)
	m.set_shader_parameter("mud_c", Mats.texture("boue_couleur"))
	m.set_shader_parameter("mud_n", Mats.texture("boue_relief"))
	m.set_shader_parameter("mud_h", Mats.texture("boue_hauteur"))
	var plane := PlaneMesh.new()
	plane.size = Vector2(LAY, LAY)
	plane.subdivide_width = 260
	plane.subdivide_depth = 260
	var near := MeshInstance3D.new()
	near.mesh = plane
	var fine: ShaderMaterial = m.duplicate()
	fine.set_shader_parameter("lift", 1.0)
	near.material_override = fine
	near.position.y = 0.01
	near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(near)


## Herbe en carrés : seuls ceux qui entourent la caméra sont dessinés.
func _grass(rng: RandomNumberGenerator) -> void:
	var near: ArrayMesh = Nature.tuft(rng, 16, 0.24)
	var sol: Image = lay.get_image() if lay != null else null
	var span: int = ceili((_radius + 26.0) / CHUNK)
	for cx in range(-span, span):
		for cz in range(-span, span):
			var mid := Vector2(cx + 0.5, cz + 0.5) * CHUNK
			if mid.length() > _radius + 26.0 or mid.length() < _bare - CHUNK:
				continue
			var spots: Array[Transform3D] = []
			for i in int(CHUNK * CHUNK * 9.0 * grass_density):
				var x: float = (cx + rng.randf()) * CHUNK
				var z: float = (cz + rng.randf()) * CHUNK
				var off: float = absf(x - path_x(z))
				if sol != null and maxf(absf(x), absf(z)) < 23.5:
					var mud: float = sol.get_pixel(int((x / LAY + 0.5) * sol.get_width()), int((z / LAY + 0.5) * sol.get_height())).a
					if mud > rng.randf_range(0.30, 0.55):
						continue
				elif (_bare > 0.0 and Vector2(x, z).length() < _bare + 1.2) or (_bare == 0.0 and absf(off - 1.05) < 0.55):
					continue
				var s: float = rng.randf_range(0.16, 0.36) * (1.0 + 0.5 * _relief.get_noise_2d(x * 6.0, z * 6.0))
				if off < 2.6 and _bare == 0.0 and lay == null:
					s *= 0.6
				var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, s, 1.0))
				spots.append(Transform3D(basis, Vector3(x, height(x, z) - 0.01, z)))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = near
			mm.instance_count = spots.size()
			for i in spots.size():
				mm.set_instance_transform(i, spots[i])
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_to_group("grass")
			node.visibility_range_end = GRASS_FAR
			node.visibility_range_end_margin = 7.0
			node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(node)


func _scatter(mesh: Mesh, count: int, place: Callable, low: float, high: float, rng: RandomNumberGenerator, shadow: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var at: Vector2 = place.call()
		var s: float = rng.randf_range(low, high)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(at.x, height(at.x, at.y) - 0.02, at.y)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Clôture rustique : la limite du champ.
func _fence(radius: float, rng: RandomNumberGenerator) -> void:
	var wood := Nature.photo("bois", 1.4, Color(0.62, 0.54, 0.45), true)
	var count: int = 110
	for i in count:
		var a: float = TAU * i / count
		var at := Vector3(cos(a), 0, sin(a)) * (radius + 1.4)
		if absf(at.x - path_x(at.z)) < 4.0 or i % 13 == 7:
			continue
		MeshKit.cyl(self, 0.055, 0.075, 1.25, wood, at + Vector3(0, 0.5, 0), Vector3(rng.randf_range(-0.1, 0.1), rng.randf(), rng.randf_range(-0.1, 0.1)), 7)
		for y: float in [0.45, 0.9]:
			MeshKit.cyl(self, 0.032, 0.045, 4.0, wood, at + Vector3(0, y + rng.randf_range(-0.05, 0.05), 0), Vector3(0, -a, 0) + Vector3(PI / 2.0 + rng.randf_range(-0.03, 0.03), 0, 0), 6)


func _farm(at: Vector3) -> void:
	var farm := Node3D.new()
	farm.position = Vector3(at.x, height(at.x, at.z) - 0.2, at.z)
	farm.rotation.y = -2.5
	add_child(farm)
	var wall := Nature.photo("rempart", 2.6, Color(1.0, 0.95, 0.86), true)
	var beam := Nature.photo("bois", 1.5, Color(0.42, 0.34, 0.27), true)
	var roof := Nature.photo("chaume", 1.6, Color(1.5, 1.3, 1.0))
	for h: Array in [[Vector3(0, 0, 0), Vector3(9, 2.9, 5.6)], [Vector3(10.5, 0, 2.5), Vector3(6, 2.5, 4.6)]]:
		_house(farm, h[0], h[1], wall, beam, roof)
	MeshKit.box(farm, Vector3(0.9, 1.8, 0.9), wall, Vector3(-2.6, 5.6, 0))
	_smoke(farm, Vector3(-2.6, 6.8, 0))
	# Meules de foin.
	for i in 5:
		MeshKit.cyl(farm, 0.25, 1.15, 1.9, Nature.photo("chaume", 0.8, Color(2.3, 1.8, 0.95)), Vector3(-7.5 + i * 2.9, 0.95, 7.0 + (i % 2) * 1.5), Vector3.ZERO, 14)


## Fumée de la cheminée, poussée par le vent.
func _smoke(parent: Node3D, at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0.22, 0.03, 0.08)
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	var quad := QuadMesh.new()
	quad.size = Vector2(3.2, 3.2)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color(0.62, 0.6, 0.58, 0.42), Color(0.62, 0.6, 0.58, 0.0)])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = soft
	quad.material = m
	p.mesh = quad
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.position = at
	parent.add_child(p)


func _house(parent: Node3D, base: Vector3, size: Vector3, wall: Material, beam: Material, roof: Material) -> void:
	MeshKit.box(parent, size, wall, base + Vector3(0, size.y * 0.5, 0))
	var rise: float = size.z * 0.62
	# Pignons et toit de chaume à deux pans épais.
	var gable := PrismMesh.new()
	gable.size = Vector3(size.z, rise, 0.3)
	for x: float in [-0.5, 0.5]:
		MeshKit.add(parent, gable, wall, base + Vector3(x * (size.x - 0.3), size.y + rise * 0.5, 0), Vector3(0, PI / 2.0, 0))
	var slope: float = atan2(rise, size.z * 0.5)
	var length: float = sqrt(rise * rise + size.z * size.z * 0.25) + 0.9
	for side: float in [-1.0, 1.0]:
		MeshKit.box(parent, Vector3(size.x + 1.3, 0.34, length), roof, base + Vector3(0, size.y + rise * 0.5 - 0.15, side * (size.z * 0.25 + 0.2)), Vector3(side * slope, 0, 0))
		for x: float in [-0.48, 0.0, 0.48]:
			MeshKit.box(parent, Vector3(0.24, size.y, 0.16), beam, base + Vector3(x * size.x, size.y * 0.5, side * (size.z * 0.5 + 0.03)))
		MeshKit.box(parent, Vector3(size.x, 0.24, 0.18), beam, base + Vector3(0, size.y - 0.15, side * (size.z * 0.5 + 0.04)))
	MeshKit.box(parent, Vector3(1.1, 2.0, 0.14), beam, base + Vector3(1.0, 1.0, size.z * 0.5 + 0.05))
	MeshKit.box(parent, Vector3(0.9, 0.8, 0.1), beam, base + Vector3(-2.0, 1.6, size.z * 0.5 + 0.05))


func _mill(at: Vector3) -> void:
	var mill := Node3D.new()
	mill.position = Vector3(at.x, height(at.x, at.z) - 0.3, at.z)
	mill.rotation.y = 2.5
	add_child(mill)
	var wood := Nature.photo("bois", 1.5, Color(0.5, 0.42, 0.34), true)
	MeshKit.cyl(mill, 2.1, 3.0, 8.6, Nature.photo("rempart", 2.6, Color(1.05, 1.0, 0.92), true), Vector3(0, 4.3, 0), Vector3.ZERO, 24)
	MeshKit.cyl(mill, 0.1, 2.6, 2.9, Nature.photo("chaume", 1.2, Color(1.3, 1.15, 0.9)), Vector3(0, 10.0, 0), Vector3.ZERO, 20)
	MeshKit.box(mill, Vector3(1.2, 2.2, 0.3), wood, Vector3(0, 1.1, 2.85))
	MeshKit.cyl(mill, 0.16, 0.16, 1.6, wood, Vector3(0, 8.6, 2.4), Vector3(PI / 2.0, 0, 0), 10)
	_sails = Node3D.new()
	_sails.position = Vector3(0, 8.6, 3.1)
	mill.add_child(_sails)
	var canvas := Nature.photo("toile", 0.8, Color(1.7, 1.6, 1.45))
	for i in 4:
		var arm := Node3D.new()
		arm.rotation.z = PI / 2.0 * i
		_sails.add_child(arm)
		MeshKit.box(arm, Vector3(0.16, 6.4, 0.14), wood, Vector3(0, 3.2, 0))
		MeshKit.box(arm, Vector3(1.25, 4.7, 0.03), canvas, Vector3(0.68, 3.9, 0.03), Vector3(0, 0.12, 0))
		for k in 7:
			MeshKit.box(arm, Vector3(1.3, 0.05, 0.06), wood, Vector3(0.66, 1.6 + k * 0.77, 0), Vector3(0, 0.12, 0))


func _process(delta: float) -> void:
	if _sails != null:
		_sails.rotation.z += delta * 0.5
