extends Node
## Captures et mesure d'une bataille IA contre IA : godot -- --battle-shots [--size=74]

var main: Node
var frame: int = 0
var saved: Array[String] = []
var _view_us: int = 0
var _samples: int = 0


func _ready() -> void:
	main = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--size="):
			main.army_size = int(a.trim_prefix("--size="))


func _process(_delta: float) -> void:
	frame += 1
	RenderingServer.render_loop_enabled = frame % 10 == 0 or frame < 12
	if frame == 10:
		_save("menu")
	elif frame == 11:
		main.start_battle(true, 5)
	elif frame > 20:
		var g: BattleGame = main.battle_game
		var b: Battle = g.battle
		if frame % 7 == 0:
			var t: int = Time.get_ticks_usec()
			g._army.update_army(0.016, main.camera.position)
			_view_us += Time.get_ticks_usec() - t
			_samples += 1
		if frame % 10 != 0:
			return
		if frame == 30:
			_save("depart")
		if b.teams[0].banner == Team.Banner.PLANTED:
			_save("etendard")
		if b.active_count(1) < b.teams[1].start_count * 0.8:
			_save("melee")
		if b.active_count(1) < b.teams[1].start_count * 0.45:
			_save("melee2")
		if g.ended:
			_save("fin")
		if g.ended or frame > 7000:
			print("images: %s duree %.0f s, animation des soldats %.2f ms, appels de dessin %d" % [saved, b.time, _view_us / 1000.0 / _samples, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			get_tree().quit()


func _save(tag: String) -> void:
	if tag in saved:
		return
	saved.append(tag)
	get_viewport().get_texture().get_image().save_png("user://bataille_%s.png" % tag)
