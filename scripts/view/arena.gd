class_name Arena
extends Node3D
## Décor : cour impériale en ruine sous la lune brisée.

var _shard: Node3D
var _t: float = 0.0


## Ciel du soir, soleil et lune brisée, communs à tous les décors.
static func add_sky(parent: Node3D, rng: RandomNumberGenerator, shadow_distance: float, fog: float) -> void:
	var env := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("1d2a52")
	sky_material.sky_horizon_color = Color("d98e63")
	sky_material.ground_horizon_color = Color("8a6a55")
	sky_material.ground_bottom_color = Color("2c2620")
	var sky := Sky.new()
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8d93b0")
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color("b98a72")
	env.fog_density = fog
	env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	parent.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 2.4, 0)
	sun.light_color = Color("ffe0b8")
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = shadow_distance
	parent.add_child(sun)

	# La lune brisée et ses éclats.
	var moon := MeshKit.mat(Color("e8edf5"), 0.0, 1.0, 0.9)
	var chunks: Array = [[Vector3(-14, 21, 70), 5.5], [Vector3(-7, 24, 71), 2.6], [Vector3(-6, 18, 69), 1.5], [Vector3(-2, 22, 72), 0.9], [Vector3(1, 17, 70), 0.5], [Vector3(-20, 29, 72), 0.8]]
	for c: Array in chunks:
		var node := MeshKit.ball(parent, c[1], moon, c[0], 6)
		node.rotation = Vector3(rng.randf(), rng.randf(), rng.randf())
		node.scale.y = rng.randf_range(0.7, 1.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func build(radius: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	add_sky(self, rng, 45.0, 0.006)

	MeshKit.cyl(self, radius + 14.0, radius + 14.0, 0.4, MeshKit.mat(Color("5d6b3f")), Vector3(0, -0.25, 0), Vector3.ZERO, 24)
	MeshKit.cyl(self, radius, radius, 0.4, MeshKit.mat(Color("8f7656")), Vector3(0, -0.2, 0), Vector3.ZERO, 32)
	for i in 90:
		var a: float = rng.randf() * TAU
		var r: float = sqrt(rng.randf()) * (radius - 0.5)
		MeshKit.cyl(self, rng.randf_range(0.15, 0.5), rng.randf_range(0.2, 0.55), 0.02, MeshKit.mat(Color("82694c") if i % 2 == 0 else Color("6f6a62")), Vector3(cos(a) * r, 0.001 * (i % 5), sin(a) * r), Vector3.ZERO, 6)

	var stones: Array[Color] = [Color("8d8a84"), Color("7b7873"), Color("9b958a")]
	var count: int = 56
	for i in count:
		var a: float = TAU * i / count
		var h: float = rng.randf_range(0.5, 1.15)
		MeshKit.box(self, Vector3(1.3, h, 0.6), MeshKit.mat(stones[i % 3]), Vector3(cos(a) * (radius + 0.35), h * 0.5, sin(a) * (radius + 0.35)), Vector3(rng.randf_range(-0.05, 0.05), -a + PI / 2.0, 0))
	for i in 10:
		var a: float = TAU * (i + 0.5) / 10.0
		var at := Vector3(cos(a) * (radius + 1.6), 0, sin(a) * (radius + 1.6))
		if i % 2 == 0:
			var h: float = rng.randf_range(2.0, 4.8)
			MeshKit.cyl(self, 0.45, 0.55, h, MeshKit.mat(stones[i % 3]), at + Vector3(0, h * 0.5, 0), Vector3.ZERO, 8)
			MeshKit.box(self, Vector3(1.2, 0.3, 1.2), MeshKit.mat(stones[(i + 1) % 3]), at + Vector3(0, h + 0.1, 0), Vector3(0.1, a, 0.08))
		else:
			MeshKit.cyl(self, 0.06, 0.08, 4.0, MeshKit.mat(Color("4a3424")), at + Vector3(0, 2.0, 0))
			var cloth := MeshKit.mat(Color("23335c") if i % 4 == 1 else Color("5b6472"))
			MeshKit.box(self, Vector3(1.1, 1.7, 0.05), cloth, at + Vector3(0, 3.0, 0), Vector3(0, -a + PI / 2.0, 0))
			MeshKit.box(self, Vector3(1.3, 0.09, 0.09), MeshKit.mat(Color("d6a93f"), 0.6, 0.4), at + Vector3(0, 3.9, 0), Vector3(0, -a + PI / 2.0, 0))
	for i in 40:
		var a: float = rng.randf() * TAU
		var r: float = radius + rng.randf_range(4.0, 12.0)
		var at := Vector3(cos(a) * r, 0, sin(a) * r)
		var h: float = rng.randf_range(2.0, 4.0)
		MeshKit.cyl(self, 0.15, 0.2, 1.0, MeshKit.mat(Color("4a3424")), at + Vector3(0, 0.5, 0))
		MeshKit.cyl(self, 0.0, h * 0.35, h, MeshKit.mat(Color("3d5a3a") if i % 3 else Color("566b35")), at + Vector3(0, 1.0 + h * 0.5, 0))

	_shard = Node3D.new()
	_shard.position = Vector3(0, 2.6, radius + 1.2)
	add_child(_shard)
	var mog := MeshKit.mat(Color("6fe3ff"), 0.0, 0.3, 2.0)
	MeshKit.cyl(_shard, 0.0, 0.35, 0.7, mog, Vector3(0, 0.35, 0), Vector3.ZERO, 5)
	MeshKit.cyl(_shard, 0.35, 0.0, 0.45, mog, Vector3(0, -0.22, 0), Vector3.ZERO, 5)
	var glow := OmniLight3D.new()
	glow.light_color = Color("6fe3ff")
	glow.omni_range = 6.0
	glow.light_energy = 1.5
	_shard.add_child(glow)


func _process(delta: float) -> void:
	if _shard == null:
		return
	_t += delta
	_shard.rotation.y = _t * 0.6
	_shard.position.y = 2.6 + sin(_t * 1.3) * 0.2
