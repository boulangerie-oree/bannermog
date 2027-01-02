extends SceneTree
## Réécrit les modèles importés sans compression et sans les mouvements jamais joués, le temps d'un export (voir livrer.sh).

const UNUSED: Array[String] = ["Crouch_Fwd", "Crouch_Idle", "Hit_Chest", "Hit_Head", "Idle_Torch", "Interact", "Roll", "Sword_Attack"]


func _init() -> void:
	var n: int = 0
	for f in DirAccess.get_files_at("res://.godot/imported"):
		if f.ends_with(".scn"):
			var path: String = "res://.godot/imported/" + f
			var scene: PackedScene = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
			var state: SceneState = scene.get_state()
			for i in state.get_node_count():
				for k in state.get_node_property_count(i):
					var v: Variant = state.get_node_property_value(i, k)
					for lib: Variant in (v as Dictionary).values() if v is Dictionary else [v]:
						if lib is AnimationLibrary:
							for clip in UNUSED:
								if lib.has_animation(clip):
									lib.remove_animation(clip)
			if ResourceSaver.save(scene, path, 0) == OK:
				n += 1
	print("modèles déballés : ", n)
	quit()
