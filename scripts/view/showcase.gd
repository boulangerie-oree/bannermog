class_name Showcase
extends Node3D
## Écran d'accueil : le capitaine et deux de ses hommes, sur la place du village.

var _views: Array[FighterView] = []


func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var scene := VillageScene.new()
	add_child(scene)
	scene.build(rng, "Orée", Arena.WELCOME)
	var balance: Dictionary = Battle.new([{"horses": false, "army": "valbrume", "count": 1}, {"horses": false, "army": "fer_serment", "count": 1}], 1).balance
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
		_views.append(v)
	var banner: MeshInstance3D = BannerView.cloth(Color("2c437c"), "couronne", Vector2(1.0, 1.9))
	banner.position = Vector3(-1.5, 3.35, -6.5)
	banner.rotation.y = PI
	add_child(banner)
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


## Le capitaine prend l'arme et l'apparence choisies au menu.
func dress(loadout: String) -> void:
	var crowd := Battle.new([{"horses": false, "army": "valbrume", "count": 1, "loadouts": [loadout]}, {"horses": false, "army": "fer_serment", "count": 1}], 1)
	var u: Unit = crowd.units[crowd.teams[0].heroes[0]]
	u.pos = _views[0].fighter.pos
	u.yaw = _views[0].fighter.yaw
	_views[0].queue_free()
	var v := FighterView.new()
	add_child(v)
	v.setup(u, Color("2c437c"), false)
	v.at_ease = true
	_views[0] = v


func _process(delta: float) -> void:
	if not visible:
		return
	for v in _views:
		v.update_view(delta)
