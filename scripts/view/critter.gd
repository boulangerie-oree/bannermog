class_name Critter
extends Node3D
## Poule, mouton ou chien : marche un peu, picore ou broute, s'écarte du joueur ; le chien, lui, vient le voir. Purement visuel, chacun le voit à sa façon.

var hen: bool = true
var dog: bool = false
var _legs: Array[MeshInstance3D] = []
var home: Vector2
var roam: float = 2.2
var scene: VillageScene
var scare: Vector2 = Vector2(INF, INF)   ## joueur à fuir
var voice: AudioStreamPlayer3D
var _call: float = randf_range(1.0, 12.0)
var _body: MeshInstance3D
var _rng := RandomNumberGenerator.new()
var _goal: Vector2
var _wait: float = 0.0
var _t: float = 0.0
var _peck: float = 0.0


static func make(model: String, at: Vector2, seed_value: int, in_scene: VillageScene) -> Critter:
	var c := Critter.new()
	c.dog = model == "chien"
	c.hen = not model.begins_with("mouton") and not c.dog
	c.home = at
	c.roam = 2.2 if c.hen else 1.3
	c.scene = in_scene
	c._rng.seed = seed_value
	c._goal = at
	c._wait = c._rng.randf() * 4.0
	c._t = c._rng.randf() * 10.0
	c._body = MeshInstance3D.new()
	c._body.mesh = Nature.model(model)
	c._body.visibility_range_end = 45.0 if c.hen else 90.0
	c.add_child(c._body)
	if c.dog:
		c.roam = 5.0
		c._body.visibility_range_end = 90.0
		for i in 4:
			var leg := MeshInstance3D.new()
			leg.mesh = Nature.model("chien_patte")
			leg.position = Vector3(-0.07 if i % 2 == 0 else 0.07, 0.37, 0.14 if i < 2 else -0.27)
			c._body.add_child(leg)
			c._legs.append(leg)
	c.position = Vector3(at.x, in_scene.ground.level(at.x, at.y), at.y)
	c.rotation.y = c._rng.randf() * TAU
	c.scale = Vector3.ONE * c._rng.randf_range(0.9, 1.1)
	return c


func _process(delta: float) -> void:
	_t += delta
	_call -= delta
	if _call < 0.0 and voice != null:
		voice.play()
		_call = randf_range(5.0, 18.0) if hen else randf_range(14.0, 45.0)
	var at := Vector2(position.x, position.z)
	if dog:
		_follow(at, delta)
		return
	var speed: float = 0.45 if hen else 0.35
	var fear: Vector2 = at - scare
	if fear.length() < (1.6 if hen else 1.1):
		_call = minf(_call, 0.3)
		_goal = at + fear.normalized() * 1.5
		_wait = 0.0
		speed = 2.2 if hen else 1.0
	var way: Vector2 = _goal - at
	if _wait > 0.0 or way.length() < 0.08:
		if _wait <= 0.0:
			_wait = _rng.randf_range(2.0, 6.0) if hen else _rng.randf_range(6.0, 16.0)
		_wait -= delta
		if _wait <= 0.0:
			_goal = home + Vector2.from_angle(_rng.randf() * TAU) * roam * sqrt(_rng.randf())
		if hen:
			# Deux ou trois coups de bec, puis la tête haute.
			var beat: float = fmod(_t, 2.6)
			_peck = lerpf(_peck, 0.95 + 0.18 * sin(_t * 17.0) if beat < 1.3 else 0.0, minf(1.0, 12.0 * delta))
			_body.rotation = Vector3(_peck, 0, 0)
			_body.position.y = -0.03 * _peck
		else:
			_body.rotation = Vector3(sin(_t * 0.7) * 0.012, sin(_t * 0.31) * 0.05, 0)
		return
	_peck = 0.0
	var step: Vector2 = way.normalized() * minf(speed * delta, way.length())
	var next: Vector2 = scene.slide(at + step, 0.12 if hen else 0.45)
	if next.distance_to(at) < step.length() * 0.4:
		_goal = at
	position = Vector3(next.x, scene.ground.level(next.x, next.y), next.y)
	rotation.y = lerp_angle(rotation.y, atan2(way.x, way.y), minf(1.0, 7.0 * delta))
	var pace: float = _t * speed * (26.0 if hen else 11.0)
	_body.rotation = Vector3(sin(pace) * (0.10 if hen else 0.02), 0, sin(pace * 0.5) * (0.07 if hen else 0.025))
	_body.position.y = absf(sin(pace * 0.5)) * (0.012 if hen else 0.02)


## Le chien trotte à ses affaires ; si l'on passe près de lui, il vient et marche à côté.
func _follow(at: Vector2, delta: float) -> void:
	var near: Vector2 = scare - at
	var speed: float = 1.1
	if near.length() < 7.0 and fmod(_t, 40.0) < 26.0:
		_wait = 0.0
		_goal = scare - near.normalized() * 1.3 if near.length() > 1.7 else at
		speed = 1.1 if near.length() < 2.6 else 3.6
	var way: Vector2 = _goal - at
	var moving: bool = way.length() > 0.12 and _wait <= 0.0
	if moving:
		var step: Vector2 = way.normalized() * minf(speed * delta, way.length())
		var next: Vector2 = scene.slide(at + step, 0.35)
		if next.distance_to(at) < step.length() * 0.3:
			_goal = at
		position = Vector3(next.x, scene.ground.level(next.x, next.y), next.y)
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.y), minf(1.0, 8.0 * delta))
	else:
		_wait -= delta
		if near.length() < 7.0:
			rotation.y = lerp_angle(rotation.y, atan2(near.x, near.y), minf(1.0, 3.0 * delta))
		elif _wait <= 0.0 and way.length() <= 0.12:
			_wait = _rng.randf_range(3.0, 9.0)
			_goal = home + Vector2.from_angle(_rng.randf() * TAU) * roam * sqrt(_rng.randf())
	# Trot : pattes opposées en diagonale ; à l'arrêt il souffle et remue l'arrière-train.
	_peck = lerpf(_peck, 1.0 if moving else 0.0, minf(1.0, 8.0 * delta))
	var beat: float = _t * (9.0 if speed < 2.0 else 15.0)
	for i in 4:
		_legs[i].rotation.x = sin(beat + (PI if i == 1 or i == 2 else 0.0)) * (0.35 if speed < 2.0 else 0.62) * _peck
	_body.position.y = absf(sin(beat)) * 0.022 * _peck
	_body.rotation = Vector3(sin(beat * 2.0) * 0.02 * _peck, sin(_t * 11.0) * 0.035 * (1.0 - _peck), 0)
