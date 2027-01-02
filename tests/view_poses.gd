extends SceneTree
## Planche de poses : godot --fixed-fps 60 -s tests/view_poses.gd -- <type d'unité> <sortie.png> <série 0|1|2> [angle]
## Chaque personnage est figé dans un état différent des règles.

func _init() -> void:
	_shoot.call_deferred(OS.get_cmdline_user_args())


func _shoot(a: PackedStringArray) -> void:
	var world := Node3D.new()
	root.add_child(world)
	Arena.add_sky(world, RandomNumberGenerator.new(), 20.0, 0.0)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(60, 60)
	floor_.material_override = MeshKit.mat(Color("6a6558"))
	world.add_child(floor_)
	var balance: Dictionary = Battle.new([{"army": "valbrume", "count": 2}, {"army": "fer_serment", "count": 2}], 1).balance
	var S := Fighter.State
	var D := Fighter.Dir
	var poses: Array = [[S.IDLE, 0, 0.0], [S.WINDUP, D.UP, 0.0], [S.WINDUP, D.RIGHT, 0.0], [S.WINDUP, D.LEFT, 0.0], [S.WINDUP, D.THRUST, 0.0],
		[S.RELEASE, D.UP, 0.5], [S.RELEASE, D.RIGHT, 0.5], [S.RELEASE, D.LEFT, 1.0], [S.RELEASE, D.THRUST, 1.0], [S.RELEASE, D.RIGHT, 1.0],
		[S.BLOCK, D.UP, 0.0], [S.BLOCK, D.RIGHT, 0.0], [S.BLOCK, D.LEFT, 0.0], [S.BLOCK, D.THRUST, 0.0], [S.STAGGER, 0, 0.2],
		[S.IDLE, 0, 3.2], [S.IDLE, 0, -2.0], [S.IDLE, 0, 5.0], [S.DEAD, 0, 2.3], [S.WINDUP, -1, 0.0]]
	poses = poses.slice(int(a[2]) * 10, int(a[2]) * 10 + 10)
	if int(a[2]) == 2:
		# Course, cinq moments de la foulée, puis marche.
		poses = []
		for k in 10:
			poses.append([S.IDLE, 0, 5.0 if k < 5 else 1.8])
	for i in poses.size():
		var u := Unit.new(a[0], balance)
		var p: Array = poses[i]
		u.pos = Vector2((i % 5 - 2) * 1.75, (i / 5) * 2.6)
		u.yaw = PI + (0.5 if a.size() < 4 else float(a[3]))
		if p[1] == -1:
			u.use_ranged(true)
		var v := FighterView.new()
		world.add_child(v)
		v.setup(u, Color("2450a2") if a[0] in ["captain_valbrume", "man_at_arms", "crossbowman"] else Color("9c2a1e"))
		if p[0] == S.IDLE:
			u.velocity = u.forward() * p[2]
		u.dir = maxi(0, p[1])
		u.set_state(p[0], 1.0)
		u.state_time = p[2] if p[0] in [S.RELEASE, S.STAGGER] else 0.9
		for n in 40 + (i % 5) * 4 * int(a[2] == "2"):
			v.update_view(0.03)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 42 if a.size() < 5 else float(a[4])
	cam.position = Vector3(0, 1.9, -6.4)
	cam.look_at(Vector3(0, 0.95, 1.0))
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png(a[1])
	quit()
