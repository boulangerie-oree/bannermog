class_name Vane
extends Node3D
## Moulinets des gnomes : ils tournent au vent, chacun à son allure. Modèles : tools/build_gnomes.py (qui affiche la place des moyeux).

## Modèles qui en portent : [moulinet, moyeu, taille, tours par seconde].
const HOLDERS: Dictionary = {
	"maison_volute": [["moulinet", Vector3(0, 7.49, 0.32), 1.15, 0.16]],
	"maison_volute_b": [["moulinet", Vector3(0, 7.97, 0.32), 1.25, 0.13]],
	"maison_volute_c": [["moulinet", Vector3(0, 6.88, 0.32), 1.05, 0.19]],
	"maison_toupie": [["moulinet", Vector3(-0.96, 5.35, 0.30), 0.95, 0.21]],
	"grand_nautile": [["moulinet_geant", Vector3(-0.58, 11.19, 0.55), 1.0, 0.07]],
	"tour_vis": [["moulinet", Vector3(0, 13.69, 0.32), 0.9, 0.28]],
	"mat_moulinet": [["moulinet", Vector3(-0.096, 3.05, 0.27), 0.52, 0.34]],
	"porte_cornes": [["moulinet", Vector3(-3.35, 5.25, -0.40), 0.95, 0.20], ["moulinet", Vector3(3.35, 5.25, -0.40), 0.95, -0.17]],
}
var speed: float = 1.0
var _gust: float = 0.0
var _t: float = 0.0


## Pose ses moulinets sur le modèle qu'on vient de placer, s'il en a.
static func hang(model: String, node: Node3D) -> void:
	var far: bool = model.ends_with("_loin")
	for h: Array in HOLDERS.get(model.trim_suffix("_loin"), []):
		var v := Vane.new()
		v.position = h[1]
		v.scale = Vector3.ONE * float(h[2])
		v.speed = h[3] * TAU
		v._gust = fposmod(node.position.x * 0.7 + node.position.z * 1.3, TAU)
		v.rotation.z = v._gust
		var body := MeshInstance3D.new()
		body.mesh = Nature.model(h[0] + ("_loin" if far else ""))
		v.add_child(body)
		node.add_child(v)


func _process(delta: float) -> void:
	_t += delta
	# Une risée passe de temps en temps.
	rotation.z -= delta * speed * (1.0 + 0.55 * sin(_t * 0.45 + _gust) + 0.25 * sin(_t * 1.3 + _gust * 2.0))
