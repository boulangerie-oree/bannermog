class_name Grove
extends RefCounted
## Futaie du champ de bataille : troncs et bois morts qui gênent la marche et arrêtent les flèches.
## Tirée de la graine de la bataille, donc la même chez tous les joueurs. Aucun affichage.

const CELL: float = 2.0
const BODY: float = 0.32          ## demi-largeur d'un homme

var trees: Array[Dictionary] = []  ## {at, r, turn, size, kind} ; kind : futaie, sapin, couche, souche
var _stops: Array[Vector4] = []    ## x, y, rayon, hauteur
var _cells: Dictionary = {}


func _init(seed_value: int, radius: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 7
	for n in 900:
		if trees.size() >= 92:
			break
		var at: Vector2 = Vector2.from_angle(rng.randf() * TAU) * radius * sqrt(rng.randf()) * 1.04
		var kind: String = "futaie" if rng.randf() < 0.62 else "sapin"
		var gap: float = 5.5
		if n % 6 == 5:
			kind = "couche" if n % 4 == 1 else "souche"
			gap = 4.0
		# Le chemin reste ouvert, le milieu est une clairière, les armées ont la place de se ranger.
		if absf(at.x - sin(at.y * 0.04) * 9.0) < 3.4 or at.length() < 9.0 or (absf(absf(at.y) - 28.0) < 5.0 and absf(at.x) < 11.0):
			continue
		if trees.any(func(t: Dictionary) -> bool: return (t["at"] as Vector2).distance_to(at) < gap):
			continue
		var size: float = rng.randf_range(0.85, 1.2)
		var turn: float = rng.randf() * TAU
		trees.append({"at": at, "r": 0.36 * size, "turn": turn, "size": size, "kind": kind})
		if kind == "couche":
			for k in 9:
				_stop(at + Vector2(cos(turn), -sin(turn)) * (k - 4) * 0.62 * size, 0.24 * size, 0.55)
		else:
			_stop(at, (0.40 if kind == "futaie" else (0.30 if kind == "sapin" else 0.42)) * size, 0.5 if kind == "souche" else 9.0)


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
