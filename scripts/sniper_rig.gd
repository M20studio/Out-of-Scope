extends Node3D
## Логика снайперской камеры (ноды ScopeCamera и ScopeInsects3D живут физически в scenes/sniper_rig.tscn).

const CAMERA_POS: Vector3 = Vector3(0.0, 29.0, 52.0)
const LOOK_TARGET: Vector3 = Vector3(0.0, 1.5, -2.0)

const FOV_MIN: float = 4.0
const FOV_MAX: float = 18.0
const FOV_DEFAULT: float = 11.0
const ZOOM_STEP: float = 1.5

const BASE_SENS_DEG_PER_PX: float = 0.065
const YAW_LIMIT_OFFSET: float = 38.0
const PITCH_MIN_DEG: float = -48.0
const PITCH_MAX_DEG: float = 4.0

var extra_tremor: float = 0.0
var breath_stamina: float = 1.0
var is_holding_breath: bool = false
## Shot-Lock: пока удерживается Space (задержка дыхания), прицел не дёргается мышью.
var shot_lock: bool = false

@onready var _camera: Camera3D = $ScopeCamera
@onready var _insect_root: Node3D = $ScopeCamera/ScopeInsects3D
@onready var _fly_node: Node3D = $ScopeCamera/ScopeInsects3D/Fly
@onready var _bee_node: Node3D = $ScopeCamera/ScopeInsects3D/Bee
@onready var _mosquito_node: Node3D = $ScopeCamera/ScopeInsects3D/Mosquito

var _insect_wings: Array[Node3D] = []
var _active: bool = false

var _base_yaw_deg: float = 0.0
var _base_pitch_deg: float = -27.0
var _aim_yaw_deg: float = 0.0
var _aim_pitch_deg: float = -27.0

var _target_fov: float = FOV_DEFAULT
var _kick_deg: Vector2 = Vector2.ZERO

var _breath_phase: float = 0.0
var _tremor_time: float = 0.0
var _jerk_offset: Vector2 = Vector2.ZERO
var _jerk_target: Vector2 = Vector2.ZERO
var _jerk_timer: float = 0.0

var _panic_attack_timer: float = 0.0
var _exhale_penalty_timer: float = 0.0
var _hiccup_timer: float = 14.0
var _fly_agitation: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var to_target: Vector3 = (LOOK_TARGET - CAMERA_POS).normalized()
	_base_yaw_deg = rad_to_deg(atan2(-to_target.x, -to_target.z))
	var horiz_len: float = sqrt(to_target.x * to_target.x + to_target.z * to_target.z)
	_base_pitch_deg = rad_to_deg(atan2(to_target.y, horiz_len))
	_aim_yaw_deg = _base_yaw_deg
	_aim_pitch_deg = _base_pitch_deg

	_collect_wings(_fly_node)
	_collect_wings(_bee_node)
	_collect_wings(_mosquito_node)
	_apply_camera_rotation(Vector2.ZERO)


func _collect_wings(insect_node: Node3D) -> void:
	if insect_node == null:
		return
	for child: Node in insect_node.get_children():
		if child is Node3D and child.name.begins_with("Wing"):
			_insect_wings.append(child as Node3D)


func set_active(enabled: bool) -> void:
	_active = enabled
	if _camera != null:
		_camera.current = enabled
	if not enabled:
		_kick_deg = Vector2.ZERO
		_fly_agitation = false
		extra_tremor = 0.0
		breath_stamina = 1.0
		is_holding_breath = false
		_exhale_penalty_timer = 0.0
		set_insect_3d("", Vector2.ZERO, 0.0)


func handle_input_event(event: InputEvent) -> void:
	if not _active or _camera == null:
		return

	if event is InputEventMouseMotion:
		if shot_lock:
			return
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		var zoom_scale: float = _camera.fov / FOV_MAX
		var sens: float = BASE_SENS_DEG_PER_PX * zoom_scale
		_aim_yaw_deg -= motion.relative.x * sens
		_aim_pitch_deg -= motion.relative.y * sens
		_aim_yaw_deg = clampf(
			_aim_yaw_deg,
			_base_yaw_deg - YAW_LIMIT_OFFSET,
			_base_yaw_deg + YAW_LIMIT_OFFSET
		)
		_aim_pitch_deg = clampf(_aim_pitch_deg, PITCH_MIN_DEG, PITCH_MAX_DEG)
	elif event is InputEventMouseButton:
		var btn: InputEventMouseButton = event as InputEventMouseButton
		if btn.pressed:
			if btn.button_index == MOUSE_BUTTON_WHEEL_UP:
				_target_fov = clampf(_target_fov - ZOOM_STEP, FOV_MIN, FOV_MAX)
			elif btn.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_target_fov = clampf(_target_fov + ZOOM_STEP, FOV_MIN, FOV_MAX)


func update_aim(delta: float, hold_breath_input: bool = false) -> void:
	if _camera == null or delta <= 0.0:
		return

	var fov_blend: float = 1.0 - exp(-14.0 * delta)
	_camera.fov = lerpf(_camera.fov, _target_fov, fov_blend)

	if _panic_attack_timer > 0.0:
		_panic_attack_timer = maxf(_panic_attack_timer - delta, 0.0)

	var gs: Node = _game_state()

	# Задержка дыхания (Space): временно стабилизирует прицел, но долго восстанавливается
	if _exhale_penalty_timer > 0.0:
		_exhale_penalty_timer = maxf(_exhale_penalty_timer - delta, 0.0)
		is_holding_breath = false
		breath_stamina = minf(1.0, breath_stamina + 0.04 * delta)
	elif hold_breath_input and breath_stamina > 0.0:
		is_holding_breath = true
		var drain_rate: float = 0.38 if (gs != null and bool(gs.call("has_trait", "heavy_breath"))) else 0.30
		breath_stamina = maxf(0.0, breath_stamina - drain_rate * delta)
		if breath_stamina <= 0.0:
			is_holding_breath = false
			_exhale_penalty_timer = 2.6
			if gs != null:
				gs.call("add_panic", 0.05)
	else:
		is_holding_breath = false
		breath_stamina = minf(1.0, breath_stamina + 0.095 * delta)

	var panic_val: float = float(gs.get("panic")) if gs != null else 0.0
	var time_left_val: float = float(gs.get("time_left")) if gs != null else 300.0
	var round_progress: float = clampf((300.0 - time_left_val) / 300.0, 0.0, 1.0)
	var has_tremor: bool = bool(gs.call("has_trait", "tremor")) if gs != null else false
	var has_coffee: bool = bool(gs.call("has_trait", "coffee")) if gs != null else false
	var has_hiccups: bool = bool(gs.call("has_trait", "hiccups")) if gs != null else false
	if has_hiccups:
		_hiccup_timer -= delta
		if _hiccup_timer <= 0.0:
			_hiccup_timer = randf_range(11.0, 17.0)
			add_kick(Vector2(randf_range(-0.15, 0.15), 1.05))

	var stability_mult: float = 1.0
	if is_holding_breath:
		stability_mult = 0.22
	elif _exhale_penalty_timer > 0.0:
		stability_mult = 1.65

	# 1. Плавное дыхание (мягкое на старте, нарастает к концу раунда и от паники)
	var attack_ratio: float = clampf(_panic_attack_timer / 5.5, 0.0, 1.0)
	var breath_hz: float = 0.22 + round_progress * 0.10 + panic_val * 0.42 + attack_ratio * 0.65
	_breath_phase = fmod(_breath_phase + delta * TAU * breath_hz, TAU * 4.0)
	var breath_amp: float = (0.10 + round_progress * 0.14 + panic_val * 0.38 + attack_ratio * 0.50) * stability_mult
	var breath_offset: Vector2 = Vector2(
		cos(_breath_phase * 0.5) * breath_amp * 0.65,
		sin(_breath_phase) * breath_amp
	)

	# 2. Резкий тремор рук / Кофеман (слабый в начале, плавно нарастает)
	var speed_mult: float = (1.35 + round_progress * 0.35) if has_coffee else 1.0
	_tremor_time += delta * speed_mult

	var tremor_amp: float = 0.015 + round_progress * 0.04
	if has_tremor:
		tremor_amp += 0.09 + round_progress * 0.28
	if has_coffee:
		tremor_amp += 0.07 + round_progress * 0.18
	tremor_amp += panic_val * 0.52
	if _fly_agitation:
		tremor_amp += 0.28
	tremor_amp += attack_ratio * 0.52
	tremor_amp += maxf(extra_tremor, 0.0) * 0.26
	tremor_amp *= stability_mult

	var wave_x: float = (
		sin(_tremor_time * TAU * 3.7) * 0.45
		+ sin(_tremor_time * TAU * 7.3 + 1.1) * 0.35
		+ cos(_tremor_time * TAU * 13.1 + 2.4) * 0.20
	)
	var wave_y: float = (
		cos(_tremor_time * TAU * 4.1 + 0.7) * 0.45
		+ sin(_tremor_time * TAU * 8.9 + 1.9) * 0.35
		+ sin(_tremor_time * TAU * 14.7 + 0.3) * 0.20
	)

	_jerk_timer -= delta
	if _jerk_timer <= 0.0:
		var jerk_intensity: float = tremor_amp * (1.35 if has_tremor else 0.65)
		_jerk_target = Vector2(
			_rng.randf_range(-jerk_intensity, jerk_intensity),
			_rng.randf_range(-jerk_intensity, jerk_intensity)
		)
		var min_interval: float = 0.05 if (has_tremor or attack_ratio > 0.0) else 0.10
		var max_interval: float = 0.14 if (has_tremor or attack_ratio > 0.0) else 0.24
		_jerk_timer = _rng.randf_range(min_interval, max_interval)

	var jerk_blend: float = 1.0 - exp(-18.0 * delta)
	_jerk_offset = _jerk_offset.lerp(_jerk_target, jerk_blend)

	var tremor_offset: Vector2 = Vector2(wave_x, wave_y) * tremor_amp + _jerk_offset

	_kick_deg *= exp(-9.5 * delta)
	if _kick_deg.length_squared() < 0.00001:
		_kick_deg = Vector2.ZERO

	_apply_camera_rotation(breath_offset + tremor_offset + _kick_deg)


func add_kick(impulse_deg: Vector2) -> void:
	_kick_deg += impulse_deg


func set_shot_lock(locked: bool) -> void:
	shot_lock = locked


func trigger_panic_attack() -> void:
	_panic_attack_timer = 5.5
	var gs: Node = _game_state()
	if gs != null:
		gs.call("add_panic", 0.32)
	_kick_deg += Vector2(
		_rng.randf_range(-1.4, 1.4),
		_rng.randf_range(0.8, 1.8)
	)


func set_fly_agitation(active: bool) -> void:
	_fly_agitation = active


func set_insect_3d(insect_id: String, norm_offset: Vector2, t: float) -> void:
	if _insect_root == null:
		return
	if insect_id == "":
		_insect_root.visible = false
		return

	_insect_root.visible = true
	if _fly_node != null:
		_fly_node.visible = (insect_id == "fly")
	if _bee_node != null:
		_bee_node.visible = (insect_id == "bee")
	if _mosquito_node != null:
		_mosquito_node.visible = (insect_id == "mosquito")

	var fov_rad: float = deg_to_rad(_camera.fov if _camera != null else FOV_DEFAULT)
	var half_h: float = tan(fov_rad * 0.5) * 0.72
	var half_w: float = half_h * 1.45
	_insect_root.position = Vector3(
		norm_offset.x * half_w,
		-norm_offset.y * half_h,
		-0.72
	)
	_insect_root.scale = Vector3.ONE * 0.48
	_insect_root.rotation = Vector3(
		0.22 + sin(t * 9.0) * 0.14,
		0.58 + cos(t * 7.0) * 0.22,
		sin(t * 14.0) * 0.16
	)
	var wing_flap: float = sin(t * 62.0) * 0.55
	for i: int in range(_insect_wings.size()):
		var w: Node3D = _insect_wings[i]
		w.rotation.z = wing_flap if (i % 2 == 0) else -wing_flap


func get_aim_ray() -> Dictionary:
	if _camera == null:
		return {"origin": global_position, "dir": Vector3.FORWARD}
	var vp: Viewport = get_viewport()
	if vp == null:
		return {
			"origin": _camera.global_position,
			"dir": -_camera.global_transform.basis.z,
		}
	var center: Vector2 = vp.get_visible_rect().size * 0.5
	return {
		"origin": _camera.project_ray_origin(center),
		"dir": _camera.project_ray_normal(center),
	}


func get_zoom_factor() -> float:
	if _camera == null:
		return clampf((FOV_MAX - FOV_DEFAULT) / (FOV_MAX - FOV_MIN), 0.0, 1.0)
	return clampf((FOV_MAX - _camera.fov) / (FOV_MAX - FOV_MIN), 0.0, 1.0)


func _apply_camera_rotation(offset_deg: Vector2) -> void:
	if _camera == null:
		return
	var yaw_rad: float = deg_to_rad(_aim_yaw_deg + offset_deg.x)
	var pitch_rad: float = deg_to_rad(clampf(_aim_pitch_deg + offset_deg.y, -75.0, 25.0))
	_camera.rotation = Vector3(pitch_rad, yaw_rad, 0.0)


func _game_state() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/GameState")
