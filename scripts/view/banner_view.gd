class_name BannerView
extends Node3D
## L'étendard d'une armée : porté dans le dos, planté au sol, ou à terre. Le mog brille tant qu'il tient.

var team: Team
var _cloth: Array[MeshInstance3D] = []
var _mog: Node3D
var _ring: MeshInstance3D
var _light: OmniLight3D
var _t: float = 0.0
var _fall: float = 0.0

const GLOW: Dictionary = {"fer": Color("9fc4ff"), "braise": Color("ff9a4a"), "vigie": Color("7dffc0")}


func setup(t: Team) -> void:
	team = t
	var gold := MeshKit.mat(Color("d6a93f"), 0.6, 0.4)
	var glow: Color = GLOW[t.boon]
	MeshKit.cyl(self, 0.035, 0.045, 3.6, MeshKit.mat(Color("5b3f2a")), Vector3(0, 1.8, 0))
	MeshKit.box(self, Vector3(1.0, 0.06, 0.06), gold, Vector3(0, 3.3, 0))
	# Toile en bandes, qui ondule.
	for i in 5:
		_cloth.append(MeshKit.box(self, Vector3(0.9 - (0.12 * maxi(0, i - 2)), 0.3, 0.03), MeshKit.mat(t.color), Vector3(0, 3.12 - 0.29 * i, 0)))
	# Emblème : couronne fendue, serment (chevrons) ou bourse du percepteur.
	var emblem := Node3D.new()
	_cloth[1].add_child(emblem)
	emblem.position = Vector3(0, -0.15, 0)
	for face: float in [-1.0, 1.0]:
		match t.army:
			"valbrume":
				for i: int in [-1, 0, 1]:
					MeshKit.box(emblem, Vector3(0.12, 0.26 if i else 0.34, 0.02), gold, Vector3(0.16 * i, 0, 0.02 * face))
			"fer_serment":
				for i in 2:
					for side: float in [-1.0, 1.0]:
						MeshKit.box(emblem, Vector3(0.3, 0.08, 0.02), gold, Vector3(0.12 * side, 0.1 - 0.16 * i, 0.02 * face), Vector3(0, 0, -0.5 * side))
			_:
				MeshKit.cyl(emblem, 0.18, 0.18, 0.02, gold, Vector3(0, 0, 0.02 * face), Vector3(PI / 2.0, 0, 0), 9)
	_mog = Node3D.new()
	_mog.position = Vector3(0, 3.85, 0)
	add_child(_mog)
	var crystal := MeshKit.mat(glow, 0.0, 0.3, 2.2)
	MeshKit.cyl(_mog, 0.0, 0.14, 0.32, crystal, Vector3(0, 0.16, 0), Vector3.ZERO, 5)
	MeshKit.cyl(_mog, 0.14, 0.0, 0.2, crystal, Vector3(0, -0.1, 0), Vector3.ZERO, 5)
	_light = OmniLight3D.new()
	_light.light_color = glow
	_light.omni_range = 7.0
	_light.visible = false
	_mog.add_child(_light)
	# Cercle au sol : portée de l'aura.
	var torus := TorusMesh.new()
	torus.inner_radius = t.aura_radius - 0.12
	torus.outer_radius = t.aura_radius
	torus.rings = 64
	torus.ring_segments = 3
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(glow, 0.45)
	_ring.material_override = m
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


func update_banner(dt: float, chief: Unit) -> void:
	_t += dt
	for i in _cloth.size():
		_cloth[i].position.z = sin(_t * 3.0 - i * 0.7) * 0.035 * i
	_mog.rotation.y += dt
	_light.visible = team.banner == Team.Banner.PLANTED
	_ring.visible = _light.visible
	var ground := Vector3(team.banner_pos.x, 0, team.banner_pos.y)
	match team.banner:
		Team.Banner.CARRIED:
			# Dans le dos du chef ; il le brandit pendant qu'il le plante.
			var back: Vector2 = chief.forward() * (-0.32 if team.planting <= 0.0 else 0.7)
			position = Vector3(chief.pos.x + back.x, 0.35 if team.planting <= 0.0 else team.planting * 1.2, chief.pos.y + back.y)
			rotation = Vector3(-0.12, chief.yaw, 0) if team.planting <= 0.0 else Vector3(0, chief.yaw, 0)
			scale = Vector3.ONE * 0.85
		Team.Banner.PLANTED:
			position = ground
			rotation.x = sin(_t * 30.0) * 0.03 if team.banner_health < 99.0 and fmod(_t, 1.0) < 0.3 else 0.0
			scale = Vector3.ONE * 1.1
		Team.Banner.FALLEN:
			_fall = minf(1.0, _fall + dt * 1.6)
			position = ground + Vector3(0, 0.08, 0)
			rotation.x = PI / 2.0 * _fall * _fall
