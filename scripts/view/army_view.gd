class_name ArmyView
extends Node3D
## Anime tous les soldats. Les proches à chaque image, les lointains moins souvent et sans ombre.

const NEAR: float = 18.0
const SOFT: float = 11.0         ## au-delà, l'ombre se contente d'une silhouette grossière
const FAR: float = 36.0
const CLOSE: float = 4.0         ## en deçà, l'ombre vient du modèle complet

var views: Dictionary = {}       ## index d'unité -> FighterView
var _units: Array[Unit] = []
var _battle: Battle
var _beat: Array[float] = [0.0, 0.0]     ## cadence du pas de chaque armée, de 0 à 1
var _tick: int = 0
var _wake: float = 0.0
var _late: Dictionary = {}       ## temps accumulé des soldats éloignés


func build(battle: Battle, skip_units: Array) -> void:
	_battle = battle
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
	_wake += dt
	_cadence(dt)
	for u in _units:
		var v: FighterView = views[u.index]
		if u.fled:
			v.visible = false
			continue
		# Les corps à terre ne bougent plus.
		if u.state == Fighter.State.DEAD and u.state_time > (16.0 if u.steed == Fighter.Steed.WAITING else 2.5):
			continue
		var distance: float = Vector2(u.pos.x - eye.x, u.pos.y - eye.z).length()
		var every: int = 1 if distance < NEAR else (2 if distance < FAR else 4)
		_late[u.index] += dt
		if (_tick + u.index) % every != 0:
			# Position toujours exacte, seule la pose attend.
			v.settle()
			continue
		v.set_detail(distance)
		v.set_shadow(1 if distance < CLOSE else 2 if distance < SOFT else (3 if distance < FAR else 0))
		var free: bool = u.group == "hero" or u.routed or _battle.teams[u.team].orders.get(u.group, Team.Order.CHARGE) == Team.Order.CHARGE
		v.beat = -1.0 if free else fposmod(_beat[u.team] + (u.index % 7 - 3) * 0.012, 1.0)
		# Ceux qui attendent cherchent l'ennemi des yeux ; les bandes brandissent leurs armes pour se donner du cœur.
		var calm: bool = u.state == Fighter.State.IDLE and not u.routed and u.velocity.length() < 0.6
		if distance < FAR * 1.6:
			v.gaze = 0.55 * sin(_wake * 0.37 + u.index * 2.3) * sin(_wake * 0.21 + u.index) if calm else 0.0
		if calm and v.cheer <= 0.0 and _wake < 40.0 and _battle.teams[u.team].army == "bandits" and randf() < 0.05 * _late[u.index] * 4.0:
			v.cheer = randf_range(0.8, 2.0)
		v.update_view(_late[u.index])
		_late[u.index] = 0.0


## Le tambour de chaque armée : avance à la vitesse moyenne de ceux qui marchent en rang.
func _cadence(dt: float) -> void:
	for i in 2:
		var sum: float = 0.0
		var n: int = 0
		for u in _units:
			if u.team == i and not u.fled and u.alive() and u.velocity.length() > 0.5:
				sum += u.velocity.length()
				n += 1
		if n > 0:
			_beat[i] = fmod(_beat[i] + dt * FighterView.cycles(sum / n), 1.0)
