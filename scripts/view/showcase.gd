class_name Showcase
extends Node3D
## Écran d'accueil : le capitaine et deux de ses hommes posent dans la cour.

var _views: Array[FighterView] = []


func build() -> void:
	var balance: Dictionary = Battle.new([{"army": "valbrume", "count": 1}, {"army": "fer_serment", "count": 1}], 1).balance
	var cast: Array = [["captain_valbrume", Vector2(0, 0), 0.0, Fighter.State.IDLE], ["man_at_arms", Vector2(-1.5, -1.4), 0.25, Fighter.State.IDLE],
		["crossbowman", Vector2(1.5, -1.7), -0.3, Fighter.State.IDLE]]
	for c: Array in cast:
		var u := Unit.new(c[0], balance)
		u.index = _views.size()
		u.pos = c[1]
		u.yaw = c[2]
		var v := FighterView.new()
		add_child(v)
		v.setup(u, Color("2c437c"), false)
		_views.append(v)
	var banner: MeshInstance3D = BannerView.cloth(Color("2c437c"), "couronne", Vector2(1.0, 1.9))
	banner.position = Vector3(0.75, 3.35, -2.4)
	add_child(banner)
	MeshKit.cyl(self, 0.025, 0.035, 3.6, Nature.photo("bois", 0.8, Color(0.5, 0.38, 0.28)), Vector3(0.75, 1.75, -2.44), Vector3.ZERO, 10)
	MeshKit.cyl(self, 0.02, 0.02, 1.15, Mats.get_mat("brass"), Vector3(0.75, 3.36, -2.4), Vector3(0, 0, PI / 2.0), 10)


func _process(delta: float) -> void:
	if not visible:
		return
	for v in _views:
		v.update_view(delta)
