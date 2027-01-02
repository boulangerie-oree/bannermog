class_name BattleHud
extends Hud
## Interface de bataille : troupes, moral, ordres, étendard, menaces et résultat.

var game: BattleGame
var result: Dictionary = {}
var card: Array = []              ## joute : [nom, couleur] du cavalier présenté
var _feed: Array[Dictionary] = []

const INK := Color("f0ead8")


func feed(text: String, color: Color) -> void:
	_feed.append({"text": text, "color": color, "until": Time.get_ticks_msec() + 5000})
	if _feed.size() > 6:
		_feed.pop_front()


func _text(at: Vector2, text: String, px: int, color: Color, align: float = 0.0, engraved: bool = false) -> void:
	var font: Font = UiStyle.title if engraved else ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p: Vector2 = at - Vector2(w * align, 0)
	UiStyle.write(self, font, p, text, px, color)


func _over(at: Vector2, high: float) -> Vector3:
	return Vector3(at.x, high + (game.battle.fort.height(at) if game.battle.fort != null else 0.0), at.y)


func _project(at: Vector3) -> Vector2:
	if camera.is_position_behind(at):
		return Vector2.INF
	return camera.unproject_position(at) * (size / get_viewport_rect().size)


func _draw() -> void:
	if game == null or game.battle == null:
		return
	var b: Battle = game.battle
	var mine: Unit = game.me
	var w: float = size.x
	var h: float = size.y
	if not result.is_empty():
		_result(w, h)
		return
	if b.calling():
		if not card.is_empty():
			# Son nom sous ses pieds, entre deux filets à ses couleurs.
			var y0: float = h * 0.80
			draw_rect(Rect2(w * 0.5 - 300, y0 - 46, 600, 70), Color(0.05, 0.05, 0.07, 0.55))
			for dy: float in [-46.0, 21.0]:
				draw_rect(Rect2(w * 0.5 - 300, y0 + dy, 600, 3), (card[1] as Color).lightened(0.25))
			_text(Vector2(w * 0.5, y0), card[0], 38, UiStyle.PALE, 0.5, true)
		return
	if _hurt > 0.0:
		UiStyle.wound(self, _hurt * 1.2)
	if not b.duel:
		_armies(b, w)
	_markers(b, mine)
	if b.fort != null and b.fort.shut():
		var k: float = b.fort.gate / b.fort.gate_max
		UiStyle.frame(self, Rect2(w * 0.5 - 135, 72, 270, 24))
		draw_rect(Rect2(w * 0.5 - 130, 76, 260 * k, 16), Color("8a6a44"))
		_text(Vector2(w * 0.5, 90), "Porte du fort", 15, UiStyle.PALE, 0.5)
	if b.fort != null and mine.alive() and b.fort.above(mine.pos):
		# Au créneau, devant une échelle dressée.
		var k: int = Fort.ladder(mine.pos - b.fort.at)
		if b.fort.up[k] >= 1.0 and absf(mine.pos.x - b.fort.at.x - Fort.LADDERS[k]) < 1.3 and mine.team != b.fort.foe and not b.fort.climbing(mine.pos):
			UiStyle.frame(self, Rect2(w * 0.5 - 135, h * 0.66, 270, 24))
			draw_rect(Rect2(w * 0.5 - 130, h * 0.66 + 4, 260 * b.fort.shove[k], 16), Color("4f74b8"))
			_text(Vector2(w * 0.5, h * 0.66 + 18), "Tu repousses l'échelle", 15, UiStyle.PALE, 0.5)
	if mine.alive():
		_bars(Vector2(40, h - 86), 420.0, mine, ThemeDB.fallback_font)
		if mine.mounted():
			var left: float = clampf(mine.steed_health / mine.steed_max, 0.0, 1.0)
			_text(Vector2(318, h - 94), "Cheval", 15, UiStyle.PALE, 1.0)
			draw_rect(Rect2(326, h - 104, 134, 9), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(327, h - 103, 132 * left, 7), Color("9c7c50"))
		elif mine.steed == Fighter.Steed.WAITING:
			_text(Vector2(460, h - 94), "[F] En selle" if mine.pos.distance_to(mine.steed_pos) < float(b.balance["horse"]["near"]) else "Cheval à %d m" % int(mine.pos.distance_to(mine.steed_pos)), 16, Color("ffe9b0"), 1.0)
		if not b.duel:
			_orders(b.teams[0], h)
		var center := Vector2(w * 0.5, h * 0.56)
		var active_dir: int = mine.dir if mine.state in [Fighter.State.WINDUP, Fighter.State.RELEASE] else input.dir
		var color := Color("ffcc55") if mine.state != Fighter.State.BLOCK else Color("6fd0ff")
		for d in 4:
			_arrow(center, d, 54.0, color if d == active_dir else Color(1, 1, 1, 0.22), 13.0 if d == active_dir else 8.0)
		_threats(b, mine)
		if game.foe != null:
			_bars(Vector2(w * 0.5 - 200, 118), 400.0, game.foe, ThemeDB.fallback_font)
	_revive(b, mine, w, h)
	var now: int = Time.get_ticks_msec()
	var y: float = 150.0
	for f in _feed:
		var left: float = (f["until"] - now) / 1000.0
		if left > 0.0:
			_text(Vector2(w - 30, y), f["text"], 18, Color(f["color"], minf(1.0, left)), 1.0)
			y += 26.0
	if message_time > 0.0:
		if message.length() >= 44:
			# Une réplique se lit même devant le soleil.
			var wide: float = UiStyle.title.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_rect(Rect2(w * 0.5 - wide * 0.5 - 24, h * 0.25 - 30, wide + 48, 46), Color(UiStyle.NIGHT, 0.62))
		_text(Vector2(w * 0.5, h * 0.25), message, 36 if message.length() < 44 else 24, UiStyle.PALE, 0.5, true)


## Proposition de relever, puis jauge pendant le geste.
func _revive(b: Battle, mine: Unit, w: float, h: float) -> void:
	var going: Array = b.teams[0].revive
	if not going.is_empty() and (going[0] == mine.index or going[1] == mine.index):
		var k: float = 1.0 - going[2] / float(b.rules["battle"]["revive"]["time"])
		draw_rect(Rect2(w * 0.5 - 120, h * 0.72, 240, 12), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(w * 0.5 - 118, h * 0.72 + 2, 236 * k, 8), Color("b9e6a0"))
		_text(Vector2(w * 0.5, h * 0.72 - 8), "On te relève…" if going[0] == mine.index else "Tu le relèves…", 18, Color("b9e6a0"), 0.5)
	elif mine.alive() and b.fallen_near(mine.index) != null:
		_text(Vector2(w * 0.5, h * 0.72), "[E] Relever %s" % game.names.get(b.fallen_near(mine.index).index, b.fallen_near(mine.index).called()), 22, Color("b9e6a0"), 0.5)


func _armies(b: Battle, w: float) -> void:
	# Un seul bandeau : noms et effectifs sur une ligne, puis les hommes debout, puis le moral.
	var half: float = 372.0
	UiStyle.frame(self, Rect2(w * 0.5 - half, 10, half * 2.0, 52), 0.58)
	for i in 2:
		var t: Team = b.teams[i]
		var side: float = -1.0 if i == 0 else 1.0
		var inner: float = w * 0.5 + side * 12.0
		var width: float = half - 24.0
		_text(Vector2(w * 0.5 + side * (half - 12.0), 31), t.name, 16, UiStyle.PALE, 1.0 if i else 0.0, true)
		_text(Vector2(w * 0.5 + side * 14.0, 33), str(b.active_count(i)), 23, Color.WHITE, 0.0 if i else 1.0)
		for bar: Array in [[39.0, 9.0, t.color.lightened(0.22), float(b.active_count(i)) / t.start_count], [51.0, 4.0, UiStyle.GOLD, b.average_morale(i) / 100.0]]:
			var full: float = width * clampf(bar[3], 0.0, 1.0)
			draw_rect(Rect2(inner if i else inner - width, bar[0], width, bar[1]), Color(0, 0, 0, 0.45))
			draw_rect(Rect2(inner if i else inner - full, bar[0], full, bar[1]), bar[2])
		if t.banner != Team.Banner.CARRIED:
			var state: String = "Étendard planté, %d %%" % ceili(t.banner_health) if t.banner == Team.Banner.PLANTED else "Étendard à terre"
			_text(Vector2(w * 0.5 + side * (half - 4.0), 80), state, 16, Color("9fe8ff") if t.banner == Team.Banner.PLANTED else Color("ff7a66"), 1.0 if i else 0.0)


## Une touche dessinée, puis ce qu'elle fait. Rend l'abscisse suivante.
func _key(at: Vector2, key: String, what: String, color: Color) -> float:
	var cap := Rect2(at + Vector2(0, -15), Vector2(21, 20))
	draw_rect(cap, Color(0.9, 0.86, 0.74, 0.14))
	draw_rect(cap, Color(UiStyle.GOLD, 0.75), false, 1.2)
	_text(at + Vector2(10.5, 0), key, 15, UiStyle.PALE, 0.5)
	_text(at + Vector2(29, 0), what, 17, color)
	return at.x + 29.0 + ThemeDB.fallback_font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18.0


func _orders(t: Team, h: float) -> void:
	var x: float = 46.0
	var y: float = h - 196.0
	UiStyle.frame(self, Rect2(35, y - 23, 430, 84), 0.5)
	var group: Array = BattleGame.GROUPS[game.group_choice]
	_key(Vector2(x, y), "5", group[0], UiStyle.PALE)
	_key(Vector2(x + 190, y), "4", str(game.battle.rules["formations"][t.formation]["name"]), INK)
	var order: int = t.orders[group[1][0]]
	var names: Array[String] = ["Suivre", "Tenir", "Charger"]
	for i in 3:
		# L'ordre en cours est souligné.
		if order == i:
			draw_rect(Rect2(x + i * 128 + 29, y + 31, ThemeDB.fallback_font.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, 2), UiStyle.GOLD)
		_key(Vector2(x + i * 128, y + 26), str(i + 1), names[i], Color("ffd98a") if order == i else Color(1, 1, 1, 0.62))
	if t.banner == Team.Banner.CARRIED and t.bearer != game.me.index:
		_text(Vector2(x, y + 52), "Étendard porté par %s" % game.names.get(t.bearer, "un autre chef"), 17, Color("9fe8ff"))
	elif t.banner == Team.Banner.FALLEN:
		_text(Vector2(x, y + 52), "Étendard perdu", 17, Color("ff7a66"))
	else:
		_key(Vector2(x, y + 52), "G", "Planter l'étendard" if t.banner == Team.Banner.CARRIED else "Reprendre l'étendard, de près", Color("9fe8ff"))
	if t.planting > 0.0 and t.bearer == game.me.index:
		var k: float = 1.0 - t.planting / float(game.battle.rules["banner"]["plant_time"])
		draw_rect(Rect2(size.x * 0.5 - 120, h * 0.68, 240, 12), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(size.x * 0.5 - 118, h * 0.68 + 2, 236 * k, 8), Color("9fe8ff"))
	# Le rappel des touches s'efface une fois la bataille lancée ; la pause le remontre.
	var left: float = clampf((24.0 - game.battle.time) / 3.0, 0.0, 1.0)
	if left > 0.0:
		_text(Vector2(size.x - 24, h - 14), "ZQSD bouger · Maj courir · Espace esquiver · Clic gauche frapper · Clic droit parer · Tab verrouiller · E relever · F cheval · Échap pause", 15, Color(1, 1, 1, 0.7 * left), 1.0)


func _markers(b: Battle, mine: Unit) -> void:
	for i: int in game.names.keys() + b.named:
		var friend: Unit = b.units[i]
		if friend == mine or friend.fled:
			continue
		# Un compagnon porte son prénom en doré ; de loin, on ne l'affiche plus.
		var mate: bool = friend.id_named != ""
		var called: String = friend.called() if mate else game.names[i]
		if mate and friend.pos.distance_to(mine.pos) > 40.0:
			continue
		if not friend.alive():
			var down: Vector2 = _project(_over(friend.pos, 0.9))
			if down != Vector2.INF and friend.revives > 0:
				_text(down, "%s à terre" % called, 17, Color("ff9a80"), 0.5)
			continue
		var at: Vector2 = _project(_over(friend.pos, 3.3 if friend.mounted() else 2.5))
		if at != Vector2.INF:
			var share: float = friend.health / float(friend.stats["health"])
			_text(at, called, 17, UiStyle.GOLD if mate else UiStyle.PALE, 0.5)
			draw_rect(Rect2(at.x - 30, at.y + 5, 60, 5), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(at.x - 30, at.y + 5, 60 * share, 5), Color("b23a30"))
	for u in b.units:
		if u.team != 0 or u == mine or not u.active() or game.names.has(u.index) or u.id_named != "" or u.pos.distance_to(mine.pos) > 30.0:
			continue
		var p: Vector2 = _project(_over(u.pos, 3.1 if u.mounted() else 2.25))
		if p != Vector2.INF:
			draw_circle(p, 3.5, Color(0, 0, 0, 0.5))
			draw_circle(p, 2.5, Color("8fd0ff"))
	for t: Team in ([] if b.duel else b.teams):
		if t.banner == Team.Banner.CARRIED and t.index == 0:
			continue
		var p: Vector2 = _project(_over(t.banner_pos, 4.9))
		if p == Vector2.INF:
			continue
		p = p.clamp(Vector2(30, 130), size - Vector2(30, 130))
		var c: Color = Color("8fd0ff") if t.index == 0 else Color("ff8a70")
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -11), p + Vector2(8, 0), p + Vector2(0, 11), p + Vector2(-8, 0)]), c if t.banner != Team.Banner.FALLEN else Color(0.5, 0.5, 0.5, 0.7))
		_text(p + Vector2(0, 28), "%d m" % int(t.banner_pos.distance_to(mine.pos)), 14, c, 0.5)


## Chaque coup dirigé vers le joueur montre où parer.
func _threats(b: Battle, mine: Unit) -> void:
	for u in b.units:
		if u.target != mine.index or u.team == mine.team or u.shooting or not u.state in [Fighter.State.WINDUP, Fighter.State.RELEASE]:
			continue
		if u.pos.distance_to(mine.pos) > 4.5:
			continue
		var need: int = Combat.block_needed(u.dir)
		var screen: Vector2 = _project(_over(u.pos, 2.25))
		if screen == Vector2.INF or not Rect2(Vector2.ZERO, size).has_point(screen):
			# Menace hors champ : rappel au bord, du bon côté.
			var side: float = signf(mine.forward().angle_to(u.pos - mine.pos))
			screen = Vector2(size.x * 0.5 + side * size.x * 0.3, size.y * 0.5)
		screen.y = maxf(screen.y, 190.0)
		draw_circle(screen, 28.0, Color(0, 0, 0, 0.4))
		_arrow(screen - ARROWS[need] * 12.0, need, 22.0, Color("ff5a48"), 14.0)


func _result(w: float, h: float) -> void:
	# Deux bandes sombres, comme au cinéma : les vainqueurs restent visibles entre les deux.
	draw_rect(Rect2(0, 0, w, h * 0.15), Color(UiStyle.NIGHT, 0.72))
	draw_rect(Rect2(0, h * 0.84, w, h * 0.16), Color(UiStyle.NIGHT, 0.72))
	for y: float in [h * 0.15, h * 0.84]:
		draw_line(Vector2(0, y), Vector2(w, y), Color(UiStyle.GOLD, 0.6), 1.0)
	_text(Vector2(w * 0.5, h * 0.075 + 20), "VICTOIRE" if result["won"] else "DÉFAITE", 58, UiStyle.PALE if result["won"] else Color("ff7a66"), 0.5, true)
	_text(Vector2(w * 0.5, h * 0.84 + 44), "Durée du duel : %d s" % int(result["time"]) if game.battle.duel else "Ennemis abattus de ta main : %d   ·   Pertes : %d sur %d   ·   Durée : %d min %02d s" % [result["kills"], result["lost"], result["total"], int(result["time"]) / 60, int(result["time"]) % 60], 22, INK, 0.5)
	_text(Vector2(w * 0.5, h * 0.84 + 86), ("Entrée : retour à la carte" if game.puppet == null else "L'hôte ramène la troupe sur la carte") if game.host.campaign != null else "R : %s   ·   Échap puis M : menu" % ("revanche" if game.battle.duel else "nouvelle bataille") if game.puppet == null else "L'hôte peut relancer   ·   Échap puis M : quitter", 20, Color("9fb4d8"), 0.5)
