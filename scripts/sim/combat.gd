class_name Combat
extends RefCounted
## Règle d'un coup porté, commune au duel et à la bataille.


## Direction de parade attendue : un coup porté de la droite de l'attaquant arrive à la gauche du défenseur.
static func block_needed(attack_dir: int) -> int:
	match attack_dir:
		Fighter.Dir.LEFT:
			return Fighter.Dir.RIGHT
		Fighter.Dir.RIGHT:
			return Fighter.Dir.LEFT
		_:
			return attack_dir


static func in_reach(attacker: Fighter, target: Fighter, balance: Dictionary) -> bool:
	var d: Dictionary = balance["directions"][Fighter.DIR_KEYS[attacker.dir]]
	var to_target: Vector2 = target.pos - attacker.pos
	if not target.alive() or to_target.length() > float(attacker.stats["reach"]) * float(d["reach"]) + (float(balance["horse"]["reach"]) if attacker.mounted() or target.mounted() else 0.0):
		return false
	return absf(attacker.forward().angle_to(to_target)) <= deg_to_rad(float(d["arc_deg"]) * 0.5)


## Applique le coup et renvoie {kind, damage}. `scale` réduit les dégâts (coup large sur une deuxième cible).
static func strike(attacker: Fighter, target: Fighter, balance: Dictionary, scale: float = 1.0) -> Dictionary:
	if target.invulnerable > 0.0:
		return {"kind": "dodged", "damage": 0.0}
	var d: Dictionary = balance["directions"][Fighter.DIR_KEYS[attacker.dir]]
	var to_target: Vector2 = target.pos - attacker.pos
	var block: Dictionary = balance["block"]
	var facing: bool = absf(target.forward().angle_to(-to_target)) < deg_to_rad(75)
	var factor: float = 1.0
	if target.state == Fighter.State.BLOCK and facing and target.block_age >= float(block["raise_time"]):
		var needed: int = block_needed(attacker.dir)
		if target.dir == needed:
			return {"kind": _blocked(attacker, target, balance), "damage": 0.0}
		# Le bouclier couvre partiellement les directions voisines.
		if target.stats["shield"] and (target.dir - needed + 4) % 2 == 1:
			factor = block["shield_side_factor"]

	var momentum: Dictionary = balance["momentum"]
	var closing: float = (attacker.velocity - target.velocity).dot(to_target.normalized())
	var damage: float = float(attacker.stats["damage"]) * float(d["damage"]) * factor * scale * attacker.damage_bonus
	damage *= 1.0 + float(balance["charge"]["bonus"]) * attacker.charge
	if attacker.lancer() and attacker.mounted():
		# Lance couchée : tout le poids du cheval est dans la pointe.
		damage *= clampf(0.8 + float(balance["horse"]["lance_per_mps"]) * closing, 0.6, balance["horse"]["lance_max"])
	else:
		damage *= clampf(1.0 + float(momentum["per_mps"]) * closing, momentum["min"], momentum["max"])
	if absf(target.forward().angle_to(-to_target)) > deg_to_rad(110):
		damage *= float(balance["backstab_bonus"])
	if target.mounted() and not attacker.mounted():
		# D'en bas, on touche le cheval autant que l'homme.
		var share: float = balance["horse"]["share"]
		hurt_steed(target, damage * share, balance)
		damage *= 1.0 - share
	damage = wound(target, damage)
	# Recul à l'impact.
	if not target.mounted():
		target.velocity = to_target.normalized() * float(balance["knockback"]) * factor
	if not target.alive():
		return {"kind": "kill", "damage": damage}
	if factor >= 1.0:
		target.set_state(Fighter.State.STAGGER, float(balance["hit_stagger"]) * (0.6 if target.mounted() else 1.0))
	return {"kind": "hit" if factor >= 1.0 else "glance", "damage": damage}


static func hurt_steed(target: Fighter, raw: float, balance: Dictionary) -> void:
	target.steed_health = maxf(0.0, target.steed_health - raw * (1.0 - float(balance["horse"]["armor"])))


## Retire la vie après armure. Renvoie les dégâts réels.
static func wound(target: Fighter, raw: float) -> float:
	var damage: float = roundf(raw * (1.0 - minf(0.8, float(target.stats["armor"]) + target.armor_bonus)))
	target.health = maxf(0.0, target.health - damage)
	if target.health <= 0.0:
		target.set_state(Fighter.State.DEAD)
	return damage


static func _blocked(attacker: Fighter, target: Fighter, balance: Dictionary) -> String:
	var block: Dictionary = balance["block"]
	if target.block_age <= float(block["raise_time"]) + float(block["parry_window"]):
		attacker.set_state(Fighter.State.STAGGER, block["parry_stagger"])
		return "parry"
	var cost: float = float(block["stamina_cost"]) * (1.0 + attacker.charge * 0.8)
	if target.stats["shield"]:
		cost *= 0.75
	target.stamina -= cost
	attacker.set_state(Fighter.State.RECOVERY, block["recoil"])
	if target.stamina <= 0.0:
		target.stamina = 0.0
		target.set_state(Fighter.State.STAGGER, balance["guard_break_stagger"])
		return "guard_break"
	return "block"
