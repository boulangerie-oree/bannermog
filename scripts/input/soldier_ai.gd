class_name SoldierAi
extends RefCounted
## Cerveau d'un soldat : obéit aux ordres, tient sa place, et délègue l'escrime à AiInput.

var fencing: AiInput
var _look: float = 0.0


func _init(level: Dictionary, seed_value: int) -> void:
	fencing = AiInput.new(level, seed_value)
	_look = (seed_value % 50) * 0.01


func think(me: Unit, battle: Battle, dt: float) -> Command:
	if me.routed:
		return _run_away(me, battle)
	var team: Team = battle.teams[me.team]
	var order: int = team.orders.get(me.group, Team.Order.CHARGE)
	_look -= dt
	var foe: Unit = battle.units[me.target] if me.target >= 0 else null
	var lost: bool = foe == null or not foe.present()
	# On ne change pas de cible au milieu d'un coup.
	if lost or (_look <= 0.0 and me.state == Fighter.State.IDLE):
		_look = 0.5
		foe = battle.nearest_enemy(me.team, me.pos, INF, true)
		me.target = foe.index if foe != null else -1
	if foe == null:
		return _to_slot(me, battle, team) if me.group != "hero" else Command.new()
	var distance: float = me.pos.distance_to(foe.pos)

	if not me.ranged_stats.is_empty():
		me.use_ranged(distance > 3.8)
		if me.shooting:
			return _archery(me, foe, distance, order, battle, team)

	if me.group == "hero":
		if team.commander != null and team.orders["melee"] != Team.Order.CHARGE and distance > 6.0:
			return team.commander.walk(me, team)
		return fencing.command(me, foe, dt) if distance <= 4.5 else _advance(me, foe.pos, distance > 9.0 and me.stamina > 60.0)
	var slot: Vector2 = battle.slot_of(me)
	if order != Team.Order.CHARGE:
		# En formation, on n'engage que ce qui arrive à portée de sa place.
		var leash: float = 2.6 if team.formation == "wall" else 4.5
		if distance > 3.2 and foe.pos.distance_to(slot) > leash:
			return _to_slot(me, battle, team)
	if distance > 4.5:
		var run: Command = _advance(me, foe.pos, distance > 9.0 and me.stamina > 45.0)
		if distance < 7.0 and battle.ally_ahead(me, foe.pos):
			run.move = (run.move + run.move.orthogonal() * (0.8 if me.index % 2 == 0 else -0.8)).normalized()
		return run
	var cmd: Command = fencing.command(me, foe, dt)
	# Second rang : on ne pousse pas dans le dos d'un camarade, on cherche une ouverture sur le côté.
	if distance > 2.0 and battle.ally_ahead(me, foe.pos):
		var side: float = 1.0 if me.index % 2 == 0 else -1.0
		cmd.move = (foe.pos - me.pos).normalized().orthogonal() * side * 0.6
		cmd.sprint = false
	if order != Team.Order.CHARGE and me.pos.distance_to(slot) > 2.5:
		cmd.move = (slot - me.pos).normalized() * 0.7
	# Un chef n'affronte jamais plus de deux coups à la fois.
	if foe.group == "hero" and me.state == Fighter.State.IDLE and battle.pressure[foe.index] >= int(battle.rules["battle"]["max_attackers_on_hero"]):
		cmd.attack_held = false
	return cmd


func _advance(me: Unit, goal: Vector2, run: bool) -> Command:
	var cmd := Command.new()
	var way: Vector2 = goal - me.pos
	cmd.move = way.normalized()
	cmd.face = atan2(way.x, way.y)
	cmd.sprint = run
	return cmd


func _to_slot(me: Unit, battle: Battle, team: Team) -> Command:
	var way: Vector2 = battle.slot_of(me) - me.pos
	var distance: float = way.length()
	var cmd := Command.new()
	if distance > 0.35:
		cmd.move = way / distance * clampf(distance * 0.9, 0.25, 1.0)
		if distance < 4.0:
			cmd.move *= float(battle.rules["formations"][team.formation]["speed"])
		cmd.sprint = distance > 5.0 and me.stamina > 30.0
	cmd.face = atan2(way.x, way.y) if distance > 2.5 else float(team.facings[me.group])
	if team.formation == "wall" and me.stats["shield"] and distance < 1.5:
		# Mur de boucliers : garde levée dès que l'ennemi est en vue.
		cmd.block_held = battle.nearest_enemy(me.team, me.pos, 30.0) != null
		cmd.dir = Fighter.Dir.THRUST
	return cmd


func _archery(me: Unit, foe: Unit, distance: float, order: int, battle: Battle, team: Team) -> Command:
	var reach: float = me.ranged_stats["range"]
	if distance > reach * 0.9 and me.state == Fighter.State.IDLE:
		if order == Team.Order.CHARGE:
			return _advance(me, foe.pos, distance > reach * 1.3)
		return _to_slot(me, battle, team)
	if order != Team.Order.CHARGE and me.state == Fighter.State.IDLE and me.pos.distance_to(battle.slot_of(me)) > 5.0:
		return _to_slot(me, battle, team)
	var cmd := Command.new()
	var way: Vector2 = foe.pos - me.pos
	cmd.face = atan2(way.x, way.y)
	cmd.dir = Fighter.Dir.THRUST
	# Maintenir pendant la visée, puis relâcher pour tirer.
	if me.state == Fighter.State.IDLE:
		cmd.attack_held = absf(angle_difference(me.yaw, cmd.face)) < 0.12 and me.stamina > 12.0
	elif me.state == Fighter.State.WINDUP:
		cmd.attack_held = me.state_time < float(me.stats["windup"]) * 0.9
	return cmd


func _run_away(me: Unit, battle: Battle) -> Command:
	var foe: Unit = battle.nearest_enemy(me.team, me.pos, 12.0)
	var way := Vector2(0, -1.0 if me.team == 0 else 1.0)
	if foe != null:
		way += (me.pos - foe.pos).normalized()
	return _advance(me, me.pos + way, true)
