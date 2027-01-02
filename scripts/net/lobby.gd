class_name Lobby
extends VBoxContainer
## Bas de la page « À plusieurs » : héberger, donner son code, rejoindre, et voir qui est là.

var main: Node
var net: Net
var _code: LineEdit
var _doors: VBoxContainer
var _room: VBoxContainer
var _case: PanelContainer
var _status: Label
var _web: Label
var _web_copy: Button
var _lan: Label
var _people: Label
var _go: Button
var _resume: Button


func build(from: Node) -> void:
	main = from
	net = main.net
	add_theme_constant_override("separation", 7)
	_doors = VBoxContainer.new()
	_doors.add_theme_constant_override("separation", 7)
	add_child(_doors)
	_doors.add_child(main.main_button("HÉBERGER UNE PARTIE", func() -> void:
		_status.text = ""
		net.host()))
	_code = _field("les 7 lettres qu'il t'a envoyées", "")
	_code.text_submitted.connect(func(_t: String) -> void: _join())
	_doors.add_child(main.field("Code de ton ami", _code))
	_doors.add_child(main.main_button("REJOINDRE", _join))

	_room = VBoxContainer.new()
	_room.add_theme_constant_override("separation", 7)
	_case = PanelContainer.new()
	var lining: StyleBoxFlat = UiStyle.panel()
	lining.set_content_margin_all(16)
	_case.add_theme_stylebox_override("panel", lining)
	add_child(_case)
	_case.add_child(_room)
	_web = main._label("", 20, UiStyle.PALE)
	_room.add_child(_web)
	_web_copy = _button("Copier le code internet", 17, func() -> void: DisplayServer.clipboard_set(net.web_code))
	_room.add_child(_web_copy)
	_lan = main._label("", 16, Color("9fb4d8"))
	_room.add_child(_lan)
	_people = main._label("", 20, Color.WHITE)
	_room.add_child(_people)
	_resume = main.main_button("CONTINUER NOTRE CAMPAGNE", func() -> void: main.open_campaign(Campaign.restore()))
	_room.add_child(_resume)
	_go = main.main_button("", func() -> void: main.front._leave())
	_room.add_child(_go)
	_room.add_child(_button("Quitter la partie", 17, func() -> void:
		net.close()
		refresh()))

	_status = main._label("", 16, Color("ffb090"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.8))
	_status.add_theme_constant_override("outline_size", 6)
	add_child(_status)
	net.lost.connect(func(reason: String) -> void:
		_status.text = reason
		refresh())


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
	_case.visible = net.active
	if not net.active:
		return
	_go.visible = net.hosting
	_go.text = main.front._fresh.text
	_resume.visible = net.hosting and Campaign.has_save()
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
		_people.text = "Dans la partie (%d sur %d) : %s" % [who.size(), Net.MAX_PLAYERS, ", ".join(who)]
	elif who.is_empty():
		_people.text = "Connexion…"
	else:
		_status.text = ""
		_people.text = "Dans la partie : %s\n%s" % [", ".join(who), "Une bataille est en cours : tu entreras juste après." if net.busy else "L'hôte lance la campagne."]
