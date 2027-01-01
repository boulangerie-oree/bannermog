class_name Sfx
extends Node
## Sons CC0 d'OpenGameArt (voir CREDITS.md). Chaque nom a plusieurs variantes `assets/sounds/<nom>_<n>.ogg`.

const NAMES: Array[String] = ["clang", "parry", "shield", "wood", "thud", "whoosh", "step", "cry", "orc", "horn", "bow", "cheer", "birds"]
const RATE: int = 22050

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


func _make(length: float, wave: Callable, rng: RandomNumberGenerator, smooth: float) -> AudioStreamWAV:
	var count: int = int(length * RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var noise: float = 0.0
	for i in count:
		noise = lerpf(noise, rng.randf_range(-1.0, 1.0), smooth)
		var v: float = clampf(wave.call(float(i) / RATE, noise), -1.0, 1.0)
		bytes.encode_s16(i * 2, int(v * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	return s


## Vent du soir (synthétisé) et oiseaux, en boucle.
func ambience() -> AudioStreamPlayer:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var length: float = 16.0
	var stream: AudioStreamWAV = _make(length, func(t: float, n: float) -> float:
		var fade: float = minf(1.0, minf(t, length - t) * 2.0)
		return n * (0.5 + 0.3 * sin(TAU * t / 8.0)) * fade, rng, 0.04)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(length * RATE)
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -12.0
	add_child(p)
	p.play()
	var birds := AudioStreamPlayer.new()
	var song: AudioStreamOggVorbis = (_sounds["birds"][0] as AudioStreamOggVorbis).duplicate()
	song.loop = true
	birds.stream = song
	birds.volume_db = -20.0
	add_child(birds)
	birds.play()
	return p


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
