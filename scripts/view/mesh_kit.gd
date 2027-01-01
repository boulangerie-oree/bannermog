class_name MeshKit
extends RefCounted
## Petites aides pour construire les modèles low-poly par code.

static var _materials: Dictionary = {}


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
	var m := BoxMesh.new()
	m.size = size
	return add(parent, m, material, at, rot)


static func cyl(parent: Node3D, top: float, bottom: float, height: float, material: Material, at: Vector3, rot: Vector3 = Vector3.ZERO, sides: int = 7) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return add(parent, m, material, at, rot)


static func ball(parent: Node3D, radius: float, material: Material, at: Vector3, sides: int = 7) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = sides
	m.rings = 4
	return add(parent, m, material, at)
