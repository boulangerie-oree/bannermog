extends Node
## Écoute d'une bataille sans écran : godot --headless -- --sound-test=<secondes>,<sortie.wav>[,<graine>]. Enregistre ce qui sort des haut-parleurs.

var _t: float = -1.0
var _args: PackedStringArray
var _rec := AudioEffectRecord.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sound-test="):
			_args = a.trim_prefix("--sound-test=").split(",")
	_go.call_deferred()


func _go() -> void:
	var main: Node = get_parent()
	main.enemy = "fer_serment"
	main.sfx.set_music_level(0.0)
	main.start_battle(true, int(_args[2]) if _args.size() > 2 else 5)
	AudioServer.add_bus_effect(0, _rec)
	_rec.set_recording_active(true)
	_t = 0.0


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta / maxf(Engine.time_scale, 0.05)
	if _t < float(_args[0]):
		return
	_rec.get_recording().save_to_wav(_args[1])
	print("sons ", get_parent().sfx.tally)
	get_tree().quit()
