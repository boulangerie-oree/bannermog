class_name PlayerInput
extends Node
## Traduit clavier et souris en Command. La direction du coup suit le dernier geste de souris.

const SENSITIVITY: float = 0.0025

var cam_yaw: float = 0.0
var cam_pitch: float = -0.22
var lock_on: bool = true
var free_look: bool = false  ## verrouillage demandé mais sans cible : la souris tourne la caméra
var dir: int = 1
var sensitivity_scale: float = 1.0
var _gesture: Vector2 = Vector2.ZERO
var _dodge: bool = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: Vector2 = event.relative
		_gesture = _gesture * 0.6 + motion * sensitivity_scale
		if _gesture.length() > 14.0:
			if absf(_gesture.x) > absf(_gesture.y):
				dir = Fighter.Dir.RIGHT if _gesture.x > 0.0 else Fighter.Dir.LEFT
			else:
				dir = Fighter.Dir.THRUST if _gesture.y > 0.0 else Fighter.Dir.UP
		if not lock_on or free_look:
			cam_yaw -= motion.x * SENSITIVITY * sensitivity_scale
			cam_pitch = clampf(cam_pitch - motion.y * SENSITIVITY * sensitivity_scale, -0.9, 0.4)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			_dodge = true
		elif event.physical_keycode == KEY_TAB:
			lock_on = not lock_on


func clear() -> void:
	_dodge = false
	_gesture = Vector2.ZERO


func command(me: Fighter, foe: Fighter, dt: float) -> Command:
	var cmd := Command.new()
	# En bataille, il n'y a pas toujours de cible verrouillée.
	var locked: bool = lock_on and foe != null and foe.alive()
	var to_foe: Vector2 = foe.pos - me.pos if foe != null else Vector2.ZERO
	if locked:
		cam_yaw = lerp_angle(cam_yaw, atan2(to_foe.x, to_foe.y), minf(1.0, 8.0 * dt))
		cam_pitch = lerpf(cam_pitch, -0.22, minf(1.0, 4.0 * dt))
	var forward := Vector2(sin(cam_yaw), cos(cam_yaw))
	var right := Vector2(-forward.y, forward.x)
	# Touches physiques : WASD correspond à ZQSD sur un clavier français.
	var x: float = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var y: float = float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	cmd.move = (forward * y + right * x).limit_length(1.0)
	cmd.face = atan2(to_foe.x, to_foe.y) if lock_on and foe != null else cam_yaw
	cmd.dir = dir
	cmd.attack_held = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	cmd.block_held = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	cmd.sprint = Input.is_physical_key_pressed(KEY_SHIFT)
	cmd.dodge = _dodge
	_dodge = false
	return cmd
