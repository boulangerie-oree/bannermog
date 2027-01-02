extends SceneTree
## Studio photo : godot --fixed-fps 60 -s tests/view_char.gd -- <nom[,nom…]> <sortie.png> [animation] [temps] [teinte] [dos]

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
	# Plusieurs modèles séparés par des virgules : un alignement. Un seul : trois vues.
	var names: PackedStringArray = a[0].split(",")
	var back: bool = a.size() > 5
	for i in (3 if names.size() == 1 else names.size()):
		var model: Node3D = (load("res://assets/characters/%s.glb" % names[i % names.size()]) as PackedScene).instantiate()
		world.add_child(model)
		model.position.x = (i - 1) * 1.35
		if names.size() > 1:
			model.position.x = (i - (names.size() - 1) * 0.5) * (0.42 if OS.get_environment("CLOSE") != "" else 1.05)
			model.rotation.y = PI + 0.35 if back else 0.35
		else:
			model.rotation.y = [0.35, PI, -1.1][i]
		Mats.dress(model, Color(a[4]) if a.size() > 4 else Color("2c437c"), i if names.size() > 1 else 0, a[0] in FighterView.SOFT or a[0].begins_with("elfe_") or a[0].begins_with("nain_") or a[0].begins_with("gnome_") or a[0].begins_with("mort_"))
		var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
		if a.size() > 2 and a[2] != "-":
			player.play(a[2])
			player.seek(float(a[3]) if a.size() > 3 else 0.3, true)
			player.pause()
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 30.0 if names.size() < 5 else 44.0
	cam.position = Vector3(0, 1.25, 4.6)
	cam.look_at(Vector3(0, 1.0, 0))
	if OS.get_environment("CLOSE") != "":
		if OS.get_environment("DOS") != "":
			for c in world.get_children():
				if c is Node3D and c.get_child_count() > 0 and not c is Camera3D:
					c.rotate_y(2.4)
		# Portraits : visages en gros plan.
		cam.fov = 24.0
		var tall: float = float(OS.get_environment("HAUT")) if OS.has_environment("HAUT") else 1.64
		cam.position = Vector3(0, tall + 0.02, 0.62 * names.size() + 0.3)
		cam.look_at(Vector3(0, tall, 0))
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(a[1])
	quit()
