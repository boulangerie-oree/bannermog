class_name AiInput
extends RefCounted
## Adversaire contrôlé par l'ordinateur. Ne triche pas : il réagit avec un délai.

var level: Dictionary
var rng := RandomNumberGenerator.new()
var _think: float = 1.0
var _seen_attack: float = 0.0
var _decided: bool = false
var _block_dir: int = -1
var _block_for: float = 0.0
var _parry_delay: float = -1.0
var _hold: float = 0.0
var _feint: bool = false
var _dir: int = 1
var _strafe: float = 1.0
var _strafe_for: float = 1.0
var _dodge: bool = false
var cunning: float = 0.0          ## 0 à 1 : lit l'adversaire, attend sa faute, frappe où il ne garde pas
var _habits: Array[float] = [1.0, 1.0, 1.0, 1.0]   ## directions d'attaque déjà vues chez l'adversaire
var _was: int = -1                ## état de l'adversaire à l'instant d'avant


func _init(level_data: Dictionary, seed_value: int = 0) -> void:
	level = level_data
	cunning = float(level.get("cunning", 0.0))
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()


func command(me: Fighter, foe: Fighter, dt: float) -> Command:
	var cmd := Command.new()
	var to_foe: Vector2 = foe.pos - me.pos
	var distance: float = to_foe.length()
	var ahead: Vector2 = to_foe.normalized()
	cmd.face = atan2(to_foe.x, to_foe.y)
	cmd.dir = _dir
	if not me.alive() or not foe.alive():
		return cmd
	_think -= dt
	_block_for -= dt
	_strafe_for -= dt
	if _strafe_for <= 0.0:
		_strafe = [-1.0, 0.0, 1.0][rng.randi_range(0, 2)]
		_strafe_for = rng.randf_range(0.6, 1.8)

	if cunning > 0.0 and foe.state != _was:
		if foe.state == Fighter.State.RELEASE:
			_habits[foe.dir] += 1.0
		elif foe.state == Fighter.State.RECOVERY and rng.randf() < cunning:
			# Le coup de l'autre est parti : c'est le moment de répondre.
			_think = minf(_think, 0.12)
			_block_for = minf(_block_for, 0.0)
			_feint = false
		_was = foe.state

	var threatened: bool = (foe.state == Fighter.State.WINDUP or foe.state == Fighter.State.RELEASE) and distance < float(foe.stats["reach"]) + 1.0
	if threatened:
		_seen_attack += dt
		if _seen_attack >= float(level["reaction"]) and not _decided:
			_decided = true
			var roll: float = rng.randf()
			if roll < float(level["dodge_chance"]):
				_dodge = true
			elif roll < float(level["dodge_chance"]) + float(level["block_chance"]):
				var needed: int = Duel.block_needed(foe.dir)
				_block_dir = needed if rng.randf() < lerpf(float(level["right_dir"]), 1.0, cunning * _habit(foe.dir)) else (needed + rng.randi_range(1, 3)) % 4
				_block_for = 1.4
				_parry_delay = 0.0 if rng.randf() < float(level["parry_chance"]) else -1.0
	else:
		_seen_attack = 0.0
		_decided = false
		_block_for = minf(_block_for, 0.15)

	# Déplacement : garder la bonne distance en tournant autour.
	var ideal: float = float(me.stats["reach"]) * 0.85
	if me.stamina < 25.0:
		ideal += 1.4
	if cunning > 0.0 and me.state == Fighter.State.IDLE and _think > 0.35 and foe.state != Fighter.State.STAGGER and foe.state != Fighter.State.RECOVERY:
		# Entre deux assauts, il reste juste hors d'atteinte.
		ideal = maxf(ideal, lerpf(ideal, float(foe.stats["reach"]) + 0.35, cunning))
	var forward_amount: float = clampf((distance - ideal) * 1.5, -1.0, 1.0)
	cmd.move = ahead * forward_amount + ahead.orthogonal() * _strafe * 0.5
	cmd.sprint = distance > 5.0

	if _dodge:
		_dodge = false
		cmd.dodge = true
		cmd.move = ahead.orthogonal() * (_strafe if _strafe != 0.0 else 1.0) - ahead * 0.4
		return cmd

	var attacking: bool = me.state == Fighter.State.WINDUP
	if _block_for > 0.0 and _block_dir >= 0 and not attacking:
		cmd.dir = _block_dir
		# Pour une parade parfaite, la garde se lève au dernier moment.
		if _parry_delay < 0.0:
			cmd.block_held = true
		else:
			var impact: float = float(foe.stats["windup"]) + float(foe.stats["release"]) * 0.5
			var elapsed: float = foe.state_time + (float(foe.stats["windup"]) if foe.state == Fighter.State.RELEASE else 0.0)
			cmd.block_held = impact - elapsed <= 0.26
		return cmd

	if attacking:
		_hold -= dt
		cmd.attack_held = _hold > 0.0
		if _feint and me.state_time > float(me.stats["windup"]) * 0.6:
			_feint = false
			cmd.block_held = true
			cmd.dir = _dir
			_dir = (_dir + rng.randi_range(1, 3)) % 4
			_think = 0.18
	elif me.state == Fighter.State.IDLE and _think <= 0.0 and distance <= float(me.stats["reach"]) * 1.02 and me.stamina > 15.0:
		_dir = _opening(foe)
		cmd.dir = _dir
		cmd.attack_held = true
		_hold = float(me.stats["windup"]) + (rng.randf_range(0.0, 0.6) if rng.randf() < 0.3 else 0.0)
		_feint = rng.randf() < float(level["feint_chance"])
		var pause: float = level["attack_every"]
		_think = pause * rng.randf_range(0.6, 1.4)
		if foe.state == Fighter.State.STAGGER or (cunning > 0.0 and foe.state == Fighter.State.RECOVERY):
			_feint = false
	elif foe.state == Fighter.State.STAGGER:
		_think = minf(_think, float(level["reaction"]))
	return cmd


## À quel point cette attaque est une habitude de l'adversaire : 0 (jamais vue) à 1 (il ne fait que ça).
func _habit(dir: int) -> float:
	var sum: float = 0.0
	for h in _habits:
		sum += h
	return clampf((_habits[dir] / sum - 0.15) * 1.6, 0.0, 1.0)


## Où frapper : au hasard, ou là où la garde levée ne couvre pas.
func _opening(foe: Fighter) -> int:
	var dir: int = rng.randi_range(0, 3)
	if foe.state == Fighter.State.BLOCK and rng.randf() < cunning:
		for i in 4:
			if Duel.block_needed(dir) != foe.dir:
				break
			dir = (dir + 1) % 4
	return dir
