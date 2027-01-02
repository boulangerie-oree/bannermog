class_name Grove
extends RefCounted
## Obstacles du champ de bataille (troncs, pierres levées, murets, meules) : ils gênent la marche et arrêtent les flèches.
## Tirée de la graine de la bataille, donc la même chez tous les joueurs. Aucun affichage.

const CELL: float = 2.0
const BODY: float = 0.32          ## demi-largeur d'un homme

var trees: Array[Dictionary] = []  ## {at, turn, size, kind}
var _stops: Array[Vector4] = []    ## x, y, rayon, hauteur
var _cells: Dictionary = {}


## Demi-largeur et hauteur de ce qui arrête hommes et flèches ; `half` : demi-longueur d'un obstacle allongé.
const KINDS: Dictionary = {
	"futaie": {"r": 0.40, "high": 9.0}, "sapin": {"r": 0.30, "high": 9.0}, "souche": {"r": 0.42, "high": 0.5}, "couche": {"r": 0.24, "high": 0.55, "half": 2.5},
	"menhir": {"r": 0.58, "high": 2.6}, "bloc": {"r": 0.85, "high": 0.8}, "muret": {"r": 0.30, "high": 1.05, "half": 2.2}, "meule": {"r": 1.15, "high": 2.2},
	"tente": {"r": 1.25, "high": 2.0}, "pavillon": {"r": 2.5, "high": 3.2}, "foyer": {"r": 0.75, "high": 0.5}, "charrette": {"r": 0.75, "high": 1.3, "half": 1.1}, "caisse": {"r": 0.5, "high": 0.7}, "tonneau": {"r": 0.38, "high": 0.9}, "bois": {"r": 0.55, "high": 0.8},
}
## Par lieu : nombre, écart, et de quoi tirer au sort.
const PLACES: Dictionary = {
	"foret": {"count": 92, "gap": 5.5, "of": ["futaie", "sapin", "futaie", "futaie", "sapin", "couche", "futaie", "sapin", "futaie", "sapin", "futaie", "souche"]},
	"landes": {"count": 26, "gap": 8.0, "of": ["menhir", "bloc", "menhir"]},
	"champs": {"count": 15, "gap": 12.0, "of": ["muret", "meule", "muret"]},
}

## Le campement de la troupe, derrière ses lignes : [quoi, où, angle en degrés]. L'allée du milieu reste libre.
const CAMP: Array[Array] = [
	["pavillon", Vector2(0.5, -43.0), 0.0], ["foyer", Vector2(-9.0, -15.5), 0.0], ["foyer", Vector2(9.5, -17.5), 0.0], ["foyer", Vector2(0.0, -36.5), 0.0],
	["tente", Vector2(-13.5, -11.0), 118.0], ["tente", Vector2(-14.5, -17.0), 92.0], ["tente", Vector2(-13.0, -23.0), 70.0], ["tente", Vector2(-19.0, -13.5), 105.0], ["tente", Vector2(-19.5, -21.0), 84.0],
	["tente", Vector2(14.5, -12.5), 244.0], ["tente", Vector2(15.5, -18.5), 268.0], ["tente", Vector2(13.5, -24.5), 292.0], ["tente", Vector2(20.0, -15.0), 255.0], ["tente", Vector2(20.5, -22.5), 276.0],
	["tente", Vector2(-9.0, -38.0), 40.0], ["tente", Vector2(9.5, -38.5), 322.0], ["tente", Vector2(-15.0, -32.5), 62.0], ["tente", Vector2(15.5, -33.0), 300.0],
	["tente", Vector2(-8.5, 4.5), 150.0], ["tente", Vector2(11.5, 3.0), 205.0], ["foyer", Vector2(4.5, 7.5), 0.0],
	["charrette", Vector2(-9.5, -3.5), 15.0], ["charrette", Vector2(12.0, -5.0), 160.0], ["caisse", Vector2(-6.8, -8.5), 30.0], ["tonneau", Vector2(7.2, -10.5), 0.0], ["tonneau", Vector2(7.9, -10.0), 50.0], ["bois", Vector2(-10.8, -19.0), 40.0], ["bois", Vector2(11.4, -21.0), 120.0], ["caisse", Vector2(5.8, 11.5), 70.0],
]


func _init(seed_value: int, radius: float, place: String = "foret") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 7
	if place == "camp":
		for c: Array in CAMP:
			_plant(c[0], c[1], deg_to_rad(c[2]), 1.0)
		return
	var plan: Dictionary = PLACES[place]
	for n in 900:
		if trees.size() >= int(plan["count"]):
			break
		var at: Vector2 = Vector2.from_angle(rng.randf() * TAU) * radius * sqrt(rng.randf()) * (1.04 if place == "foret" else 0.95)
		var kind: String = plan["of"][n % plan["of"].size()]
		# Le chemin reste ouvert, le milieu est une clairière, les armées ont la place de se ranger.
		if absf(at.x - sin(at.y * 0.04) * 9.0) < (3.4 if place == "foret" else 5.0) or at.length() < 9.0 or (absf(absf(at.y) - 28.0) < 5.0 and absf(at.x) < 11.0) or (place == "champs" and (absf(at.x) < 8.0 or absf(absf(at.y) - 22.0) < 7.0 and absf(at.x) < 15.0)):
			continue
		if trees.any(func(t: Dictionary) -> bool: return (t["at"] as Vector2).distance_to(at) < float(plan["gap"])):
			continue
		var size: float = rng.randf_range(0.85, 1.2)
		# Les murets suivent le bord des champs : en travers de la marche, à peu près.
		var turn: float = rng.randf() * TAU if kind != "muret" else rng.randf_range(-0.35, 0.35)
		_plant(kind, at, turn, size)


func _plant(kind: String, at: Vector2, turn: float, size: float) -> void:
	var k: Dictionary = KINDS[kind]
	trees.append({"at": at, "turn": turn, "size": size, "kind": kind})
	if k.has("half"):
		for i in 9:
			_stop(at + Vector2(cos(turn), -sin(turn)) * (i - 4) * 0.25 * float(k["half"]) * size, k["r"] * size, k["high"] * size)
	else:
		_stop(at, k["r"] * size, k["high"] * size)


func _stop(at: Vector2, r: float, high: float) -> void:
	var i: int = _stops.size()
	_stops.append(Vector4(at.x, at.y, r, high))
	var reach: float = r + BODY
	for x in range(floori((at.x - reach) / CELL), floori((at.x + reach) / CELL) + 1):
		for y in range(floori((at.y - reach) / CELL), floori((at.y + reach) / CELL) + 1):
			var c := Vector2i(x, y)
			if not _cells.has(c):
				_cells[c] = []
			_cells[c].append(i)


## Écarte un marcheur des troncs : il glisse autour.
func skirt(p: Vector2) -> Vector2:
	for i: int in _cells.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)), []):
		var s: Vector4 = _stops[i]
		var away := Vector2(p.x - s.x, p.y - s.y)
		var d: float = away.length()
		if d < s.z + BODY:
			away = away / d if d > 0.01 else Vector2.RIGHT
			# Un peu de côté : personne ne reste nez contre l'écorce.
			p = Vector2(s.x, s.y) + away.rotated(0.02) * (s.z + BODY)
	return p


## Un cheval est long : son poitrail et sa croupe contournent l'obstacle aussi.
func detour(u: Fighter) -> Vector2:
	var p: Vector2 = skirt(u.pos)
	if u.mounted():
		for along: float in [1.15, -0.8]:
			var end: Vector2 = Vector2(sin(u.course), cos(u.course)) * along
			p += skirt(p + end) - (p + end)
	return p


## Hauteur de ce qui arrête une flèche ici.
func solid(p: Vector2) -> float:
	return near(p, 0.0)


## Hauteur d'un tronc à moins de `gap` mètres (au plus la largeur d'un homme).
func near(p: Vector2, gap: float) -> float:
	for i: int in _cells.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)), []):
		var s: Vector4 = _stops[i]
		if Vector2(p.x - s.x, p.y - s.y).length() < s.z + gap:
			return s.w
	return 0.0
