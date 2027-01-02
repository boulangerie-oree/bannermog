class_name Showcase
extends Node3D
## Écran d'accueil : le capitaine et deux de ses hommes, là où la troupe s'est arrêtée en dernier.

var where: String = ""        ## nom d'un village, ou « lieu,heure » d'un champ de bataille
var _ground: Battlefield
var _dry: float = 0.0

var _views: Array[FighterView] = []
var _folk: String = "humain"
var _banner: MeshInstance3D
var _balance: Dictionary
var _alone: bool = false


func build(at: String = "Orée") -> void:
	where = at
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var site: PackedStringArray = at.split(",")
	if site.size() == 2 and (site[0] == "fort" or site[0] in Battlefield.PLACES) and Arena.HOURS.has(site[1]):
		Battlefield.woods = null
		_ground = Battlefield.new()
		add_child(_ground)
		_ground.build(56.0, {"place": site[0], "hour": site[1]})
	else:
		if not VillagePlans.VILLAGES.has(at):
			where = "Orée"
		var scene := VillageScene.new()
		add_child(scene)
		scene.build(rng, where, Arena.WELCOME if where == "Orée" else {})
		_ground = scene.ground
	_dry = Nature.grass_material().get_shader_parameter("dry_add")
	var balance: Dictionary = Battle.new([{"horses": false, "army": "valbrume", "count": 1}, {"horses": false, "army": "fer_serment", "count": 1}], 1).balance
	_balance = balance
	var cast: Array = [["captain_valbrume", Vector2(-0.75, -8.0), PI, Fighter.State.IDLE], ["man_at_arms", Vector2(0.55, -6.9), PI - 0.2, Fighter.State.IDLE],
		["crossbowman", Vector2(-2.2, -6.9), PI + 0.3, Fighter.State.IDLE]]
	for c: Array in cast:
		var u := Unit.new(c[0], balance)
		u.index = _views.size()
		u.pos = c[1]
		u.yaw = c[2]
		var v := FighterView.new()
		add_child(v)
		v.setup(u, Color("2c437c"), false)
		v.at_ease = true
		v.position.y = _ground.level(u.pos.x, u.pos.y)
		_views.append(v)
	_banner = BannerView.cloth(Color("2c437c"), "couronne", Vector2(1.0, 1.9))
	_hang()
	MeshKit.cyl(self, 0.025, 0.035, 3.6, Nature.photo("bois", 0.8, Color(0.5, 0.38, 0.28)), Vector3(-1.5, 1.75, -6.36), Vector3.ZERO, 10)
	MeshKit.cyl(self, 0.02, 0.02, 1.15, Mats.get_mat("brass"), Vector3(-1.5, 3.36, -6.5), Vector3(0, 0, PI / 2.0), 10)

	# Un léger renvoi de lumière pour lire les visages et l'acier.
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.6, 2.6, -11.2)
	fill.light_color = Color("ffe3c4")
	fill.light_energy = 0.9
	fill.omni_range = 7.5
	fill.omni_attenuation = 0.7
	add_child(fill)


## De retour à l'écran : la pluie et l'herbe sont communes à tous les décors.
func settle() -> void:
	RenderingServer.global_shader_parameter_set("rain", 1.0 if _ground.hour == "pluie" else 0.0)
	Nature.soak(1.0 if _ground.hour == "pluie" else 0.0)
	Nature.grass_material().set_shader_parameter("dry_add", _dry)


func _hang() -> void:
	_banner.position = Vector3(-1.5, 3.35, -6.5)
	_banner.rotation.y = PI
	add_child(_banner)


## Le capitaine prend la race, l'arme et l'apparence choisies au menu ; ses deux compagnons et l'étendard suivent sa race.
func dress(loadout: String, folk: String = "humain") -> void:
	var army: String = Battle.FOLK_ARMIES[folk]
	var crowd := Battle.new([{"horses": false, "army": army, "count": 1, "loadouts": [loadout]}, {"horses": false, "army": "bandits", "count": 1}], 1)
	_replace(0, crowd.units[crowd.teams[0].heroes[0]], crowd.teams[0].color)
	if folk != _folk:
		_folk = folk
		var known: Dictionary = crowd.rules["armies"][army]
		_replace(1, Unit.new(known["melee"], _balance), crowd.teams[0].color)
		_replace(2, Unit.new(known["ranged"], _balance), crowd.teams[0].color)
		_banner.queue_free()
		_banner = BannerView.cloth(crowd.teams[0].color, crowd.teams[0].emblem, Vector2(1.0, 1.9))
		_hang()


## Seul devant l'étendard (création du personnage), ou avec ses deux compagnons.
func pose(alone: bool) -> void:
	_alone = alone
	for i in _views.size():
		_views[i].visible = i == 0 or not alone
	if not alone:
		turn(PI - _views[0].fighter.yaw)


## Taille du capitaine, un homme valant 1.
func tall() -> float:
	return _views[0]._k


## Tourner le capitaine, à la souris.
func turn(by: float) -> void:
	_views[0].fighter.yaw = wrapf(_views[0].fighter.yaw + by, 0.0, TAU)


func _replace(i: int, u: Unit, tint: Color) -> void:
	u.index = i
	u.pos = _views[i].fighter.pos
	u.yaw = _views[i].fighter.yaw
	_views[i].queue_free()
	var v := FighterView.new()
	add_child(v)
	v.setup(u, tint, false)
	v.at_ease = true
	v.position.y = _ground.level(u.pos.x, u.pos.y)
	_views[i] = v
	v.visible = i == 0 or not _alone


func _process(delta: float) -> void:
	if not visible:
		return
	for v in _views:
		v.update_view(delta)
