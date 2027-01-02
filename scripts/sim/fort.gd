class_name Fort
extends RefCounted
## Plan du fort : où l'on marche, à quelle hauteur, par où l'on passe, et l'état de la porte. Aucun affichage.
## Repère local : x le long du mur depuis le milieu de la porte, y vers l'intérieur à partir du parement.

enum Area { NONE, OUT, PASS, COURT, STAIRS, WALK, LADDER }

const TOP: float = 8.5            ## hauteur du chemin de ronde
const EDGE: float = 0.005         ## marge contre les arrondis
const DOOR: float = -1.2          ## plan des vantaux
const RECTS: Dictionary = {       ## emprises pour x positif (le fort est symétrique)
	Area.PASS: Rect2(0.0, -4.2, 2.1, 10.7),
	Area.COURT: Rect2(0.0, 4.4, 45.4, 39.0),
	Area.STAIRS: Rect2(9.4, 2.2, 11.2, 2.2),
	Area.WALK: Rect2(8.7, 0.7, 11.9, 1.5),
}
## Donjon, sa tourelle, logis : on les contourne.
const BLOCKS: Array[Rect2] = [Rect2(-17.7, 18.3, 17.4, 17.4), Rect2(-4.4, 16.6, 5.8, 5.8), Rect2(12.4, 17.4, 19.2, 11.2)]
const RAM := Vector2(0.95, 2.75)  ## demi-largeur et demi-longueur du bélier, passants compris
const RAM_END: float = -4.5       ## il touche la porte
const POSTERN := Vector2(8.0, 42.6)
const LADDERS: Array[float] = [-11.6225, 11.6225, -17.81, 17.81]  ## échelles, chacune face à un créneau
const RUNG: float = 0.42          ## demi-largeur d'une échelle
const FOOT: float = -3.5          ## pied d'une échelle dressée
const CLIMB: float = 0.25         ## on grimpe quatre fois moins vite qu'on ne marche

var at: Vector2                   ## milieu de la porte sur le terrain
var gate: float
var gate_max: float
var cover: float                  ## part des traits arrêtés par les merlons
var stone: float                  ## dégâts d'une pierre jetée du rempart
var ram: float = -32.0            ## milieu du bélier, le long de l'axe de la porte
var swing: float = 0.0            ## avancée du coup de bélier, de 0 à 1
var pushers: int = 0              ## hommes qui le poussent
var plan: Dictionary
var ropes: Dictionary             ## réglages des échelles
var crew: int = 0                 ## assaillants au contact de la porte
var foe: int = 0                  ## le camp qui attaque ; l'autre tient le fort
var up: Array[float] = [0.0, 0.0, 0.0, 0.0]     ## échelles : 1 dressée, 0 couchée, moins de 0 le temps de se remettre de la chute
var shove: Array[float] = [0.0, 0.0, 0.0, 0.0]  ## repoussée par les défenseurs, de 0 à 1


func _init(rules: Dictionary) -> void:
	at = Vector2(rules["at"][0], rules["at"][1])
	gate_max = rules["gate"]
	gate = gate_max
	plan = rules["ram"]
	cover = rules["cover"]
	stone = rules["stone"]
	ropes = rules["ladders"]
	ram = plan["start"]


func shut() -> bool:
	return gate > 0.0


static func area(l: Vector2) -> Area:
	var a: float = absf(l.x)
	if l.y < -4.2:
		return Area.OUT
	if a <= 2.1 and l.y <= 6.5:
		return Area.PASS
	if l.y >= 4.4:
		return Area.COURT if a <= 45.4 and l.y <= 43.4 and (a >= 3.2 or l.y >= 6.5) else Area.NONE
	if l.y < 0.7:
		return Area.LADDER if absf(a - LADDERS[1]) <= RUNG or absf(a - LADDERS[3]) <= RUNG else Area.NONE
	if a < 8.7 or a > 20.6:
		return Area.NONE
	if l.y <= 2.2:
		return Area.WALK
	return Area.STAIRS if a >= 9.4 else Area.NONE


static func _rise(l: Vector2) -> float:
	match area(l):
		Area.WALK:
			return TOP
		Area.STAIRS:
			return TOP * clampf((20.4 - absf(l.x)) / 9.4, 0.0, 1.0)
		Area.LADDER:
			return TOP * clampf((l.y - FOOT) / (-0.15 - FOOT), 0.0, 1.0)
	return 0.0


## Échelle la plus proche de cet endroit du mur.
static func ladder(l: Vector2) -> int:
	return (0 if l.x < 0.0 else 1) + (0 if absf(l.x) < 14.7 else 2)


func climbing(p: Vector2) -> bool:
	return area(p - at) == Area.LADDER


func foot(k: int) -> Vector2:
	return at + Vector2(LADDERS[k], -4.9)


## Hauteur des pieds de quelqu'un qui se tient ici.
func height(p: Vector2) -> float:
	return _rise(p - at)


func above(p: Vector2) -> bool:
	return height(p) > 1.5


func inside(p: Vector2) -> bool:
	return p.y - at.y > DOOR


func in_pass(p: Vector2) -> bool:
	return area(p - at) == Area.PASS


## Hauteur de ce qui arrête une flèche ici.
func solid(p: Vector2) -> float:
	var l: Vector2 = p - at
	var a: float = absf(l.x)
	if a > 47.0:
		return 0.0
	for b in BLOCKS:
		if b.grow(-0.5).has_point(l):
			return 9.0 if b.position.x > 0.0 else 25.0
	if l.y < -0.2 or l.y > 2.2:
		if a < 2.1 and absf(l.y - DOOR) < 0.25 and shut():
			return TOP
		return height(p)
	return 0.0 if a < 2.1 else TOP


## Un oeil placé ici serait dans la maçonnerie.
func blind(p: Vector3) -> bool:
	var l := Vector2(p.x, p.z) - at
	var a: float = absf(l.x)
	if l.y > -1.0 and a > 45.2:
		return p.y < 9.5
	if a < 2.0 and l.y > -4.2 and l.y < 6.2:
		return p.y > 5.0 and p.y < 11.5
	if a < 8.7 and l.y > -4.2 and l.y < 2.4 or a < 2.9 and l.y < 6.2 and l.y > 0.0:
		return p.y < 13.5
	return p.y < solid(Vector2(p.x, p.z)) + 0.15 and solid(Vector2(p.x, p.z)) > 0.5


## Retient quelqu'un sur ce qui est praticable : il glisse le long des murs.
func confine(was: Vector2, now: Vector2) -> Vector2:
	var a: Vector2 = was - at
	var b: Vector2 = now - at
	var from: Area = area(a)
	var to: Area = area(b)
	if from == Area.LADDER:
		# Sur les barreaux : lentement, sans pouvoir descendre de côté.
		var k: int = ladder(a)
		if up[k] < 1.0:
			return at + Vector2(a.x, -4.3)
		b = a + (b - a) * CLIMB
		b.x = clampf(b.x, LADDERS[k] - RUNG + EDGE, LADDERS[k] + RUNG - EDGE)
		return b + at
	if to == Area.LADDER and (from != Area.OUT or up[ladder(b)] < 1.0):
		b.y = -4.21 if from == Area.OUT else 0.7 + EDGE
		to = area(b)
	if to == Area.NONE or absf(_rise(a) - _rise(b)) > 0.9:
		if from == Area.OUT:
			b.y = minf(b.y, -4.21)
		else:
			var r: Rect2 = RECTS[from if from != Area.NONE else Area.COURT]
			var side: float = signf(a.x) if r.position.x > 0.0 else signf(b.x)
			b = Vector2(clampf(absf(b.x), r.position.x + EDGE, r.end.x - EDGE) * side, clampf(b.y, r.position.y + EDGE, r.end.y - EDGE))
			if area(b) == Area.NONE:
				b.y = 6.5 + EDGE
			elif absf(_rise(a) - _rise(b)) > 0.9:
				b = a
		to = area(b)
	if shut() and to == Area.PASS:
		b.y = minf(b.y, DOOR - 0.5) if a.y < DOOR else maxf(b.y, DOOR + 0.6)
	if to == Area.COURT:
		for box in BLOCKS:
			if box.has_point(b):
				var gaps: Array[float] = [b.x - box.position.x, box.end.x - b.x, b.y - box.position.y, box.end.y - b.y]
				match gaps.find(gaps.min()):
					0: b.x = box.position.x
					1: b.x = box.end.x
					2: b.y = box.position.y
					3: b.y = box.end.y
	return b + at


## Place d'un pousseur sous le toit du bélier.
func bar(slot: int) -> Vector2:
	return at + Vector2(-0.34 if slot % 2 == 0 else 0.34, ram - 1.9 + (slot / 2) * 1.15)


## Sous le toit du bélier.
func under(p: Vector2) -> bool:
	var l: Vector2 = p - at - Vector2(0.0, ram)
	return shut() and absf(l.x) < 0.62 and l.y > -2.6 and l.y < 0.2


## Le bélier se contourne par les côtés ; ceux qui le poussent sont dessous.
func skirt(p: Vector2) -> Vector2:
	var l: Vector2 = p - at - Vector2(0.0, ram)
	if absf(l.x) >= RAM.x or absf(l.y) >= RAM.y:
		return p
	if RAM.y - absf(l.y) < 0.35:
		return Vector2(p.x, at.y + ram + RAM.y * signf(l.y))
	return Vector2(at.x + RAM.x * (1.0 if l.x >= 0.0 else -1.0), p.y)


## Prochain point à viser pour aller d'ici à là.
func way(from: Vector2, goal: Vector2) -> Vector2:
	var a: Vector2 = from - at
	var b: Vector2 = goal - at
	var here: Area = area(a)
	var there: Area = area(b)
	if there == Area.LADDER:
		there = Area.WALK if b.y > -1.6 else Area.OUT
	var same: bool = signf(a.x) == signf(b.x)
	# De part et d'autre du bélier, arrêté sous le châtelet.
	var lane: float = 1.45 if a.x >= 0.0 else -1.45
	match here:
		Area.LADDER:
			return at + Vector2(LADDERS[ladder(a)], -6.0 if there == Area.OUT else 1.5)
		Area.OUT:
			if there == Area.OUT:
				return goal
			return at + (Vector2(lane, -5.0) if absf(a.x) > 1.8 or absf(a.x) < 0.9 else Vector2(lane, 8.5))
		Area.PASS:
			if there == Area.PASS:
				return goal
			return at + Vector2(lane, -7.0 if there == Area.OUT else 9.0)
		Area.WALK:
			if same and there == Area.WALK:
				return goal
			return at + Vector2(signf(a.x) * 10.2, 3.3)
		Area.STAIRS:
			if same and there == Area.STAIRS:
				return goal
			return at + Vector2(signf(a.x) * (10.2 if same and there == Area.WALK else 21.6), 1.5 if same and there == Area.WALK else 5.4)
	if there == Area.STAIRS or there == Area.WALK:
		var side: float = signf(b.x)
		var foot := Vector2(side * 21.0, 5.2)
		return at + (Vector2(side * 19.0, 3.3) if a.x * side > 19.6 and a.y < 6.0 else _around(a, foot))
	if there == Area.OUT or there == Area.PASS:
		return at + (Vector2(lane, -6.0) if absf(a.x) < 1.8 and a.y < 8.5 else _around(a, Vector2(lane, 7.6)))
	return at + _around(a, b)


static var _corners: Array[Vector2] = []
static var _links: Array = []     ## pour chaque coin, les coins qu'il voit


## Coin à viser pour contourner les bâtiments de la cour (deux détours au plus).
static func _around(a: Vector2, b: Vector2) -> Vector2:
	if not _blocked(a, b):
		return b
	if _corners.is_empty():
		_survey()
	var ends: Array[float] = []
	for c in _corners:
		ends.append(INF if _blocked(c, b) else c.distance_to(b))
	var best: Vector2 = b
	var least: float = INF
	for i in _corners.size():
		var c: Vector2 = _corners[i]
		if c.distance_to(a) < 0.15 or _blocked(a, c):
			continue
		var rest: float = ends[i]
		for k: int in _links[i]:
			rest = minf(rest, c.distance_to(_corners[k]) + minf(ends[k], _corners[k].distance_to(b) + 30.0))
		if a.distance_to(c) + rest < least:
			least = a.distance_to(c) + rest
			best = c
	return best


static func _survey() -> void:
	for box in BLOCKS:
		var r: Rect2 = box.grow(0.4)
		for c: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
			if not BLOCKS.any(func(o: Rect2) -> bool: return o.has_point(c)):
				_corners.append(c)
	for c in _corners:
		var seen: Array[int] = []
		for k in _corners.size():
			if _corners[k] != c and not _blocked(c, _corners[k]):
				seen.append(k)
		_links.append(seen)


static func _blocked(a: Vector2, b: Vector2) -> bool:
	for box in BLOCKS:
		if _crosses(box.grow(-0.05), a, b):
			return true
	return false


static func _crosses(r: Rect2, a: Vector2, b: Vector2) -> bool:
	if r.has_point(a) or r.has_point(b):
		return true
	var p: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a, b, p[i], p[(i + 1) % 4]) != null:
			return true
	return false


## Distance à parcourir, en gros : infinie tant que la porte sépare les deux.
func gap(a: Vector2, b: Vector2) -> float:
	var d: float = a.distance_to(b)
	if inside(a) != inside(b):
		if shut():
			return INF
		return d if in_pass(a) or in_pass(b) else d + 6.0
	return d if above(a) == above(b) else d + 8.0


## Un trait peut aller de l'un à l'autre.
func sees(a: Vector2, b: Vector2) -> bool:
	return inside(a) == inside(b) or above(a) or above(b)


## Place d'un tireur sur le chemin de ronde, entre deux merlons, ou un point infini s'il n'y en a plus.
func post(n: int) -> Vector2:
	var k: int = [0, 2, 3, 5, 9][mini(4, n / 2)]
	if k > 5:
		return Vector2.INF
	return at + Vector2((9.56 + k * 2.0625) * (1.0 if n % 2 == 0 else -1.0), 1.25)


## Place d'une lame près du sommet d'une échelle : une par échelle, puis une seconde.
func guard(n: int) -> Vector2:
	return at + Vector2(LADDERS[n % 4] + (0.75 if n < 4 else -0.75), 1.45)
