extends SceneTree
## Allège les modèles importés le temps d'un export (voir livrer.sh) :
## sans compression de fichier (le zip serre mieux), sans les mouvements jamais joués, chiffres arrondis au dixième de millimètre,
## et chaque mouvement rangé une seule fois dans assets/partage au lieu d'une fois par personnage.

const UNUSED: Array[String] = ["Crouch_Fwd", "Crouch_Idle", "Hit_Chest", "Hit_Head", "Idle_Torch", "Interact", "Roll", "Sword_Attack"]
const SHARED: String = "res://assets/partage"

var _clips: Dictionary = {}     ## empreinte -> mouvement partagé
var _packed: int = 0


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(SHARED)
	var n: int = 0
	for f in DirAccess.get_files_at("res://.godot/imported"):
		if f.ends_with(".scn"):
			var path: String = "res://.godot/imported/" + f
			var scene: PackedScene = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
			var state: SceneState = scene.get_state()
			for i in state.get_node_count():
				for k in state.get_node_property_count(i):
					var v: Variant = state.get_node_property_value(i, k)
					if v is ArrayMesh:
						_pack(v)
					for lib: Variant in (v as Dictionary).values() if v is Dictionary else [v]:
						if lib is AnimationLibrary:
							_share(lib)
			if ResourceSaver.save(scene, path, 0) == OK:
				n += 1
	print("modèles déballés : %d, maillages serrés : %d, mouvements gardés : %d" % [n, _packed, _clips.size()])
	quit()


func _share(lib: AnimationLibrary) -> void:
	for clip: String in lib.get_animation_list():
		if clip in UNUSED:
			lib.remove_animation(clip)
			continue
		var a: Animation = lib.get_animation(clip)
		var h := HashingContext.new()
		h.start(HashingContext.HASH_MD5)
		h.update(("%s %s %s %s" % [clip, a.length, a.loop_mode, a.step]).to_utf8_buffer())
		for t in a.get_track_count():
			var keys: Array = [a.track_get_type(t), str(a.track_get_path(t)), a.track_get_interpolation_type(t), a.track_get_interpolation_loop_wrap(t), a.track_is_enabled(t)]
			for k in a.track_get_key_count(t):
				keys.append([a.track_get_key_time(t, k), a.track_get_key_value(t, k)])
			h.update(var_to_bytes(keys))
		var id: String = h.finish().hex_encode()
		if not _clips.has(id):
			var path: String = "%s/%s.res" % [SHARED, id]
			ResourceSaver.save(a, path, 0)
			a.take_over_path(path)
			_clips[id] = a
		elif _clips[id] != a:
			lib.remove_animation(clip)
			lib.add_animation(clip, _clips[id])


## Arrondit positions (1/8192 m), coordonnées, normales, tangentes et poids des corps articulés : les derniers chiffres, invisibles, empêchent le zip de serrer.
## Ne pas y mettre ARRAY_FLAG_COMPRESS_ATTRIBUTES : avec un squelette, le rendu se bloque.
func _pack(mesh: ArrayMesh) -> void:
	if mesh.get_surface_count() == 0 or mesh.get_blend_shape_count() > 0:
		return
	for i in mesh.get_surface_count():
		if mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES or not mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_BONES:
			return
	var old: ImporterMesh = ImporterMesh.from_mesh(mesh)
	var kept: Array = []
	for i in mesh.get_surface_count():
		var lods: Dictionary = {}
		var many: bool = old.get_surface_lod_count(i) > 4
		for k in old.get_surface_lod_count(i):
			if many and k % 2 == 0:    # un palier de détail sur deux suffit : le moteur glisse de l'un à l'autre
				continue
			lods[old.get_surface_lod_size(i, k)] = old.get_surface_lod_indices(i, k)
		var flags: int = mesh.surface_get_format(i) & ~((1 << Mesh.ARRAY_FORMAT_CUSTOM_BASE) - 1)
		kept.append([mesh.surface_get_primitive_type(i), _round(mesh.surface_get_arrays(i)), lods, flags, mesh.surface_get_material(i), mesh.surface_get_name(i)])
	mesh.clear_surfaces()
	for i in kept.size():
		mesh.add_surface_from_arrays(kept[i][0], kept[i][1], [], kept[i][2], kept[i][3])
		mesh.surface_set_material(i, kept[i][4])
		mesh.surface_set_name(i, kept[i][5])
	_packed += 1


func _round(a: Array) -> Array:
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in at.size():
		at[i] = (at[i] * 8192.0).round() / 8192.0
	a[Mesh.ARRAY_VERTEX] = at
	for k: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if a[k] != null:
			var uv: PackedVector2Array = a[k]
			for i in uv.size():
				uv[i] = (uv[i] * 2048.0).round() / 2048.0
			a[k] = uv
	var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in no.size():
		no[i] = (no[i] * 127.0).round().normalized()
	a[Mesh.ARRAY_NORMAL] = no
	if a[Mesh.ARRAY_TANGENT] != null:
		var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		for i in range(0, t.size(), 4):
			var v: Vector3 = (Vector3(t[i], t[i + 1], t[i + 2]) * 24.0).round().normalized()
			t[i] = v.x
			t[i + 1] = v.y
			t[i + 2] = v.z
		a[Mesh.ARRAY_TANGENT] = t
	# Poids au soixante-quatrième, leur somme reste exactement 1 : sinon le corps rétrécit.
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	if w.size() == at.size() * 4:
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		for i in range(0, w.size(), 4):
			var rest: float = 1.0
			for j in range(1, 4):
				w[i + j] = roundf(w[i + j] * 64.0) / 64.0
				rest -= w[i + j]
				if w[i + j] == 0.0:
					b[i + j] = 0
			w[i] = rest
		a[Mesh.ARRAY_WEIGHTS] = w
		a[Mesh.ARRAY_BONES] = b
	if a[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array:
		var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		for i in c.size():
			c[i] = roundf(c[i] * 32768.0) / 32768.0
		a[Mesh.ARRAY_CUSTOM0] = c
	return a
