extends Node3D
## Articulated 3D NPC guest/target with visible clothing, hats, accessories,
## comedic habit animations, death collapse, and analytic capsule/sphere hit testing.

var is_target: bool = false
var is_alive: bool = true
var pos_2d: Vector2 = Vector2.ZERO
var vel_2d: Vector2 = Vector2.ZERO
var habit_id: String = ""

var _body_pivot: Node3D = null
var _torso_pivot: Node3D = null
var _head_pivot: Node3D = null
var _hat_pivot: Node3D = null
var _left_arm_pivot: Node3D = null
var _right_arm_pivot: Node3D = null
var _left_leg_pivot: Node3D = null
var _right_leg_pivot: Node3D = null
var _umbrella_pivot: Node3D = null

var _anim_time: float = 0.0
var _habit_phase: float = 0.0
var _fall_progress: float = 0.0
var _fall_dir: float = 1.0


func setup(p_profile: Dictionary, p_is_target: bool) -> void:
	is_target = p_is_target
	is_alive = true
	_fall_progress = 0.0
	_habit_phase = randf() * TAU
	_fall_dir = -1.0 if randf() < 0.5 else 1.0

	for child: Node in get_children():
		child.queue_free()

	var coat_color: Color = p_profile.get("coat_color", Color(0.25, 0.25, 0.30)) as Color
	var skin_color: Color = p_profile.get("skin_color", Color(0.90, 0.74, 0.62)) as Color
	var hair_color: Color = p_profile.get("hair_color", Color(0.20, 0.14, 0.10)) as Color
	var hat_type: String = String(p_profile.get("hat_type", "none"))
	var hat_color: Color = p_profile.get("hat_color", Color(0.15, 0.15, 0.18)) as Color
	var accessory: String = String(p_profile.get("accessory", "none"))
	habit_id = String(p_profile.get("habit_id", ""))

	var coat_mat: StandardMaterial3D = _make_mat(coat_color, 0.72, 0.02)
	var skin_mat: StandardMaterial3D = _make_mat(skin_color, 0.78, 0.0)
	var hair_mat: StandardMaterial3D = _make_mat(hair_color, 0.85, 0.0)
	var pants_mat: StandardMaterial3D = _make_mat(coat_color.darkened(0.55), 0.82, 0.0)
	var shoe_mat: StandardMaterial3D = _make_mat(Color(0.09, 0.09, 0.10), 0.55, 0.1)
	var shirt_mat: StandardMaterial3D = _make_mat(Color(0.95, 0.95, 0.96), 0.70, 0.0)
	var eye_mat: StandardMaterial3D = _make_mat(Color(0.06, 0.06, 0.08), 0.20, 0.0)

	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	add_child(_body_pivot)

	# Legs (hip pivot at y = 0.72)
	_left_leg_pivot = _build_leg(Vector3(-0.12, 0.72, 0.0), pants_mat, shoe_mat)
	_right_leg_pivot = _build_leg(Vector3(0.12, 0.72, 0.0), pants_mat, shoe_mat)

	# Torso (waist pivot at y = 0.75)
	_torso_pivot = Node3D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position = Vector3(0.0, 0.75, 0.0)
	_body_pivot.add_child(_torso_pivot)

	_add_box(_torso_pivot, Vector3(0.0, 0.32, 0.0), Vector3(0.46, 0.64, 0.26), coat_mat)
	# White dress shirt V-front & tie detail
	_add_box(_torso_pivot, Vector3(0.0, 0.43, 0.03), Vector3(0.16, 0.34, 0.22), shirt_mat)
	_add_box(_torso_pivot, Vector3(0.0, 0.41, 0.145), Vector3(0.055, 0.26, 0.025), pants_mat)

	# Arms (shoulder pivots on torso)
	_left_arm_pivot = _build_arm(Vector3(-0.30, 0.57, 0.0), coat_mat, skin_mat)
	_right_arm_pivot = _build_arm(Vector3(0.30, 0.57, 0.0), coat_mat, skin_mat)

	# Head (neck pivot on torso at y = 0.67 -> head center at y = 0.87 -> world y = 1.62)
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 0.67, 0.0)
	_torso_pivot.add_child(_head_pivot)

	_add_sphere(_head_pivot, Vector3(0.0, 0.20, 0.0), 0.20, skin_mat)
	# Hair dome shifted slightly back
	_add_sphere(_head_pivot, Vector3(0.0, 0.24, -0.025), 0.205, hair_mat)
	# Eyes & nose facing +Z
	_add_sphere(_head_pivot, Vector3(-0.072, 0.22, 0.175), 0.027, eye_mat)
	_add_sphere(_head_pivot, Vector3(0.072, 0.22, 0.175), 0.027, eye_mat)
	_add_sphere(_head_pivot, Vector3(0.0, 0.18, 0.195), 0.032, skin_mat)

	# Hat pivot at top of head
	_hat_pivot = Node3D.new()
	_hat_pivot.name = "HatPivot"
	_hat_pivot.position = Vector3(0.0, 0.38, 0.0)
	_head_pivot.add_child(_hat_pivot)
	_build_hat(hat_type, hat_color)

	# Accessory
	_build_accessory(accessory, hair_mat)


func update_animation(delta: float, is_panicking: bool) -> void:
	if _body_pivot == null:
		return

	if not is_alive:
		_fall_progress = minf(1.0, _fall_progress + delta * 3.6)
		var eased: float = 1.0 - pow(1.0 - _fall_progress, 2.0)
		_body_pivot.rotation.x = lerpf(0.0, -PI * 0.48, eased)
		_body_pivot.rotation.z = lerpf(0.0, _fall_dir * 0.25, eased)
		_body_pivot.position.y = lerpf(0.0, 0.16, eased)
		return

	# Face movement direction smoothly (+Z forward)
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

	# Default walk arm swing & neutral poses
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
			torso_z = half_beat * 0.16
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


func _build_leg(offset: Vector3, pants_mat: StandardMaterial3D, shoe_mat: StandardMaterial3D) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.position = offset
	_body_pivot.add_child(pivot)
	_add_cylinder(pivot, Vector3(0.0, -0.32, 0.0), 0.085, 0.075, 0.64, pants_mat)
	_add_box(pivot, Vector3(0.0, -0.66, 0.035), Vector3(0.14, 0.10, 0.22), shoe_mat)
	return pivot


func _build_arm(offset: Vector3, coat_mat: StandardMaterial3D, skin_mat: StandardMaterial3D) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.position = offset
	_torso_pivot.add_child(pivot)
	_add_cylinder(pivot, Vector3(0.0, -0.24, 0.0), 0.072, 0.062, 0.48, coat_mat)
	_add_sphere(pivot, Vector3(0.0, -0.52, 0.0), 0.07, skin_mat)
	return pivot


func _build_hat(hat_type: String, hat_color: Color) -> void:
	if hat_type == "none" or hat_type == "":
		return
	var hat_mat: StandardMaterial3D = _make_mat(hat_color, 0.65, 0.05)

	if hat_type == "tophat":
		var band_mat: StandardMaterial3D = _make_mat(Color(0.84, 0.16, 0.20), 0.45, 0.1)
		_add_cylinder(_hat_pivot, Vector3(0.0, 0.02, 0.0), 0.30, 0.30, 0.04, hat_mat)
		_add_cylinder(_hat_pivot, Vector3(0.0, 0.19, 0.0), 0.19, 0.175, 0.32, hat_mat)
		_add_cylinder(_hat_pivot, Vector3(0.0, 0.07, 0.0), 0.186, 0.186, 0.05, band_mat)
	elif hat_type == "cap":
		_add_sphere(_hat_pivot, Vector3(0.0, 0.0, 0.0), 0.21, hat_mat)
		_add_box(_hat_pivot, Vector3(0.0, -0.02, 0.18), Vector3(0.26, 0.035, 0.22), hat_mat)
	elif hat_type == "beret":
		var beret: MeshInstance3D = _add_cylinder(_hat_pivot, Vector3(0.02, 0.03, 0.0), 0.26, 0.24, 0.09, hat_mat)
		beret.rotation.z = -0.26
		beret.rotation.x = -0.08
		_add_cylinder(_hat_pivot, Vector3(0.04, 0.09, 0.0), 0.02, 0.02, 0.05, hat_mat)
	elif hat_type == "fedora":
		var band_mat: StandardMaterial3D = _make_mat(hat_color.darkened(0.60), 0.60, 0.0)
		_add_cylinder(_hat_pivot, Vector3(0.0, 0.02, 0.0), 0.32, 0.32, 0.035, hat_mat)
		_add_cylinder(_hat_pivot, Vector3(0.0, 0.13, 0.0), 0.145, 0.195, 0.20, hat_mat)
		_add_cylinder(_hat_pivot, Vector3(0.0, 0.055, 0.0), 0.198, 0.198, 0.04, band_mat)


func _build_accessory(accessory: String, hair_mat: StandardMaterial3D) -> void:
	if accessory == "phone":
		var body_mat: StandardMaterial3D = _make_mat(Color(0.10, 0.10, 0.12), 0.35, 0.4)
		var screen_mat: StandardMaterial3D = _make_mat(Color(0.55, 0.92, 1.0), 0.15, 0.0)
		screen_mat.emission_enabled = true
		screen_mat.emission = Color(0.45, 0.88, 1.0)
		screen_mat.emission_energy_multiplier = 2.2
		_add_box(_right_arm_pivot, Vector3(0.0, -0.54, 0.09), Vector3(0.10, 0.18, 0.03), body_mat)
		_add_box(_right_arm_pivot, Vector3(0.0, -0.54, 0.106), Vector3(0.085, 0.15, 0.01), screen_mat)
	elif accessory == "briefcase":
		var gold_mat: StandardMaterial3D = _make_mat(Color(0.95, 0.78, 0.20), 0.22, 0.85)
		var trim_mat: StandardMaterial3D = _make_mat(Color(0.32, 0.20, 0.08), 0.50, 0.2)
		_add_box(_right_arm_pivot, Vector3(0.05, -0.68, 0.0), Vector3(0.11, 0.28, 0.40), gold_mat)
		_add_box(_right_arm_pivot, Vector3(0.05, -0.53, 0.0), Vector3(0.05, 0.06, 0.14), trim_mat)
	elif accessory == "umbrella":
		var pole_mat: StandardMaterial3D = _make_mat(Color(0.22, 0.16, 0.12), 0.50, 0.2)
		var canopy_mat: StandardMaterial3D = _make_mat(Color(0.95, 0.30, 0.58), 0.55, 0.0)
		var tip_mat: StandardMaterial3D = _make_mat(Color(0.96, 0.84, 0.30), 0.30, 0.7)
		_umbrella_pivot = Node3D.new()
		_umbrella_pivot.position = Vector3(0.0, -0.52, 0.06)
		_right_arm_pivot.add_child(_umbrella_pivot)
		_add_cylinder(_umbrella_pivot, Vector3(0.0, 0.42, 0.0), 0.02, 0.02, 1.05, pole_mat)
		_add_cylinder(_umbrella_pivot, Vector3(0.0, 0.84, 0.0), 0.05, 0.74, 0.26, canopy_mat)
		_add_sphere(_umbrella_pivot, Vector3(0.0, 1.00, 0.0), 0.05, tip_mat)
	elif accessory == "glasses":
		var shade_mat: StandardMaterial3D = _make_mat(Color(0.04, 0.04, 0.06), 0.12, 0.5)
		_add_box(_head_pivot, Vector3(-0.075, 0.22, 0.195), Vector3(0.11, 0.065, 0.03), shade_mat)
		_add_box(_head_pivot, Vector3(0.075, 0.22, 0.195), Vector3(0.11, 0.065, 0.03), shade_mat)
		_add_box(_head_pivot, Vector3(0.0, 0.225, 0.195), Vector3(0.06, 0.025, 0.025), shade_mat)
	elif accessory == "mustache":
		var stache_l: MeshInstance3D = _add_cylinder(_head_pivot, Vector3(-0.055, 0.135, 0.195), 0.026, 0.042, 0.13, hair_mat)
		stache_l.rotation.z = 1.28
		var stache_r: MeshInstance3D = _add_cylinder(_head_pivot, Vector3(0.055, 0.135, 0.195), 0.026, 0.042, 0.13, hair_mat)
		stache_r.rotation.z = -1.28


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
	if t1 >= 0.0:
		return 0.0
	return -1.0


func _ray_capsule(
	ray_origin: Vector3,
	dir: Vector3,
	cap_a: Vector3,
	cap_b: Vector3,
	radius: float
) -> float:
	var ab: Vector3 = cap_b - cap_a
	var len_ab: float = ab.length()
	if len_ab <= 0.0001:
		return _ray_sphere(ray_origin, dir, cap_a, radius)

	var u: Vector3 = ab / len_ab
	var w0: Vector3 = ray_origin - cap_a
	var d_perp: Vector3 = dir - u * dir.dot(u)
	var w_perp: Vector3 = w0 - u * w0.dot(u)

	var best_t: float = -1.0
	var a_q: float = d_perp.dot(d_perp)
	if a_q > 0.000001:
		var b_q: float = w_perp.dot(d_perp)
		var c_q: float = w_perp.dot(w_perp) - radius * radius
		var disc: float = b_q * b_q - a_q * c_q
		if disc >= 0.0:
			var t_cyl: float = (-b_q - sqrt(disc)) / a_q
			if t_cyl >= 0.0:
				var proj: float = (w0 + dir * t_cyl).dot(u)
				if proj >= 0.0 and proj <= len_ab:
					best_t = t_cyl

	var ta: float = _ray_sphere(ray_origin, dir, cap_a, radius)
	if ta >= 0.0 and (best_t < 0.0 or ta < best_t):
		best_t = ta
	var tb: float = _ray_sphere(ray_origin, dir, cap_b, radius)
	if tb >= 0.0 and (best_t < 0.0 or tb < best_t):
		best_t = tb

	return best_t


func _make_mat(albedo: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	parent.add_child(inst)
	return inst


func _add_cylinder(
	parent: Node3D,
	pos: Vector3,
	top_radius: float,
	bottom_radius: float,
	height: float,
	mat: StandardMaterial3D
) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 12
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	parent.add_child(inst)
	return inst


func _add_sphere(parent: Node3D, pos: Vector3, radius: float, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	parent.add_child(inst)
	return inst
