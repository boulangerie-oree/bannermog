class_name MeshKit
extends RefCounted
## Petites aides pour construire les modèles low-poly par code.

## Couleur repère : remplacée par la couleur de l'armée une fois les maillages fusionnés.
const CLOTH := Color("ff00fe")

static var _materials: Dictionary = {}
static var skip: bool = false  ## vrai : on ne veut que le squelette, les maillages sont déjà en mémoire
static var _baked_material: ShaderMaterial


static func mat(color: Color, metallic: float = 0.0, rough: float = 0.85, emission: float = 0.0) -> StandardMaterial3D:
	var key: String = "%s%.2f%.2f%.2f" % [color.to_html(), metallic, rough, emission]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = metallic
		m.roughness = rough
		if emission > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = emission
		_materials[key] = m
	return _materials[key]


static func add(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation = rot
	parent.add_child(node)
	return node


static func box(parent: Node3D, size: Vector3, material: Material, at: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	if skip:
		return null
	var m := BoxMesh.new()
	m.size = size
	return add(parent, m, material, at, rot)


static func cyl(parent: Node3D, top: float, bottom: float, height: float, material: Material, at: Vector3, rot: Vector3 = Vector3.ZERO, sides: int = 7) -> MeshInstance3D:
	if skip:
		return null
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return add(parent, m, material, at, rot)


static func ball(parent: Node3D, radius: float, material: Material, at: Vector3, sides: int = 7) -> MeshInstance3D:
	if skip:
		return null
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = sides
	m.rings = maxi(4, sides / 2)
	return add(parent, m, material, at)


## Matériau unique des maillages fusionnés : couleur par sommet, métal et rugosité dans UV, tissu et lueur dans UV2.
static func baked_material() -> ShaderMaterial:
	if _baked_material == null:
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
varying vec3 tint;
void vertex() { tint = INSTANCE_CUSTOM.rgb; }
void fragment() {
	vec3 base = mix(COLOR.rgb, tint, UV2.x);
	ALBEDO = base;
	METALLIC = UV.x;
	ROUGHNESS = UV.y;
	EMISSION = base * UV2.y;
}"""
		_baked_material = ShaderMaterial.new()
		_baked_material.shader = shader
	return _baked_material


## Fusionne les maillages directement attachés à un nœud en un seul : un seul appel de dessin par pièce.
static func bake(bone: Node3D) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()
	for child in bone.get_children():
		if not child is MeshInstance3D or child.mesh is ImmediateMesh:
			continue
		var node: MeshInstance3D = child
		var m: StandardMaterial3D = node.material_override
		var arrays: Array = (node.mesh as PrimitiveMesh).get_mesh_arrays()
		var first: int = verts.size()
		var xform: Transform3D = node.transform
		var normal_basis: Basis = xform.basis.inverse().transposed()
		var cloth: float = 1.0 if m.albedo_color.is_equal_approx(CLOTH) else 0.0
		for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			verts.append(xform * v)
			colors.append(m.albedo_color.srgb_to_linear())
			uvs.append(Vector2(m.metallic, m.roughness))
			uv2s.append(Vector2(cloth, m.emission_energy_multiplier if m.emission_enabled else 0.0))
		for n: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			normals.append((normal_basis * n).normalized())
		for i: int in arrays[Mesh.ARRAY_INDEX]:
			indices.append(first + i)
	if verts.is_empty():
		return null
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colors
	out[Mesh.ARRAY_TEX_UV] = uvs
	out[Mesh.ARRAY_TEX_UV2] = uv2s
	out[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	mesh.surface_set_material(0, baked_material())
	return mesh
