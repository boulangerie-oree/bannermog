class_name Sfx
extends Node
## Sons CC0 d'OpenGameArt (voir CREDITS.md). Chaque nom a plusieurs variantes `assets/sounds/<nom>_<n>.ogg`.

const NAMES: Array[String] = ["clang", "parry", "shield", "wood", "thud", "whoosh", "step", "cry", "orc", "horn", "fanfare", "triumph", "bow", "cheer", "birds", "hoof", "neigh"]

var _sounds: Dictionary = {}     ## nom -> variantes
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


var _horn: AudioStreamPlayer      ## un seul cor à la fois


func _ready() -> void:
	# Beaucoup de sons à la fois en mêlée : un limiteur évite la saturation.
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	_horn = AudioStreamPlayer.new()
	add_child(_horn)
	for sound in NAMES:
		var list: Array[AudioStream] = []
		var i: int = 1
		while ResourceLoader.exists("res://assets/sounds/%s_%d.ogg" % [sound, i]):
			list.append(load("res://assets/sounds/%s_%d.ogg" % [sound, i]))
			i += 1
		_sounds[sound] = list
	for i in 18:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


var _wind: AudioStreamPlayer
var _birds: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _fade: Tween


## Accorde le fond sonore au temps qu'il fait : "pluie", "matin", "jour", "soir", "or" ; `bare` : landes ventées.
func weather(hour: String, bare: bool = false) -> void:
	var wet: bool = hour == "pluie"
	if _fade != null:
		_fade.kill()
	_fade = create_tween().set_parallel()
	for pair: Array in [[_wind, -7.0 if bare else (-10.0 if wet else -14.0)], [_birds, -60.0 if wet else (-16.0 if hour == "matin" else -21.0)], [_rain, -9.0 if wet else -60.0]]:
		if pair[1] > -60.0 and not pair[0].playing:
			pair[0].play()
		_fade.tween_property(pair[0], "volume_db", pair[1], 1.5)


func _loop(sound: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load("res://assets/sounds/%s_1.ogg" % sound).duplicate()
	s.loop = true
	p.stream = s
	p.volume_db = db
	add_child(p)
	return p


## Son placé dans le décor, qu'on entend en s'approchant. En boucle, ou à déclencher (`play`) s'il y a des variantes.
static func spot(parent: Node3D, sound: String, at: Vector3, db: float, reach: float, loop: bool) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	if loop:
		var s: AudioStreamOggVorbis = load("res://assets/sounds/%s_1.ogg" % sound).duplicate()
		s.loop = true
		p.stream = s
		p.autoplay = true
	else:
		var any := AudioStreamRandomizer.new()
		var i: int = 1
		while ResourceLoader.exists("res://assets/sounds/%s_%d.ogg" % [sound, i]):
			any.add_stream(-1, load("res://assets/sounds/%s_%d.ogg" % [sound, i]))
			i += 1
		any.random_pitch = 1.15
		p.stream = any
	p.volume_db = db
	p.unit_size = 4.0
	p.max_distance = reach
	p.position = at
	parent.add_child(p)
	return p


## Vent et oiseaux, en boucle ; la pluie attend son tour.
func ambience() -> void:
	_wind = _loop("gusts", -14.0)
	_birds = _loop("birds", -21.0)
	_rain = _loop("rain", -60.0)
	_wind.play()
	_birds.play()


var _fray: AudioStreamPlayer


## Rumeur de la mêlée au loin : 0 silence, 1 deux lignes qui se battent.
func fray(level: float, delta: float) -> void:
	if _fray == null:
		if level <= 0.0:
			return
		_fray = _loop("fray", -60.0)
	if level > 0.0 and not _fray.playing:
		_fray.play(randf() * 12.0)
	_fray.volume_db = lerpf(_fray.volume_db, linear_to_db(maxf(level, 0.001)) - 15.0, 1.0 - exp(-1.5 * delta))
	if level <= 0.0 and _fray.volume_db < -55.0:
		_fray.stop()


func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var p: AudioStreamPlayer = _horn
	if sound != "horn":
		p = _players[_next]
		_next = (_next + 1) % _players.size()
	var list: Array = _sounds[sound]
	p.stream = list.pick_random()
	p.pitch_scale = pitch * randf_range(0.93, 1.07)
	p.volume_db = volume_db - 5.0
	p.play()


var _music: AudioStreamPlayer
var _track: String = ""
var music_level: float = 0.6


## Musique en boucle (`menu` ou `battle`), fondue d'un morceau à l'autre.
func music(track: String) -> void:
	if track == _track:
		return
	_track = track
	if _music != null:
		var old: AudioStreamPlayer = _music
		var out: Tween = create_tween()
		out.tween_property(old, "volume_db", -50.0, 1.2)
		out.tween_callback(old.queue_free)
	var stream: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % track)
	stream.loop = true
	_music = AudioStreamPlayer.new()
	_music.stream = stream
	_music.volume_db = _music_db()
	add_child(_music)
	_music.play()


func set_music_level(level: float) -> void:
	music_level = level
	if _music != null:
		_music.volume_db = _music_db()


func _music_db() -> float:
	return linear_to_db(maxf(music_level * 0.55, 0.0001))
