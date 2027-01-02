extends SceneTree
## Modèles alignés dans un pré : godot --fixed-fps 60 -s tests/view_model.gd -- <sortie.png> <recul> <hauteur> <écart> <nom…>

func _init() -> void:
	_shoot.call_deferred(OS.get_cmdline_user_args())


func _shoot(a: PackedStringArray) -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	var rng := RandomNumberGenerator.new()
	Arena.add_sky(scene, rng, 60.0, 0.002)
	MeshKit.box(scene, Vector3(200, 0.1, 200), MeshKit.mat(Color("4b5130")), Vector3(0, -0.05, 0))
	var gap: float = float(a[3])
	for i in range(4, a.size()):
		var node := MeshInstance3D.new()
		node.mesh = Nature.model(a[i])
		node.position.x = (i - 4 - (a.size() - 5) * 0.5) * -gap
		node.rotation.y = deg_to_rad(float(OS.get_environment("TOUR")))    # TOUR=180 : de face
		scene.add_child(node)
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.fov = 50.0
	cam.position = Vector3(0, float(a[2]), -float(a[1]))
	cam.look_at(Vector3(0, float(a[2]) * 0.8, 0))
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png(a[0])
	print("triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
