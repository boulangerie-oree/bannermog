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


static func block_needed(attack_dir: int) -> int:
	return Combat.block_needed(attack_dir)


func _resolve(attacker: Fighter, target: Fighter) -> void:
	# L'impact a lieu au milieu du geste.
	if attacker.state != Fighter.State.RELEASE or attacker.has_hit or attacker.progress() < 0.5:
		return
	attacker.has_hit = true
	if not Combat.in_reach(attacker, target, balance):
		_emit("miss", attacker, target)
		return
	var result: Dictionary = Combat.strike(attacker, target, balance)
	_emit(result["kind"], attacker, target, result["damage"])


func _emit(kind: String, attacker: Fighter, target: Fighter, damage: float = 0.0) -> void:
	events.append({"kind": kind, "attacker": fighters.find(attacker), "target": fighters.find(target), "damage": damage, "dir": attacker.dir})
