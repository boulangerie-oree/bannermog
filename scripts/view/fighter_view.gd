class_name FighterView
extends Node3D
## Modèle low-poly et animation procédurale d'un combattant. Lit l'état, ne le modifie jamais.
## Repère local : +Z = devant, +X = gauche du personnage.

var fighter: Fighter
var body: Node3D
var torso: Node3D
var head: Node3D
var weapon: Node3D
var shield: Node3D
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var arms: Array[Node3D] = []   ## [droite, gauche] : haut du bras, avant-bras
var fore: Array[Node3D] = []
var _grip := Vector3(-0.3, 1.0, 0.3)
var _blade := Vector3(0, 0.8, 0.5)
var _shield_pos := Vector3(0.38, 1.0, 0.25)
var _shield_rot := Vector3(0, 0.5, 0)
var _walk: float = 0.0
var _flash: float = 0.0
var _trail_mesh := ImmediateMesh.new()
var _trail: Array[Array] = []
var _trail_node: MeshInstance3D

const SKIN := Color("d9a67e")
const ORC_SKIN := Color("6f8f4e")
const STEEL := Color("b8c2cc")
const NIGHT := Color("23335c")
const IRON := Color("4a4d55")
const LEATHER := Color("6b4a32")
const GOLD := Color("d6a93f")


func setup(f: Fighter) -> void:
	fighter = f
	var orc: bool = f.id == "orc"
	var bulk: float = 1.18 if orc else 1.0
	var plate := MeshKit.mat(IRON if orc else STEEL, 0.55, 0.45)
	var cloth := MeshKit.mat(Color("7a2f28") if orc else NIGHT)
	var skin := MeshKit.mat(ORC_SKIN if orc else SKIN)
	var leather := MeshKit.mat(LEATHER)
	body = Node3D.new()
	add_child(body)

	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.16 * side * bulk, 0.92, 0)
		body.add_child(hip)
		MeshKit.cyl(hip, 0.12 * bulk, 0.09 * bulk, 0.46, leather, Vector3(0, -0.23, 0))
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.46, 0)
		hip.add_child(knee)
		MeshKit.ball(knee, 0.095 * bulk, plate, Vector3.ZERO)
		MeshKit.cyl(knee, 0.11 * bulk, 0.09 * bulk, 0.42, plate, Vector3(0, -0.2, 0))
		MeshKit.box(knee, Vector3(0.17 * bulk, 0.12, 0.3), plate, Vector3(0, -0.4, 0.06))
		legs.append(hip)
		knees.append(knee)

	torso = Node3D.new()
	torso.position = Vector3(0, 0.95, 0)
	body.add_child(torso)
	MeshKit.cyl(torso, 0.34 * bulk, 0.23 * bulk, 0.58, plate, Vector3(0, 0.3, 0))
	MeshKit.cyl(torso, 0.25 * bulk, 0.29 * bulk, 0.22, cloth, Vector3(0, -0.04, 0))
	MeshKit.cyl(torso, 0.255 * bulk, 0.255 * bulk, 0.07, leather, Vector3(0, 0.08, 0))
	# Tabard de la Couronne, fendu en deux.
	MeshKit.box(torso, Vector3(0.28, 0.62, 0.03), cloth, Vector3(0, 0.12, 0.30 * bulk), Vector3(-0.06, 0, 0))
	for i in 3:
		MeshKit.box(torso, Vector3(0.04, 0.09, 0.02), MeshKit.mat(GOLD, 0.6, 0.4), Vector3(-0.07 + 0.07 * i, 0.34 + (0.03 if i == 1 else 0.0), 0.32 * bulk))
	for side: float in [-1.0, 1.0]:
		MeshKit.ball(torso, 0.17 * bulk, plate, Vector3(0.37 * side * bulk, 0.52, 0))
	if not orc:
		MeshKit.box(torso, Vector3(0.52, 0.78, 0.04), cloth, Vector3(0, 0.15, -0.31), Vector3(0.14, 0, 0))

	head = Node3D.new()
	head.position = Vector3(0, 0.74, 0)
	torso.add_child(head)
	if orc:
		MeshKit.ball(head, 0.2, skin, Vector3(0, 0.02, 0.02))
		MeshKit.box(head, Vector3(0.26, 0.11, 0.2), skin, Vector3(0, -0.09, 0.07))
		for side: float in [-1.0, 1.0]:
			MeshKit.cyl(head, 0.0, 0.028, 0.12, MeshKit.mat(Color("efe6cf")), Vector3(0.08 * side, -0.03, 0.17), Vector3(0.25, 0, 0), 5)
			MeshKit.cyl(head, 0.0, 0.05, 0.18, skin, Vector3(0.23 * side, 0.03, 0), Vector3(0, 0, -1.2 * side), 5)
			MeshKit.box(head, Vector3(0.05, 0.025, 0.02), MeshKit.mat(Color("ffd23a"), 0, 0.5, 1.5), Vector3(0.07 * side, 0.04, 0.2))
		MeshKit.cyl(head, 0.12, 0.23, 0.17, plate, Vector3(0, 0.15, 0))
		MeshKit.box(head, Vector3(0.04, 0.12, 0.34), MeshKit.mat(Color("7a2f28")), Vector3(0, 0.25, -0.02))
	else:
		MeshKit.cyl(head, 0.17, 0.19, 0.34, plate, Vector3(0, 0.02, 0), Vector3.ZERO, 8)
		MeshKit.cyl(head, 0.06, 0.17, 0.08, plate, Vector3(0, 0.23, 0), Vector3.ZERO, 8)
		MeshKit.box(head, Vector3(0.25, 0.03, 0.04), MeshKit.mat(Color("101014")), Vector3(0, 0.05, 0.175))
		MeshKit.box(head, Vector3(0.035, 0.3, 0.03), MeshKit.mat(GOLD, 0.6, 0.4), Vector3(0, 0.0, 0.19))
		MeshKit.box(head, Vector3(0.05, 0.18, 0.3), cloth, Vector3(0, 0.34, -0.05), Vector3(-0.25, 0, 0))

	for i in 2:
		var upper := Node3D.new()
		var lower := Node3D.new()
		body.add_child(upper)
		body.add_child(lower)
		MeshKit.cyl(upper, 0.085 * bulk, 0.07 * bulk, 1.0, skin if orc else leather, Vector3.ZERO)
		MeshKit.cyl(lower, 0.09 * bulk, 0.065 * bulk, 1.0, plate, Vector3.ZERO)
		MeshKit.ball(lower, 0.085, leather, Vector3(0, 0.5, 0))
		arms.append(upper)
		fore.append(lower)

	weapon = Node3D.new()
	body.add_child(weapon)
	var blade := MeshKit.mat(Color("dde4ea"), 0.8, 0.25)
	if orc:
		# Fendoir de légionnaire.
		MeshKit.cyl(weapon, 0.03, 0.03, 0.34, leather, Vector3(0, -0.04, 0))
		MeshKit.box(weapon, Vector3(0.18, 0.04, 0.06), plate, Vector3(0, 0.15, 0))
		MeshKit.box(weapon, Vector3(0.05, 0.62, 0.15), MeshKit.mat(Color("9aa0a8"), 0.7, 0.35), Vector3(0, 0.47, 0.02))
		MeshKit.box(weapon, Vector3(0.05, 0.22, 0.25), MeshKit.mat(Color("9aa0a8"), 0.7, 0.35), Vector3(0, 0.76, 0.06))
		shield = Node3D.new()
		body.add_child(shield)
		var face := MeshKit.mat(NIGHT, 0.2, 0.7)
		MeshKit.box(shield, Vector3(0.62, 0.86, 0.06), face, Vector3.ZERO)
		for y: float in [-0.43, 0.43]:
			MeshKit.box(shield, Vector3(0.66, 0.06, 0.09), plate, Vector3(0, y, 0))
		for x: float in [-0.31, 0.31]:
			MeshKit.box(shield, Vector3(0.05, 0.86, 0.09), plate, Vector3(x, 0, 0))
		MeshKit.ball(shield, 0.1, MeshKit.mat(GOLD, 0.6, 0.4), Vector3(0, 0, 0.04))
		MeshKit.box(shield, Vector3(0.035, 0.6, 0.02), MeshKit.mat(Color("0d1326")), Vector3(0.05, 0.05, 0.035), Vector3(0, 0, 0.18))
	else:
		MeshKit.cyl(weapon, 0.028, 0.028, 0.3, leather, Vector3(0, -0.05, 0))
		MeshKit.ball(weapon, 0.045, MeshKit.mat(GOLD, 0.6, 0.4), Vector3(0, -0.22, 0))
		MeshKit.box(weapon, Vector3(0.3, 0.045, 0.06), MeshKit.mat(GOLD, 0.6, 0.4), Vector3(0, 0.12, 0))
		MeshKit.box(weapon, Vector3(0.025, 0.95, 0.075), blade, Vector3(0, 0.62, 0))
		MeshKit.cyl(weapon, 0.0, 0.052, 0.14, blade, Vector3(0, 1.165, 0), Vector3(0, PI / 4.0, 0), 4)

	var trail_mat := StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_mat.vertex_color_use_as_albedo = true
	trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail_node = MeshInstance3D.new()
	_trail_node.mesh = _trail_mesh
	_trail_node.material_override = trail_mat
	body.add_child(_trail_node)


func flash() -> void:
	_flash = 0.16


## Pose de l'arme [prise, direction de lame] : armée (a), milieu du geste (m), fin (b).
## Les côtés sont exprimés du point de vue du combattant : sa droite est -X.
func _swing(d: int) -> Array:
	match d:
		Fighter.Dir.UP:
			return [[Vector3(-0.12, 1.82, 0.0), Vector3(0, 0.45, -0.9)], [Vector3(-0.1, 1.65, 0.55), Vector3(0, 0.75, 0.65)], [Vector3(-0.08, 0.95, 0.6), Vector3(0, -0.45, 0.9)]]
		Fighter.Dir.RIGHT:
			return [[Vector3(-0.62, 1.42, -0.08), Vector3(-0.75, 0.35, -0.55)], [Vector3(-0.22, 1.28, 0.62), Vector3(-0.2, 0.05, 1.0)], [Vector3(0.42, 1.12, 0.32), Vector3(0.95, -0.1, -0.1)]]
		Fighter.Dir.LEFT:
			return [[Vector3(0.38, 1.45, 0.12), Vector3(0.75, 0.4, -0.55)], [Vector3(-0.02, 1.28, 0.65), Vector3(0.2, 0.05, 1.0)], [Vector3(-0.58, 1.1, 0.25), Vector3(-0.95, -0.1, -0.1)]]
		_:
			return [[Vector3(-0.38, 1.08, -0.25), Vector3(0.08, 0.05, 1.0)], [Vector3(-0.22, 1.15, 0.35), Vector3(0.03, 0.03, 1.0)], [Vector3(-0.1, 1.2, 0.88), Vector3(0, 0.02, 1.0)]]


func _guard(d: int) -> Array:
	match d:
		Fighter.Dir.UP:
			return [Vector3(-0.42, 1.78, 0.35), Vector3(1.0, 0.1, 0.05)]
		Fighter.Dir.LEFT:
			return [Vector3(0.34, 1.02, 0.46), Vector3(0.1, 1.0, 0.05)]
		Fighter.Dir.RIGHT:
			return [Vector3(-0.46, 1.02, 0.46), Vector3(-0.1, 1.0, 0.05)]
		_:
			return [Vector3(-0.32, 1.25, 0.46), Vector3(0.85, -0.5, 0.15)]


func update_view(dt: float) -> void:
	var f: Fighter = fighter
	position = Vector3(f.pos.x, 0, f.pos.y)
	rotation.y = f.yaw
	var grip := Vector3(-0.34, 1.02, 0.28)
	var blade := Vector3(0.18, 0.85, 0.5)
	var shield_pos := Vector3(0.4, 1.08, 0.22)
	var shield_rot := Vector3(0, 0.6, 0)
	var lean := Vector3.ZERO
	var twist: float = 0.0
	var sharp: float = 14.0
	var swinging: bool = false

	match f.state:
		Fighter.State.WINDUP:
			var pose: Array = _swing(f.dir)
			grip = pose[0][0]
			blade = pose[0][1]
			twist = [0.0, -0.45, -0.25, 0.4][f.dir]
			lean.x = -0.1 if f.dir == Fighter.Dir.UP else 0.0
			sharp = 11.0
			# La charge se voit : léger tremblement.
			if f.state_time > float(f.stats["windup"]) + 0.15:
				grip += Vector3(sin(f.state_time * 55.0), cos(f.state_time * 47.0), 0) * 0.008
		Fighter.State.RELEASE:
			var pose: Array = _swing(f.dir)
			var t: float = f.progress()
			var from: int = 0 if t < 0.5 else 1
			var k: float = (t * 2.0) if t < 0.5 else (t - 0.5) * 2.0
			grip = (pose[from][0] as Vector3).lerp(pose[from + 1][0], k)
			blade = (pose[from][1] as Vector3).normalized().slerp((pose[from + 1][1] as Vector3).normalized(), k)
			twist = lerpf([0.0, -0.45, -0.25, 0.4][f.dir], [0.0, 0.5, 0.2, -0.45][f.dir], t)
			lean.x = 0.22 * t
			sharp = 60.0
			swinging = true
		Fighter.State.RECOVERY:
			if f.progress() < 0.5:
				var pose: Array = _swing(f.dir)
				grip = pose[2][0]
				blade = pose[2][1]
				lean.x = 0.12
			sharp = 9.0
		Fighter.State.BLOCK:
			var pose: Array = _guard(f.dir)
			grip = pose[0]
			blade = pose[1]
			sharp = 22.0
			if shield != null:
				# Bouclier : il se place du côté paré, l'arme reste en retrait.
				grip = Vector3(-0.44, 1.05, 0.15)
				blade = Vector3(0, 0.8, 0.6)
				match f.dir:
					Fighter.Dir.UP:
						shield_pos = Vector3(0.05, 1.86, 0.4)
						shield_rot = Vector3(-1.05, 0, 0)
					Fighter.Dir.LEFT:
						shield_pos = Vector3(0.46, 1.25, 0.3)
						shield_rot = Vector3(0, 0.75, 0)
					Fighter.Dir.RIGHT:
						shield_pos = Vector3(-0.08, 1.25, 0.55)
						shield_rot = Vector3(0, -0.55, 0)
						grip = Vector3(-0.55, 0.95, -0.05)
					_:
						shield_pos = Vector3(0.1, 0.95, 0.52)
						shield_rot = Vector3(0.15, 0, 0)
		Fighter.State.STAGGER:
			var k: float = 1.0 - f.progress()
			lean.x = -0.35 * k
			grip = Vector3(-0.55, 0.9, 0.05)
			blade = Vector3(-0.6, -0.2, 0.5)
			shield_pos = Vector3(0.55, 0.9, 0.0)
		Fighter.State.DODGE:
			lean.x = 0.35
		Fighter.State.DEAD:
			grip = Vector3(-0.6, 0.9, 0.1)
			blade = Vector3(-0.8, -0.2, 0.3)

	var blend: float = 1.0 - exp(-sharp * dt)
	_grip = _grip.lerp(grip, blend)
	_blade = _blade.normalized().slerp(blade.normalized(), blend)
	_shield_pos = _shield_pos.lerp(shield_pos, blend)
	_shield_rot = _shield_rot.lerp(shield_rot, blend)

	var speed: float = f.velocity.length()
	_walk += dt * speed * 2.6
	var local_vel: Vector2 = f.velocity.rotated(f.yaw)
	var swing: float = sin(_walk) * minf(speed / 3.0, 1.0) * 0.6
	var back: float = -1.0 if local_vel.y < -0.3 else 1.0
	legs[0].rotation.x = swing * back - 0.06
	legs[1].rotation.x = -swing * back + 0.06
	# Genoux : pliés pendant la foulée, fléchis en garde et à l'esquive.
	var stride: float = minf(speed / 3.0, 1.0)
	var crouch: float = 0.16
	if f.state == Fighter.State.DODGE:
		crouch = 0.9
	elif f.state == Fighter.State.BLOCK:
		crouch = 0.34
	knees[0].rotation.x = lerpf(knees[0].rotation.x, crouch + maxf(0.0, cos(_walk) * back) * 0.9 * stride, blend)
	knees[1].rotation.x = lerpf(knees[1].rotation.x, crouch + maxf(0.0, -cos(_walk) * back) * 0.9 * stride, blend)
	for i in 2:
		legs[i].rotation.x -= crouch * 0.5
	body.position.y = absf(cos(_walk)) * 0.04 * stride - crouch * crouch * 0.22
	torso.rotation = torso.rotation.lerp(Vector3(lean.x, twist, 0), blend if not swinging else 1.0)

	if f.state == Fighter.State.DEAD:
		var t: float = minf(f.state_time / 0.7, 1.0)
		body.rotation.x = -PI / 2.0 * t * t
		body.position.y = 0.25 * t

	var turn := Basis(Vector3.UP, torso.rotation.y)
	var grip_now: Vector3 = _grip
	weapon.position = grip_now
	var up: Vector3 = _blade.normalized()
	var side: Vector3 = up.cross(Vector3.BACK if absf(up.z) < 0.95 else Vector3.UP).normalized()
	weapon.basis = Basis(side, up, side.cross(up))
	var left_hand: Vector3 = grip_now - up * 0.16
	if shield != null:
		shield.position = _shield_pos
		shield.rotation = _shield_rot
		left_hand = _shield_pos - Basis.from_euler(_shield_rot).z * 0.08
	var shoulder_y: float = 1.46
	_arm(0, turn * Vector3(-0.38, shoulder_y - 0.95, 0) + Vector3(0, 0.95, 0), grip_now, Vector3(-1, -0.6, -0.2))
	_arm(1, turn * Vector3(0.38, shoulder_y - 0.95, 0) + Vector3(0, 0.95, 0), left_hand, Vector3(1, -0.6, -0.2))

	_flash = maxf(0.0, _flash - dt)
	body.scale = Vector3.ONE * (1.0 + _flash * 0.35)
	_update_trail(swinging)


## Cinématique inverse simple à deux os : épaule, coude, main.
func _arm(i: int, shoulder: Vector3, hand: Vector3, bend: Vector3) -> void:
	var delta: Vector3 = hand - shoulder
	var length: float = clampf(delta.length(), 0.05, 0.83)
	var axis: Vector3 = delta.normalized()
	var half: float = length * 0.5
	var out: float = sqrt(maxf(0.0, 0.42 * 0.42 - half * half))
	var side: Vector3 = (bend - axis * bend.dot(axis)).normalized()
	var elbow: Vector3 = shoulder + axis * half + side * out
	_segment(arms[i], shoulder, elbow)
	_segment(fore[i], elbow, shoulder + axis * length)


func _segment(node: Node3D, a: Vector3, b: Vector3) -> void:
	var y: Vector3 = b - a
	var length: float = maxf(y.length(), 0.01)
	y /= length
	var x: Vector3 = y.cross(Vector3.BACK if absf(y.z) < 0.95 else Vector3.RIGHT).normalized()
	node.position = (a + b) * 0.5
	node.basis = Basis(x, y * length, x.cross(y))


func _update_trail(active: bool) -> void:
	var tip_length: float = 0.8 if fighter.id == "orc" else 1.15
	if active:
		var up: Vector3 = _blade.normalized()
		_trail.append([_grip + up * 0.35, _grip + up * tip_length])
		if _trail.size() > 9:
			_trail.pop_front()
	elif not _trail.is_empty():
		_trail.pop_front()
	_trail_mesh.clear_surfaces()
	if _trail.size() < 2:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _trail.size():
		var alpha: float = 0.55 * float(i) / float(_trail.size())
		for p: Vector3 in _trail[i]:
			_trail_mesh.surface_set_color(Color(1, 0.97, 0.85, alpha))
			_trail_mesh.surface_add_vertex(p)
	_trail_mesh.surface_end()
