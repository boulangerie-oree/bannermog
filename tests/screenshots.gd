extends Node
## Lancement : godot -- --shots=<dossier implicite user://>. Joue IA contre IA et enregistre des images.

var main: Node
var frame: int = 0
var saved: Dictionary = {}


func _ready() -> void:
	main = get_parent()


func _process(_delta: float) -> void:
	frame += 1
	# Ne dessine que de temps en temps (nécessite --fixed-fps), pour accélérer les captures.
	RenderingServer.render_loop_enabled = frame % 6 == 0
	if frame == 10:
		_save("menu")
	elif frame == 12:
		main.start_duel()
		main.demo_ai = AiInput.new(main.balance["ai"]["normal"], 11)
		main.ai = AiInput.new(main.balance["ai"]["normal"], 12)
	elif frame > 12:
		var d: Duel = main.duel
		var a: Fighter = d.fighters[0]
		var b: Fighter = d.fighters[1]
		if frame == 20:
			_save("debut")
		if b.state == Fighter.State.WINDUP and b.progress() > 0.8:
			_save("menace")
		if a.state == Fighter.State.RELEASE and a.progress() > 0.45:
			_save("frappe")
		if a.state == Fighter.State.BLOCK and a.state_time > 0.15:
			_save("parade_chevalier")
		if b.state == Fighter.State.BLOCK and b.state_time > 0.15:
			_save("parade_orc")
		if d.winner() >= 0 and a.state_time + b.state_time > 0.9:
			_save("fin")
		if saved.has("fin") or frame > 2500:
			print("images: ", ProjectSettings.globalize_path("user://"), saved.keys(), " duree ", d.time)
			get_tree().quit()


func _save(tag: String) -> void:
	if saved.has(tag):
		return
	if not RenderingServer.render_loop_enabled:
		return
	saved[tag] = true
	get_viewport().get_texture().get_image().save_png("user://%s.png" % tag)
