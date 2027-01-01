class_name VillageScene
extends Node3D
## La place du village : maisons, objets, sol boueux, arbres et lumière du soir. Image cible : docs/cible/village.png.
## Repère : on arrive par le sud (z négatif) et l'on regarde vers +z ; la gauche de l'écran est du côté des x positifs.

const FLAT: float = 24.0
## Modèle, place, angle en degrés, demi-largeur et demi-profondeur de l'obstacle.
const HOUSES: Array = [
	["maison_d", Vector2(11.3, 1.6), -84.0, Vector2(3.8, 3.3)],
	["maison_b", Vector2(7.6, 15.5), 186.0, Vector2(6.4, 2.8)],
	["maison_c", Vector2(-.6, 21.5), 172.0, Vector2(3.0, 2.7)],
	["maison_a", Vector2(-9.6, 13.2), 152.0, Vector2(4.7, 3.3)],
	["maison_e", Vector2(-14.2, 4.0), 98.0, Vector2(4.4, 3.6)],
	["grange", Vector2(12.5, -12.0), -62.0, Vector2(5.2, 3.5)],
	["maison_c", Vector2(-11.5, -11.5), 55.0, Vector2(3.0, 2.7)],
	["maison_b", Vector2(-10.0, -21.0), 12.0, Vector2(6.4, 2.8)],
]
## Modèle, place, angle en degrés, rayon de l'obstacle (0 : on passe).
const PROPS: Array = [
	["puits", Vector2(.5, 4.2), 8.0, 1.5],
	["etal", Vector2(6.3, -1.9), -142.0, 1.2],
	["forge", Vector2(-7.6, 1.6), 138.0, 0.0],
	["charrette", Vector2(7.0, 7.6), 150.0, 1.1],
	["banniere", Vector2(4.6, 11.2), 200.0, 0.3],
	["cible", Vector2(2.6, 12.6), 170.0, 0.4],
	["cible", Vector2(1.3, 13.0), 190.0, 0.4],
	["tonneau", Vector2(4.5, -4.0), 10.0, 0.45],
	["tonneau_ouvert", Vector2(5.1, -4.5), 70.0, 0.45],
	["caisse_choux", Vector2(3.9, -3.4), 24.0, 0.4],
	["caisse", Vector2(7.9, -3.8), 64.0, 0.4],
	["panier_pommes", Vector2(4.35, -2.75), 0.0, 0.35],
	["panier", Vector2(-3.4, 10.4), 0.0, 0.3],
	["tonneau", Vector2(8.1, .4), 0.0, 0.45],
	["tonneau", Vector2(8.3, 1.2), 50.0, 0.45],
	["bois", Vector2(-5.4, 9.4), 60.0, 0.9],
	["bois", Vector2(-10.4, 3.9), 98.0, 0.9],
	["banc", Vector2(-3.9, 11.2), 164.0, 0.6],
	["foin", Vector2(1.2, 17.6), 0.0, 1.5],
	["foin", Vector2(8.8, -7.0), 0.0, 1.5],
	["echelle", Vector2(-7.2, 9.7), 152.0, 0.0],
	["sac", Vector2(8.0, 9.6), 20.0, 0.3],
	["sac", Vector2(8.45, 9.9), 90.0, 0.3],
	["seau", Vector2(-.9, 3.5), 0.0, 0.3],
	["caisse", Vector2(-4.9, -.3), 30.0, 0.4],
	["tonneau_ouvert", Vector2(-10.3, -.6), 30.0, 0.45],
	["charrette_vide", Vector2(-9.2, -7.4), 40.0, 1.1],
]
## Plessis : d'un point à l'autre.
const FENCES: Array = [
	[Vector2(3.2, 14.6), Vector2(0.9, 15.2)], [Vector2(-3.6, 8.9), Vector2(-5.6, 6.1)], [Vector2(-5.6, 6.1), Vector2(-9.6, 5.9)],
	[Vector2(7.9, 5.6), Vector2(7.7, 9.0)], [Vector2(-3.2, 17.0), Vector2(-5.6, 16.6)], [Vector2(7.4, -8.6), Vector2(4.2, -11.5)],
	[Vector2(-7.4, -8.9), Vector2(-4.6, -11.6)], [Vector2(-12.0, -3.2), Vector2(-12.5, -7.4)],
]
const TREES: Array = [
	["chene_a", Vector2(15.5, 9.5), 1.25], ["chene_b", Vector2(19.5, 3.5), .95], ["chene_a", Vector2(-16.5, 12.0), 1.35], ["chene_b", Vector2(-20.5, 5.5), 1.0],
	["chene_b", Vector2(14.5, 22.0), .9], ["chene_a", Vector2(-13.0, 24.5), 1.0], ["chene_a", Vector2(5.0, 26.5), .9], ["chene_b", Vector2(-17.0, -6.0), .9],
	["chene_a", Vector2(18.5, -4.5), 1.1], ["sapin_a", Vector2(-15.0, 20.5), 1.0], ["sapin_b", Vector2(21.5, 15.5), 1.1], ["chene_a", Vector2(4.0, -23.0), 1.0],
]
const BUSHES: Array = [
	["buisson_a", Vector2(6.3, -7.6), 1.0], ["buisson_b", Vector2(5.2, -8.9), 1.0], ["buisson_a", Vector2(-6.6, -5.9), .9], ["buisson_b", Vector2(-5.6, -7.6), 1.1],
	["buisson_a", Vector2(-7.7, -6.6), 1.2], ["buisson_b", Vector2(2.2, 15.9), 1.0], ["buisson_a", Vector2(-6.7, 7.0), .8], ["buisson_b", Vector2(-8.3, 6.9), 1.0],
	["buisson_a", Vector2(13.3, 7.3), 1.3], ["buisson_a", Vector2(-4.6, 18.3), 1.2], ["buisson_b", Vector2(10.2, -3.0), 1.1], ["buisson_a", Vector2(-13.5, 10.2), 1.3],
	["buisson_b", Vector2(12.1, 11.4), 1.2], ["buisson_a", Vector2(2.9, 20.3), 1.2],
]

var ground: Battlefield
var blocks: Array = []         ## cercles [centre, rayon] et boîtes [centre, demi-taille, angle]
var _fire: OmniLight3D
var _t: float = 0.0


func build(rng: RandomNumberGenerator) -> void:
	ground = Battlefield.new()
	ground.lay = load("res://assets/textures/village_sol.png")
	add_child(ground)
	Arena.add_sky(ground, rng, 62.0, 0.0035, Arena.GOLDEN)
	ground.build_meadow(FLAT, rng)
	Nature.grass_material().set_shader_parameter("dry_add", 0.0)
	for h: Array in HOUSES:
		_place(h[0], h[1], h[2])
		blocks.append([h[1], h[3], deg_to_rad(h[2])])
	for p: Array in PROPS:
		_place(p[0], p[1], p[2])
		if p[3] > 0.0:
			blocks.append([p[1], p[3]])
	# La forge : les murs arrêtent, l'avant reste ouvert.
	blocks.append([Vector2(-7.6, 1.6), Vector2(2.0, 1.55), deg_to_rad(138.0)])
	for f: Array in FENCES:
		var run: Vector2 = f[1] - f[0]
		var n: int = maxi(1, roundi(run.length() / 2.6))
		for i in n:
			var node: MeshInstance3D = _place("cloture", f[0] + run * (i + 0.5) / n, rad_to_deg(-run.angle()))
			node.scale.x = run.length() / n / 2.6
		blocks.append([(f[0] + f[1]) * 0.5, Vector2(run.length() * 0.5, 0.15), -run.angle()])
	for t: Array in TREES:
		_place(t[0], t[1], rng.randf() * 360.0).scale = Vector3.ONE * float(t[2])
	for b: Array in BUSHES:
		_place(b[0], b[1], rng.randf() * 360.0).scale = Vector3.ONE * float(b[2])
	_smokes()
	_lights()
	_mist()


func _place(model: String, at: Vector2, angle: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Nature.model(model)
	node.position = Vector3(at.x, 0.0, at.y)
	node.rotation.y = deg_to_rad(angle)
	add_child(node)
	return node


## Cheminées : place du conduit dans chaque modèle (tools/build_village.py).
func _smokes() -> void:
	var stacks: Dictionary = {"maison_a": Vector3(-2.0, 7.3, -.9), "maison_b": Vector3(1.6, 6.0, .2), "maison_d": Vector3(-1.2, 9.2, -2.0), "maison_e": Vector3(1.5, 9.1, -1.2)}
	for h: Array in HOUSES:
		if stacks.has(h[0]):
			ground._smoke(self, Vector3(h[1].x, 0, h[1].y) + Basis(Vector3.UP, deg_to_rad(h[2])) * (stacks[h[0]] as Vector3))


func _lights() -> void:
	_fire = _glow(Vector3(-7.6, 1.25, 1.6) + Basis(Vector3.UP, deg_to_rad(138.0)) * Vector3(0, 0, -.15), Color("ff9a48"), 1.5, 4.5)


func _glow(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.light_volumetric_fog_energy = 2.0
	add_child(l)
	return l


## Nappes de brume au ras du sol, derrière les maisons et dans la vallée.
func _mist() -> void:
	for m: Array in [[Vector3(0, 1.5, 30), Vector3(60, 5, 18), 0.07], [Vector3(-8, .6, -3), Vector3(12, 1.8, 10), 0.035], [Vector3(6, .8, 12), Vector3(16, 2.2, 10), 0.03]]:
		var v := FogVolume.new()
		v.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		v.size = m[1]
		v.position = m[0]
		var mat := FogMaterial.new()
		mat.density = m[2]
		mat.albedo = Color(1.0, 0.94, 0.86)
		mat.edge_fade = 0.6
		v.material = mat
		add_child(v)


func _process(delta: float) -> void:
	_t += delta
	_fire.light_energy = 1.5 + sin(_t * 11.0) * 0.25 + sin(_t * 27.0 + 1.0) * 0.25


## Repousse un marcheur hors des obstacles.
func slide(at: Vector2, body: float = 0.35) -> Vector2:
	for b: Array in blocks:
		if b.size() == 2:
			var away: Vector2 = at - b[0]
			if away.length() < b[1] + body:
				at = b[0] + away.normalized() * (float(b[1]) + body)
			continue
		# Rotation autour de Y : x' = x cos - z sin dans le repère de la maison.
		var local: Vector2 = (at - b[0]).rotated(b[2])
		var half: Vector2 = b[1] + Vector2(body, body)
		if absf(local.x) < half.x and absf(local.y) < half.y:
			if half.x - absf(local.x) < half.y - absf(local.y):
				local.x = half.x * signf(local.x)
			else:
				local.y = half.y * signf(local.y)
			at = b[0] + local.rotated(-b[2])
	return at
