class_name Falls
## Chutes mortelles fabriquées image par image : à la renverse, à genoux puis face contre terre, recroquevillé
## sur le côté ; chacune existe en miroir. Le corps est posé sur le sol à chaque image : il ne flotte ni ne s'enfonce.

const NAMES: Array[String] = ["Death01", "back", "knees", "side", "back_m", "knees_m", "side_m"]
const STEP := 1.0 / 24.0

## Membres : os, parent, os du bout.
const LIMBS: Dictionary = {
	"uL": ["upper_arm_L", "shoulder_L", "forearm_L"], "fL": ["forearm_L", "upper_arm_L", "hand_L"],
	"uR": ["upper_arm_R", "shoulder_R", "forearm_R"], "fR": ["forearm_R", "upper_arm_R", "hand_R"],
	"tL": ["thigh_L", "hips", "shin_L"], "sL": ["shin_L", "thigh_L", "foot_L"],
	"tR": ["thigh_R", "hips", "shin_R"], "sR": ["shin_R", "thigh_R", "foot_R"],
}
## Épaisseur de chair autour des articulations.
const FLESH: Dictionary = {"hips": 0.13, "spine_002": 0.12, "spine_003": 0.13, "neck": 0.09, "forearm_L": 0.06, "forearm_R": 0.06,
	"hand_L": 0.04, "hand_R": 0.04, "shin_L": 0.07, "shin_R": 0.07, "foot_L": 0.07, "foot_R": 0.07, "toe_L": 0.025, "toe_R": 0.025}

## Poses clés. Avant = +z, droite du personnage = -x. `hips`, `chest`, `head` : rotations (degrés) ; membres : directions.
## `in` : le corps accélère vers cette pose, comme toute chute. `at` : déplacement du bassin au sol.
const KEYS: Dictionary = {
	"back": [
		{"t": 0.0, "hips": Vector3(-4, 0, 0), "chest": Vector3(-12, 12, 0), "head": Vector3(-8, 0, 0), "at": Vector2.ZERO,
			"uL": Vector3(0.5, -0.7, 0.5), "fL": Vector3(0.1, 0.1, 1), "uR": Vector3(-0.5, -0.7, 0.5), "fR": Vector3(-0.1, 0.2, 1),
			"tL": Vector3(0.10, -1, 0.25), "sL": Vector3(0.05, -1, -0.15), "tR": Vector3(-0.12, -1, -0.2), "sR": Vector3(-0.05, -1, -0.35)},
		{"t": 0.28, "hips": Vector3(-14, 8, 3), "chest": Vector3(-32, 20, 4), "head": Vector3(-5, 5, 0), "at": Vector2(0, -0.22),
			"uL": Vector3(0.8, -0.1, 0.6), "fL": Vector3(0.3, 0.6, 0.8), "uR": Vector3(-0.9, 0.0, 0.4), "fR": Vector3(-0.4, 0.7, 0.6),
			"tL": Vector3(0.12, -1, 0.55), "sL": Vector3(0.05, -1, -0.1), "tR": Vector3(-0.15, -1, 0.10), "sR": Vector3(-0.05, -1, -0.7)},
		{"t": 0.72, "in": true, "hips": Vector3(-62, 8, 6), "chest": Vector3(-66, 12, 8), "head": Vector3(-42, 8, 0), "at": Vector2(0.04, -0.62),
			"uL": Vector3(1, 0.1, 0.25), "fL": Vector3(0.6, 0.7, 0.3), "uR": Vector3(-1, 0.1, 0.1), "fR": Vector3(-0.6, 0.7, 0.3),
			"tL": Vector3(0.18, 0.05, 1), "sL": Vector3(0.05, -0.9, 0.35), "tR": Vector3(-0.2, -0.05, 1), "sR": Vector3(-0.05, -0.8, 0.6)},
		{"t": 0.90, "in": true, "hips": Vector3(-88, 6, 4), "chest": Vector3(-91, 8, 6), "head": Vector3(-82, 10, 0), "at": Vector2(0.05, -0.72),
			"uL": Vector3(1, 0.02, -0.15), "fL": Vector3(0.7, 0.35, -0.3), "uR": Vector3(-1, 0.02, -0.5), "fR": Vector3(-0.8, 0.3, -0.5),
			"tL": Vector3(0.2, 0.35, 1), "sL": Vector3(0.1, -0.5, 0.8), "tR": Vector3(-0.22, 0.25, 1), "sR": Vector3(-0.1, -0.2, 1)},
		{"t": 1.35, "hips": Vector3(-90, 4, 2), "chest": Vector3(-90, 4, 4), "head": Vector3(-92, 38, 0), "at": Vector2(0.05, -0.74),
			"uL": Vector3(1, -0.08, -0.25), "fL": Vector3(0.75, -0.05, 0.6), "uR": Vector3(-1, -0.08, -0.7), "fR": Vector3(-0.9, -0.05, -0.4),
			"tL": Vector3(0.38, 0.42, 1), "sL": Vector3(0.28, -0.52, 0.75), "tR": Vector3(-0.22, -0.02, 1), "sR": Vector3(-0.3, -0.04, 1)},
	],
	"knees": [
		{"t": 0.0, "hips": Vector3(4, 0, 0), "chest": Vector3(18, -10, 0), "head": Vector3(20, 0, 0), "at": Vector2.ZERO,
			"uL": Vector3(0.4, -1, 0.3), "fL": Vector3(-0.3, -0.2, 1), "uR": Vector3(-0.4, -1, 0.2), "fR": Vector3(-0.1, -0.5, 1),
			"tL": Vector3(0.10, -1, 0.3), "sL": Vector3(0.05, -1, -0.3), "tR": Vector3(-0.12, -1, 0.0), "sR": Vector3(-0.05, -1, -0.5)},
		{"t": 0.42, "in": true, "hips": Vector3(6, -4, 0), "chest": Vector3(26, -8, 3), "head": Vector3(38, 0, 0), "at": Vector2(0, 0.06),
			"uL": Vector3(0.5, -1, 0.3), "fL": Vector3(-0.6, -0.1, 0.8), "uR": Vector3(-0.5, -1, 0.0), "fR": Vector3(-0.2, -0.8, 0.5),
			"tL": Vector3(0.18, -1, 0.25), "sL": Vector3(0.06, -0.12, -1), "tR": Vector3(-0.2, -1, 0.2), "sR": Vector3(-0.08, -0.12, -1)},
		{"t": 0.85, "hips": Vector3(-6, -4, 2), "chest": Vector3(8, -10, 6), "head": Vector3(4, -6, 4), "at": Vector2(0, -0.02),
			"uL": Vector3(0.4, -1, 0.1), "fL": Vector3(-0.2, -0.9, 0.5), "uR": Vector3(-0.4, -1, -0.1), "fR": Vector3(-0.2, -1, 0.1),
			"tL": Vector3(0.2, -1, 0.5), "sL": Vector3(0.06, -0.10, -1), "tR": Vector3(-0.22, -1, 0.45), "sR": Vector3(-0.08, -0.10, -1)},
		{"t": 1.30, "in": true, "hips": Vector3(74, -4, 4), "chest": Vector3(84, -8, 8), "head": Vector3(70, -10, 4), "at": Vector2(0, 0.42),
			"uL": Vector3(0.9, -0.3, 0.5), "fL": Vector3(0.3, -0.4, 1), "uR": Vector3(-0.8, -0.1, -0.5), "fR": Vector3(-0.5, 0.1, -0.8),
			"tL": Vector3(0.2, -0.35, -1), "sL": Vector3(0.06, 0.25, -1), "tR": Vector3(-0.2, -0.3, -1), "sR": Vector3(-0.08, 0.35, -1)},
		{"t": 1.60, "hips": Vector3(90, -4, 2), "chest": Vector3(90, -4, 4), "head": Vector3(88, 0, 62), "at": Vector2(0, 0.50),
			"uL": Vector3(0.9, 0, 0.5), "fL": Vector3(-0.15, -0.03, 1), "uR": Vector3(-0.6, 0, -0.9), "fR": Vector3(-0.35, -0.03, -1),
			"tL": Vector3(0.45, 0, -0.9), "sL": Vector3(-0.1, 0.02, -1), "tR": Vector3(-0.14, 0, -1), "sR": Vector3(-0.10, 0.02, -1)},
	],
	"side": [
		{"t": 0.0, "hips": Vector3(6, -8, 0), "chest": Vector3(26, -24, 0), "head": Vector3(24, -10, 0), "at": Vector2.ZERO,
			"uL": Vector3(0.3, -0.8, 0.6), "fL": Vector3(-0.8, -0.1, 0.5), "uR": Vector3(-0.4, -1, 0.3), "fR": Vector3(0.4, -0.2, 0.8),
			"tL": Vector3(0.12, -1, 0.3), "sL": Vector3(0.05, -1, -0.3), "tR": Vector3(-0.10, -1, 0.05), "sR": Vector3(-0.05, -1, -0.4)},
		{"t": 0.45, "hips": Vector3(12, -20, 14), "chest": Vector3(44, -40, 22), "head": Vector3(46, -24, 14), "at": Vector2(-0.10, 0.02),
			"uL": Vector3(0.1, -0.8, 0.7), "fL": Vector3(-0.9, -0.3, 0.1), "uR": Vector3(-0.6, -0.8, 0.3), "fR": Vector3(0.3, -0.7, 0.6),
			"tL": Vector3(0.2, -0.8, 0.7), "sL": Vector3(0.1, -1, -0.5), "tR": Vector3(-0.1, -0.8, 0.6), "sR": Vector3(0.1, -0.8, -0.8)},
		{"t": 0.95, "in": true, "hips": Vector3(8, -14, 76), "chest": Vector3(14, -22, 82), "head": Vector3(20, -14, 66), "at": Vector2(-0.46, 0.06),
			"uL": Vector3(-0.3, -0.2, 0.9), "fL": Vector3(-0.3, -0.6, 0.5), "uR": Vector3(-0.8, -0.1, 0.6), "fR": Vector3(0.1, -0.1, 1),
			"tL": Vector3(0.6, -0.1, 0.9), "sL": Vector3(0.7, -0.3, -0.7), "tR": Vector3(0.6, -0.1, 0.6), "sR": Vector3(0.7, 0.0, -0.8)},
		{"t": 1.45, "hips": Vector3(4, -6, 92), "chest": Vector3(4, 10, 94), "head": Vector3(24, 6, 96), "at": Vector2(-0.52, 0.06),
			"uL": Vector3(-0.05, -0.28, 1), "fL": Vector3(-0.6, -0.25, 0.5), "uR": Vector3(-0.7, 0, 0.8), "fR": Vector3(0.35, 0, 1),
			"tL": Vector3(0.55, -0.12, 0.9), "sL": Vector3(0.8, -0.1, -0.65), "tR": Vector3(0.9, 0, 0.45), "sR": Vector3(0.75, 0, -0.75)},
	],
}


## Ajoute les chutes à la bibliothèque du modèle, une seule fois par modèle.
static func teach(player: AnimationPlayer, s: Skeleton3D) -> void:
	var lib: AnimationLibrary = player.get_animation_library(player.get_animation_library_list()[0])
	if lib.has_animation("back"):
		return
	var path: String = player.get_animation("Death01").track_get_path(0).get_concatenated_names()
	for clip: String in NAMES:
		if clip != "Death01":
			lib.add_animation(clip, _bake(s, path, KEYS[clip.trim_suffix("_m")], clip.ends_with("_m")))


static func _bake(s: Skeleton3D, path: String, keys: Array, mirror: bool) -> Animation:
	var a := Animation.new()
	a.length = keys[-1]["t"]
	var tracks: Dictionary = {}
	var bones: Array[String] = ["hips", "spine_001", "spine_002", "spine_003", "neck", "head", "shoulder_L", "shoulder_R",
		"upper_arm_L", "forearm_L", "hand_L", "upper_arm_R", "forearm_R", "hand_R", "thigh_L", "shin_L", "foot_L", "thigh_R", "shin_R", "foot_R"]
	for b in bones:
		tracks[b] = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tracks[b], NodePath(path + ":" + b))
	var move: int = a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(move, NodePath(path + ":hips"))
	var base: Transform3D = s.get_bone_global_rest(s.find_bone("root"))
	var home: Vector3 = s.get_bone_global_rest(s.find_bone("hips")).origin
	for i in int(ceil(a.length / STEP)) + 1:
		var t: float = minf(i * STEP, a.length)
		var n: int = 0
		while n < keys.size() - 2 and t > float(keys[n + 1]["t"]):
			n += 1
		var p: Dictionary = keys[n]
		var q: Dictionary = keys[n + 1]
		var u: float = clampf((t - float(p["t"])) / (float(q["t"]) - float(p["t"])), 0.0, 1.0)
		u = pow(u, 1.7) if q.has("in") else smoothstep(0.0, 1.0, u)
		var pose: Dictionary = {}      # os -> transformation dans le repère du modèle, bassin à l'origine
		var hips: Quaternion = _turn(p["hips"], mirror).slerp(_turn(q["hips"], mirror), u)
		var chest: Quaternion = _turn(p["chest"], mirror).slerp(_turn(q["chest"], mirror), u)
		var head: Quaternion = _turn(p["head"], mirror).slerp(_turn(q["head"], mirror), u)
		pose["hips"] = Transform3D(Basis(hips) * s.get_bone_global_rest(s.find_bone("hips")).basis, Vector3.ZERO)
		_link(s, pose, "spine_001", "hips", hips.slerp(chest, 0.3))
		_link(s, pose, "spine_002", "spine_001", hips.slerp(chest, 0.65))
		_link(s, pose, "spine_003", "spine_002", chest)
		_link(s, pose, "neck", "spine_003", chest.slerp(head, 0.5))
		_link(s, pose, "head", "neck", head)
		_link(s, pose, "shoulder_L", "spine_003", chest)
		_link(s, pose, "shoulder_R", "spine_003", chest)
		var last: Quaternion
		for key: String in LIMBS:
			var from: String = key
			if mirror:
				from = key[0] + ("R" if key[1] == "L" else "L")
			var way: Vector3 = (p[from] as Vector3).normalized().slerp((q[from] as Vector3).normalized(), u)
			if mirror:
				way.x = -way.x
			var b: Array = LIMBS[key]
			var trunk: Quaternion = chest if key[0] in ["u", "f"] else hips
			if key[0] in ["f", "s"]:
				trunk = last
			var rest: Vector3 = (s.get_bone_global_rest(s.find_bone(b[2])).origin - s.get_bone_global_rest(s.find_bone(b[0])).origin).normalized()
			last = Quaternion((trunk * rest).normalized(), way) * trunk
			_link(s, pose, b[0], b[1], last)
			if key[0] in ["f", "s"]:
				_link(s, pose, b[2], b[0], last)
				if key[0] == "s":
					_link(s, pose, "toe_" + key[1], b[2], last)
		var low: float = INF
		for b: String in FLESH:
			low = minf(low, (pose[b] as Transform3D).origin.y - float(FLESH[b]))
		low = minf(low, ((pose["head"] as Transform3D).origin + head * Vector3(0, 0.10, 0.02)).y - 0.11)
		var at: Vector2 = (p["at"] as Vector2).lerp(q["at"], u)
		a.position_track_insert_key(move, t, base.affine_inverse() * Vector3(home.x + at.x * (-1.0 if mirror else 1.0), -low, home.z + at.y))
		for b in bones:
			var up: Basis = base.basis if b == "hips" else (pose[s.get_bone_name(s.get_bone_parent(s.find_bone(b)))] as Transform3D).basis
			a.rotation_track_insert_key(tracks[b], t, (up.inverse() * (pose[b] as Transform3D).basis).get_rotation_quaternion())
	return a


static func _turn(deg: Vector3, mirror: bool) -> Quaternion:
	if mirror:
		deg = Vector3(deg.x, -deg.y, -deg.z)
	return Quaternion.from_euler(deg * (PI / 180.0))


static func _link(s: Skeleton3D, pose: Dictionary, bone: String, parent: String, turn: Quaternion) -> void:
	var i: int = s.find_bone(bone)
	pose[bone] = Transform3D(Basis(turn) * s.get_bone_global_rest(i).basis, (pose[parent] as Transform3D) * s.get_bone_rest(i).origin)
