extends SceneTree
## Décor seul : godot --fixed-fps 60 -s tests/view_field.gd -- <champ|cour> <sortie.png> [x y z] [regard x y z]

func _init() -> void:
	_shoot.call_deferred(OS.get_cmdline_user_args())


func _shoot(a: PackedStringArray) -> void:
	var t: int = Time.get_ticks_msec()
	var scene: Node3D = Battlefield.new() if a[0] == "champ" else Arena.new()
	root.add_child(scene)
	scene.build(62.0 if a[0] == "champ" else 13.0)
	print("construction du décor : %d ms" % (Time.get_ticks_msec() - t))
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.position = Vector3(float(a[2]), float(a[3]), float(a[4])) if a.size() > 4 else Vector3(0, 2.4, -24)
	cam.look_at(Vector3(float(a[5]), float(a[6]), float(a[7])) if a.size() > 7 else Vector3(0, 2.2, 10))
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(a[1])
	print("triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
