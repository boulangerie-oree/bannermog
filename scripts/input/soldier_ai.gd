class_name SoldierAi
extends RefCounted
## Cerveau d'un soldat : obéit aux ordres, tient sa place, et délègue l'escrime à AiInput.

var fencing: AiInput
var _look: float = 0.0


func _init(level: Dictionary, seed_value: int) -> void:
	fencing = AiInput.new(level, seed_value)
	_look = (seed_value % 50) * 0.01


## Tout vient de changer autour de lui : il cherche un adversaire sans attendre.
func wake() -> void:
	_look = 0.0


func think(me: Unit, battle: Battle, dt: float) -> Command:
	if me.routed:
		return _run_away(me, battle)
	if me.haul >= 0:
		return _push(me, battle.fort)
	var team: Team = battle.teams[me.team]
	var order: int = team.orders.get(me.group, Team.Order.CHARGE)
	_look -= dt
	var foe: Unit = battle.units[me.target] if me.target >= 0 else null
	var lost: bool = foe == null or not foe.present()
	# On ne change pas de cible au milieu d'un coup.
	# Quand personne n'est à portée (porte fermée), inutile de chercher à chaque instant.
	if (lost and (me.target >= 0 or _look <= 0.0)) or (_look <= 0.0 and me.state == Fighter.State.IDLE):
		_look = 0.5
		foe = null
		if battle.fort != null and not me.ranged_stats.is_empty():
			foe = battle.nearest_enemy(me.team, me.pos, INF, true, true)
		if foe == null:
			foe = _prey(me, battle) if me.mounted() and me.group == "riders" else battle.nearest_enemy(me.team, me.pos, INF, true)
		me.target = foe.index if foe != null else -1
	if battle.fort != null and battle.fort.shut():
		if me.team != battle.fort.foe and me.group == "hero" and (foe == null or battle.apart(me, foe) > 12.0):
			return _wait(me, PI)
		if me.team == battle.fort.foe and not me.within and (foe == null or me.ranged_stats.is_empty()) and order == Team.Order.CHARGE and (foe == null or battle.apart(me, foe) > 30.0):
			return _ram(me, battle)
	if foe == null:
		return _to_slot(me, battle, team) if me.group != "hero" else _wait(me, me.yaw)
	var distance: float = battle.apart(me, foe)
	if battle.fort != null and not me.ranged_stats.is_empty() and battle.fort.sees(me.pos, foe.pos) and me.pos.distance_to(foe.pos) > 3.8:
		distance = me.pos.distance_to(foe.pos)

	if battle.joust:
		return _lists(me, foe, battle) if me.index == team.champion else _wait(me, me.yaw)
	if me.mounted() and not (me.group == "hero" and team.commander != null and team.orders["melee"] != Team.Order.CHARGE and distance > 14.0):
		if me.group == "hero" or order == Team.Order.CHARGE or distance < 9.0:
			return _joust(me, foe, battle, dt)

	if not me.ranged_stats.is_empty():
		me.use_ranged(distance > 3.8 and (battle.fort == null or battle.fort.sees(me.pos, foe.pos)))
		if me.shooting:
			return _archery(me, foe, distance, order, battle, team)

	if me.group == "hero":
		if team.commander != null and team.orders["melee"] != Team.Order.CHARGE and distance > 6.0:
			return team.commander.walk(me, team)
		return fencing.command(me, foe, dt) if distance <= 4.5 else _advance(me, battle.way(me.pos, foe.pos), distance > 9.0 and me.stamina > 60.0)
	if foe.mounted() and not me.mounted() and distance < 13.0:
		var closing: float = (foe.velocity - me.velocity).dot((me.pos - foe.pos) / maxf(distance, 0.01))
		if closing > 3.0:
			return _receive(me, foe, distance, closing, battle)
	var slot: Vector2 = battle.slot_of(me)
	if order != Team.Order.CHARGE:
		# En formation, on n'engage que ce qui arrive à portée de sa place.
		var leash: float = 2.6 if team.formation == "wall" else 4.5
		if distance > 3.2 and foe.pos.distance_to(slot) > leash:
			return _to_slot(me, battle, team)
	if distance > 4.5:
		var run: Command = _advance(me, battle.way(me.pos, foe.pos), distance > 9.0 and me.stamina > 45.0)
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


## Un cavalier arrive au galop : on l'attend de pied ferme et le coup part au moment où il passe.
func _receive(me: Unit, foe: Unit, distance: float, closing: float, battle: Battle) -> Command:
	var cmd := Command.new()
	var way: Vector2 = foe.pos - me.pos
	cmd.face = atan2(way.x, way.y)
	cmd.dir = Fighter.Dir.UP
	var left: float = (distance - float(me.stats["reach"]) - float(battle.balance["horse"]["reach"]) * 0.5) / closing
	if me.state == Fighter.State.IDLE or me.state == Fighter.State.BLOCK:
		cmd.attack_held = left < float(me.stats["windup"]) + float(me.stats["release"]) * 0.5 and me.stamina > 12.0
	elif me.state == Fighter.State.WINDUP:
		cmd.dir = me.dir
		cmd.attack_held = left > float(me.stats["release"]) * 0.5
	return cmd


## Un cavalier cherche d'abord les tireurs, puis les autres cavaliers ; sinon, le plus proche.
func _prey(me: Unit, battle: Battle) -> Unit:
	var best: Unit = null
	var top: float = INF
	for u in battle.units:
		if u.team == me.team or not u.present():
			continue
		var score: float = u.pos.distance_to(me.pos) + battle.pressure[u.index] * 2.0 + (10.0 if u.routed else 0.0)
		if u.group == "ranged" or u.mounted():
			score *= 0.55
		if score < top:
			top = score
			best = u
	return best


## Les siens sont sur le chemin : il les contourne par le côté le plus court au lieu de fendre leurs rangs.
func _around(me: Unit, way: Vector2, far: float, battle: Battle) -> Vector2:
	var low: float = 0.0
	var high: float = 0.0
	for u in battle.units:
		if u == me or u.team != me.team or u.mounted() or not u.present():
			continue
		var to: Vector2 = u.pos - me.pos
		var along: float = to.dot(way)
		if along < 0.5 or along > far - 1.5:
			continue
		var aside: float = way.cross(to)
		if absf(aside) > 9.0:
			continue
		low = minf(low, aside)
		high = maxf(high, aside)
		if absf(aside) < 1.5:
			_blocked_for = 0.5
	if _blocked_for <= 0.0:
		return way
	_blocked_for -= 0.05
	# Largeur de la ligne de part et d'autre de sa route : il sort par le bout le plus proche.
	var turn: float = atan2(high + 2.0, far * 0.6) if high < -low else -atan2(2.0 - low, far * 0.6)
	return way.rotated(turn)


var _blocked_for: float = 0.0
var _past: float = 0.0       ## élan gardé après un passage
var _side: float = 1.0


## À cheval : il lance sa monture à côté de l'adversaire, frappe au passage, prend du champ et revient.
func _joust(me: Unit, foe: Unit, battle: Battle, dt: float) -> Command:
	var cmd := Command.new()
	var way: Vector2 = foe.pos - me.pos
	var d: float = way.length()
	var ahead := Vector2(sin(me.course), cos(me.course))
	var edge: float = float(battle.rules["battle"]["radius"]) - 9.0
	cmd.face = atan2(way.x, way.y)
	_past -= dt
	if _past > 0.0 and (me.pos + ahead * 4.0).length() < edge and d < 17.0:
		cmd.move = ahead
		cmd.sprint = true
	else:
		if _past > 0.0 or d > 20.0:
			_past = 0.0
		if d < 2.4:
			_past = 2.2
			_side = -_side
		# Il vise un pas à côté, pour passer et non s'arrêter dessus.
		var goal: Vector2 = foe.pos + way.normalized().orthogonal() * _side * (0.95 if me.lancer() else 1.25) + foe.velocity * minf(d / 9.0, 0.8)
		cmd.move = _around(me, (goal - me.pos).normalized(), minf(d, 11.0), battle)
		cmd.sprint = absf(ahead.angle_to(cmd.move)) < 0.7
	var reach: float = float(me.stats["reach"]) + float(battle.balance["horse"]["reach"])
	var closing: float = maxf(0.0, (me.velocity - foe.velocity).dot(way / maxf(d, 0.01)))
	cmd.dir = Fighter.Dir.LEFT if ahead.cross(way) < 0.0 else Fighter.Dir.RIGHT
	if me.state == Fighter.State.IDLE:
		cmd.attack_held = d < reach + closing * (float(me.stats["windup"]) + 0.25) and me.stamina > 15.0 and absf(angle_difference(me.course, cmd.face)) < 1.4
	elif me.state == Fighter.State.WINDUP:
		# Il lâche le coup pour qu'il arrive à bonne portée.
		cmd.dir = me.dir as Fighter.Dir
		cmd.attack_held = d > reach * 0.85 + closing * float(me.stats["release"]) * 0.5
	return cmd


var _dice := RandomNumberGenerator.new()
var _aim: float = 0.0    ## erreur de cette passe, en secondes
var _poise: float = 0.3  ## avance prise pour coucher la lance : plus il la tient, plus le coup est lourd
var _cover: bool = false ## cette fois, il reste derrière son écu
var _end: float = 0.0    ## bout de la lice vers lequel il galope, -1 ou 1


## À la lice : il longe son côté de la barrière jusqu'au bout, tourne, attend son adversaire et repart.
func _lists(me: Unit, foe: Unit, battle: Battle) -> Command:
	var cmd := Command.new()
	var way: Vector2 = foe.pos - me.pos
	var d: float = way.length()
	var side: float = -1.0 if me.team == 0 else 1.0
	cmd.face = atan2(way.x, way.y)
	if not me.mounted():
		return cmd
	if _end == 0.0:
		_end = signf(foe.pos.y - me.pos.y)
		_dice.seed = battle.rng.randi() + me.index
		_choose(battle)
	var far: float = Battle.RAIL + 3.0
	if me.pos.y * _end > far:
		_end = -_end
		_choose(battle)
	var goal := Vector2(Battle.LANE * side, _end * (far + 4.0))
	var to: Vector2 = goal - me.pos
	# Il rejoint son couloir en quelques foulées.
	var line := Vector2(Battle.LANE * side, me.pos.y + signf(to.y) * 7.0) - me.pos
	var ahead := Vector2(sin(me.course), cos(me.course))
	if ahead.y * _end < 0.2:
		# Au bout, il tourne vers le pré : il revient du même côté de la barrière.
		line = Vector2(side * 9.0, _end * 2.0)
	cmd.move = line.normalized()
	var straight: bool = ahead.y * _end > 0.9
	cmd.sprint = straight
	# Aligné au bout de la lice, il laisse l'autre se préparer.
	if straight and me.pos.y * _end < -Battle.RAIL + 2.0 and way.y * _end < 12.0:
		cmd.move = Vector2.ZERO
	var reach: float = float(me.stats["reach"]) + float(battle.balance["horse"]["reach"])
	var closing: float = maxf(0.0, (me.velocity - foe.velocity).dot(way / maxf(d, 0.01)))
	cmd.dir = Fighter.Dir.THRUST
	if _cover:
		cmd.block_held = way.dot(ahead) > 0.0 and d < 16.0
		return cmd
	if me.state == Fighter.State.IDLE:
		cmd.attack_held = d < reach + closing * (float(me.stats["windup"]) + _poise) and way.dot(ahead) > 0.0 and me.stamina > 12.0
	elif me.state == Fighter.State.WINDUP:
		cmd.attack_held = d > reach * 0.9 + closing * (float(me.stats["release"]) * 0.5 + _aim) and way.dot(ahead) > 0.0
	return cmd


## Avant le signal il attend, la lance droite ; vainqueur, il vient s'arrêter devant la tribune.
func salute(me: Unit, battle: Battle) -> Command:
	var cmd := Command.new()
	cmd.face = me.yaw
	if battle.calling() or not me.mounted():
		return cmd
	var side: float = -1.0 if me.team == 0 else 1.0
	var spot := Vector2((Battle.LANE + 0.5) * side, 0.0)
	cmd.face = -PI / 2.0
	if me.pos.distance_to(spot) > 3.0 or me.velocity.length() > 2.5:
		var way: Vector2 = spot - me.pos
		var ahead := Vector2(sin(me.course), cos(me.course))
		if way.normalized().dot(ahead) < 0.6:
			# Il retient son cheval, puis tourne au pas, du côté du pré.
			if me.velocity.length() > 2.0:
				return cmd
			if way.normalized().dot(ahead) < -0.3:
				way = Vector2(side, 0.0)
			cmd.move = way.normalized() * 0.3
			return cmd
		cmd.move = way.normalized() * clampf(way.length() / 9.0, 0.3, 1.0)
		if me.pos.distance_to(spot) <= 3.0:
			cmd.move = Vector2.ZERO
	return cmd


func _choose(battle: Battle) -> void:
	_aim = _dice.randf_range(-battle.nerve, battle.nerve)
	_cover = _dice.randf() < 0.2
	_poise = _dice.randf_range(0.1, 0.75)


func _wait(me: Unit, face: float) -> Command:
	var cmd := Command.new()
	cmd.face = face
	return cmd


## Au bélier : on entre par l'arrière, puis on pousse.
func _push(me: Unit, fort: Fort) -> Command:
	me.use_ranged(false)
	var bar: Vector2 = fort.bar(me.haul)
	var l: Vector2 = me.pos - fort.at
	var goal: Vector2 = bar
	var aside: float = absf(l.x - (bar.x - fort.at.x))
	if absf(l.x) > 0.62 and l.y > fort.ram - 2.75:
		goal = fort.at + Vector2(signf(l.x) * 1.3, fort.ram - 3.6)        # sur le côté : on recule d'abord
	elif l.y < fort.ram - 2.6 and aside > 0.2:
		goal = Vector2(bar.x, fort.at.y + fort.ram - 3.2)                 # derrière : on se met en face de sa barre
	var way: Vector2 = goal - me.pos
	var cmd := Command.new()
	cmd.move = way / maxf(way.length(), 0.7)
	cmd.face = 0.0 if me.pos.distance_to(bar) < 1.0 else atan2(way.x, way.y)
	cmd.sprint = way.length() > 4.0 and me.stamina > 30.0
	return cmd


## Aux échelles : on la dresse, on attend son tour au pied, puis on grimpe.
func _scale(me: Unit, battle: Battle) -> Command:
	var fort: Fort = battle.fort
	if fort.climbing(me.pos):
		var k: int = Fort.ladder(me.pos - fort.at)
		return _advance(me, fort.at + Vector2(Fort.LADDERS[k], 1.5), false)
	var mine: int = me.index % (4 if battle.teams[me.team].start_count > 48 else 2)
	var foot: Vector2 = fort.foot(mine)
	var turn: bool = fort.up[mine] >= 1.0 and not battle.ally_ahead(me, foot + Vector2(0, 2.0))
	if turn and me.pos.distance_to(foot) < 3.2:
		return _advance(me, foot if absf(me.pos.x - foot.x) > 0.3 and me.pos.y > foot.y - 0.2 else foot + Vector2(0, 2.5), false)
	var place: Vector2 = foot + Vector2(((me.index / 4) % 3 - 1) * 1.25, -0.1 - ((me.index / 12) % 3) * 1.3)
	var cmd: Command = _advance(me, place, me.pos.distance_to(place) > 8.0 and me.stamina > 45.0)
	if me.pos.distance_to(place) < 0.8:
		cmd.move = Vector2.ZERO
		cmd.face = 0.0
		cmd.block_held = me.stats["shield"] and fort.up[mine] >= 1.0
		cmd.dir = Fighter.Dir.THRUST
	return cmd


## À la porte : quatre hommes cognent de part et d'autre du bélier, les autres attendent derrière, bouclier levé.
func _ram(me: Unit, battle: Battle) -> Command:
	me.use_ranged(false)
	var fort: Fort = battle.fort
	if fort.climbing(me.pos) or (me.index % 5 < (3 if fort.foe == 1 else 1) and me.ranged_stats.is_empty() and me.group != "hero" and not fort.in_pass(me.pos)):
		return _scale(me, battle)
	var here: bool = fort.in_pass(me.pos)
	if not here and fort.crew >= 6:
		var place: Vector2 = fort.at + Vector2((2.2 + (me.index % 4) * 1.3) * (1.0 if me.index % 2 == 0 else -1.0), -7.5 - (me.index % 3) * 1.4)
		var wait: Command = _advance(me, place, me.pos.distance_to(place) > 8.0 and me.stamina > 45.0)
		if me.pos.distance_to(place) < 0.8:
			wait.move = Vector2.ZERO
			wait.face = 0.0
			wait.block_held = me.stats["shield"]
			wait.dir = Fighter.Dir.THRUST
		return wait
	var spot: Vector2 = fort.at + Vector2(1.45 if me.pos.x >= fort.at.x else -1.45, Fort.DOOR - 0.9)
	var cmd: Command = _advance(me, fort.way(me.pos, spot), me.pos.distance_to(spot) > 9.0 and me.stamina > 45.0)
	if here:
		cmd.face = 0.0
		if me.pos.distance_to(spot) < 1.2:
			cmd.move = Vector2.ZERO
		cmd.dir = ((me.index + int(battle.time * 0.5)) % 3) as Fighter.Dir
		if me.state == Fighter.State.IDLE:
			cmd.attack_held = cos(me.yaw) > 0.9 and me.stamina > 22.0
		elif me.state == Fighter.State.WINDUP:
			cmd.attack_held = me.state_time < float(me.stats["windup"]) * 0.9
	return cmd


func _advance(me: Unit, goal: Vector2, run: bool) -> Command:
	var cmd := Command.new()
	var way: Vector2 = goal - me.pos
	cmd.move = way.normalized()
	cmd.face = atan2(way.x, way.y)
	cmd.sprint = run
	return cmd


func _to_slot(me: Unit, battle: Battle, team: Team) -> Command:
	var way: Vector2 = battle.way(me.pos, battle.slot_of(me)) - me.pos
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
			return _advance(me, battle.way(me.pos, foe.pos), distance > reach * 1.3)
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
	var way := Vector2(0, -1.0 if me.team == (battle.fort.foe if battle.fort != null else 0) else 1.0)
	if foe != null:
		way += (me.pos - foe.pos).normalized()
	if battle.fort != null and battle.fort.inside(me.pos):
		# Du fort, on sort par la poterne ou par la porte.
		var exit: Vector2 = battle.fort.at + (Fort.POSTERN if me.team != battle.fort.foe or battle.fort.shut() else Vector2(0, -40))
		return _advance(me, battle.fort.way(me.pos, exit), true)
	if battle.fort != null and battle.fort.climbing(me.pos):
		return _advance(me, me.pos + Vector2(0, -3), false)
	if battle.fort != null and me.team != battle.fort.foe:
		way = Vector2(1.0 if me.pos.x > battle.fort.at.x else -1.0, -0.15)
	return _advance(me, me.pos + way, true)
