class_name Impacts
extends Node3D
## Traces laissées par le combat : sang au sol, poussière des chutes. Nombre plafonné.

const MAX_STAINS: int = 60

static var _splats: Array[ImageTexture] = []
var _stains: Array[Decal] = []


static func _splat(seed_value: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var drops: Array = [[Vector2(64, 64), 22.0]]
	for i in 26:
		var a: float = rng.randf() * TAU
		var d: float = rng.randf_range(8.0, 58.0)
		drops.append([Vector2(64, 64) + Vector2.from_angle(a) * d, rng.randf_range(1.5, 13.0) * (1.0 - d / 75.0)])
	for drop: Array in drops:
		var c: Vector2 = drop[0]
		var r: float = drop[1]
		for x in range(maxi(0, int(c.x - r)), mini(128, int(c.x + r) + 1)):
			for y in range(maxi(0, int(c.y - r)), mini(128, int(c.y + r) + 1)):
				if Vector2(x, y).distance_to(c) <= r:
					image.set_pixel(x, y, Color(0.17, 0.008, 0.005, 0.9))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func stain(at: Vector2, width: float) -> void:
	if _splats.is_empty():
		for i in 4:
			_splats.append(_splat(i + 7))
	var d := Decal.new()
	d.texture_albedo = _splats[randi() % _splats.size()]
	d.size = Vector3(width, 0.3, width)
	d.position = Vector3(at.x + randf_range(-0.3, 0.3), 0.05, at.y + randf_range(-0.3, 0.3))
	d.rotation.y = randf() * TAU
	d.upper_fade = 0.3
	d.lower_fade = 0.3
	add_child(d)
	_stains.append(d)
	if _stains.size() > MAX_STAINS:
		_stains.pop_front().queue_free()


## Une lance se brise : éclats de bois clair, et le bout qui tournoie devant.
func shatter(at: Vector3, speed: Vector2) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 46
	p.lifetime = 1.5
	p.direction = Vector3(speed.x, 3.0, speed.y).normalized()
	p.spread = 62.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 8.5
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.7
	var chip := BoxMesh.new()
	chip.size = Vector3(0.022, 0.14, 0.013)
	p.mesh = chip
	p.material_override = MeshKit.mat(Color("8f6236"), 0.0, 0.9)
	add_child(p)
	p.position = at
	p.emitting = true
	var wood: Material = Nature.photo("bois", 0.7, Color(0.85, 0.72, 0.55))
	for k in 2:
		var long: float = [1.05, 0.45][k]
		var bit: MeshInstance3D = MeshKit.cyl(self, 0.008, 0.016, long, wood, at, Vector3(PI / 2.0, atan2(speed.x, speed.y), 0.0), 8)
		var land := Vector3(at.x + speed.x * (0.35 + 0.15 * k), 0.05, at.z + speed.y * (0.35 + 0.15 * k))
		land.x += (1.3 + k) * signf(at.x if absf(at.x) > 0.05 else 1.0)
		var fly: Tween = bit.create_tween()
		fly.set_parallel(true)
		fly.tween_property(bit, "position:x", land.x, 1.0)
		fly.tween_property(bit, "position:z", land.z, 1.0)
		fly.tween_property(bit, "position:y", at.y + 1.1 + 0.5 * k, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		fly.tween_property(bit, "position:y", 0.04, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(0.4)
		fly.tween_property(bit, "rotation:x", PI / 2.0 + TAU * (2 + k), 1.0)
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


static var _dusty: ShaderMaterial


static func _swell() -> Curve:
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	return grow


## Bouffée de terre sèche : bords déchirés qui s'effilochent, éclairée comme le sol et non comme un mur (à contre-jour, elle dore au lieu de noircir).
static func _puff() -> ShaderMaterial:
	if _dusty != null:
		return _dusty
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
varying float age;
varying float id;
void vertex() {
	float a = INSTANCE_CUSTOM.x;
	float size = length(MODEL_MATRIX[0].xyz);
	VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	age = INSTANCE_CUSTOM.y;
	id = fract(a * 1.7);
}
void fragment() {
	vec2 c = UV - 0.5;
	float n = texture(grain, UV * 0.55 + id * 7.0).r * 0.65 + texture(grain, UV * 1.3 - id * 3.0).r * 0.35;
	float body = smoothstep(0.5, 0.05, length(c) + (n - 0.5) * 0.45);
	body *= smoothstep(age * 0.55 - 0.05, age * 0.55 + 0.35, n);
	vec4 far = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).r, 1.0);
	float near = clamp((VERTEX.z - far.z / far.w) / 0.6, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + vec3(c.x, -c.y, 0.25) * 0.8);
	ALBEDO = vec3(0.34, 0.27, 0.19) * (0.85 + 0.3 * n);
	BACKLIGHT = vec3(0.30, 0.24, 0.17);
	ALPHA = body * COLOR.a * 0.42 * near;
}"""
	var noise := FastNoiseLite.new()
	noise.frequency = 0.03
	noise.fractal_octaves = 4
	var grain := NoiseTexture2D.new()
	grain.noise = noise
	grain.seamless = true
	grain.width = 128
	grain.height = 128
	_dusty = ShaderMaterial.new()
	_dusty.shader = shader
	_dusty.set_shader_parameter("grain", grain)
	return _dusty


func dust(at: Vector2) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 14
	p.lifetime = 1.1
	p.direction = Vector3.UP
	p.spread = 85.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, -0.3, 0)
	p.damping_min = 1.0
	p.damping_max = 1.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.35
	p.angle_max = 360.0
	p.scale_amount_curve = _swell()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.3, 1.0)
	quad.material = _puff()
	p.mesh = quad
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.position = Vector3(at.x, 0.2, at.y)
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


var _trail: CPUParticles3D


## Poussière soulevée par ceux qui courent, tant que la terre est sèche. Un seul nuage pour toute la bataille.
func haze(units: Array) -> void:
	if Nature.soaked():
		return
	if _trail == null:
		_trail = CPUParticles3D.new()
		_trail.amount = 160
		_trail.lifetime = 2.2
		_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		_trail.direction = Vector3.UP
		_trail.spread = 70.0
		_trail.initial_velocity_min = 0.15
		_trail.initial_velocity_max = 0.7
		_trail.gravity = Vector3(0.10, 0.06, 0.05)
		_trail.damping_min = 0.3
		_trail.damping_max = 0.7
		_trail.scale_amount_min = 0.7
		_trail.scale_amount_max = 1.5
		_trail.angle_max = 360.0
		_trail.scale_amount_curve = _swell()
		var quad := QuadMesh.new()
		quad.size = Vector2(1.7, 1.3)
		quad.material = _puff()
		_trail.mesh = quad
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
		fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
		_trail.color_ramp = fade
		_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_trail.local_coords = false
		add_child(_trail)
	var feet := PackedVector3Array()
	for u: Unit in units:
		if u.present() and u.velocity.length() > (6.0 if u.mounted() else 2.4):
			feet.append(Vector3(u.pos.x, 0.15, u.pos.y))
	# Peu de coureurs, peu de poussière.
	_trail.emitting = feet.size() > 0
	if feet.size() > 0:
		_trail.emission_points = feet
