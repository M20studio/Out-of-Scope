extends Node3D
## Логика NPC: настройка внешности/шляп/аксессуаров из физической сцены scenes/npc.tscn, анимация и хитскан.

var is_target: bool = false
var is_alive: bool = true
var pos_2d: Vector2 = Vector2.ZERO
var vel_2d: Vector2 = Vector2.ZERO
var habit_id: String = ""

@onready var _body_pivot: Node3D = $BodyPivot
@onready var _torso_pivot: Node3D = $BodyPivot/TorsoPivot
@onready var _head_pivot: Node3D = $BodyPivot/TorsoPivot/HeadPivot
@onready var _hat_pivot: Node3D = $BodyPivot/TorsoPivot/HeadPivot/HatPivot
@onready var _left_arm_pivot: Node3D = $BodyPivot/TorsoPivot/LeftArmPivot
@onready var _right_arm_pivot: Node3D = $BodyPivot/TorsoPivot/RightArmPivot
@onready var _left_leg_pivot: Node3D = $BodyPivot/LeftLegPivot
@onready var _right_leg_pivot: Node3D = $BodyPivot/RightLegPivot
@onready var _umbrella_pivot: Node3D = $BodyPivot/TorsoPivot/RightArmPivot/UmbrellaPivot

var _anim_time: float = 0.0
var _habit_phase: float = 0.0
var _fall_progress: float = 0.0
var _fall_dir: float = 1.0
var _eye_l_base: Vector3 = Vector3.ZERO
var _eye_r_base: Vector3 = Vector3.ZERO
var _eye_l_base_scale: Vector3 = Vector3.ONE
var _eye_r_base_scale: Vector3 = Vector3.ONE
var _eyes_cached: bool = false
var _portrait_time: float = 0.0

## Хореография глобальных событий уровня («Особняк»).
var choreo_pose: String = ""
var _has_umbrella_accessory: bool = false


func setup(p_profile: Dictionary, p_is_target: bool) -> void:
	is_target = p_is_target
	is_alive = true
	_fall_progress = 0.0
	_habit_phase = randf() * TAU
	_fall_dir = -1.0 if randf() < 0.5 else 1.0
	if _body_pivot != null:
		_body_pivot.rotation = Vector3.ZERO
		_body_pivot.position = Vector3.ZERO

	var coat_color: Color = p_profile.get("coat_color", Color(0.25, 0.25, 0.30)) as Color
	var skin_color: Color = p_profile.get("skin_color", Color(0.90, 0.74, 0.62)) as Color
	var hair_color: Color = p_profile.get("hair_color", Color(0.20, 0.14, 0.10)) as Color
	var hat_type: String = String(p_profile.get("hat_type", "none"))
	var hat_color: Color = p_profile.get("hat_color", Color(0.15, 0.15, 0.18)) as Color
	var accessory: String = String(p_profile.get("accessory", "none"))
	habit_id = String(p_profile.get("habit_id", ""))
	_has_umbrella_accessory = (accessory == "umbrella")

	var coat_mat: StandardMaterial3D = _make_mat(coat_color, 0.72, 0.02)
	var skin_mat: StandardMaterial3D = _make_mat(skin_color, 0.78, 0.0)
	var hair_mat: StandardMaterial3D = _make_mat(hair_color, 0.85, 0.0)
	var pants_mat: StandardMaterial3D = _make_mat(coat_color.darkened(0.55), 0.82, 0.0)
	var hat_mat: StandardMaterial3D = _make_mat(hat_color, 0.65, 0.05)

	_set_mat("BodyPivot/TorsoPivot/TorsoMesh", coat_mat)
	_set_mat("BodyPivot/TorsoPivot/TieMesh", pants_mat)
	_set_mat("BodyPivot/LeftLegPivot/LeftLegMesh", pants_mat)
	_set_mat("BodyPivot/RightLegPivot/RightLegMesh", pants_mat)
	_set_mat("BodyPivot/TorsoPivot/LeftArmPivot/ArmMesh", coat_mat)
	_set_mat("BodyPivot/TorsoPivot/LeftArmPivot/HandMesh", skin_mat)
	_set_mat("BodyPivot/TorsoPivot/RightArmPivot/ArmMesh", coat_mat)
	_set_mat("BodyPivot/TorsoPivot/RightArmPivot/HandMesh", skin_mat)
	_set_mat("BodyPivot/TorsoPivot/HeadPivot/HeadMesh", skin_mat)
	_set_mat("BodyPivot/TorsoPivot/HeadPivot/NoseMesh", skin_mat)
	_set_mat("BodyPivot/TorsoPivot/HeadPivot/HairMesh", hair_mat)
	_set_mat("BodyPivot/TorsoPivot/HeadPivot/MustacheL", hair_mat)
	_set_mat("BodyPivot/TorsoPivot/HeadPivot/MustacheR", hair_mat)

	# Головные уборы (.glb от Deepseek в HatPivot)
	var hat_nodes: Dictionary = {
		"tophat": "BodyPivot/TorsoPivot/HeadPivot/HatPivot/HatTophat",
		"cap": "BodyPivot/TorsoPivot/HeadPivot/HatPivot/HatCap",
		"beret": "BodyPivot/TorsoPivot/HeadPivot/HatPivot/HatBeret",
		"fedora": "BodyPivot/TorsoPivot/HeadPivot/HatPivot/HatFedora",
	}
	for ht_key: String in hat_nodes.keys():
		var hnode: Node3D = get_node_or_null(String(hat_nodes[ht_key])) as Node3D
		if hnode != null:
			hnode.visible = (hat_type == ht_key)
			_apply_mat_recursive(hnode, hat_mat)

	# Аксессуары (живут в сцене npc.tscn, включаем нужный)
	_set_vis("BodyPivot/TorsoPivot/RightArmPivot/PhoneMesh", accessory == "phone")
	_set_vis("BodyPivot/TorsoPivot/RightArmPivot/BriefcaseMesh", accessory == "briefcase")
	if _umbrella_pivot != null:
		_umbrella_pivot.visible = (accessory == "umbrella")
		var umb_col: Color = p_profile.get("umbrella_color", Color(0.56, 0.22, 0.78)) as Color
		_set_mat("BodyPivot/TorsoPivot/RightArmPivot/UmbrellaPivot/CanopyMesh", _make_mat(umb_col, 0.55, 0.05))
	_set_vis("BodyPivot/TorsoPivot/HeadPivot/GlassesMesh", accessory == "glasses")
	_set_vis("BodyPivot/TorsoPivot/HeadPivot/MustacheL", accessory == "mustache")
	_set_vis("BodyPivot/TorsoPivot/HeadPivot/MustacheR", accessory == "mustache")


func _set_mat(path: String, mat: Material) -> void:
	var mi: MeshInstance3D = get_node_or_null(path) as MeshInstance3D
	if mi != null:
		mi.material_override = mat


func _apply_mat_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for ch: Node in node.get_children():
		_apply_mat_recursive(ch, mat)


func _set_vis(path: String, vis: bool) -> void:
	var n: Node3D = get_node_or_null(path) as Node3D
	if n != null:
		n.visible = vis


## Хореография глобальных событий: тост, раскрытый зонт (прячет шапку), камера папарацци.
func set_choreo_pose(pose_id: String) -> void:
	choreo_pose = pose_id
	if _hat_pivot != null:
		_hat_pivot.visible = (pose_id != "umbrella_open")
	if _umbrella_pivot != null:
		var open: bool = pose_id == "umbrella_open"
		_umbrella_pivot.visible = open or _has_umbrella_accessory
		_umbrella_pivot.scale = Vector3(1.35, 1.15, 1.35) if open else Vector3.ONE


func update_animation(delta: float, is_panicking: bool) -> void:
	if _body_pivot == null:
		return

	if not is_alive:
		_fall_progress = minf(1.0, _fall_progress + delta * 4.5)
		var eased: float = 1.0 - pow(1.0 - _fall_progress, 2.0)
		_body_pivot.rotation.x = lerpf(0.0, -PI * 0.48, eased)
		_body_pivot.rotation.z = lerpf(0.0, _fall_dir * 0.20, eased)
		_body_pivot.position.y = lerpf(0.0, 0.20, eased)
		return

	# Живые NPC строго вертикальны (наклон X/Z зафиксирован в 0!)
	rotation.x = 0.0
	rotation.z = 0.0
	_body_pivot.rotation = Vector3.ZERO

	var speed: float = vel_2d.length()
	if speed > 0.12:
		var target_yaw: float = atan2(vel_2d.x, vel_2d.y)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 10.0, 0.0, 1.0))

	var stride_rate: float = 13.0 if is_panicking else 6.8
	_anim_time += delta * (stride_rate if speed > 0.25 else 3.2)

	var stride_amp: float = clampf(speed / 2.2, 0.0, 1.0) * (0.85 if is_panicking else 0.55)
	var leg_swing: float = sin(_anim_time) * stride_amp
	_left_leg_pivot.rotation.x = leg_swing
	_right_leg_pivot.rotation.x = -leg_swing

	var l_arm_x: float = -leg_swing * 0.85
	var l_arm_z: float = 0.08
	var r_arm_x: float = leg_swing * 0.85
	var r_arm_z: float = -0.08
	var body_y: float = absf(sin(_anim_time)) * stride_amp * 0.08
	var torso_y: float = 0.75
	var torso_z: float = 0.0
	var head_x: float = 0.0
	var head_y: float = 0.0

	if is_panicking:
		var panic_wave: float = sin(_anim_time * 1.35 + _habit_phase)
		l_arm_x = -2.35 + panic_wave * 0.45
		r_arm_x = -2.35 - panic_wave * 0.45
		l_arm_z = -0.35
		r_arm_z = 0.35
		head_y = sin(_anim_time * 0.9) * 0.45
		body_y += absf(sin(_anim_time * 1.3)) * 0.12
	else:
		var habit_clock: float = Time.get_ticks_msec() * 0.001 + _habit_phase
		var habit_active: bool = sin(habit_clock * 1.15) > -0.25

		if habit_id == "checks_phone" and habit_active:
			r_arm_x = -1.28 + sin(habit_clock * 6.0) * 0.05
			r_arm_z = -0.28
			head_x = 0.38
		elif habit_id == "waves_hands" and habit_active:
			var w: float = sin(habit_clock * 11.0)
			l_arm_x = -2.55
			r_arm_x = -2.55
			l_arm_z = -0.35 + w * 0.42
			r_arm_z = 0.35 - w * 0.42
			body_y += absf(w) * 0.07
		elif habit_id == "umbrella":
			r_arm_x = -1.35 + sin(habit_clock * 2.8) * 0.06
			r_arm_z = -0.10
			if _umbrella_pivot != null:
				_umbrella_pivot.rotation.y += delta * 1.6
		elif habit_id == "dances" and habit_active:
			var beat: float = sin(habit_clock * 8.5)
			var half_beat: float = sin(habit_clock * 4.25)
			torso_y = 0.75 + absf(beat) * 0.09
			torso_z = half_beat * 0.14
			l_arm_x = -1.15 + beat * 0.55
			r_arm_x = -1.15 - beat * 0.55
			l_arm_z = -0.32
			r_arm_z = 0.32
			head_x = beat * 0.14
		elif habit_id == "spins_hat" and habit_active:
			var hop: float = absf(sin(habit_clock * 8.5))
			body_y += hop * 0.24
			head_y = sin(habit_clock * 7.2) * 0.72
			l_arm_z = 0.28 + hop * 0.25
			r_arm_z = -0.28 - hop * 0.25
			_hat_pivot.rotation.y += delta * 11.0

	if _umbrella_pivot != null and _umbrella_pivot.visible:
		# Рука всегда держит зонт вертикально над головой, не заваливая его за спину при беге и панике
		r_arm_x = -1.35 + sin(_anim_time * 0.5) * 0.05
		r_arm_z = -0.10

	# Позы глобальных событий перекрывают привычки.
	if choreo_pose != "":
		var choreo_clock: float = Time.get_ticks_msec() * 0.001 + _habit_phase
		if choreo_pose == "toast":
			var toast_wave: float = sin(choreo_clock * 3.1)
			l_arm_x = -2.55 + toast_wave * 0.08
			r_arm_x = -2.55 - toast_wave * 0.08
			l_arm_z = -0.30
			r_arm_z = 0.30
			head_x = -0.16
		elif choreo_pose == "umbrella_open":
			r_arm_x = -1.50
			r_arm_z = -0.12
			head_x = 0.22
		elif choreo_pose == "camera":
			var cam_wave: float = sin(choreo_clock * 9.0)
			l_arm_x = -1.85
			r_arm_x = -1.85
			l_arm_z = -0.24 + cam_wave * 0.06
			r_arm_z = 0.24 - cam_wave * 0.06

	var blend: float = clampf(delta * 12.0, 0.0, 1.0)
	_left_arm_pivot.rotation.x = lerpf(_left_arm_pivot.rotation.x, l_arm_x, blend)
	_left_arm_pivot.rotation.z = lerpf(_left_arm_pivot.rotation.z, l_arm_z, blend)
	_right_arm_pivot.rotation.x = lerpf(_right_arm_pivot.rotation.x, r_arm_x, blend)
	_right_arm_pivot.rotation.z = lerpf(_right_arm_pivot.rotation.z, r_arm_z, blend)
	_body_pivot.position.y = lerpf(_body_pivot.position.y, body_y, blend)
	_torso_pivot.position.y = lerpf(_torso_pivot.position.y, torso_y, blend)
	_torso_pivot.rotation.z = lerpf(_torso_pivot.rotation.z, torso_z, blend)
	_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, head_x, blend)
	_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, head_y, blend)


func kill() -> void:
	is_alive = false


func update_portrait_idle(delta: float, look_norm: Vector2) -> void:
	_portrait_time += delta
	if _body_pivot != null:
		_body_pivot.rotation = Vector3.ZERO
		_body_pivot.position = Vector3.ZERO
	if _left_leg_pivot != null:
		_left_leg_pivot.rotation = Vector3.ZERO
	if _right_leg_pivot != null:
		_right_leg_pivot.rotation = Vector3.ZERO
	if _left_arm_pivot != null:
		_left_arm_pivot.rotation = Vector3(0.05, 0.0, 0.08)

	var lx: float = clampf(look_norm.x, -1.0, 1.0)
	var ly: float = clampf(look_norm.y, -1.0, 1.0)
	var blend: float = clampf(delta * 8.0, 0.0, 1.0)
	if _head_pivot != null:
		var target_yaw: float = deg_to_rad(lx * 15.0)
		var target_pitch: float = deg_to_rad(ly * 10.0)
		_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, target_yaw, blend)
		_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, target_pitch, blend)
		_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, 0.0, blend)

	var eye_l: Node3D = get_node_or_null("BodyPivot/TorsoPivot/HeadPivot/EyeL") as Node3D
	var eye_r: Node3D = get_node_or_null("BodyPivot/TorsoPivot/HeadPivot/EyeR") as Node3D
	if not _eyes_cached and eye_l != null and eye_r != null:
		_eye_l_base = eye_l.position
		_eye_r_base = eye_r.position
		_eye_l_base_scale = eye_l.scale
		_eye_r_base_scale = eye_r.scale
		_eyes_cached = true
	if _eyes_cached and eye_l != null and eye_r != null:
		var blink_cycle: float = fmod(_portrait_time, 4.5)
		var blink_scale: float = 0.12 if (blink_cycle > 4.32 and blink_cycle < 4.46) else 1.0
		var eye_off := Vector3(lx * 0.014, -ly * 0.010, 0.0)
		eye_l.position = eye_l.position.lerp(_eye_l_base + eye_off, clampf(delta * 14.0, 0.0, 1.0))
		eye_r.position = eye_r.position.lerp(_eye_r_base + eye_off, clampf(delta * 14.0, 0.0, 1.0))
		eye_l.scale.y = _eye_l_base_scale.y * blink_scale
		eye_r.scale.y = _eye_r_base_scale.y * blink_scale

	if _right_arm_pivot != null:
		if _umbrella_pivot != null and _umbrella_pivot.visible:
			_right_arm_pivot.rotation = Vector3(-0.35, 0.0, -0.10)
			_umbrella_pivot.rotation.z = sin(_portrait_time * 1.35) * 0.09
			_umbrella_pivot.rotation.x = cos(_portrait_time * 0.95) * 0.05
		else:
			_right_arm_pivot.rotation = Vector3(0.05, 0.0, -0.08)


func get_trait_anchor_world(trait_key: String) -> Vector3:
	var node_map: Dictionary = {
		"hat": "BodyPivot/TorsoPivot/HeadPivot/HatPivot",
		"hair": "BodyPivot/TorsoPivot/HeadPivot/HairMesh",
		"coat": "BodyPivot/TorsoPivot/TorsoMesh",
		"glasses": "BodyPivot/TorsoPivot/HeadPivot/GlassesMesh",
		"mustache": "BodyPivot/TorsoPivot/HeadPivot/NoseMesh",
		"umbrella": "BodyPivot/TorsoPivot/RightArmPivot/UmbrellaPivot/CanopyMesh",
		"phone": "BodyPivot/TorsoPivot/RightArmPivot/PhoneMesh",
		"briefcase": "BodyPivot/TorsoPivot/RightArmPivot/BriefcaseMesh",
	}
	var rel: String = String(node_map.get(trait_key, "BodyPivot/TorsoPivot"))
	var n: Node3D = get_node_or_null(rel) as Node3D
	if n != null and n.is_inside_tree():
		return n.global_position
	if _head_pivot != null and _head_pivot.is_inside_tree():
		return _head_pivot.global_position
	return global_position + Vector3(0.0, 1.3, 0.0)


func test_ray_hit(ray_origin: Vector3, ray_dir: Vector3) -> Dictionary:
	if not is_alive or ray_dir.length_squared() <= 0.000001:
		return {"hit": false, "headshot": false, "distance": 0.0}

	var dir: Vector3 = ray_dir.normalized()
	var world_base: Vector3 = global_position if is_inside_tree() else position

	var head_center: Vector3 = world_base + Vector3(0.0, 1.62, 0.0)
	if is_inside_tree() and _head_pivot != null:
		head_center = _head_pivot.global_transform * Vector3(0.0, 0.20, 0.0)

	var head_t: float = _ray_sphere(ray_origin, dir, head_center, 0.24)
	var cap_a: Vector3 = world_base + Vector3(0.0, 0.26, 0.0)
	var cap_b: Vector3 = world_base + Vector3(0.0, 1.38, 0.0)
	var body_t: float = _ray_capsule(ray_origin, dir, cap_a, cap_b, 0.30)

	if head_t >= 0.0 and (body_t < 0.0 or head_t <= body_t + 0.08):
		return {"hit": true, "headshot": true, "distance": head_t}
	if body_t >= 0.0:
		return {"hit": true, "headshot": false, "distance": body_t}
	return {"hit": false, "headshot": false, "distance": 0.0}


static var _mat_cache: Dictionary = {}


func _make_mat(albedo: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var key: String = "%s|%.2f|%.2f" % [albedo.to_html(false), roughness, metallic]
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = roughness
	mat.metallic = metallic
	_mat_cache[key] = mat
	return mat


func _ray_sphere(ray_origin: Vector3, dir: Vector3, center: Vector3, radius: float) -> float:
	var oc: Vector3 = ray_origin - center
	var b: float = oc.dot(dir)
	var c: float = oc.dot(oc) - radius * radius
	var disc: float = b * b - c
	if disc < 0.0:
		return -1.0
	var sqrt_d: float = sqrt(disc)
	var t0: float = -b - sqrt_d
	if t0 >= 0.0:
		return t0
	var t1: float = -b + sqrt_d
	return t1 if t1 >= 0.0 else -1.0


func _ray_capsule(
	ray_origin: Vector3,
	dir: Vector3,
	a: Vector3,
	b: Vector3,
	radius: float
) -> float:
	var ba: Vector3 = b - a
	var oa: Vector3 = ray_origin - a
	var baba: float = ba.dot(ba)
	var bard: float = ba.dot(dir)
	var baoa: float = ba.dot(oa)
	var rdoa: float = dir.dot(oa)
	var oaoa: float = oa.dot(oa)

	var aa: float = baba - bard * bard
	var bb: float = baba * rdoa - baoa * bard
	var cc: float = baba * oaoa - baoa * baoa - radius * radius * baba

	var best_t: float = INF
	var disc: float = bb * bb - aa * cc
	if disc >= 0.0 and absf(aa) > 0.000001:
		var t: float = (-bb - sqrt(disc)) / aa
		if t >= 0.0:
			var y: float = baoa + t * bard
			if y >= 0.0 and y <= baba:
				best_t = minf(best_t, t)

	var t_a: float = _ray_sphere(ray_origin, dir, a, radius)
	if t_a >= 0.0:
		best_t = minf(best_t, t_a)
	var t_b: float = _ray_sphere(ray_origin, dir, b, radius)
	if t_b >= 0.0:
		best_t = minf(best_t, t_b)

	return best_t if best_t < INF else -1.0
