extends SceneTree
## Parcourt l'écran d'entrée comme un joueur : solo, race, départ, retour, campagne à remplacer, salon, réglages.
## Travaille dans un dossier utilisateur à part (XDG_DATA_HOME), pour ne pas toucher à une vraie sauvegarde.

var bad: int = 0


func check(ok: bool, what: String) -> void:
	print(("ok      " if ok else "ECHEC   ") + what)
	bad += 0 if ok else 1


func _initialize() -> void:
	DirAccess.remove_absolute(Campaign.SAVE)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var f: Front = main.front
	var texts: String = " ".join(f.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text))
	check(f.page == Front.HOME and not "Bataille" in texts and not "DUEL" in texts and not "JOUTE" in texts, "accueil sans bataille ni duel")
	f.open(Front.SOLO)
	check(not f._resume.visible and not f._lobby.visible, "sans sauvegarde, rien à continuer")
	for folk: String in f._folks:
		f._folks[folk].pressed.emit()
		await process_frame
		check(main.net.my_folk == folk and main.showcase.where == Campaign.load_rules()["folks"][folk]["home"], "race %s dans sa ville" % folk)
	main.showcase.turn(1.0)
	f._fresh.pressed.emit()
	await process_frame
	check(main.campaign != null and main.map_view != null and not f.visible, "départ en campagne")
	main.show_menu()
	await process_frame
	check(f.visible and f.page == Front.HOME, "retour à l'accueil")
	f.open(Front.SOLO)
	check(f._resume.visible, "campagne à continuer")
	f._fresh.pressed.emit()
	check(main.campaign == null, "remplacer une campagne demande un second clic")
	f._fresh.pressed.emit()
	check(main.campaign != null, "second clic : départ")
	main.show_menu()
	f.open(Front.SOLO)
	f._resume.pressed.emit()
	check(main.campaign != null, "continuer")
	main.show_menu()
	f.open(Front.SHARED)
	main.net.host()
	await process_frame
	check(f._lobby.visible and f._lobby._case.visible and f._lobby._resume.visible, "salon ouvert")
	f._lobby._resume.pressed.emit()
	check(main.campaign != null, "campagne à plusieurs")
	main.show_menu()
	check(f.page == Front.SHARED, "retour au salon tant qu'il est ouvert")
	f._back()
	check(not main.net.active and f.page == Front.HOME, "retour ferme le salon")
	f.open(Front.SETTINGS)
	check(f._settings.visible and not f._home.visible, "réglages")
	print("%d échec" % bad)
	quit(1 if bad > 0 else 0)
