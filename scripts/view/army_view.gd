class_name ArmyView
extends Node3D
## Anime tous les soldats. Les proches à chaque image, les lointains moins souvent et sans ombre.

const NEAR: float = 18.0
const FAR: float = 36.0

var views: Dictionary = {}       ## index d'unité -> FighterView
var _units: Array[Unit] = []
var _tick: int = 0
var _late: Dictionary = {}       ## temps accumulé des soldats éloignés


func build(battle: Battle, skip_units: Array) -> void:
	for u in battle.units:
		if u.index in skip_units:
			continue
		var v := FighterView.new()
		add_child(v)
		v.setup(u, battle.teams[u.team].color, false)
		views[u.index] = v
		_units.append(u)
		_late[u.index] = 0.0


func update_army(dt: float, eye: Vector3) -> void:
	_tick += 1
	for u in _units:
		var v: FighterView = views[u.index]
		if u.fled:
			v.visible = false
			continue
		# Les corps à terre ne bougent plus.
		if u.state == Fighter.State.DEAD and u.state_time > 2.5:
			continue
		var distance: float = Vector2(u.pos.x - eye.x, u.pos.y - eye.z).length()
		var every: int = 1 if distance < NEAR else (2 if distance < FAR else 4)
		_late[u.index] += dt
		if (_tick + u.index) % every != 0:
			# Position toujours exacte, seule la pose attend.
			v.position = Vector3(u.pos.x, 0, u.pos.y)
			continue
		v.set_shadow(distance < FAR)
		v.update_view(_late[u.index])
		_late[u.index] = 0.0
