class_name Quality
extends Node
## Qualité graphique. En automatique, le jeu commence en haute et descend d'un cran si la cadence faiblit.

const LEVELS: Array[Dictionary] = [
	{"name": "Basse", "msaa": Viewport.MSAA_DISABLED, "fxaa": true, "scale": 0.77, "grass_far": 17.0, "grass": 0.45, "shadow": 0.45, "ssao": false, "atlas": 2048, "lod": 5.0},
	{"name": "Moyenne", "msaa": Viewport.MSAA_2X, "fxaa": false, "scale": 0.9, "grass_far": 26.0, "grass": 0.7, "shadow": 0.7, "ssao": false, "atlas": 4096, "lod": 3.0},
	{"name": "Haute", "msaa": Viewport.MSAA_4X, "fxaa": false, "scale": 1.0, "grass_far": 38.0, "grass": 1.0, "shadow": 1.0, "ssao": true, "atlas": 4096, "lod": 1.6},
]
const TARGET: float = 50.0

var choice: int = -1          ## -1 : automatique
var level: int = 2
var watching: bool = false    ## vrai pendant le jeu, pas dans les menus
var _time: float = 0.0
var _frames: int = 0


func pick(value: int) -> void:
	choice = value
	level = 2 if value < 0 else value
	refresh()


## À rappeler après chaque chargement de décor.
func refresh() -> void:
	_time = -2.0
	_frames = 0
	var q: Dictionary = LEVELS[level]
	var view: Viewport = get_viewport()
	view.msaa_3d = q["msaa"]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	view.scaling_3d_scale = q["scale"]
	view.mesh_lod_threshold = q["lod"]
	RenderingServer.directional_shadow_atlas_set_size(q["atlas"], true)
	for node: GeometryInstance3D in get_tree().get_nodes_in_group("grass"):
		node.visibility_range_end = q["grass_far"]
		var mm: MultiMesh = (node as MultiMeshInstance3D).multimesh
		mm.visible_instance_count = int(mm.instance_count * float(q["grass"]))
	for node: GeometryInstance3D in get_tree().get_nodes_in_group("grass_mid"):
		node.visibility_range_end = minf(Battlefield.GRASS_MID, q["grass_far"])
	for node: MultiMeshInstance3D in get_tree().get_nodes_in_group("grass_near") + get_tree().get_nodes_in_group("grass_mid"):
		node.multimesh.visible_instance_count = int(node.multimesh.instance_count * float(q["grass"]))
	for node: GeometryInstance3D in get_tree().get_nodes_in_group("grass_wide"):
		node.visible = level > 0
		node.visibility_range_begin = q["grass_far"] - 8.0
		var mm: MultiMesh = (node as MultiMeshInstance3D).multimesh
		mm.visible_instance_count = int(mm.instance_count * float(q["grass"]))
	for sun: DirectionalLight3D in get_tree().get_nodes_in_group("sun"):
		sun.directional_shadow_max_distance = float(sun.get_meta("distance")) * float(q["shadow"])
	for world: WorldEnvironment in get_tree().get_nodes_in_group("sky"):
		world.environment.ssao_enabled = q["ssao"]
		if world.environment.has_meta("rich"):
			world.environment.ssr_enabled = q["ssao"]
			world.environment.volumetric_fog_enabled = level > 0


func _process(delta: float) -> void:
	if not watching or choice >= 0 or level == 0:
		return
	_time += delta / maxf(Engine.time_scale, 0.05)
	if _time < 0.0:
		return
	_frames += 1
	if _time > 4.0:
		if _frames / _time < TARGET:
			level -= 1
			refresh()
		else:
			_time = 0.0
			_frames = 0
