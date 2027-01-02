class_name Shade
## Silhouette allégée d'un personnage, qui ne sert qu'à dessiner son ombre.
## Le modèle complet compte 50 000 triangles en une douzaine de morceaux, redessinés pour chaque tranche d'ombre.
## Ici : un seul morceau, tiré des niveaux de détail que Godot a déjà calculés à l'import.

const SHRINK: float = 0.008   ## rentrée sous la peau, pour que l'ombre ne tache pas le corps lui-même
const KEEP: float = 0.05
const FAR: float = 0.018      ## au loin, où l'ombre ne fait plus que quelques pixels

## Au loin, rivets, bagues, galons et brins ne se voient plus dans l'ombre.
const TINY: Array[String] = ["brass", "cuivre", "embroidery", "rope", "mousse", "mousse_claire", "jonc", "champi", "amanite", "tooth", "ongle", "firefly", "iron"]

static var _made: Dictionary = {}   ## maillage complet -> silhouette


## `keep` : part des triangles gardée, environ.
static func of(mesh: Mesh, keep: float = KEEP) -> ArrayMesh:
	var key: Array = [mesh, keep]
	if not _made.has(key):
		_made[key] = _build(mesh, keep)
	return _made[key]


static func _build(mesh: Mesh, keep: float) -> ArrayMesh:
	var pos := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	var cell: float = 0.016 if keep == KEEP else 0.04
	var cells: Dictionary = {}    # une seule pointe par petit cube : les détails plus fins s'effacent
	for s in mesh.get_surface_count():
		if keep == FAR and mesh.surface_get_material(s) != null and mesh.surface_get_material(s).resource_name in TINY:
			continue
		var arrays: Array = mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var b: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per: int = b.size() / v.size()
		var used: Dictionary = {}
		for i in _light_index(mesh, s, arrays[Mesh.ARRAY_INDEX], v.size(), keep):
			if not used.has(i):
				var at: Vector3i = Vector3i((v[i] / cell).round())
				if cells.has(at):
					used[i] = cells[at]
					index.append(used[i])
					continue
				cells[at] = pos.size()
				used[i] = pos.size()
				pos.append(v[i] - n[i] * SHRINK)
				for k in 4:
					bones.append(b[i * per + k])
					weights.append(w[i * per + k])
			index.append(used[i])
	var kept := PackedInt32Array()
	for t in range(0, index.size(), 3):
		if index[t] != index[t + 1] and index[t + 1] != index[t + 2] and index[t] != index[t + 2]:
			kept.append_array([index[t], index[t + 1], index[t + 2]])
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = pos
	out[Mesh.ARRAY_BONES] = bones
	out[Mesh.ARRAY_WEIGHTS] = weights
	out[Mesh.ARRAY_INDEX] = kept
	var light := ArrayMesh.new()
	light.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	light.surface_set_material(0, mat)
	return light


## Le niveau de détail le plus proche de la part voulue, ou le maillage complet s'il n'y en a pas.
static func _light_index(mesh: Mesh, s: int, full: PackedInt32Array, vertices: int, keep: float) -> PackedInt32Array:
	var best: PackedInt32Array = full
	for lod: Dictionary in RenderingServer.mesh_get_surface(mesh.get_rid(), s).get("lods", []):
		var raw: PackedByteArray = lod["index_data"]
		var wide: int = 2 if vertices <= 65536 else 4
		var count: int = raw.size() / wide
		if count < full.size() * keep * (0.6 if keep == KEEP else 0.25) or count >= best.size():
			continue
		best = PackedInt32Array()
		best.resize(count)
		for i in count:
			best[i] = raw.decode_u16(i * 2) if wide == 2 else raw.decode_u32(i * 4)
	return best
