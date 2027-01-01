class_name Duel
extends RefCounted
## Arbitre du combat. Avance les combattants et résout les coups. Émet des évènements pour l'affichage.

var balance: Dictionary
var fighters: Array[Fighter] = []
var events: Array[Dictionary] = []
var time: float = 0.0


static func load_balance() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))


func _init(first: String, second: String, data: Dictionary = {}) -> void:
	balance = data if not data.is_empty() else load_balance()
	fighters = [Fighter.new(first, balance), Fighter.new(second, balance)]
	fighters[0].pos = Vector2(0, -3.5)
	fighters[1].pos = Vector2(0, 3.5)
	fighters[1].yaw = PI


func winner() -> int:
	if not fighters[0].alive():
		return 1
	if not fighters[1].alive():
		return 0
	return -1


func step(commands: Array[Command], dt: float) -> void:
	events.clear()
	time += dt
	for i in 2:
		fighters[i].step(commands[i], dt, balance)
	_separate()
	for i in 2:
		_resolve(fighters[i], fighters[1 - i])


func _separate() -> void:
	var a: Fighter = fighters[0]
	var b: Fighter = fighters[1]
	var delta: Vector2 = b.pos - a.pos
	var distance: float = delta.length()
	if distance < 0.9 and a.alive() and b.alive():
		var push: Vector2 = (delta / distance if distance > 0.001 else Vector2.RIGHT) * (0.9 - distance) * 0.5
		a.pos -= push
		b.pos += push
	var radius: float = float(balance["arena_radius"]) - 0.5
	for f in fighters:
		f.pos = f.pos.limit_length(radius)


## Direction de parade attendue : un coup porté de la droite de l'attaquant arrive à la gauche du défenseur.
static func block_needed(attack_dir: int) -> int:
	match attack_dir:
		Fighter.Dir.LEFT:
			return Fighter.Dir.RIGHT
		Fighter.Dir.RIGHT:
			return Fighter.Dir.LEFT
		_:
			return attack_dir


func _resolve(attacker: Fighter, target: Fighter) -> void:
	# L'impact a lieu au milieu du geste.
	if attacker.state != Fighter.State.RELEASE or attacker.has_hit or attacker.progress() < 0.5:
		return
	attacker.has_hit = true
	var d: Dictionary = balance["directions"][Fighter.DIR_KEYS[attacker.dir]]
	var to_target: Vector2 = target.pos - attacker.pos
	var reach: float = float(attacker.stats["reach"]) * float(d["reach"])
	var angle: float = absf(attacker.forward().angle_to(to_target))
	if not target.alive() or to_target.length() > reach or angle > deg_to_rad(float(d["arc_deg"]) * 0.5):
		_emit("miss", attacker, target)
		return
	if target.invulnerable > 0.0:
		_emit("dodged", attacker, target)
		return

	var block: Dictionary = balance["block"]
	var facing: bool = absf(target.forward().angle_to(-to_target)) < deg_to_rad(75)
	var factor: float = 1.0
	if target.state == Fighter.State.BLOCK and facing and target.block_age >= float(block["raise_time"]):
		var needed: int = block_needed(attacker.dir)
		if target.dir == needed:
			_blocked(attacker, target, block)
			return
		# Le bouclier couvre partiellement les directions voisines.
		if target.stats["shield"] and (target.dir - needed + 4) % 2 == 1:
			factor = block["shield_side_factor"]

	var momentum: Dictionary = balance["momentum"]
	var closing: float = (attacker.velocity - target.velocity).dot(to_target.normalized())
	var damage: float = float(attacker.stats["damage"]) * float(d["damage"]) * factor
	damage *= 1.0 + float(balance["charge"]["bonus"]) * attacker.charge
	damage *= clampf(1.0 + float(momentum["per_mps"]) * closing, momentum["min"], momentum["max"])
	var back: bool = absf(target.forward().angle_to(-to_target)) > deg_to_rad(110)
	if back:
		damage *= float(balance["backstab_bonus"])
	damage = roundf(damage * (1.0 - float(target.stats["armor"])))
	target.health = maxf(0.0, target.health - damage)
	# Recul à l'impact.
	target.velocity = to_target.normalized() * float(balance["knockback"]) * factor
	if target.health <= 0.0:
		target.set_state(Fighter.State.DEAD)
		_emit("kill", attacker, target, damage)
		return
	if factor >= 1.0:
		target.set_state(Fighter.State.STAGGER, balance["hit_stagger"])
	_emit("hit" if factor >= 1.0 else "glance", attacker, target, damage)


func _blocked(attacker: Fighter, target: Fighter, block: Dictionary) -> void:
	var parry: bool = target.block_age <= float(block["raise_time"]) + float(block["parry_window"])
	if parry:
		attacker.set_state(Fighter.State.STAGGER, block["parry_stagger"])
		_emit("parry", attacker, target)
		return
	var cost: float = float(block["stamina_cost"]) * (1.0 + attacker.charge * 0.8)
	if target.stats["shield"]:
		cost *= 0.75
	target.stamina -= cost
	attacker.set_state(Fighter.State.RECOVERY, block["recoil"])
	if target.stamina <= 0.0:
		target.stamina = 0.0
		target.set_state(Fighter.State.STAGGER, balance["guard_break_stagger"])
		_emit("guard_break", attacker, target)
	else:
		_emit("block", attacker, target)


func _emit(kind: String, attacker: Fighter, target: Fighter, damage: float = 0.0) -> void:
	events.append({"kind": kind, "attacker": fighters.find(attacker), "target": fighters.find(target), "damage": damage, "dir": attacker.dir})
