class_name Sfx
extends Node
## Sons CC0 d'OpenGameArt (voir CREDITS.md). Chaque nom a plusieurs variantes `assets/sounds/<nom>_<n>.ogg`.

const NAMES: Array[String] = ["clang", "parry", "shield", "wood", "thud", "whoosh", "step", "cry", "orc", "horn", "fanfare", "triumph", "bow", "cheer", "birds", "hoof", "neigh"]

## nom : [nombre à la fois, secondes entre deux départs, importance]. Une mêlée n'est pas un tas de sons : au-delà, on n'ajoute rien.
const RULES: Dictionary = {
	"clang": [4, 0.05, 2], "parry": [2, 0.10, 4], "shield": [4, 0.05, 2], "wood": [3, 0.05, 2], "thud": [4, 0.05, 2], "whoosh": [2, 0.06, 3],
	"step": [2, 0.10, 1], "cry": [3, 0.18, 2], "orc": [3, 0.20, 2], "horn": [2, 0.25, 5], "fanfare": [1, 0.5, 5], "triumph": [1, 0.5, 5],
	"bow": [4, 0.05, 1], "cheer": [3, 0.12, 3], "birds": [1, 0.5, 0], "hoof": [5, 0.03, 1], "neigh": [2, 0.4, 2],
}
const VOICES: int = 28            ## sons brefs en même temps, au plus
const FADE: float = 0.06          ## un son qu'on remplace s'éteint, il n'est jamais tranché net

var tally: Dictionary = {"joués": 0, "écartés": 0, "éteints": 0}    ## bilan, pour tests/sound_battle.gd
var _sounds: Dictionary = {}      ## nom -> variantes
var _level: Dictionary = {}       ## son -> correction en dB : toutes les variantes d'un nom s'entendent pareil (data/sounds.json)
var _voices: Array[Dictionary] = []    ## sons en cours : {player, name, rank, db, age, out}
var _last: Dictionary = {}        ## nom -> [secondes depuis le départ, variante]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Les coups sont tassés ensemble par un compresseur doux ; le limiteur final ne sert plus que de garde-fou.
	AudioServer.add_bus()
	var hits: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(hits, "Coups")
	var squeeze := AudioEffectCompressor.new()
	squeeze.threshold = -14.0
	squeeze.ratio = 3.0
	squeeze.attack_us = 3000.0
	squeeze.release_ms = 180.0
	AudioServer.add_bus_effect(hits, squeeze)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	var levels: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sounds.json"))
	for sound in NAMES:
		var list: Array[AudioStream] = []
		var i: int = 1
		while ResourceLoader.exists("res://assets/sounds/%s_%d.ogg" % [sound, i]):
			var s: AudioStream = load("res://assets/sounds/%s_%d.ogg" % [sound, i])
			list.append(s)
			_level[s] = float(levels.get("%s_%d" % [sound, i], 0.0))
			i += 1
		_sounds[sound] = list


func _process(delta: float) -> void:
	# Le ralenti du jeu ne ralentit pas l'oreille.
	var dt: float = delta / maxf(Engine.time_scale, 0.05)
	for name_: String in _last:
		_last[name_][0] += dt
	for i in range(_voices.size() - 1, -1, -1):
		var v: Dictionary = _voices[i]
		v["age"] += dt
		if v["out"] >= 0.0:
			v["out"] += dt
			v["player"].volume_db = v["db"] - 50.0 * v["out"] / FADE
		if v["out"] >= FADE or (v["age"] > 0.1 and not v["player"].playing):
			v["player"].queue_free()
			_voices.remove_at(i)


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


## Joue un son bref. `at` : son endroit dans le décor (on l'entend du bon côté) ; sans lui, il est au milieu.
func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0, at := Vector3.INF) -> void:
	var rule: Array = RULES[sound]
	var since: Array = _last.get(sound, [99.0, -1])
	if since[0] < rule[1]:
		tally["écartés"] += 1
		return
	var live: Array = _voices.filter(func(v: Dictionary) -> bool: return v["out"] < 0.0)
	var same: Array = live.filter(func(v: Dictionary) -> bool: return v["name"] == sound)
	if same.size() >= rule[0] and not _yield_to(same, 9, volume_db):
		return
	if live.size() >= VOICES and same.size() < rule[0] and not _yield_to(live, rule[2], volume_db):
		return
	# Jamais deux fois de suite la même variante.
	var list: Array = _sounds[sound]
	var pick: int = randi() % list.size()
	if list.size() > 1 and pick == since[1]:
		pick = (pick + 1 + randi() % (list.size() - 1)) % list.size()
	_last[sound] = [0.0, pick]
	var p: Node
	if at == Vector3.INF:
		p = AudioStreamPlayer.new()
	else:
		# La distance est déjà dans le volume : ici, seulement la gauche et la droite.
		p = AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		p.attenuation_filter_cutoff_hz = 20500.0
		p.panning_strength = 0.7
		p.position = at
	p.bus = &"Coups"
	p.stream = list[pick]
	p.pitch_scale = pitch * randf_range(0.93, 1.07)
	p.volume_db = volume_db - 5.0 + float(_level[list[pick]])
	add_child(p)
	p.play()
	_voices.append({"player": p, "name": sound, "rank": rule[2], "db": p.volume_db, "asked": volume_db, "age": 0.0, "out": -1.0})
	tally["joués"] += 1


## Éteint le moins utile de ces sons pour faire une place, s'il compte moins que le nouveau.
func _yield_to(crowd: Array, rank: int, volume_db: float) -> bool:
	var worst: Dictionary = crowd[0]
	var score := func(v: Dictionary) -> float: return v["rank"] * 12.0 + v["asked"] - v["age"] * 14.0
	for v: Dictionary in crowd:
		if score.call(v) < score.call(worst):
			worst = v
	if worst["rank"] > rank or worst["asked"] - worst["age"] * 14.0 > volume_db:
		tally["écartés"] += 1
		return false
	worst["out"] = 0.0
	tally["éteints"] += 1
	return true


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
