class_name Sfx
extends Node
## Sons synthétisés au lancement (créés pour le jeu, aucune licence externe).

const RATE: int = 22050

var _sounds: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	_sounds["whoosh"] = _make(0.22, func(t: float, n: float) -> float: return n * sin(PI * t / 0.22) * 0.35, rng, 0.18)
	_sounds["clang"] = _make(0.35, func(t: float, n: float) -> float: return (sin(TAU * 1180 * t) * 0.4 + sin(TAU * 1730 * t) * 0.3 + sin(TAU * 2650 * t) * 0.2 + n * 0.3) * exp(-t * 14.0), rng, 1.0)
	_sounds["parry"] = _make(0.6, func(t: float, _n: float) -> float: return (sin(TAU * 1560 * t) * 0.5 + sin(TAU * 2340 * t) * 0.35) * exp(-t * 6.0), rng, 1.0)
	_sounds["thud"] = _make(0.25, func(t: float, n: float) -> float: return (sin(TAU * (110 - 200 * t) * t) * 0.9 + n * 0.5) * exp(-t * 18.0), rng, 0.35)
	_sounds["step"] = _make(0.09, func(t: float, n: float) -> float: return n * exp(-t * 45.0) * 0.5, rng, 0.25)
	for i in 10:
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


## Vent du soir et grondement grave, en boucle (synthétisés).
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
	return p


func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[sound]
	p.pitch_scale = pitch * randf_range(0.93, 1.07)
	p.volume_db = volume_db
	p.play()
