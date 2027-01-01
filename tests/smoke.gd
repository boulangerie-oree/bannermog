extends SceneTree
## Lance la scène principale en mode entraînement puis normal, avec l'IA à la place du joueur.

func _init() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for mode: bool in [true, false]:
		main.training = mode
		main.start_duel()
		main.demo_ai = AiInput.new(main.balance["ai"]["normal"], 4)
		for i in 1500:
			await physics_frame
		print("entrainement=%s  vie=%s/%s  '%s'" % [mode, main.duel.fighters[0].health, main.duel.fighters[1].health, main.hud.training_text])
	main.show_menu()
	quit()
