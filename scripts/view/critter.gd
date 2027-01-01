class_name Critter
extends Node3D
## Poule ou mouton : marche un peu, picore ou broute, s'écarte du joueur. Purement visuel, chacun le voit à sa façon.

var hen: bool = true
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
	c.hen = not model.begins_with("mouton")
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
	c.position = Vector3(at.x, 0, at.y)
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
	position = Vector3(next.x, 0, next.y)
	rotation.y = lerp_angle(rotation.y, atan2(way.x, way.y), minf(1.0, 7.0 * delta))
	var pace: float = _t * speed * (26.0 if hen else 11.0)
	_body.rotation = Vector3(sin(pace) * (0.10 if hen else 0.02), 0, sin(pace * 0.5) * (0.07 if hen else 0.025))
	_body.position.y = absf(sin(pace * 0.5)) * (0.012 if hen else 0.02)
