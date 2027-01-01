class_name Battlefield
extends Node3D
## Décor de bataille : champ fauché de Valbrume, ferme, moulin, forêt et collines.

var _sails: Node3D


func build(radius: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	Arena.add_sky(self, rng, 70.0, 0.0035)
	_ground(radius, rng)
	var wood := MeshKit.mat(Color("4a3424"))
	var tree := Node3D.new()
	MeshKit.cyl(tree, 0.18, 0.26, 1.4, wood, Vector3(0, 0.7, 0))
	MeshKit.cyl(tree, 0.0, 1.5, 2.6, MeshKit.mat(Color("46653a")), Vector3(0, 2.3, 0))
	MeshKit.cyl(tree, 0.0, 1.1, 2.1, MeshKit.mat(Color("55763f")), Vector3(0, 3.6, 0))
	var oak := Node3D.new()
	MeshKit.cyl(oak, 0.2, 0.32, 1.8, wood, Vector3(0, 0.9, 0))
	MeshKit.ball(oak, 1.5, MeshKit.mat(Color("7b7a35")), Vector3(0, 2.9, 0), 6)
	MeshKit.ball(oak, 1.0, MeshKit.mat(Color("93803a")), Vector3(0.9, 2.5, 0.4), 6)
	var rock := Node3D.new()
	MeshKit.ball(rock, 0.5, MeshKit.mat(Color("8d8a84")), Vector3(0, 0.1, 0), 5)
	var tuft := Node3D.new()
	for i in 3:
		MeshKit.cyl(tuft, 0.0, 0.05, 0.4, MeshKit.mat(Color("a39a4c") if i else Color("7f8a42")), Vector3(0.08 * (i - 1), 0.18, 0.05 * (i % 2)), Vector3(0, 0, 0.25 * (1 - i)), 3)
	var field: Callable = func() -> Vector2: return Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (radius + 6.0)
	var edge: Callable = func() -> Vector2: return Vector2.from_angle(rng.randf() * TAU) * (radius + 4.0 + 45.0 * rng.randf())
	_scatter(tree, 170, edge, 0.8, 1.7, rng, true)
	_scatter(oak, 70, edge, 0.8, 1.5, rng, true)
	_scatter(rock, 60, field, 0.25, 0.8, rng, false)
	_scatter(tuft, 1500, field, 0.7, 1.6, rng, false)
	# Lisière : des piquets marquent la limite du champ.
	var count: int = 72
	for i in count:
		if i % 6 == 5:
			continue
		var a: float = TAU * i / count
		var at := Vector3(cos(a), 0, sin(a)) * (radius + 1.2)
		MeshKit.box(self, Vector3(0.14, 1.2, 0.14), wood, at + Vector3(0, 0.5, 0), Vector3(rng.randf_range(-0.12, 0.12), 0, 0))
		MeshKit.box(self, Vector3(4.6, 0.1, 0.08), wood, at + Vector3(0, 0.75, 0), Vector3(0, -a + PI / 2.0, rng.randf_range(-0.05, 0.05)))
	_farm(Vector3(radius * 0.8, 0, radius * 0.8 + 6.0))
	_mill(Vector3(-radius * 0.85 - 6.0, 0, radius * 0.72))


func _height(x: float, z: float, radius: float) -> float:
	var d: float = maxf(0.0, Vector2(x, z).length() - radius - 3.0)
	return minf(d * 0.05, 1.0) * (sin(x * 0.045) * 2.2 + cos(z * 0.038) * 2.2 + d * 0.05)


## Sol en facettes, plat là où l'on se bat, vallonné autour.
func _ground(radius: float, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step: float = 5.0
	var half: int = 34
	var greens: Array[Color] = [Color("76803f"), Color("6c7a3d"), Color("838646"), Color("8a8448")]
	for ix in range(-half, half):
		for iz in range(-half, half):
			var x: float = ix * step
			var z: float = iz * step
			var c: Color = greens[rng.randi() % 4]
			# Un chemin de terre traverse le champ.
			if absf(x - sin(z * 0.04) * 9.0) < 4.0:
				c = Color("8b7350").lerp(c, 0.25)
			var p: Array[Vector3] = []
			for o: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var px: float = x + o.x * step
				var pz: float = z + o.y * step
				p.append(Vector3(px, _height(px, pz, radius), pz))
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				st.set_color(c.lightened(0.03 * rng.randf()))
				for k: int in tri:
					st.add_vertex(p[k])
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	node.material_override = m
	add_child(node)


func _scatter(model: Node3D, count: int, place: Callable, low: float, high: float, rng: RandomNumberGenerator, shadow: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = MeshKit.bake(model)
	mm.instance_count = count
	for i in count:
		var at: Vector2 = place.call()
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(low, high))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(at.x, _height(at.x, at.y, float(62)), at.y)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	model.free()


func _farm(at: Vector3) -> void:
	var farm := Node3D.new()
	farm.position = at
	farm.rotation.y = 0.5
	add_child(farm)
	var wall := MeshKit.mat(Color("cdb991"))
	var beam := MeshKit.mat(Color("5b3f2a"))
	var roof := MeshKit.mat(Color("8c4a32"))
	for h: Array in [[Vector3(0, 0, 0), Vector3(8, 3.4, 5.5)], [Vector3(10, 0, 3), Vector3(5, 2.6, 4.5)]]:
		var size: Vector3 = h[1]
		var base: Vector3 = h[0]
		MeshKit.box(farm, size, wall, base + Vector3(0, size.y * 0.5, 0))
		for x: float in [-0.5, 0.0, 0.5]:
			MeshKit.box(farm, Vector3(0.25, size.y, size.z + 0.15), beam, base + Vector3(x * size.x, size.y * 0.5, 0))
		for side: float in [-1.0, 1.0]:
			MeshKit.box(farm, Vector3(size.x + 1.0, 0.25, size.z * 0.78), roof, base + Vector3(0, size.y + size.z * 0.24, side * size.z * 0.27), Vector3(side * 0.75, 0, 0))
	for i in 5:
		MeshKit.cyl(farm, 0.9, 0.9, 1.1, MeshKit.mat(Color("c9a94e")), Vector3(-7.0 + i * 2.2, 0.6, 6.5 + (i % 2)), Vector3(PI / 2.0, 0.4 * i, 0), 9)


func _mill(at: Vector3) -> void:
	var mill := Node3D.new()
	mill.position = at
	mill.rotation.y = 2.3
	add_child(mill)
	MeshKit.cyl(mill, 2.1, 3.2, 9.0, MeshKit.mat(Color("d8cbb0")), Vector3(0, 4.5, 0), Vector3.ZERO, 8)
	MeshKit.cyl(mill, 0.0, 2.6, 2.8, MeshKit.mat(Color("23335c")), Vector3(0, 10.4, 0), Vector3.ZERO, 8)
	MeshKit.box(mill, Vector3(1.2, 2.2, 0.3), MeshKit.mat(Color("5b3f2a")), Vector3(0, 1.1, 3.0))
	_sails = Node3D.new()
	_sails.position = Vector3(0, 9.0, 2.8)
	mill.add_child(_sails)
	for i in 4:
		var arm := Node3D.new()
		arm.rotation.z = PI / 2.0 * i
		_sails.add_child(arm)
		MeshKit.box(arm, Vector3(0.2, 6.5, 0.15), MeshKit.mat(Color("5b3f2a")), Vector3(0, 3.2, 0))
		MeshKit.box(arm, Vector3(1.3, 4.8, 0.06), MeshKit.mat(Color("e6dcc2")), Vector3(0.7, 3.9, 0))


func _process(delta: float) -> void:
	if _sails != null:
		_sails.rotation.z += delta * 0.5
