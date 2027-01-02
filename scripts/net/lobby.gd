class_name Lobby
extends VBoxContainer
## Onglet « À plusieurs » : héberger, donner son code, rejoindre, et voir qui est là.

var main: Node
var net: Net
var _name: LineEdit
var _code: LineEdit
var _doors: VBoxContainer
var _colors: HBoxContainer
var _weapons: HBoxContainer
var _heads: HBoxContainer
var _folks: HBoxContainer
var _room: VBoxContainer
var _status: Label
var _web: Label
var _web_copy: Button
var _lan: Label
var _people: Label
var _go: Button
var _duel: Button
var _joust: Button


func build(from: Node) -> void:
	main = from
	net = main.net
	name = "À plusieurs"
	add_theme_constant_override("separation", 7)
	_name = _field("Ton nom", net.my_name)
	_name.max_length = 16
	_name.text_changed.connect(func(t: String) -> void:
		net.my_name = Net.clean_name(t)
		main._save_settings())
	add_child(Control.new())
	add_child(main.field("Ton nom", _name))

	_colors = main._choice([["", "D'armée"], ["6b2f6e", "Pourpre"], ["2f6b4a", "Émeraude"], ["b8862d", "Or"], ["c9c4b4", "Ivoire"]], net.my_color, func(v: String) -> void:
		net.my_color = v
		main._save_settings())
	add_child(main.field("Ta couleur d'invité", _colors))

	_weapons = main.weapon_choice()
	add_child(main.field("Ton arme", _weapons))
	_folks = main.folk_choice(false)
	add_child(main.field("Ta race en campagne", _folks))
	_heads = main.head_choice()
	add_child(main.field("Ton allure", _heads))

	_doors = VBoxContainer.new()
	_doors.add_theme_constant_override("separation", 7)
	add_child(_doors)
	_doors.add_child(main.main_button("HÉBERGER UNE PARTIE", func() -> void:
		_status.text = ""
		net.host()))
	_doors.add_child(HSeparator.new())
	_code = _field("les 7 lettres qu'il t'a envoyées", "")
	_code.text_submitted.connect(func(_t: String) -> void: _join())
	_doors.add_child(main.field("Code de ton ami", _code))
	_doors.add_child(main.main_button("REJOINDRE", _join))

	_room = VBoxContainer.new()
	_room.add_theme_constant_override("separation", 7)
	add_child(_room)
	_web = main._label("", 20, UiStyle.PALE)
	_room.add_child(_web)
	_web_copy = _button("Copier le code internet", 17, func() -> void: DisplayServer.clipboard_set(net.web_code))
	_room.add_child(_web_copy)
	_lan = main._label("", 16, Color("9fb4d8"))
	_room.add_child(_lan)
	_people = main._label("", 20, Color.WHITE)
	_room.add_child(_people)
	_go = main.main_button("EN BATAILLE", func() -> void: main.start_battle())
	_room.add_child(_go)
	_duel = _button("DUEL", 22, func() -> void: main.start_friend_duel())
	_room.add_child(_duel)
	_joust = _button("JOUTE À CHEVAL", 20, func() -> void: main.start_friend_duel(0, true))
	_room.add_child(_joust)
	_room.add_child(_button("Quitter la partie", 17, func() -> void:
		net.close()
		refresh()))

	_status = main._label("", 16, Color("ffb090"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	net.changed.connect(refresh)
	net.lost.connect(func(reason: String) -> void:
		_status.text = reason
		refresh())
	refresh()


func _join() -> void:
	_status.text = "Connexion…"
	net.join(_code.text)


func _field(hint: String, value: String) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = hint
	f.text = value
	f.alignment = HORIZONTAL_ALIGNMENT_CENTER
	return f


func _button(text: String, px: int, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", px)
	b.pressed.connect(pressed)
	return b


func refresh() -> void:
	_doors.visible = not net.active
	_room.visible = net.active
	_name.editable = not net.active
	# La couleur part avec la demande d'entrée.
	for b: Button in _colors.get_children() + _weapons.get_children() + _heads.get_children() + _folks.get_children():
		# L'hôte peut encore changer d'arme ; un invité l'a envoyée en entrant.
		b.disabled = net.active and not (net.hosting and b.get_parent() in [_weapons, _heads, _folks])
	if not net.active:
		return
	_go.visible = net.hosting
	_duel.visible = net.hosting and net.names.size() == 2
	_joust.visible = _duel.visible
	_web.visible = net.hosting
	_lan.visible = net.hosting
	_web_copy.visible = net.hosting and net.web_code != ""
	_web.text = "Code pour tes amis : %s" % (net.web_code if net.web_code != "" else net.web_state)
	_lan.text = "Même box ou même wifi : %s" % (net.lan_code if net.lan_code != "" else "aucun réseau local")
	if net.vpn_code != "":
		_lan.text += "     Réseau privé (Tailscale) : %s" % net.vpn_code
	var who: Array = net.names.values()
	if net.hosting:
		_status.text = "" if net.web_state != "ta box n'a pas ouvert l'accès" else "Pour jouer par internet, ouvre le port UDP %d de ta box vers ce PC, ou utilise un réseau privé comme Tailscale." % Net.PORT
		_people.text = "Dans la partie (%d sur %d) : %s\nL'armée et l'adversaire se règlent dans l'onglet Bataille." % [who.size(), Net.MAX_PLAYERS, ", ".join(who)]
	elif who.is_empty():
		_people.text = "Connexion…"
	else:
		_status.text = ""
		_people.text = "Dans la partie : %s\n%s" % [", ".join(who), "Une bataille est en cours : tu entreras à la prochaine." if net.busy else "L'hôte lance la bataille."]
