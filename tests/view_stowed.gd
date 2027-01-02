extends SceneTree
## Armes rangées, à l'arrêt et en marche : tests/shot.sh tests/view_stowed.gd <sortie.png>

func _init() -> void:
	_shoot.call_deferred(OS.get_cmdline_user_args())


func _shoot(a: PackedStringArray) -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	Arena.add_sky(scene, RandomNumberGenerator.new(), 30.0, 0.002)
	MeshKit.box(scene, Vector3(200, 0.1, 200), MeshKit.mat(Color("4b5130")), Vector3(0, -0.05, 0))
	var balance: Dictionary = Battle.new([{"army": "valbrume", "count": 1}, {"army": "fer_serment", "count": 1}], 1).balance
	var views: Array[FighterView] = []
	for c: Array in [["captain_valbrume", -2.2, PI + 0.9, 0.0], ["man_at_arms", -0.8, PI + 0.9, 1.3], ["man_at_arms", 0.6, 0.6, 0.0], ["captain_orc", 2.0, PI + 0.9, 2.5]]:
		var u := Unit.new(c[0], balance)
		u.pos = Vector2(c[1], 0)
		u.yaw = c[2]
		u.velocity = u.forward() * c[3]
		var v := FighterView.new()
		scene.add_child(v)
		v.setup(u, Color("2c437c"), false)
		v.rest(true)
		views.append(v)
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.fov = 40.0
	cam.position = Vector3(0, 1.3, -5.2)
	cam.look_at(Vector3(0, 1.0, 0))
	for i in 50:
		for v in views:
			v.update_view(1.0 / 60.0)
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(a[0])
	quit()
