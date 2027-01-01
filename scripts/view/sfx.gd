class_name Sfx
extends Node
## Sons CC0 d'OpenGameArt (voir CREDITS.md). Chaque nom a plusieurs variantes `assets/sounds/<nom>_<n>.ogg`.

const NAMES: Array[String] = ["clang", "parry", "shield", "wood", "thud", "whoosh", "step", "cry", "orc", "horn", "bow", "cheer", "birds"]
const RATE: int = 22050

var _sounds: Dictionary = {}     ## nom -> variantes
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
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
	var length: float = 8.0
	var stream: AudioStreamWAV = _make(length, func(t: float, n: float) -> float:
		var fade: float = minf(1.0, minf(t, length - t) * 2.0)
		return (n * (0.5 + 0.3 * sin(TAU * t / 8.0)) + sin(TAU * 55.0 * t) * 0.12 + sin(TAU * 82.5 * t) * 0.06) * fade, rng, 0.04)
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
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	var list: Array = _sounds[sound]
	p.stream = list.pick_random()
	p.pitch_scale = pitch * randf_range(0.93, 1.07)
	p.volume_db = volume_db
	p.play()
