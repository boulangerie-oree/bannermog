extends SceneTree
## Studio photo : Chevaux : tests/shot.sh tests/view_horse.gd <vitesse:phase:robe:angle[,…]> <sortie.png> [nu]

func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	_shoot.call_deferred(a)


func _shoot(a: PackedStringArray) -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load("res://assets/sky/soir_orageux.hdr")
	sky.sky_material = pano
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("3b3f46")
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	root.msaa_3d = Viewport.MSAA_4X
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 40, 0)
	sun.light_energy = 1.3
	sun.light_color = Color("ffe6c8")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 15.0
	world.add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(20, 20)
	floor_.material_override = StandardMaterial3D.new()
	floor_.material_override.albedo_color = Color("55524c")
	world.add_child(floor_)
	var list: PackedStringArray = a[0].split(",")
	for i in list.size():
		var p: PackedFloat64Array = list[i].split_floats(":")
		if OS.has_environment("CAVALIER"):
			# CAVALIER=rest|garde : un capitaine en selle.
			var u: Unit = Battle.new([{"army": OS.get_environment("ARMEE") if OS.has_environment("ARMEE") else "valbrume", "count": 1, "horses": false, "loadouts": [OS.get_environment("ARME") if OS.has_environment("ARME") else ("longue:nu" if i % 2 else "bouclier")]}, {"army": "bandits", "count": 1}], 3).units[0]
			u.pos = Vector2((i % 2 - 0.5) * 2.9, -2.6 * (i / 2))
			u.yaw = deg_to_rad(p[3])
			u.velocity = Vector2(sin(u.yaw), cos(u.yaw)) * p[0]
			var v := FighterView.new()
			world.add_child(v)
			v.setup(u, Color("2c437c"), false)
			v.ride(int(p[2]), Color("2c437c"))
			if OS.get_environment("CAVALIER") == "rest":
				v.rest(true)
			if OS.get_environment("CAVALIER") == "coup":
				# Le coup qui part, à mi-course.
				u.set_state(Fighter.State.WINDUP, 0.5)
				u.dir = Fighter.Dir.THRUST
			for k in 90:
				if k == 80 and u.state == Fighter.State.WINDUP:
					u.set_state(Fighter.State.RELEASE, 0.3)
				u.state_time += 1.0 / 60.0
				v.update_view(1.0 / 60.0)
			continue
		var h := HorseView.new()
		world.add_child(h)
		h.setup(Color("2c437c"), int(p[2]), a.size() < 3, i * 0.3)
		h.position = Vector3((i % 2 - 0.5) * 2.7 if list.size() > 1 else 0.0, 0, -2.6 * (i / 2))
		h.rotation.y = deg_to_rad(p[3])
		h.speed = p[0]
		for k in 90:
			h.pose(1.0 / 60.0)
		h._phase = p[1]
		h.pose(0.0)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 34.0
	cam.position = Vector3(0, 1.7, 6.2 + (list.size() / 2) * 0.8)
	cam.look_at(Vector3(0, 1.05, -0.6))
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(a[1])
	quit()
