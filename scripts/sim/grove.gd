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
}
## Par lieu : nombre, écart, et de quoi tirer au sort.
const PLACES: Dictionary = {
	"foret": {"count": 92, "gap": 5.5, "of": ["futaie", "sapin", "futaie", "futaie", "sapin", "couche", "futaie", "sapin", "futaie", "sapin", "futaie", "souche"]},
	"landes": {"count": 26, "gap": 8.0, "of": ["menhir", "bloc", "menhir"]},
	"champs": {"count": 15, "gap": 12.0, "of": ["muret", "meule", "muret"]},
}


func _init(seed_value: int, radius: float, place: String = "foret") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 7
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
