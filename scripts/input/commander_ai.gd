class_name CommanderAi
extends RefCounted
## Chef d'armée contrôlé par l'ordinateur : avance en ligne, plante l'étendard, puis charge.

var charge_at: float = 13.0
var _think: float = 0.0
var _rushed: bool = false
var _goal: Vector2 = Vector2.ZERO


func step(battle: Battle, team: Team, dt: float) -> void:
	_think -= dt
	if _think > 0.0:
		return
	_think = 0.4
	var chief: Unit = battle.units[team.leader]
	if not chief.active():
		for g: String in team.orders:
			team.orders[g] = Team.Order.CHARGE
		return
	if battle.fort != null:
		# Assaut : les uns foncent à la porte, les autres l'attendent de pied ferme.
		# Porte ouverte, la garnison garde sa ligne dans la cour jusqu'à ce que le gros des assaillants soit entré.
		# Dès que l'ennemi prend pied sur les remparts, elle monte l'en chasser.
		var fort: Fort = battle.fort
		var inside: int = battle.units.filter(func(u: Unit) -> bool: return u.team == fort.foe and u.active() and u.within and not fort.in_pass(u.pos)).size()
		var order: int = Team.Order.CHARGE
		if team.index != fort.foe and not _rushed and inside < (5 if fort.shut() else mini(8, battle.active_count(fort.foe) / 2)):
			order = Team.Order.HOLD
		elif not fort.shut():
			_rushed = true      # porte ouverte et ennemi dans la cour : plus de retour en arrière
		for g: String in team.orders:
			if order >= 0 and team.orders[g] != order and (g != "ranged" or not fort.shut()):
				if order == Team.Order.HOLD:
					team.orders[g] = order      # chacun retrouve sa place derrière la porte
				else:
					battle.give_order(team.index, [g], order)
		return
	var foe: Unit = battle.nearest_enemy(team.index, chief.pos)
	if foe == null:
		return
	_goal = foe.pos
	var gap: float = foe.pos.distance_to(chief.pos)
	if team.orders["melee"] == Team.Order.CHARGE:
		return
	if gap < charge_at + 9.0 and team.banner == Team.Banner.CARRIED:
		battle.use_banner(team.index)
	if gap < charge_at + 14.0 and team.orders["ranged"] == Team.Order.FOLLOW:
		# Les tireurs s'arrêtent et couvrent l'avance.
		battle.give_order(team.index, ["ranged"], Team.Order.HOLD)
	if gap < charge_at and team.planting <= 0.0:
		battle.give_order(team.index, ["melee", "riders"], Team.Order.CHARGE)


## Marche du chef avant la charge. Il s'arrête le temps de planter son étendard.
func walk(me: Unit, team: Team) -> Command:
	var cmd := Command.new()
	var way: Vector2 = _goal - me.pos
	cmd.face = atan2(way.x, way.y)
	if team.planting <= 0.0:
		cmd.move = way.normalized() * 0.75
	return cmd
