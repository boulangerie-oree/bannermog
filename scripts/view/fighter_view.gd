class_name FighterView
extends Node3D
## Personnage réaliste d'un combattant. Lit l'état des règles, ne le modifie jamais.
## Repère local : +Z = devant, +X = gauche du personnage.
## Jambes : animations capturées (marche, course). Buste et bras : calculés d'après le geste en cours,
## pour que chaque coup et chaque garde se lisent exactement comme les règles les voient.

const LOOKS: Dictionary = {
	"knight": {"model": "chevalier", "weapon": "sword", "item": "epee_longue", "shield": ""},
	"orc": {"model": "centurion", "weapon": "cleaver", "item": "fendoir", "shield": "pavois"},
}
## Vitesse au sol (m/s) pour laquelle chaque animation a été filmée.
const GAIT: Dictionary = {"Walk": 1.03, "Jog_Fwd": 4.4, "Sprint": 5.0}
const PALM := Vector3(0.0, 0.085, 0.0)
const TIP: Dictionary = {"sword": 1.1, "cleaver": 0.82, "axe": 0.62, "spear": 0.9, "lance": 2.3}

static var _scenes: Dictionary = {}
const SOFT: Array[String] = ["marchande", "villageoise", "chevalier_dame", "chef_pie", "fillette", "garcon"]   ## peau sans barbe ni crasse

static var _fists: Dictionary = {}       ## animation de repos -> doigts fermés

const KNOWN: Dictionary = {"sergente": 3, "pisteur": 1, "rebouteuse": 0}    ## compagnons : toujours la même tête
var fighter: Fighter
var body: Node3D
var weapon: Node3D
var shield: Node3D
var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _mesh: MeshInstance3D
var _weapon_kind: String = "sword"
var _fist: float = 1.0                   ## grosseur des poings (style héroïque)
var _k: float = 1.0                      ## taille par rapport à un humain de 1,80 m
var _size: float = 1.0
var _clip: String = ""
var _grip := Vector3(-0.3, 1.0, 0.3)
var _blade := Vector3(0, 0.8, 0.5)
var _shield_pos := Vector3(0.38, 1.0, 0.25)
var _shield_rot := Vector3(0, 0.5, 0)
var _lean := Vector3.ZERO
var _legs_yaw: float = 0.0
var _flash: float = 0.0
var _t: float = 0.0
var at_ease: bool = false      ## hors combat
var _dead: bool = false
var _stowed: bool = false      ## au village : tout est rangé
var _sheath: Node3D
var _rungs: float = -1.0       ## à l'échelle : où il en est de ses deux barreaux, de 0 à 1 ; sinon -1
var _free: bool = false        ## mains libres pour pousser le bélier : lame au côté, écu dans le dos
var _weapon_in_hand := Transform3D.IDENTITY
var _shield_in_hand := Transform3D.IDENTITY
var _trail_mesh := ImmediateMesh.new()
var _trail: Array[Array] = []
var _trail_node: MeshInstance3D
# Squelette : numéros et poses de repos.
var _b: Dictionary = {}
var _rest: Dictionary = {}               ## nom -> Basis de repos dans le repère du modèle
var _len: Dictionary = {}

const USED: Array[String] = ["root", "hips", "spine_001", "spine_002", "spine_003", "neck", "head",
	"shoulder_R", "upper_arm_R", "forearm_R", "hand_R", "shoulder_L", "upper_arm_L", "forearm_L", "hand_L"]


static func _scene(path: String) -> Node3D:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return (_scenes[path] as PackedScene).instantiate()


## Tenue ou arme du palier demandé : « nom_p0 » au départ, « nom_p1 » ensuite, « nom » à la fin du jeu. Sans modèle à ce palier, le plus proche au-dessus.
static func worn(folder: String, model: String, level: int) -> String:
	for k in range(level, 2):
		var wanted: String = "%s_p%d" % [model, k]
		if ResourceLoader.exists("res://assets/%s/%s.glb" % [folder, wanted]):
			return wanted
	return model


var _gore: float = 0.0


## Construit le personnage. `tint` : couleur de l'armée. `with_trail` : traînée de lame (combattants principaux).
func setup(f: Fighter, tint: Color = Color.TRANSPARENT, with_trail: bool = true) -> void:
	fighter = f
	var look: Dictionary = f.stats.get("look", LOOKS.get(f.id, LOOKS["knight"]))
	_weapon_kind = look["weapon"]
	if tint.a == 0.0:
		tint = Color("9c2a1e") if f.id == "orc" else Color("2450a2")
	var model: String = worn("characters", look["model"], int(look.get("wear", 2 if not (f is Unit) or f.group == "hero" else 0)))
	# Jusqu'à cinq modèles par troupe : casques, coiffes et visages.
	if f is Unit and f.group != "hero":
		var others: Array = ["", "_b", "_c", "_d", "_e"].filter(func(e: String) -> bool: return e == "" or ResourceLoader.exists("res://assets/characters/%s.glb" % (model + e)))
		model += others[(f.index * 7 + f.index / 5) % others.size()]
	body = _scene("res://assets/characters/%s.glb" % model)
	add_child(body)
	var variant: int = KNOWN[model] if KNOWN.has(model) else look.get("variant", (f.index * 7 + 3) % 4 if f is Unit and f.group != "hero" else 0)
	_tint = tint
	Mats.dress(body, tint, variant, model in SOFT or model.begins_with("elfe_") or model.begins_with("nain_") or model.begins_with("gnome_") or model.begins_with("mort_"))
	_blink_seed = fposmod((f.index if f is Unit else 0) * 0.37 + f.pos.x * 0.713 + f.pos.y * 0.291, 1.0)
	_skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	_player = body.find_children("*", "AnimationPlayer", true, false)[0]
	_mesh = body.find_children("*", "MeshInstance3D", true, false)[0]
	_mesh.set_instance_shader_parameter("seed", _blink_seed)
	_mesh.custom_aabb = AABB(Vector3(-1.4, -0.3, -1.4), Vector3(2.8, 2.9, 2.8))
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_prepare(_player)
	for n in USED:
		_b[n] = _skeleton.find_bone(n)
		_rest[n] = _skeleton.get_bone_global_rest(_b[n]).basis
	for side: String in ["R", "L"]:
		_len["u" + side] = _skeleton.get_bone_rest(_b["forearm_" + side]).origin.length()
		_len["f" + side] = _skeleton.get_bone_rest(_b["hand_" + side]).origin.length()
		for bone: String in ["thigh_", "shin_", "foot_", "toe_"]:
			_b[bone + side] = _skeleton.find_bone(bone + side)
			_rest[bone + side] = _skeleton.get_bone_global_rest(_b[bone + side]).basis
	_k = _skeleton.get_bone_global_rest(_b["head"]).origin.y / 1.698
	var knuckle: int = _skeleton.find_bone("f_middle_01_L")
	if knuckle >= 0:
		_fist = maxf(1.0, _skeleton.get_bone_rest(knuckle).origin.length() / _k / 0.117)
	if f is Unit and f.group != "hero":
		# Une troupe, pas des clones : tailles et rythmes différents.
		_size = 0.96 + 0.08 * fmod(f.index * 0.618, 1.0)
		_t = fmod(f.index * 1.37, 5.0)
	var girth: float = 1.0 + 0.05 * (float(variant) - 1.5) / 1.5 if f is Unit and f.group != "hero" else 1.0
	body.scale = Vector3(girth, 1.0, girth) * _size
	_play("Sword_Idle", 0.0)
	_player.advance(_t)

	weapon = _scene("res://assets/weapons/%s.glb" % worn("weapons", look["item"], int(look.get("steel", 2 if not (f is Unit) or f.group == "hero" else 0))))
	Mats.dress(weapon, tint)
	body.add_child(weapon)
	if look["shield"] != "":
		shield = _scene("res://assets/weapons/%s.glb" % look["shield"])
		Mats.dress(shield, tint)
		if look["shield"] == "rondache" and f is Unit and f.group != "hero":
			_daub(f.index)
		body.add_child(shield)
	if not with_trail:
		return
	var trail_mat := StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_mat.vertex_color_use_as_albedo = true
	trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail_node = MeshInstance3D.new()
	_trail_node.mesh = _trail_mesh
	_trail_node.material_override = trail_mat
	_trail_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(_trail_node)


## Une fois par modèle : on retire des animations ce que _pose calcule, et les doigts (poing fermé partout).
func _prepare(player: AnimationPlayer) -> void:
	var fist: Animation = player.get_animation("Idle")
	if not _fists.has(fist):
		_fists[fist] = {}
		for i in fist.get_track_count():
			var bone: String = fist.track_get_path(i).get_concatenated_subnames()
			if _is_finger(bone) and fist.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				_fists[fist][bone] = fist.rotation_track_interpolate(i, 0.0)
	for bone: String in _fists[fist]:
		_skeleton.set_bone_pose_rotation(_skeleton.find_bone(bone), _fists[fist][bone])
	Falls.teach(player, _skeleton)
	if player.get_animation("Sword_Idle").loop_mode == Animation.LOOP_LINEAR:
		return
	player.get_animation("Sword_Idle").loop_mode = Animation.LOOP_LINEAR
	for clip: String in ["Sword_Idle", "Idle", "Walk", "Jog_Fwd", "Sprint", "Death01"]:
		var a: Animation = player.get_animation(clip)
		_length[clip] = a.length
		for i in range(a.get_track_count() - 1, -1, -1):
			var bone: String = a.track_get_path(i).get_concatenated_subnames()
			if _is_finger(bone) or (clip != "Death01" and bone in USED and bone != "hips"):
				a.remove_track(i)


func _is_finger(bone: String) -> bool:
	return bone.begins_with("f_") or bone.begins_with("thumb")


## 0 : aucune ombre, 1 : ombre du modèle complet, 2 : ombre de la silhouette allégée, 3 : encore plus légère.
func set_shadow(kind: int) -> void:
	if kind == _shadow:
		return
	_shadow = kind
	if steed != null:
		steed.set_shadow(kind)
	if kind >= 2 and _shade == null:
		_shade = MeshInstance3D.new()
		_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_shade.custom_aabb = _mesh.custom_aabb
		_mesh.get_parent().add_child(_shade)
		_shade.transform = _mesh.transform
		_shade.skin = _mesh.skin
		_shade.skeleton = _shade.get_path_to(_skeleton)
	if _shade != null:
		_shade.visible = kind >= 2
		if kind >= 2:
			_shade.mesh = Shade.of(_mesh.mesh, Shade.KEEP if kind == 2 else Shade.FAR)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Simplification avec la distance : le moteur compte en pixels, trop prudemment pour des corps en mouvement.
func set_detail(distance: float) -> void:
	var k: int = 0 if distance < 7.0 else 1 if distance < 15.0 else 2 if distance < 30.0 else 3
	if k == _detail:
		return
	_detail = k
	for n: GeometryInstance3D in [_mesh] + weapon.find_children("*", "MeshInstance3D", true, false) + (shield.find_children("*", "MeshInstance3D", true, false) if shield != null else []):
		n.lod_bias = [1.0, 0.55, 0.3, 0.16][k]
		if n != _mesh:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


var _detail: int = -1
var _shadow: int = 1
var _shade: MeshInstance3D


var cheer: float = 0.0                       ## secondes d'acclamation restantes
var _jolt: float = 0.0
var _stuck: int = 0
var _chest_mount: BoneAttachment3D


## Une flèche ou un javelot reste planté dans l'écu ou dans le buste. `way` : direction du tir.
func stick(mesh: Mesh, way: Vector3, on_shield: bool) -> void:
	if _stuck >= 4 or not is_inside_tree():
		return
	_stuck += 1
	var host: Node3D = shield if on_shield and shield != null else null
	if host == null:
		if _chest_mount == null:
			_chest_mount = BoneAttachment3D.new()
			_skeleton.add_child(_chest_mount)
			_chest_mount.bone_name = "spine_002"
		host = _chest_mount
	var flat: Vector3 = Vector3(way.x, randf_range(-0.22, 0.05), way.z).normalized()
	var target: Vector3 = host.global_position + Vector3(randf_range(-0.14, 0.14), randf_range(-0.2, 0.2), randf_range(-0.14, 0.14))
	var arrow := MeshInstance3D.new()
	arrow.mesh = mesh
	host.add_child(arrow)
	arrow.global_transform = Transform3D(Basis.looking_at(flat, Vector3.UP, true), target - flat * 0.34)


var _charged: bool = false
static var _ember: StandardMaterial3D


## Coup chargé prêt : la lame rougeoie.
func _glow(on: bool) -> void:
	if on == _charged:
		return
	_charged = on
	if _ember == null:
		_ember = StandardMaterial3D.new()
		_ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ember.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_ember.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ember.albedo_color = Color(1.0, 0.45, 0.08, 0.55)
		_ember.grow = true
		_ember.grow_amount = 0.006
	for node in weapon.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = _ember if on else null


var thrown: bool = false     ## désarçonné à la joute : il reste à terre, sonné
## Rondaches de brigands : volées, repeintes, rarement deux pareilles.
func _daub(seed_value: int) -> void:
	const PAINTS: Array[String] = ["d9c7b2", "8a3a2a", "4a4038", "66704a", "b08a4a", "55616a"]
	var paint: int = (seed_value * 5 + seed_value / 3) % PAINTS.size()
	for node in shield.find_children("*", "MeshInstance3D", true, false):
		var it: MeshInstance3D = node
		for i in it.mesh.get_surface_count():
			var name_: String = it.mesh.surface_get_material(i).resource_name
			if name_ == "wood" and paint > 0:
				it.set_surface_override_material(i, Nature.photo("bois", 0.6, Color(PAINTS[paint])))
			elif name_ == "emblem_piece" and seed_value % 3 == 0:
				var none := StandardMaterial3D.new()
				none.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				none.albedo_color = Color(1, 1, 1, 0)
				it.set_surface_override_material(i, none)


var _stub: Node3D            ## tronçon de lance brisée, tant qu'il n'en a pas reçu une neuve


## La lance casse net dans la main, ou redevient entière.
func snap_lance(broken: bool) -> void:
	if broken == (_stub != null) or _weapon_kind != "lance":
		return
	for n: Node in weapon.get_children():
		if n is Node3D and n != _stub:
			(n as Node3D).visible = not broken
	if broken:
		_stub = _scene("res://assets/weapons/lance_brisee.glb")
		weapon.add_child(_stub)
	else:
		_stub.queue_free()
		_stub = null


func flash() -> void:
	_jolt = 1.0
	_side_hit = 1.0 if randf() < 0.5 else -1.0
	_flash = 0.22


func _play(clip: String, blend: float = 0.18) -> void:
	if clip != _clip:
		_clip = clip
		_player.play(clip, blend)


## Pose de l'arme [prise, direction de lame] : armée (a), milieu du geste (m), fin (b).
## Les côtés sont exprimés du point de vue du combattant : sa droite est -X.
func _swing(d: int) -> Array:
	match d:
		Fighter.Dir.UP:
			return [[Vector3(-0.10, 1.84, 0.06), Vector3(-0.1, 0.45, -0.9)], [Vector3(-0.08, 1.66, 0.48), Vector3(0, 0.75, 0.65)], [Vector3(-0.04, 1.02, 0.50), Vector3(0, -0.45, 0.9)]]
		Fighter.Dir.RIGHT:
			return [[Vector3(-0.46, 1.50, 0.02), Vector3(-0.60, 0.55, -0.60)], [Vector3(-0.20, 1.30, 0.55), Vector3(-0.2, 0.05, 1.0)], [Vector3(0.32, 1.12, 0.36), Vector3(0.95, -0.1, 0.05)]]
		Fighter.Dir.LEFT:
			return [[Vector3(0.26, 1.50, 0.22), Vector3(0.70, 0.5, -0.55)], [Vector3(0.0, 1.30, 0.58), Vector3(0.2, 0.05, 1.0)], [Vector3(-0.50, 1.10, 0.28), Vector3(-0.95, -0.1, 0.05)]]
		_:
			return [[Vector3(-0.34, 1.12, -0.06), Vector3(0.10, 0.10, 1.0)], [Vector3(-0.22, 1.20, 0.35), Vector3(0.03, 0.05, 1.0)], [Vector3(-0.10, 1.28, 0.80), Vector3(0, 0.02, 1.0)]]


func _guard(d: int) -> Array:
	match d:
		Fighter.Dir.UP:
			return [Vector3(-0.32, 1.76, 0.34), Vector3(1.0, 0.12, 0.10)]
		Fighter.Dir.LEFT:
			return [Vector3(0.26, 1.10, 0.42), Vector3(0.15, 1.0, 0.10)]
		Fighter.Dir.RIGHT:
			return [Vector3(-0.42, 1.10, 0.42), Vector3(-0.15, 1.0, 0.10)]
		_:
			return [Vector3(-0.28, 1.30, 0.42), Vector3(0.85, -0.5, 0.2)]


## Tenue des armes de tir : visée, lancer, et port au repos.
func _ranged_pose(u: Unit, grip: Vector3, blade: Vector3) -> Array:
	var aiming: bool = u.shooting and u.state == Fighter.State.WINDUP
	if _weapon_kind == "spear":
		if aiming:
			return [Vector3(-0.38, 1.74, -0.12), Vector3(0.0, 0.12, 1.0)]
		if u.shooting and u.state == Fighter.State.RELEASE:
			return [Vector3(-0.2, 1.55, 0.55), Vector3(0.0, -0.2, 1.0)]
		return [grip, blade]
	if u.state == Fighter.State.WINDUP or u.state == Fighter.State.RELEASE:
		if not u.shooting:
			return [grip, blade]
		return [Vector3(-0.12, 1.50, 0.26), Vector3(0.02, 0.02, 1)] if _weapon_kind == "crossbow" else [Vector3(0.14, 1.50, 0.58), Vector3(-0.15, 1, 0)]
	return [Vector3(-0.20, 1.10, 0.28), Vector3(0.45, 0.45, 0.6)] if _weapon_kind == "crossbow" else [Vector3(0.30, 1.05, 0.30), Vector3(-0.25, 1.0, 0.25)]


## Au village : armes rangées, bras le long du corps.
func rest(armed: bool = false) -> void:
	at_ease = true
	_stowed = true
	if armed:
		_sheathe()
		return
	weapon.visible = false
	if shield != null:
		shield.visible = false
	# Mains vides : les doigts se détendent, le petit doigt plus plié que l'index.
	for bone: String in _fists[_player.get_animation("Idle")]:
		var i: int = _skeleton.find_bone(bone)
		var open: float = 0.72 if bone.begins_with("f_index") else (0.45 if bone.begins_with("f_pinky") else 0.60)
		_skeleton.set_bone_pose_rotation(i, _skeleton.get_bone_pose_rotation(i).slerp(_skeleton.get_bone_rest(i).basis.get_rotation_quaternion(), open))


var task: String = ""         ## au village : "forge", "panier", "canne", "mains", "garde"
var stroke: float = 0.0       ## forgeron : 1 marteau levé, 0 sur l'enclume
var _busy: float = 0.0        ## fondu entre bras ballants et métier
var _tools: Array[Node3D] = []    ## main droite, main gauche


## Un métier ou une contenance, avec ses objets, après `rest`.
func work(kind: String) -> void:
	task = kind
	_busy = 1.0
	_tools = [null, null]
	match kind:
		"forge":
			var hammer := Node3D.new()
			MeshKit.cyl(hammer, 0.013, 0.015, 0.36, Mats.get_mat("wood"), Vector3(0, 0.10, 0))
			MeshKit.box(hammer, Vector3(0.050, 0.055, 0.125), Mats.get_mat("iron"), Vector3(0, 0.27, 0.012))
			var tongs := Node3D.new()
			for x: float in [-0.010, 0.010]:
				MeshKit.cyl(tongs, 0.006, 0.007, 0.46, Mats.get_mat("iron"), Vector3(x, 0.14, 0), Vector3(0, 0, x * 2.0))
			MeshKit.box(tongs, Vector3(0.028, 0.20, 0.016), MeshKit.mat(Color("ff6a1e"), 0.0, 0.6, 3.5), Vector3(0, 0.44, 0))
			_tools = [hammer, tongs]
		"panier", "canne":
			var m := MeshInstance3D.new()
			m.mesh = Nature.model("panier" if kind == "panier" else "baton")
			if kind == "panier":
				m.scale = Vector3.ONE * 0.72
			_tools[0 if kind == "canne" else 1] = m
	for t in _tools:
		if t != null:
			add_child(t)
	var fist: Dictionary = _fists[_player.get_animation("Idle")]
	for bone: String in fist:
		if kind in ["forge", "panier"] or (kind == "canne" and bone.ends_with("_R")):
			_skeleton.set_bone_pose_rotation(_skeleton.find_bone(bone), fist[bone])


## Où vont les mains pour ce métier : [paume, pouce, doigts].
func _chore(side: float) -> Array:
	var sway: float = sin(_t * 0.7) * 0.012
	match task:
		"forge":
			if side < 0.0:
				var up: float = stroke
				return [Vector3(-0.25, 0.92, 0.36).lerp(Vector3(-0.33, 1.50, 0.12), up), Vector3(0.30, -0.02, 1.0).lerp(Vector3(0.05, 1.0, -0.35), up).normalized(), Vector3.ZERO]
			return [Vector3(0.23, 0.935 + 0.02 * (1.0 - stroke), 0.27), Vector3(-0.42, -0.16, 1.0).normalized(), Vector3.ZERO]
		"panier":
			return [Vector3(side * 0.15, 1.02 + sway, 0.30), Vector3(0, 0.25, 1.0).normalized(), Vector3(-side * 0.5, -0.35, 0.6).normalized()]
		"canne":
			if side < 0.0:
				return [Vector3(-0.27, 1.06 + sway * 0.4, 0.34), Vector3(0, 1, 0), Vector3(0.35, 0.0, 0.9).normalized()]
		"mains":
			return [Vector3(side * 0.035, 0.99 + sway + 0.02 * side, 0.20), Vector3(0, 0.75, 0.65).normalized(), Vector3(-side * 0.95, -0.2, 0.15).normalized()]
		"garde":
			if side > 0.0:
				return [Vector3(0.235, 1.03, 0.10), Vector3(-0.2, 0.35, 0.9).normalized(), Vector3(-0.2, -0.75, 0.6).normalized()]
	return []


## Fourreau de cuir à la ceinture, bouterolle et chape de laiton.
func _sheathe() -> void:
	if _sheath != null or not _weapon_kind in ["sword", "cleaver"]:
		return
	_sheath = Node3D.new()
	weapon.add_child(_sheath)
	var long: float = float(TIP[_weapon_kind]) * (0.97 if _weapon_kind == "sword" else 0.9)
	var wide: float = 0.030 if _weapon_kind == "sword" else 0.05
	for part: Array in [["leather_dark", wide * 0.62, wide, long - 0.13, 0.13 + (long - 0.13) * 0.5], ["brass", wide * 1.08, wide * 1.08, 0.05, 0.155], ["brass", wide * 0.45, wide * 0.72, 0.09, long - 0.03]]:
		var tube := MeshKit.cyl(_sheath, part[1], part[2], part[3], Mats.get_mat(part[0]), Vector3(0, part[4], 0), Vector3.ZERO, 14)
		tube.scale = Vector3(0.42, 1.0, 1.0)


## Milieu du visage, pour la caméra des conversations.
func head_at() -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_b["head"]).origin + Vector3(0, 0.09, 0))


## Creux du poing, dans le monde.
func hand_at(side: String) -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_b["hand_" + side]) * Vector3(0, 0.08, 0))


## Posé là où la simulation le place ; au gué, il enfonce jusqu'aux mollets.
var _mire: float = 0.0
var _mired: float = 0.0


func settle() -> void:
	var at: Vector2 = fighter.pos
	var low: float = Battlefield.walls.height(at) if Battlefield.walls != null else 0.0
	position = Vector3(at.x, low - 0.24 * smoothstep(1.0, 0.6, Battlefield.shore(at.x, at.y)) if Battlefield.ford else low, at.y)


func update_view(dt: float) -> void:
	var f: Fighter = fighter
	_t += dt
	settle()
	rotation.y = f.yaw
	_horse(f, dt)
	_flash = maxf(0.0, _flash - dt)
	# Le sang apparaît avec les blessures et reste (les soignés gardent leurs taches).
	var hurt: float = 1.0 - clampf(f.health / float(f.stats["health"]), 0.0, 1.0)
	if hurt > _gore + 0.02:
		_gore = hurt
		_mesh.set_instance_shader_parameter("gore", _gore)
	# La boue monte à force de courir, plus vite sous la pluie.
	_mire = minf(1.0, _mire + f.velocity.length() * dt * (0.012 if Nature.soaked() else 0.0035))
	if _mire > _mired + 0.04:
		_mired = _mire
		_mesh.set_instance_shader_parameter("mire", _mired)
	if f.state == Fighter.State.DEAD or thrown:
		if _spray != null:
			_spray.emitting = false
		_fall(dt)
		return
	if _dead:
		# Relevé par un ami : on quitte la pose de mort.
		_dead = false
		_snuff(false)
		_player.speed_scale = 1.0
		_clip = ""
	_wade(f)
	_look = lerpf(_look, clampf(gaze, -1.15, 1.15), 1.0 - exp(-4.0 * dt))
	_talk = move_toward(_talk, chat, dt * 1.5)
	_busy = move_toward(_busy, 0.0 if task == "" or (chat > 0.0 and task == "forge") else 1.0, dt * 1.6)
	var grip := Vector3(-0.30, 1.08, 0.30)
	var blade := Vector3(0.18, 0.85, 0.5)
	var shield_pos := Vector3(0.30, 1.16, 0.34)
	var shield_rot := Vector3(0, 0.45, 0)
	var lean := Vector3(0.05, -0.18, 0)      ## x : penché en avant, y : buste tourné
	var sharp: float = 14.0
	var swinging: bool = false
	if at_ease:
		grip = Vector3(-0.27, 0.86, 0.04)
		blade = Vector3(0.05, -0.9, 0.35)
		shield_pos = Vector3(0.27, 0.86, 0.04)
		lean = Vector3(0.02, 0, 0)

	elif f is Unit and f.group != "hero" and f.state == Fighter.State.IDLE:
		# Chacun sa garde, et il en change de temps en temps.
		match (f.index * 3 + int(_t / (7.0 + f.index % 5))) % 5:
			1:    # lame sur l'épaule
				grip = Vector3(-0.34, 1.22, 0.16)
				blade = Vector3(-0.05, 0.9, -0.55)
				lean = Vector3(0.02, 0.10, 0)
			2:    # garde basse, ramassé
				grip = Vector3(-0.36, 0.92, 0.28)
				blade = Vector3(0.10, -0.15, 1.0)
				shield_pos = Vector3(0.22, 1.20, 0.40)
				lean = Vector3(0.16, -0.30, 0)
			3:    # lame haute, prête à tomber
				grip = Vector3(-0.38, 1.50, 0.12)
				blade = Vector3(0.05, 0.85, -0.15)
				shield_pos = Vector3(0.20, 1.22, 0.42)
				lean = Vector3(0.06, -0.35, 0)
			4:    # à l'abri derrière l'écu, pointe par-dessus
				grip = Vector3(-0.34, 1.42, 0.24)
				blade = Vector3(0.15, 0.12, 1.0)
				shield_pos = Vector3(0.12, 1.26, 0.46)
				shield_rot = Vector3(0, 0.10, 0)
				lean = Vector3(0.12, -0.20, 0)
		sharp = 5.0 if f.state_time > 0.5 else 12.0

	match f.state:
		Fighter.State.WINDUP:
			var pose: Array = _swing(f.dir)
			grip = pose[0][0]
			blade = pose[0][1]
			lean = [Vector3(-0.14, -0.15, 0), Vector3(0, -0.75, 0.06), Vector3(0.05, -0.65, 0), Vector3(0.0, 0.55, -0.06)][f.dir]
			sharp = 11.0
			# La charge se voit : léger tremblement.
			if f.state_time > float(f.stats["windup"]) + 0.15:
				grip += Vector3(sin(f.state_time * 55.0), cos(f.state_time * 47.0), 0) * 0.008
		Fighter.State.RELEASE:
			var pose: Array = _swing(f.dir)
			var t: float = f.progress()
			var from: int = 0 if t < 0.5 else 1
			# L'arme part lourde, arrive vite, puis son élan s'épuise ; elle touche au milieu du geste.
			var k: float = pow(t * 2.0, 1.7) if t < 0.5 else 1.0 - pow(2.0 - t * 2.0, 1.9)
			grip = (pose[from][0] as Vector3).lerp(pose[from + 1][0], k)
			blade = (pose[from][1] as Vector3).normalized().slerp((pose[from + 1][1] as Vector3).normalized(), k)
			# Le buste entraîne le bras : il part le premier.
			var lead: float = minf(1.0, t * 1.35)
			lean = Vector3(0.10 + 0.26 * lead, lerpf([-0.15, -0.75, -0.65, 0.55][f.dir], [0.12, 0.60, 0.55, -0.65][f.dir], lead), 0)
			sharp = 60.0
			swinging = true
		Fighter.State.RECOVERY:
			if f.progress() < 0.5:
				var pose: Array = _swing(f.dir)
				grip = pose[2][0]
				blade = pose[2][1]
				lean = Vector3(0.24, [0.12, 0.60, 0.55, -0.65][f.dir] * 0.8, 0)
			sharp = 9.0
		Fighter.State.BLOCK:
			var pose: Array = _guard(f.dir)
			grip = pose[0]
			blade = pose[1]
			lean = Vector3(0.10, [0.0, -0.20, -0.1, 0.20][f.dir], 0)
			sharp = 22.0
			if shield != null:
				# Bouclier : il se place du côté paré, l'arme reste en retrait.
				grip = Vector3(-0.42, 1.12, 0.12)
				blade = Vector3(0, 0.8, 0.6)
				match f.dir:
					Fighter.Dir.UP:
						shield_pos = Vector3(0.08, 1.72, 0.40)
						shield_rot = Vector3(-0.95, 0, 0)
					Fighter.Dir.LEFT:
						shield_pos = Vector3(0.38, 1.30, 0.34)
						shield_rot = Vector3(0, 0.75, 0)
					Fighter.Dir.RIGHT:
						shield_pos = Vector3(0.0, 1.30, 0.50)
						shield_rot = Vector3(0, -0.45, 0)
						grip = Vector3(-0.50, 1.0, -0.05)
						lean.y = -0.45
					_:
						shield_pos = Vector3(0.10, 1.08, 0.50)
						shield_rot = Vector3(0.10, 0, 0)
		Fighter.State.STAGGER:
			var k: float = 1.0 - f.progress()
			k = smoothstep(0.0, 0.8, k)
			lean = Vector3(-0.40 * k, 0.50 * k * _side_hit, 0.16 * k * _side_hit)
			sharp = 26.0 if f.progress() < 0.35 else 10.0
			grip = Vector3(-0.50, 1.0, 0.10)
			blade = Vector3(-0.6, -0.1, 0.5)
			shield_pos = Vector3(0.48, 1.0, 0.1)
		Fighter.State.DODGE:
			# Bond ramassé : le corps plonge du côté où il part.
			var way: Vector2 = f.dodge_dir.rotated(f.yaw)
			lean = Vector3(0.45 + way.y * 0.35, 0.0, -way.x * 0.55)
			shield_pos = Vector3(0.34, 0.98, 0.30)
			sharp = 24.0

	if f is Unit and not f.ranged_stats.is_empty():
		var pose: Array = _ranged_pose(f, grip, blade)
		grip = pose[0]
		blade = pose[1]
		if f.shooting and f.state in [Fighter.State.WINDUP, Fighter.State.RELEASE]:
			swinging = false
			lean = Vector3(0.0, -0.75, 0) if _weapon_kind == "bow" else Vector3(0.02, -0.35, 0)
			if _weapon_kind == "spear":
				lean = Vector3(-0.12, -0.6, 0) if f.state == Fighter.State.WINDUP else Vector3(0.3, 0.3, 0)

	if _weapon_kind == "lance" and not at_ease:
		# Haute au pas, couchée sous le bras dès qu'on frappe ou qu'on charge.
		grip = Vector3(-0.33, 1.04, 0.24)
		blade = Vector3(-0.03, 1.0, 0.16)
		var level: bool = mount != null and f.velocity.length() > 6.5 and f.state == Fighter.State.IDLE
		match f.state:
			Fighter.State.WINDUP:
				grip = Vector3(-0.27, 1.16, -0.02)
				blade = Vector3(0.05, -0.02 if mount == null else -0.16, 1.0)
				sharp = 10.0
			Fighter.State.RELEASE:
				grip = Vector3(-0.25, 1.17, lerpf(-0.02, 0.46, minf(1.0, f.progress() * 2.0)))
				blade = Vector3(0.05, -0.02 if mount == null else -0.16, 1.0)
			_:
				if level:
					grip = Vector3(-0.27, 1.14, 0.02)
					blade = Vector3(0.0, 0.22, 1.0)
					sharp = 6.0

	if f is Unit and f.routed:
		# En fuite : arme basse, tête rentrée.
		grip = Vector3(-0.42, 0.88, 0.10)
		blade = Vector3(-0.35, -0.5, 0.75)
		lean = Vector3(0.38, 0.0, 0)
		shield_pos = Vector3(0.42, 0.90, 0.05)
	elif cheer > 0.0 and f.state == Fighter.State.IDLE:
		# Arme brandie, chacun à son rythme.
		var pump: float = absf(sin(_t * 5.0))
		grip = Vector3(-0.34, 1.55 + 0.32 * pump, 0.18)
		blade = Vector3(-0.1, 1.0, 0.15)
		lean = Vector3(-0.12, 0.0, 0)
		sharp = 10.0
	cheer = maxf(0.0, cheer - dt)
	_free = f is Unit and f.state == Fighter.State.IDLE and not f.routed and f.team == 0 and f.group == "melee" and Battlefield.walls != null and Battlefield.walls.under(f.pos)
	if _free:
		# Arc-bouté sur la barre, épaules en avant ; le tronc qui part l'entraîne.
		var heave: float = Battlefield.walls.swing
		grip = Vector3(-0.15, 1.07, 0.50 + 0.10 * heave)
		lean = Vector3(0.42 + 0.14 * heave + 0.05 * sin(_t * 3.4), 0.0, 0.0)
		sharp = 9.0
	_rungs = -1.0
	if f is Unit and f.state == Fighter.State.IDLE and mount == null and position.y > 0.25 and Battlefield.walls != null and position.y < Fort.TOP - 0.3 and Battlefield.walls.climbing(f.pos):
		# À l'échelle : la hauteur atteinte règle mains et pieds, donc ils ne glissent pas sur les barreaux.
		_rungs = fposmod(position.y / 0.62, 1.0)
		_free = true
		lean = Vector3(0.30, 0.0, 0.10 * sin(_rungs * TAU))
		sharp = 9.0
	# Un coup reçu secoue le buste.
	_jolt = maxf(0.0, _jolt - dt * 5.0)
	lean.x -= 0.28 * _jolt

	var crouch: float = sin(f.progress() * PI) * 0.16 if f.state == Fighter.State.DODGE else 0.0
	if mount == null:
		# Descendu de cheval, il retombe sur ses pieds.
		var drop: float = 1.0 - exp(-(20.0 if body.position.y < 0.05 else 9.0) * dt)
		_stoop = _stoop.lerp(Vector3(0, -crouch, 0), drop) if body.position.y < 0.3 else body.position.lerp(Vector3.ZERO, drop)
	elif f.state in [Fighter.State.WINDUP, Fighter.State.RELEASE, Fighter.State.RECOVERY]:
		# Il frappe d'en haut : penché sur l'encolure, la lame descend vers l'homme à pied.
		lean.x += 0.26
		lean.z += 0.16 * (-1.0 if f.dir == Fighter.Dir.LEFT else 1.0)
		if f.state != Fighter.State.WINDUP and _weapon_kind != "lance":
			blade.y -= 0.55
			grip.y -= 0.16
	_glow(f.state == Fighter.State.WINDUP and f.state_time > float(f.stats["windup"]) + 0.15)

	var blend: float = 1.0 - exp(-sharp * dt)
	_grip = _grip.lerp(grip, blend)
	_blade = _blade.normalized().slerp(blade.normalized(), blend) if _blade.normalized().dot(blade.normalized()) > -0.995 else blade
	_shield_pos = _shield_pos.lerp(shield_pos, blend)
	_shield_rot = _shield_rot.lerp(shield_rot, blend)

	_legs(f, dt)
	var speed: float = f.velocity.length()
	lean.x += minf(speed, 6.0) * (0.035 if mount == null else 0.022) - _flash * 1.6
	_lean = _lean.lerp(lean, blend if not swinging else 1.0)
	if mount != null:
		_sit(f, dt)
	_player.advance(dt)
	_footing(f, dt)
	if mount == null:
		body.position = _stoop + _weight * _plant
	_pose()
	if mount != null:
		_straddle()
	if _trail_node != null:
		_update_trail(swinging)


var _spray: CPUParticles3D
var _ripple: MeshInstance3D
var _stir: float = 0.0
var _soak: float = 0.0
var _blink_seed: float = 0.0


## Au gué : gerbes d'eau sous les pas.
func _wade(f: Fighter) -> void:
	if not Battlefield.ford:
		return
	var inside: bool = Battlefield.shore(f.pos.x, f.pos.y) < 0.95
	var wet: bool = f.velocity.length() > 0.8 and inside
	# Trempé jusqu'au genou dans l'eau, puis on sèche lentement.
	var soak: float = 0.24 if inside else maxf(0.0, _soak - get_process_delta_time() * 0.004)
	if absf(soak - _soak) > 0.01 or (inside and _soak < 0.24):
		_soak = soak
		_mesh.set_instance_shader_parameter("soak", _soak)
	if inside and _ripple == null:
		_ripple = Rain.ripple()
		add_child(_ripple)
	if _ripple != null:
		_ripple.visible = inside
		_ripple.global_position = Vector3(global_position.x, 0.085, global_position.z)
		_ripple.global_rotation = Vector3(0.0, atan2(f.velocity.x, f.velocity.y), 0.0)
		_stir = lerpf(_stir, clampf(f.velocity.length() / 3.5, 0.0, 1.0), 0.06)
		_ripple.set_instance_shader_parameter("stir", _stir)
	if wet and _spray == null:
		_spray = CPUParticles3D.new()
		_spray.amount = 16
		_spray.lifetime = 0.45
		_spray.local_coords = false
		_spray.direction = Vector3.UP
		_spray.spread = 42.0
		_spray.initial_velocity_min = 0.8
		_spray.initial_velocity_max = 3.2
		_spray.gravity = Vector3(0, -8.5, 0)
		_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_spray.emission_box_extents = Vector3(0.22, 0.01, 0.30)
		_spray.scale_amount_min = 0.3
		_spray.scale_amount_max = 1.4
		_spray.angle_max = 360.0
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
		_spray.color_ramp = fade
		_spray.mesh = Rain.drop_mesh()
		_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spray.position.y = 0.30
		add_child(_spray)
	if _spray != null and _spray.emitting != wet:
		_spray.emitting = wet


var beat: float = -1.0        ## cadence du rang, -1 : chacun son pas
static var _length: Dictionary = {}


## Tours de jambes par seconde à cette vitesse.
static func cycles(speed: float) -> float:
	var gait: String = "Walk" if speed < 1.6 else ("Jog_Fwd" if speed < 4.3 else "Sprint")
	return clampf(speed / float(GAIT[gait]), 0.5, 1.8) / float(_length.get(gait, 0.8))


## Choisit l'allure, et tourne le bassin dans le sens de la marche (pas chassés, recul).
func _legs(f: Fighter, dt: float) -> void:
	var speed: float = f.velocity.length() / _k
	var yaw: float = 0.0
	var rate: float = 1.0
	if speed < 0.35 or mount != null:
		_play("Idle" if at_ease or (f is Unit and not f.ranged_stats.is_empty()) else "Sword_Idle", 0.25)
	else:
		var local: Vector2 = f.velocity.rotated(f.yaw)
		yaw = atan2(local.x, local.y)
		var back: bool = absf(yaw) > 1.85
		if back:
			yaw = wrapf(yaw + PI, -PI, PI)
		yaw = clampf(yaw, -1.2, 1.2)
		var gait: String = "Walk" if speed < 1.6 else ("Jog_Fwd" if speed < 4.3 else "Sprint")
		_play(gait)
		rate = clampf(speed / float(GAIT[gait]), 0.5, 1.8) * (-1.0 if back else 1.0)
		if beat >= 0.0 and not back:
			# En rang : chacun raccourcit ou allonge son pas jusqu'à tomber avec le tambour.
			var phase: float = _player.current_animation_position / _player.current_animation_length
			rate *= 1.0 + clampf((fposmod(beat - phase + 0.5, 1.0) - 0.5) * 2.0, -0.35, 0.35)
	_player.speed_scale = rate
	_legs_yaw = lerp_angle(_legs_yaw, yaw, 1.0 - exp(-10.0 * dt)) if mount == null else _twist


var gaze: float = 0.0         ## où porte le regard, en radians depuis l'axe du corps
var chat: float = 0.0         ## 1 : en train de parler, la main accompagne
var _look: float = 0.0
var _talk: float = 0.0


## Calcule buste, tête et bras par-dessus l'animation des jambes.
func _pose() -> void:
	var s: Skeleton3D = _skeleton
	s.set_bone_pose_rotation(_b["root"], (Basis(Vector3.UP, _legs_yaw) * (_rest["root"] as Basis)).get_rotation_quaternion())
	var at: Transform3D = s.get_bone_pose(_b["root"]) * s.get_bone_pose(_b["hips"])
	var breath: float = sin(_t * 1.9) * 0.012
	var bow: float = (0.20 - 0.10 * stroke) * _busy if task == "forge" else (0.10 if task == "canne" else 0.0)
	var turn := Basis.from_euler(Vector3(_lean.x + breath + bow, _lean.y, _lean.z))
	var full := turn.get_rotation_quaternion()
	# En selle, le bassin suit le cheval et le dos se tord peu à peu vers l'adversaire.
	at = _bone("spine_001", at, Basis(Vector3.UP, _twist * 0.68) * Basis(Quaternion.IDENTITY.slerp(full, 0.3)))
	at = _bone("spine_002", at, Basis(Vector3.UP, _twist * 0.34) * Basis(Quaternion.IDENTITY.slerp(full, 0.65)))
	var chest: Transform3D = _bone("spine_003", at, turn)
	# La tête reste sur l'adversaire pendant que le buste tourne.
	var neck: Transform3D = _bone("neck", chest, Basis(Vector3.UP, _look * 0.35) * Basis(Quaternion.IDENTITY.slerp(full, 0.45)))
	var nod: float = sin(_t * 3.1) * sin(_t * 1.3) * 0.055 * _talk
	_bone("head", neck, Basis(Vector3.UP, _look) * Basis.from_euler(Vector3(_lean.x * 0.25 + nod, _lean.y * 0.12, sin(_t * 0.9) * 0.05 * _talk)))

	var up: Vector3 = _blade.normalized()
	var left_handed: bool = _weapon_kind == "bow"
	var main_side: String = "L" if left_handed else "R"
	var off_side: String = "R" if left_handed else "L"
	if _free:
		_sheathe()
	if _sheath != null:
		_sheath.visible = _free or _stowed
	if _stowed and mount != null:
		# Les deux mains sur les rênes.
		for s_: float in [-1.0, 1.0]:
			_arm("R" if s_ < 0.0 else "L", chest, turn, _reins + Vector3(s_ * 0.055, 0, 0), Vector3(s_ * 0.2, 1.0, 0.25), Vector3(-s_ * 0.25, -0.1, 1.0))
		_hang(at, chest, turn)
		return
	if _stowed:
		# Bras ballants, qui suivent le pas.
		var step: float = sin(TAU * _player.current_animation_position / maxf(_player.current_animation_length, 0.1)) if _clip in ["Walk", "Jog_Fwd", "Sprint"] else 0.0
		var reach: float = {"Walk": 0.15, "Jog_Fwd": 0.28, "Sprint": 0.36}.get(_clip, 0.0)
		for s_: float in [-1.0, 1.0]:
			var fwd: float = 0.05 + step * reach * s_
			if s_ < 0.0 and _talk > 0.01 and not task in ["panier", "canne", "forge"]:
				# La main droite souligne les phrases, puis retombe.
				var lift: float = _talk * smoothstep(-0.35, 0.45, sin(_t * 0.95) + 0.3 * sin(_t * 2.3))
				var at_hand := Vector3(-0.25 + 0.05 * sin(_t * 2.7), 1.08 + 0.05 * sin(_t * 3.9), 0.30)
				_arm("R", chest, turn, Vector3(-0.27, 0.86, 0.05).lerp(at_hand, lift) * _k, Vector3(0.25, 0.25, 1.0).lerp(Vector3(-0.5, 0.9, 0.1), lift), Vector3.ZERO.lerp(Vector3(0.25, 0.35, 0.9), lift))
				continue
			var goal := Vector3(s_ * 0.27, 0.86 + absf(step) * reach * 0.5 + (0.18 if reach > 0.2 else 0.0), fwd)
			var thumb := Vector3(-s_ * 0.25, 0.25, 1.0)
			var chore: Array = _chore(s_) if _busy > 0.0 else []
			if chore.is_empty():
				_arm("R" if s_ < 0.0 else "L", chest, turn, goal * _k, thumb)
				continue
			var b: float = smoothstep(0.0, 1.0, _busy)
			thumb = thumb.normalized().slerp(chore[1], b)
			var palm: Vector3 = _arm("R" if s_ < 0.0 else "L", chest, turn, goal.lerp(chore[0], b) * _k, thumb, Vector3.ZERO if chore[2] == Vector3.ZERO or b < 0.5 else chore[2])
			var tool: Node3D = _tools[0 if s_ < 0.0 else 1]
			if tool == null:
				continue
			if task == "canne":
				# Le bâton reste planté au sol.
				tool.position = Vector3(palm.x, 0.0, palm.z)
			elif task == "panier":
				tool.position = Vector3(0, palm.y - 0.15 * _k, palm.z + 0.05)
			else:
				var x: Vector3 = thumb.cross(Vector3.RIGHT if absf(thumb.x) < 0.9 else Vector3.UP).normalized()
				tool.transform = Transform3D(Basis(thumb.cross(x), thumb, x), palm)
		_hang(at, chest, turn)
		return
	if _rungs >= 0.0:
		for s_: float in [-1.0, 1.0]:
			_arm("R" if s_ < 0.0 else "L", chest, turn, _rung(s_, 1.62, 0.20) * _k, Vector3(-s_, 0.0, 0.0), Vector3(0, 0.75, 0.65))
		_hang(at, chest, turn)
		return
	if _free:
		for s_: float in [-1.0, 1.0]:
			_arm("R" if s_ < 0.0 else "L", chest, turn, Vector3(-_grip.x * s_, _grip.y, _grip.z) * _k, Vector3(-s_, 0.0, 0.0), Vector3(0, 0.75, 0.65))
		_hang(at, chest, turn)
		return
	var held: Vector3 = _arm(main_side, chest, turn, _grip * _k, up)
	weapon.position = held
	var side: Vector3 = up.cross(Vector3.BACK if absf(up.z) < 0.95 else Vector3.UP).normalized()
	weapon.basis = Basis(side, up, side.cross(up))
	if shield != null:
		var frame := Basis.from_euler(_shield_rot)
		var hand: Vector3 = _arm("L", chest, turn, _shield_pos * _k - frame.z * 0.05, -frame.x, frame.z)
		shield.position = hand + frame.z * (0.05 + 0.13 * (_fist - 1.0))
		shield.basis = frame
	elif left_handed:
		_arm("R", chest, turn, _string_hand(held, weapon.basis), Vector3(0.3, 1, 0))
	elif _weapon_kind == "crossbow":
		_arm("L", chest, turn, held + up * 0.26 - weapon.basis.z * 0.03, weapon.basis.x, up)
	elif _weapon_kind in ["spear", "lance"]:
		_arm(off_side, chest, turn, turn * Vector3(0.30, 1.02, 0.34) * _k, Vector3(0, 0.3, 1))
	else:
		_arm(off_side, chest, turn, held - up * 0.15, up)


## Lame à la hanche gauche, écu (ou hache) dans le dos.
func _hang(at: Transform3D, chest: Transform3D, turn: Basis) -> void:
	if _weapon_kind in ["sword", "cleaver"]:
		var hilt: Vector3 = Vector3(0.12, -0.80, -0.60).normalized()
		var flank: Vector3 = hilt.cross(Vector3.BACK).normalized()
		weapon.position = at.origin + Vector3(0.20, 0.03, 0.09) * _k
		weapon.basis = Basis(flank, hilt, flank.cross(hilt))
	else:
		var haft: Vector3 = turn * Vector3(0.45, 0.89, 0.0).normalized()
		var face: Vector3 = turn * Vector3.BACK
		weapon.position = chest.origin + turn * Vector3(-0.16, -0.28, -0.20 - 0.16 * (_fist - 1.0)) * _k
		weapon.basis = Basis(haft.cross(face), haft, face)
	if shield != null:
		shield.basis = turn * Basis(Vector3.UP, PI)
		shield.position = chest.origin + turn * Vector3(0.0, -0.08, -0.215 - 0.16 * (_fist - 1.0)) * _k


## Main de corde de l'archer : elle tire de l'arc jusqu'à la joue.
func _string_hand(bow: Vector3, frame: Basis) -> Vector3:
	var f: Fighter = fighter
	var rest: Vector3 = bow - frame.z * 0.24
	if f is Unit and f.shooting and f.state == Fighter.State.WINDUP:
		var pull: float = smoothstep(0.1, 0.85, f.state_time / float(f.stats["windup"]))
		return rest.lerp(Vector3(-0.12, 1.53, 0.08) * _k, pull)
	if f is Unit and f.shooting and f.state == Fighter.State.RELEASE:
		return Vector3(-0.2, 1.53, 0.0) * _k
	return Vector3(-0.26, 1.0, 0.22) * _k


## Oriente un os : `turn` est sa rotation voulue par rapport au repos, dans le repère du modèle.
func _bone(bone: String, parent: Transform3D, turn: Basis) -> Transform3D:
	var i: int = _b[bone]
	var wanted: Basis = turn * (_rest[bone] as Basis)
	_skeleton.set_bone_pose_rotation(i, (parent.basis.inverse() * wanted).get_rotation_quaternion())
	return Transform3D(wanted, parent * _skeleton.get_bone_pose_position(i))


func _aim(bone: String, parent: Transform3D, y: Vector3, z: Vector3) -> Transform3D:
	z = (z - y * z.dot(y)).normalized()
	var wanted := Basis(y.cross(z), y, z)
	var i: int = _b[bone]
	_skeleton.set_bone_pose_rotation(i, (parent.basis.inverse() * wanted).get_rotation_quaternion())
	return Transform3D(wanted, parent * _skeleton.get_bone_pose_position(i))


## Épaule, coude, poignet : la paume va en `goal`, le pouce suit `thumb`. Rend la position réelle de la paume.
func _arm(side: String, chest: Transform3D, turn: Basis, goal: Vector3, thumb: Vector3, fingers := Vector3.ZERO) -> Vector3:
	var out: float = -1.0 if side == "R" else 1.0
	# L'omoplate accompagne les bras levés ou tendus.
	var raise: float = clampf((goal.y / _k - 1.35) * 0.9, 0.0, 0.42)
	var reach: float = clampf(goal.z / _k * 0.45, -0.1, 0.3)
	var girdle: Transform3D = _bone("shoulder_" + side, chest, turn * Basis.from_euler(Vector3(0, -out * reach, out * raise)))
	var shoulder: Vector3 = girdle * _skeleton.get_bone_pose_position(_b["upper_arm_" + side])
	var line: Vector3 = (goal - shoulder).normalized()
	# La main : pouce le long de la poignée, doigts au plus près de l'avant-bras.
	var flat: Vector3 = (line - thumb * line.dot(thumb))
	var y: Vector3 = fingers if fingers != Vector3.ZERO else (line.lerp(flat.normalized(), 0.55).normalized() if flat.length() > 0.05 else line)
	var z: Vector3 = (thumb - y * thumb.dot(y)).normalized()
	var hand := Basis(y.cross(z), y, z)
	var palm: Vector3 = hand * (PALM * _k * _fist) + y.cross(z) * (0.028 * out * _k * _fist)
	var wrist: Vector3 = goal - palm
	var a: float = _len["u" + side]
	var b: float = _len["f" + side]
	var delta: Vector3 = wrist - shoulder
	var d: float = clampf(delta.length(), absf(a - b) + 0.12, (a + b) * 0.995)
	var axis: Vector3 = delta.normalized()
	wrist = shoulder + axis * d
	var bend: Vector3 = turn * Vector3(out * 0.75, -1.0, -0.35)
	var pole: Vector3 = (bend - axis * bend.dot(axis)).normalized()
	var along: float = (a * a - b * b + d * d) / (2.0 * d)
	var elbow: Vector3 = shoulder + axis * along + pole * sqrt(maxf(0.0, a * a - along * along))
	var upper: Transform3D = _aim("upper_arm_" + side, girdle, (elbow - shoulder).normalized(), -pole)
	var fore: Transform3D = _aim("forearm_" + side, upper, (wrist - elbow).normalized(), (-pole).lerp(z, 0.5))
	_aim("hand_" + side, fore, y, z)
	return wrist + palm


var _tint := Color.WHITE
var _twist: float = 0.0        ## du regard vers le cheval
var _last_course: float = 0.0
var steed: HorseView           ## le cheval, même quand il attend ou gît
var _steed_down: float = 0.0
var _bolt: float = 0.0
var _loose: float = 0.0
var _saddled: float = 1.0      ## 0 : il vient de se mettre en selle


## Suit la monture du combattant : sous lui, à l'attente, ou abattue.
func _horse(f: Fighter, dt: float) -> void:
	if f.steed == Fighter.Steed.NONE:
		return
	if steed == null:
		ride(f.coat if f.coat >= 0 else HorseView.native(f.stats["look"]["model"]) if HorseView.native(f.stats["look"]["model"]) >= 0 else (f.index * 7 + f.team * 3) % 5 if f is Unit and f.group != "hero" else f.team * 2, _tint)
		steed = mount
		steed.top_level = true
		_last_course = f.course
		steed.set_shadow(_shadow)
	if f.steed == Fighter.Steed.RIDDEN:
		if mount == null:
			mount = steed
			_saddled = 0.0
		_steed_down = 0.0
		_saddled = minf(1.0, _saddled + dt * 2.2)
		var bend: float = angle_difference(_last_course, f.course) / maxf(dt, 0.001) if dt > 0.0 else 0.0
		steed.turn = lerpf(steed.turn, clampf(bend * 0.6, -1.0, 1.0), 1.0 - exp(-6.0 * dt))
		_last_course = f.course
		steed.graze = 0.0
		steed.global_transform = Transform3D(Basis(Vector3.UP, f.course), Vector3(global_position.x, global_position.y, global_position.z))
		_twist = angle_difference(f.yaw, f.course)
		return
	_twist = 0.0
	mount = null
	steed.speed = 0.0
	steed.graze = 1.0
	var spot := Vector3(f.steed_pos.x, 0.0, f.steed_pos.y)
	if f.steed == Fighter.Steed.DEAD:
		# Il s'abat sur le flanc, d'abord vite, puis de tout son poids.
		_steed_down = minf(1.0, _steed_down + dt * 1.5)
		var k: float = _steed_down * _steed_down
		steed.graze = 0.35
		steed.global_transform = Transform3D(Basis(Vector3.UP, f.course) * Basis(Vector3.BACK, -k * 1.52), spot + Vector3(0, 0.30 * k, 0))
		if _steed_down < 1.0:
			steed.pose(dt)
		return
	if f.state == Fighter.State.DEAD and f is Unit and f.group != "hero" and f.state_time > 0.4:
		# Plus personne en selle : il s'emballe et quitte le champ.
		_bolt += dt
		steed.graze = 0.0
		steed.speed = minf(9.0, _bolt * 5.0)
		_loose += steed.speed * dt
		var away: float = f.course + 0.25 * sin(f.index * 1.7 + _bolt * 0.5) * minf(1.0, _bolt)
		spot += Vector3(sin(away), 0, cos(away)) * _loose
		steed.visible = spot.length() < 95.0
		if steed.visible:
			steed.global_transform = Transform3D(Basis(Vector3.UP, away), spot)
			steed.pose(dt)
		return
	steed.global_transform = Transform3D(Basis(Vector3.UP, f.course), spot)
	steed.pose(dt)


var mount: HorseView          ## monture, s'il est à cheval
var _reins := Vector3.ZERO     ## mains sur les rênes, dans le repère du corps


## En selle. `coat` : robe du cheval.
func ride(coat: int, tint: Color) -> void:
	mount = HorseView.new()
	add_child(mount)
	mount.setup(tint, coat, true, _blink_seed)



## Le corps suit la selle.
func _sit(f: Fighter, dt: float) -> void:
	mount.speed = f.velocity.length()
	mount.pose(dt)
	var seat: Transform3D = global_transform.affine_inverse() * mount.saddle()
	var hips: float = (_skeleton.get_bone_global_rest(_b["hips"]).origin.y - 0.02) * body.scale.y
	var place: Vector3 = seat.origin - Vector3(0, hips, 0.02)
	body.position = body.position.lerp(place, _saddled * _saddled) if _saddled < 1.0 else place
	_reins = (Vector3(0, 1.60 * _k, 0.34) + Vector3(0, seat.origin.y - 1.39 * _k, 0) - body.position) / body.scale


## Hauteur de l'étrier : celle de la selle, moins la longueur de jambe du cavalier.
func seat_drop(high: float) -> float:
	return high if _k > 0.9 else 1.39 * mount.size.y - (1.39 - high) * (_k - 0.14)


## Jambes de part et d'autre : genou contre la selle, pied dans l'étrier.
func _straddle() -> void:
	var s: Skeleton3D = _skeleton
	var hips: Transform3D = s.get_bone_pose(_b["root"]) * s.get_bone_pose(_b["hips"])
	var to_horse := Basis(Vector3.UP, _twist)
	for side: String in ["L", "R"]:
		var out: float = 1.0 if side == "L" else -1.0
		var top: Vector3 = hips * s.get_bone_pose_position(_b["thigh_" + side])
		var ankle: Vector3 = (to_horse * Vector3(out * 0.335 * mount.size.x, seat_drop(0.81) + mount.sway(), 0.06) - body.position) / body.scale
		var pole: Vector3 = to_horse * Vector3(out * 0.55, 0.1, 1.0)
		_leg(side, hips, top, ankle, pole, to_horse * Basis.from_euler(Vector3(-0.12, out * 0.28, 0)), 0.05)


## Hanche, genou, cheville : le pied va en `ankle`, le genou part vers `pole`.
func _leg(side: String, hips: Transform3D, top: Vector3, ankle: Vector3, pole: Vector3, sole: Basis, near: float = 0.0) -> void:
	var s: Skeleton3D = _skeleton
	var a: float = s.get_bone_pose_position(_b["shin_" + side]).length()
	var b: float = s.get_bone_pose_position(_b["foot_" + side]).length()
	var line: Vector3 = ankle - top
	var d: float = clampf(line.length(), absf(a - b) + near, (a + b) * 0.995)
	var axis: Vector3 = line.normalized()
	pole = (pole - axis * pole.dot(axis)).normalized()
	var along: float = (a * a - b * b + d * d) / (2.0 * d)
	var knee: Vector3 = top + axis * along + pole * sqrt(maxf(0.0, a * a - along * along))
	var face: float = signf((_rest["thigh_" + side] as Basis).z.z)
	var thigh: Transform3D = _aim("thigh_" + side, hips, (knee - top).normalized(), pole * face)
	var shin: Transform3D = _aim("shin_" + side, thigh, (top + axis * d - knee).normalized(), pole * face)
	var foot: Transform3D = _bone("foot_" + side, shin, sole)
	_bone("toe_" + side, foot, sole)


var _stoop := Vector3.ZERO       ## corps baissé (esquive, descente de cheval)
var _plant: float = 0.0          ## 1 : les deux pieds tenus au sol, 0 : pas de l'animation
var _weight := Vector3.ZERO      ## déport du bassin : le poids passe d'un pied sur l'autre
var _feet: Array[float] = [0.20, -0.24]   ## avancée du pied gauche, du pied droit
var _lift: float = 0.0           ## hauteur du pied qui fait le pas
var _side_hit: float = 1.0       ## de quel côté le choc l'a tourné


## Barreau tenu par une main ou un pied : il descend à mesure que l'homme monte, puis le membre va chercher le suivant.
func _rung(side: float, top: float, wide: float) -> Vector3:
	var p: float = fposmod(_rungs + (0.5 if side * top > 0.0 else 0.0), 1.0)
	var y: float = top - 0.62 * p if p < 0.7 else lerpf(top - 0.434, top, smoothstep(0.7, 1.0, p))
	var off: float = 0.10 * sin((p - 0.7) / 0.3 * PI) if p > 0.7 else 0.0
	return Vector3(side * wide, y, y * 0.394 - off + 0.06)


## Appuis : on recule sur la jambe arrière pour armer, on fend en frappant, on rattrape le choc d'un pas en arrière.
func _footing(f: Fighter, dt: float) -> void:
	var hold: float = 0.0
	var weight := Vector3.ZERO
	var feet: Array = [0.20, -0.24]
	var quick: float = 9.0
	_lift = 0.0
	match f.state:
		Fighter.State.WINDUP:
			hold = 1.0
			weight = Vector3(0, -0.02, -0.10)
		Fighter.State.RELEASE:
			hold = 1.0
			var t: float = smoothstep(0.0, 0.62, f.progress())
			weight = Vector3(0, -0.02 - 0.06 * t, lerpf(-0.10, 0.24, t))
			feet = [0.20 + 0.28 * t, -0.24]
			_lift = sin(t * PI) * 0.07
			quick = 40.0
		Fighter.State.RECOVERY:
			hold = 1.0 - smoothstep(0.6, 1.0, f.progress())
			var t: float = 1.0 - smoothstep(0.25, 1.0, f.progress())
			weight = Vector3(0, -0.08 * t, 0.24 * t)
			feet = [0.20 + 0.28 * t, -0.24]
		Fighter.State.BLOCK:
			hold = 1.0
			weight = Vector3(0, -0.03, -0.03)
			feet = [0.24, -0.28]
		Fighter.State.STAGGER:
			var t: float = f.progress()
			hold = 1.0 - smoothstep(0.7, 1.0, t)
			weight = Vector3(0.04 * _side_hit, -0.10, -0.16) * sin(minf(1.0, t * 1.6 + 0.25) * PI)
			feet = [0.10, -0.24 - 0.20 * smoothstep(0.0, 0.3, t)]
			quick = 26.0
	hold *= 1.0 - smoothstep(0.9, 1.9, f.velocity.length() / _k)
	if f is Unit and f.shooting or mount != null:
		hold = 0.0
	if _rungs >= 0.0:
		hold = 1.0
		weight = Vector3(0, 0.0, -0.06)
	_plant = move_toward(_plant, hold, dt * 9.0)
	var k: float = 1.0 - exp(-quick * dt)
	_weight = _weight.lerp(weight * (hold if hold < 1.0 else 1.0), k)
	for i in 2:
		_feet[i] = lerpf(_feet[i], feet[i], k)
	if _plant < 0.01:
		return
	var s: Skeleton3D = _skeleton
	var hips: Transform3D = s.get_bone_pose(_b["root"]) * s.get_bone_pose(_b["hips"])
	for i in 2:
		var side: String = "L" if i == 0 else "R"
		var out: float = 1.0 if i == 0 else -1.0
		var thigh: Transform3D = hips * s.get_bone_pose(_b["thigh_" + side])
		var shin: Transform3D = thigh * s.get_bone_pose(_b["shin_" + side])
		var walk: Transform3D = shin * s.get_bone_pose(_b["foot_" + side])
		var heel: float = clampf((_weight.z - 0.06) * 0.35, 0.0, 0.07) if i == 1 else 0.0
		var at := Vector3(out * 0.13, 0.095 + (_lift if i == 0 else heel), _feet[i]) * _k
		if _rungs >= 0.0:
			at = (_rung(-out, -0.5, -0.16) * Vector3(1, 1, 1) + Vector3(0, 1.07, 0.394 * 1.07 - 0.14)) * _k
		at -= Vector3(_weight.x, _weight.y, _weight.z) / body.scale
		var sole := Basis.from_euler(Vector3(heel * 7.0 - (_lift * 3.0 if i == 0 else 0.0), out * (0.12 if i == 0 else 0.60), 0))
		var was: Quaternion = (walk.basis.orthonormalized() * (_rest["foot_" + side] as Basis).inverse()).get_rotation_quaternion()
		var turned := Basis(was.slerp(sole.get_rotation_quaternion(), _plant))
		_leg(side, hips, thigh.origin, walk.origin.lerp(at, _plant), turned * Vector3(out * 0.25, 0.0, 1.0), turned)


static var _out: StandardMaterial3D


## Un mort-vivant qui tombe s'éteint : ses bougies et son regard, celles de ses armes aussi.
func _snuff(out: bool) -> void:
	if not (fighter.stats.get("look", {}) as Dictionary).get("model", "").begins_with("mort_"):
		return
	if _out == null:
		_out = StandardMaterial3D.new()
		_out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_out.albedo_color = Color(0, 0, 0, 0)
	for node: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if node.mesh == null:
			continue
		for i in node.mesh.get_surface_count():
			var was: Material = node.mesh.surface_get_material(i)
			if was != null and was.resource_name == "flamme":
				node.set_surface_override_material(i, _out if out else Mats.get_mat("flamme"))
			elif was != null and was.resource_name == "cold":
				node.set_surface_override_material(i, Mats.get_mat("dark" if out else "cold"))


## Mort : chute capturée, l'arme et le bouclier restent dans les mains.
func _fall(dt: float) -> void:
	if not _dead:
		_dead = true
		# Chacun tombe à sa façon ; un fuyard ou un coureur bascule toujours vers l'avant.
		var pick: int = (fighter.index * 5 + fighter.index / 7 + fighter.team * 3) % Falls.NAMES.size() if fighter is Unit else 0
		var clip: String = Falls.NAMES[pick]
		if fighter is Unit and fighter.routed:
			clip = "knees" if pick % 2 == 0 else "knees_m"
		_play(clip, 0.15)
		_player.speed_scale = 1.35 if clip == "Death01" else 0.95 + 0.07 * (pick % 4)
		_weapon_in_hand = _hand("L" if _weapon_kind == "bow" else "R").affine_inverse() * weapon.transform
		if shield != null:
			_shield_in_hand = _hand("L").affine_inverse() * shield.transform
		_trail.clear()
		_trail_mesh.clear_surfaces()
		_snuff(true)
	_player.advance(dt)
	body.position = body.position.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * dt))
	_legs_yaw = lerp_angle(_legs_yaw, 0.0, minf(1.0, dt * 4.0))
	_skeleton.set_bone_pose_rotation(_b["root"], (Basis(Vector3.UP, _legs_yaw) * (_rest["root"] as Basis)).get_rotation_quaternion())
	weapon.transform = _above(_hand("L" if _weapon_kind == "bow" else "R") * _weapon_in_hand)
	if shield != null:
		shield.transform = _above(_hand("L") * _shield_in_hand)
		# Le bouclier se couche à plat une fois l'homme au sol.
		var down: float = smoothstep(0.6, 1.5, fighter.state_time)
		if down > 0.0:
			var face: Vector3 = shield.basis.z.normalized()
			var wanted := (Vector3.UP if face.y >= 0.0 else Vector3.DOWN)
			var axis: Vector3 = face.cross(wanted)
			if axis.length() > 0.01:
				shield.basis = Basis(axis.normalized(), face.angle_to(wanted) * down) * shield.basis
			shield.position.y = lerpf(shield.position.y, 0.10, down)


func _hand(side: String) -> Transform3D:
	return _skeleton.get_bone_global_pose(_b["hand_" + side])


func _above(t: Transform3D) -> Transform3D:
	t.origin.y = maxf(t.origin.y, 0.05)
	# Une lame ne s'enfonce pas dans le sol : elle se couche.
	var up: Vector3 = t.basis.y.normalized()
	if t.origin.y + up.y * 0.9 < 0.03:
		var wanted := Vector3(up.x, (0.03 - t.origin.y) / 0.9, up.z).normalized()
		if up.cross(wanted).length() > 0.001:
			t.basis = Basis(Quaternion(up, wanted)) * t.basis
	return t


func _update_trail(active: bool) -> void:
	if active:
		var up: Vector3 = _blade.normalized()
		var tip: float = TIP.get(_weapon_kind, 0.8)
		_trail.append([weapon.position + up * tip * 0.55, weapon.position + up * tip])
		if _trail.size() > 8:
			_trail.pop_front()
	elif not _trail.is_empty():
		_trail.pop_front()
	_trail_mesh.clear_surfaces()
	if _trail.size() < 2:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _trail.size():
		var alpha: float = 0.22 * float(i) / float(_trail.size())
		for j in 2:
			_trail_mesh.surface_set_color(Color(1, 0.98, 0.92, alpha * (0.15 if j == 0 else 1.0)))
			_trail_mesh.surface_add_vertex(_trail[i][j])
	_trail_mesh.surface_end()
