class_name ArmyView
extends Node3D
## Dessine tous les soldats avec quelques appels de dessin : chaque pièce (torse, jambe, arme…) est un MultiMesh.
## Les poses viennent de FighterView, utilisé ici comme simple squelette sans maillage.

const BONES: int = 13
const FAR: float = 32.0

var views: Dictionary = {}       ## index d'unité -> FighterView
var _groups: Dictionary = {}     ## type d'unité -> {multis: Array, indices: Array}
var _tick: int = 0
var _late: Dictionary = {}       ## temps accumulé des soldats éloignés


func build(battle: Battle, skip_units: Array) -> void:
	var by_type: Dictionary = {}
	for u in battle.units:
		if not u.index in skip_units:
			if not by_type.has(u.id):
				by_type[u.id] = []
			by_type[u.id].append(u)
	for id: String in by_type:
		var members: Array = by_type[id]
		# Un modèle complet par type, fusionné pièce par pièce.
		var model := FighterView.new()
		model.setup(members[0], MeshKit.CLOTH, false)
		var multis: Array = []
		for bone: Node3D in _bones(model):
			var mesh: ArrayMesh = MeshKit.bake(bone) if bone != null else null
			if mesh == null:
				multis.append(null)
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = mesh
			mm.instance_count = members.size()
			for i in members.size():
				var c: Color = battle.teams[members[i].team].color.srgb_to_linear()
				# Légère variation : une troupe, pas des clones.
				mm.set_instance_custom_data(i, c * (0.85 + 0.3 * fmod(i * 0.618, 1.0)))
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.custom_aabb = AABB(Vector3(-70, -2, -70), Vector3(140, 8, 140))
			add_child(node)
			multis.append(mm)
		model.free()
		MeshKit.skip = true
		for i in members.size():
			var v := FighterView.new()
			v.setup(members[i], MeshKit.CLOTH, false)
			views[members[i].index] = v
		MeshKit.skip = false
		_groups[id] = {"multis": multis, "units": members}


func _exit_tree() -> void:
	# Les squelettes ne sont pas dans l'arbre : il faut les libérer à la main.
	for v: FighterView in views.values():
		v.free()
	views.clear()


func _bones(v: FighterView) -> Array:
	return [v.body, v.torso, v.head, v.legs[0], v.legs[1], v.knees[0], v.knees[1], v.arms[0], v.arms[1], v.fore[0], v.fore[1], v.weapon, v.shield]


func update_army(dt: float, eye: Vector3) -> void:
	_tick += 1
	for id: String in _groups:
		var multis: Array = _groups[id]["multis"]
		var members: Array = _groups[id]["units"]
		for i in members.size():
			var u: Unit = members[i]
			var key: int = u.index
			# Les cadavres ne bougent plus, les soldats lointains sont animés une image sur trois.
			if u.fled or (u.state == Fighter.State.DEAD and u.state_time > 1.5):
				if not _late.has(key) or _late[key] >= 0.0:
					_late[key] = -1.0
					if u.fled:
						for mm: MultiMesh in multis:
							if mm != null:
								mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
				continue
			var step: float = dt + float(_late.get(key, 0.0))
			if absf(u.pos.x - eye.x) + absf(u.pos.y - eye.z) > FAR and (_tick + key) % 3 != 0:
				_late[key] = step
				continue
			_late[key] = 0.0
			var v: FighterView = views[key]
			v.update_view(step)
			var root: Transform3D = v.transform * v.body.transform
			var torso: Transform3D = root * v.torso.transform
			var left: Transform3D = root * v.legs[0].transform
			var right: Transform3D = root * v.legs[1].transform
			_put(multis, 0, i, root)
			_put(multis, 1, i, torso)
			_put(multis, 2, i, torso * v.head.transform)
			_put(multis, 3, i, left)
			_put(multis, 4, i, right)
			_put(multis, 5, i, left * v.knees[0].transform)
			_put(multis, 6, i, right * v.knees[1].transform)
			_put(multis, 7, i, root * v.arms[0].transform)
			_put(multis, 8, i, root * v.arms[1].transform)
			_put(multis, 9, i, root * v.fore[0].transform)
			_put(multis, 10, i, root * v.fore[1].transform)
			_put(multis, 11, i, root * v.weapon.transform)
			if v.shield != null:
				_put(multis, 12, i, root * v.shield.transform)


func _put(multis: Array, bone: int, i: int, at: Transform3D) -> void:
	if multis[bone] != null:
		(multis[bone] as MultiMesh).set_instance_transform(i, at)
