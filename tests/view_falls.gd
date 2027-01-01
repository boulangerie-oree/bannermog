extends SceneTree
## Planche des chutes : godot -s tests/view_falls.gd -- <sortie.png> [modèle]   (une ligne par chute, le temps va vers la droite)

func _init() -> void:
	_shoot.call_deferred(OS.get_cmdline_user_args())


func _shoot(a: PackedStringArray) -> void:
	var world := Node3D.new()
	root.add_child(world)
	Arena.add_sky(world, RandomNumberGenerator.new(), 40.0, 0.0, Arena.HOURS["jour"])
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(40, 40)
	floor_.material_override = StandardMaterial3D.new()
	floor_.material_override.albedo_color = Color("6b675e")
	world.add_child(floor_)
	var rows: Array[String] = ["back", "knees", "side", "side_m"]
	for r in rows.size():
		for c in 6:
			var m: Node3D = (load("res://assets/characters/%s.glb" % (a[1] if a.size() > 1 else "chevalier")) as PackedScene).instantiate()
			world.add_child(m)
			m.position = Vector3((c - 2.5) * 2.1, 0, (r - 1.5) * 2.6)
			m.rotation.y = 0.9
			Mats.dress(m, Color("2c437c"))
			var p: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
			Falls.teach(p, m.find_children("*", "Skeleton3D", true, false)[0])
			p.play(rows[r])
			p.seek(p.current_animation_length * c / 5.0, true)
			p.pause()
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(0, 3.6, 9.5)
	cam.look_at(Vector3(0, 0, 0.3))
	cam.fov = 48
	cam.make_current()
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(a[0])
	OS.kill(OS.get_process_id())
