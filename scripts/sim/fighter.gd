class_name Fighter
extends RefCounted
## Règles d'un combattant : aucun affichage ici (utilisable par un serveur).

enum Dir { UP, RIGHT, THRUST, LEFT }
enum Steed { NONE, RIDDEN, WAITING, DEAD }
enum State { IDLE, WINDUP, RELEASE, RECOVERY, BLOCK, STAGGER, DODGE, DEAD }
const DIR_KEYS: Array[String] = ["up", "right", "thrust", "left"]

var id: String
var stats: Dictionary
var pos: Vector2 = Vector2.ZERO
var yaw: float = 0.0
var velocity: Vector2 = Vector2.ZERO
var health: float
var stamina: float
var state: State = State.IDLE
var state_time: float = 0.0
var state_length: float = 0.0
var dir: int = Dir.RIGHT
var charge: float = 0.0
var has_hit: bool = false
var invulnerable: float = 0.0
var block_age: float = 0.0
var dodge_dir: Vector2 = Vector2.ZERO
var damage_bonus: float = 1.0  ## aura d'étendard
var armor_bonus: float = 0.0
var steed: int = Steed.NONE
var course: float = 0.0        ## où va le cheval ; `yaw` reste la direction du regard et des coups
var steed_health: float = 0.0
var steed_max: float = 1.0
var breed: Dictionary = {}      ## ce que son cheval a de particulier : multiplie les réglages « horse »
var coat: int = -1              ## robe choisie, -1 : celle du camp
var steed_pos: Vector2 = Vector2.ZERO   ## où le cheval attend, ou gît
var _attack_was_held: bool = false
var _queued_attack: float = 0.0
var _block_was_held: bool = false
var _queued_dodge: float = 0.0


func _init(fighter_id: String, balance: Dictionary) -> void:
	id = fighter_id
	stats = balance["fighters"][fighter_id]
	health = stats["health"]
	stamina = stats["stamina"]


func forward() -> Vector2:
	return Vector2(sin(yaw), cos(yaw))


func mounted() -> bool:
	return steed == Steed.RIDDEN


func climb(balance: Dictionary) -> void:
	if steed == Steed.NONE:
		steed_max = float(balance["horse"]["health"]) * float(breed.get("health", 1.0))
		steed_health = steed_max
		course = yaw
	else:
		pos = steed_pos
	steed = Steed.RIDDEN


## Il quitte la selle ; le cheval attend là, ou gît.
func unseat(dead: bool = false) -> void:
	steed = Steed.DEAD if dead else Steed.WAITING
	steed_pos = pos
	# À terre, du côté gauche.
	pos += Vector2(cos(course), -sin(course)) * 1.1
	velocity = Vector2.ZERO


func alive() -> bool:
	return state != State.DEAD


func set_state(s: State, length: float = 0.0) -> void:
	state = s
	state_time = 0.0
	state_length = length


func progress() -> float:
	return clampf(state_time / state_length, 0.0, 1.0) if state_length > 0.0 else 1.0


func step(cmd: Command, dt: float, balance: Dictionary) -> void:
	if state == State.DEAD:
		state_time += dt
		velocity = Vector2.ZERO
		return
	state_time += dt
	invulnerable = maxf(0.0, invulnerable - dt)
	_queued_attack = maxf(0.0, _queued_attack - dt)
	var pressed: bool = cmd.attack_held and not _attack_was_held
	_attack_was_held = cmd.attack_held
	if pressed:
		_queued_attack = 0.25
	var block_pressed: bool = cmd.block_held and not _block_was_held
	_block_was_held = cmd.block_held
	# Une esquive demandée un peu tôt est gardée en mémoire.
	_queued_dodge = 0.2 if cmd.dodge else maxf(0.0, _queued_dodge - dt)
	var costs: Dictionary = balance["costs"]
	var speed: float = stats["walk_speed"]
	var turn: float = 9.0

	match state:
		State.IDLE:
			if not _try_dodge(cmd, balance):
				if cmd.block_held:
					dir = cmd.dir
					block_age = 0.0
					set_state(State.BLOCK)
				elif _queued_attack > 0.0 and stamina >= 1.0:
					_start_attack(cmd.dir, costs)
		State.BLOCK:
			speed *= 0.55
			block_age += dt
			if cmd.dir != dir:
				dir = cmd.dir
				block_age = 0.0
			if pressed and stamina >= 1.0:
				_start_attack(cmd.dir, costs)
			elif not cmd.block_held:
				set_state(State.IDLE)
			else:
				_try_dodge(cmd, balance)
		State.WINDUP:
			speed *= 0.65
			turn = 6.0
			var windup: float = stats["windup"]
			if block_pressed and stamina >= float(costs["feint"]):
				stamina -= costs["feint"]
				dir = cmd.dir
				block_age = 0.0
				_queued_attack = 0.0
				set_state(State.BLOCK)
			elif state_time >= windup:
				charge = clampf((state_time - windup) / float(balance["charge"]["time"]), 0.0, 1.0)
				if not cmd.attack_held or state_time >= windup + float(balance["charge"]["max_hold"]):
					has_hit = false
					set_state(State.RELEASE, stats["release"])
		State.RELEASE:
			speed *= 0.5
			turn = 2.5
			if state_time >= state_length:
				set_state(State.RECOVERY, stats["recovery"])
		State.RECOVERY:
			speed *= 0.6
			turn = 4.0
			if state_time >= state_length:
				set_state(State.IDLE)
		State.STAGGER:
			speed *= 0.2
			turn = 2.0
			if state_time >= state_length:
				set_state(State.IDLE)
		State.DODGE:
			turn = 0.0
			if state_time >= state_length:
				set_state(State.RECOVERY, balance["dodge"]["recovery"])

	var move: Vector2 = cmd.move.limit_length(1.0)
	var sprinting: bool = not mounted() and cmd.sprint and state == State.IDLE and move.length() > 0.1 and stamina > 1.0
	if sprinting:
		speed = stats["sprint_speed"]
		stamina -= float(costs["sprint_per_s"]) * dt
	if mounted():
		_ride(move, cmd.sprint, dt, balance["horse"])
	elif state == State.DODGE:
		velocity = dodge_dir * float(stats["dodge_speed"]) * (1.0 - 0.5 * progress())
	else:
		velocity = velocity.move_toward(move * speed, 22.0 * dt)
	pos += velocity * dt
	yaw = rotate_toward(yaw, cmd.face, turn * dt)
	if mounted():
		# En selle, on ne se retourne pas tout à fait.
		var twist: float = balance["horse"]["twist"]
		yaw = course + clampf(angle_difference(course, yaw), -twist, twist)

	if (state == State.IDLE or state == State.BLOCK or state == State.RECOVERY) and not sprinting:
		var regen: float = stats["stamina_regen"]
		if state == State.BLOCK:
			regen *= 0.35
		stamina = minf(stats["stamina"], stamina + regen * dt)
	stamina = maxf(0.0, stamina)


## Le cheval va où on le pousse, mais il lui faut de la place pour tourner et du temps pour s'élancer.
func _ride(move: Vector2, gallop: bool, dt: float, h: Dictionary) -> void:
	var v: float = velocity.length()
	var goal: float = 0.0
	if move.length() > 0.1:
		var way: float = atan2(move.x, move.y)
		var off: float = absf(angle_difference(course, way))
		course = wrapf(rotate_toward(course, way, lerpf(_bred(h, "turn_slow"), _bred(h, "turn_fast"), clampf(v / float(h["gallop"]), 0.0, 1.0)) * dt), -PI, PI)
		goal = _bred(h, "gallop" if gallop else "trot") * move.length() * clampf(1.25 - off * 0.55, 0.0, 1.0)
		goal = maxf(goal, 1.2 * move.length())
	v = move_toward(v, goal, (_bred(h, "accel") if goal > v else float(h["brake"])) * dt)
	velocity = Vector2(sin(course), cos(course)) * v


func _bred(h: Dictionary, key: String) -> float:
	return float(h[key]) * float(breed.get(key, 1.0))


func lancer() -> bool:
	return stats.get("look", {}).get("weapon", "") == "lance"


func _start_attack(d: int, costs: Dictionary) -> void:
	dir = Dir.THRUST if lancer() else d
	charge = 0.0
	_queued_attack = 0.0
	stamina = maxf(0.0, stamina - float(costs["attack"]))
	set_state(State.WINDUP, stats["windup"])


func _try_dodge(cmd: Command, balance: Dictionary) -> bool:
	var cost: float = balance["costs"]["dodge"]
	if mounted() or _queued_dodge <= 0.0 or stamina < cost:
		return false
	stamina -= cost
	_queued_dodge = 0.0
	dodge_dir = cmd.move.normalized() if cmd.move.length() > 0.1 else -forward()
	invulnerable = balance["dodge"]["invulnerable"]
	set_state(State.DODGE, balance["dodge"]["time"])
	return true
