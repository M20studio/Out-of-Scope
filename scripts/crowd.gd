extends Node3D
## Manages crowd spawning (1 Target, 5 Lookalikes, 6 Waiters, varied guests),
## O(n) spatial hash grid boids simulation, panic scattering, and NPC hit raycasts.

const NPCScene = preload("res://scenes/npc.tscn")
const NPCScript = preload("res://scripts/npc.gd")

const ARENA_CLAMP: float = 19.0
const ARENA_Z_MIN: float = -13.8
const CELL_SIZE: float = 2.5
const SEP_RADIUS: float = 1.40
const NEIGHBOR_RADIUS: float = 2.60

const COAT_PALETTE: Array[Color] = [
	Color(0.84, 0.14, 0.20),
	Color(0.95, 0.86, 0.12),
	Color(0.14, 0.36, 0.88),
	Color(0.12, 0.66, 0.30),
	Color(0.58, 0.18, 0.78),
	Color(0.94, 0.94, 0.96),
]

const GUEST_EXTRA_COATS: Array[Color] = [
	Color(0.28, 0.30, 0.36),
	Color(0.42, 0.28, 0.20),
]

const HAT_DEFS: Array[Dictionary] = [
	{"type": "tophat", "color": Color(0.14, 0.14, 0.18)},
	{"type": "cap", "color": Color(0.88, 0.20, 0.18)},
	{"type": "beret", "color": Color(0.20, 0.42, 0.82)},
	{"type": "fedora", "color": Color(0.62, 0.44, 0.24)},
]

const HABIT_DEFS: Array[Dictionary] = [
	{"id": "checks_phone", "accessory": "phone"},
	{"id": "waves_hands", "accessory": "briefcase"},
	{"id": "umbrella", "accessory": "umbrella"},
	{"id": "dances", "accessory": "glasses"},
	{"id": "spins_hat", "accessory": "mustache"},
]

const SKIN_TONES: Array[Color] = [
	Color(0.95, 0.80, 0.68),
	Color(0.86, 0.67, 0.52),
	Color(0.66, 0.45, 0.32),
]

const HAIR_TONES: Array[Color] = [
	Color(0.15, 0.10, 0.08),
	Color(0.45, 0.28, 0.14),
	Color(0.82, 0.72, 0.35),
	Color(0.75, 0.25, 0.12),
]

var _npcs: Array[NPCScript] = []
var _target_npc: NPCScript = null
var _obstacles: Array[Dictionary] = []
var _poi_list: Array[Vector2] = []

var _goal_positions: Array[Vector2] = []
var _goal_timers: Array[float] = []
var _wait_timers: Array[float] = []
var _walk_speeds: Array[float] = []
var _panic_dirs: Array[Vector2] = []
var _panic_step_timers: Array[float] = []
var _panic_speeds: Array[float] = []

var _grid: Dictionary = {}
var _panic_timer: float = 0.0
var _panic_origin: Vector2 = Vector2.ZERO
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Хореография глобальных событий уровня («Особняк»).
var _choreo_mode: String = ""
var _choreo_center: Vector2 = Vector2.ZERO
var _choreo_radius: float = 3.0
var _choreo_pose: String = ""
var _choreo_no_separation: bool = false
var _choreo_clock: float = 0.0


func _ready() -> void:
	_rng.randomize()


func spawn_crowd(
	target_profile: Dictionary,
	count: int,
	obstacles: Array[Dictionary],
	poi_list: Array[Vector3]
) -> void:
	for child: Node in get_children():
		child.queue_free()

	_npcs.clear()
	_target_npc = null
	_obstacles = obstacles.duplicate(true)
	_poi_list.clear()
	for p: Vector3 in poi_list:
		_poi_list.append(Vector2(p.x, p.z))
	if _poi_list.is_empty():
		_poi_list.append(Vector2.ZERO)

	_goal_positions.clear()
	_goal_timers.clear()
	_wait_timers.clear()
	_walk_speeds.clear()
	_panic_dirs.clear()
	_panic_step_timers.clear()
	_panic_speeds.clear()
	_panic_timer = 0.0

	_choreo_mode = ""
	_choreo_pose = ""
	_choreo_no_separation = false
	_choreo_clock = 0.0

	var total: int = maxi(count, 12)
	var placed_positions: Array[Vector2] = []

	# 1. Exact Target
	_spawn_single_npc(target_profile, true, placed_positions)

	# 2. 5 Lookalikes sharing 1-2 traits for visual noise
	for l_idx: int in range(5):
		var look_profile: Dictionary = _make_lookalike_profile(target_profile, l_idx)
		_spawn_single_npc(look_profile, false, placed_positions)

	# 3. 6 Matching Tuxedo Waiters
	for _w_idx: int in range(6):
		var waiter_profile: Dictionary = _make_waiter_profile()
		_spawn_single_npc(waiter_profile, false, placed_positions)

	# 4. Remaining varied guests
	var guest_count: int = total - 12
	for _g_idx: int in range(guest_count):
		var guest_profile: Dictionary = _make_guest_profile(target_profile)
		_spawn_single_npc(guest_profile, false, placed_positions)


func update_crowd(delta: float) -> void:
	if delta <= 0.0 or _npcs.is_empty():
		return

	var dt: float = minf(delta, 0.05)
	_panic_timer = maxf(0.0, _panic_timer - dt)
	var panicking: bool = _panic_timer > 0.0
	_choreo_clock += dt

	_rebuild_spatial_grid()

	var n: int = _npcs.size()
	for i: int in range(n):
		var npc: NPCScript = _npcs[i]
		if not is_instance_valid(npc):
			continue
		if not npc.is_alive:
			npc.update_animation(dt, panicking)
			continue

		var pos: Vector2 = npc.pos_2d
		var vel: Vector2 = npc.vel_2d

		var sep: Vector2 = Vector2.ZERO
		var align: Vector2 = Vector2.ZERO
		var coh: Vector2 = Vector2.ZERO
		var neighbor_count: int = 0

		var cell: Vector2i = _pos_to_cell(pos)
		for cx: int in range(-1, 2):
			for cy: int in range(-1, 2):
				var key: Vector2i = Vector2i(cell.x + cx, cell.y + cy)
				if not _grid.has(key):
					continue
				var bucket: Array = _grid[key] as Array
				for idx_var: Variant in bucket:
					var j: int = int(idx_var)
					if j == i:
						continue
					var other: NPCScript = _npcs[j]
					var diff: Vector2 = pos - other.pos_2d
					var d2: float = diff.length_squared()
					if d2 > NEIGHBOR_RADIUS * NEIGHBOR_RADIUS or d2 < 0.00001:
						continue
					var d: float = sqrt(d2)
					if d < SEP_RADIUS:
						sep += (diff / d) * ((SEP_RADIUS - d) / SEP_RADIUS)
					align += other.vel_2d
					coh += other.pos_2d
					neighbor_count += 1

		var boid_force: Vector2 = sep * 5.2
		if _choreo_no_separation:
			boid_force = Vector2.ZERO
		if neighbor_count > 0:
			var inv_n: float = 1.0 / float(neighbor_count)
			align *= inv_n
			coh = (coh * inv_n) - pos
			if not panicking:
				boid_force += (align - vel) * 0.45
				boid_force += coh * 0.30

		var desired_vel: Vector2 = Vector2.ZERO
		if _choreo_mode != "":
			desired_vel = _choreo_desired_velocity(i, pos)
		elif panicking:
			_panic_step_timers[i] -= dt
			if _panic_step_timers[i] <= 0.0:
				_panic_step_timers[i] = _rng.randf_range(0.75, 1.65)
				var angle: float = _rng.randf_range(0.0, TAU)
				_panic_dirs[i] = Vector2(cos(angle), sin(angle))

			var flee_vec: Vector2 = Vector2.ZERO
			var from_shot: Vector2 = pos - _panic_origin
			var shot_dist: float = from_shot.length()
			if shot_dist < 16.0 and shot_dist > 0.01:
				flee_vec = (from_shot / shot_dist) * (1.8 * (1.0 - shot_dist / 16.0))

			var panic_heading: Vector2 = (_panic_dirs[i] + flee_vec).normalized()
			desired_vel = panic_heading * _panic_speeds[i]
		else:
			if _wait_timers[i] > 0.0:
				_wait_timers[i] -= dt
				desired_vel = Vector2.ZERO
			else:
				_goal_timers[i] -= dt
				var to_goal: Vector2 = _goal_positions[i] - pos
				var dist_goal: float = to_goal.length()
				if dist_goal < 1.35 or _goal_timers[i] <= 0.0:
					_wait_timers[i] = _rng.randf_range(0.8, 2.4)
					_goal_positions[i] = _pick_poi_goal()
					_goal_timers[i] = _rng.randf_range(6.0, 12.0)
				else:
					desired_vel = (to_goal / dist_goal) * _walk_speeds[i]

		# World physics obstacle avoidance (detects any StaticBody3D / InteractiveProp on layers 1|2)
		var world_steer: Vector2 = _steer_around_world(pos, desired_vel)

		# Obstacle avoidance steering (manual fallback list)
		var obs_force: Vector2 = Vector2.ZERO
		for obs: Dictionary in _obstacles:
			var obs_pos: Vector2 = obs["pos"] as Vector2
			var obs_rad: float = float(obs["radius"])
			var avoid_rad: float = obs_rad + 0.95
			var away: Vector2 = pos - obs_pos
			var d2_obs: float = away.length_squared()
			if d2_obs < avoid_rad * avoid_rad and d2_obs > 0.00001:
				var d_obs: float = sqrt(d2_obs)
				var strength: float = (avoid_rad - d_obs) / 0.95
				obs_force += (away / d_obs) * (strength * 8.5)

		# Soft arena border push
		var border_force: Vector2 = Vector2.ZERO
		var soft_edge: float = ARENA_CLAMP - 1.4
		if pos.x > soft_edge:
			border_force.x -= (pos.x - soft_edge) * 5.0
		elif pos.x < -soft_edge:
			border_force.x += (-soft_edge - pos.x) * 5.0
		if pos.y > soft_edge:
			border_force.y -= (pos.y - soft_edge) * 5.0
		if pos.y < ARENA_Z_MIN + 1.4:
			border_force.y += (ARENA_Z_MIN + 1.4 - pos.y) * 5.0

		var target_vel: Vector2 = desired_vel + boid_force + obs_force + world_steer + border_force
		var max_speed: float = _panic_speeds[i] if panicking else _walk_speeds[i]
		if _choreo_mode != "":
			max_speed = 2.1 if _choreo_mode == "toast_ring" else 3.8
		if target_vel.length() > max_speed:
			target_vel = target_vel.normalized() * max_speed

		var accel: float = 9.0 if panicking else 4.5
		vel = vel.lerp(target_vel, clampf(dt * accel, 0.0, 1.0))
		var next_pos: Vector2 = _resolve_world_step(pos, vel * dt)
		if next_pos.distance_squared_to(pos + vel * dt) > 0.0001:
			vel *= 0.45
		pos = next_pos

		# Hard obstacle push-out so NPCs never clip inside props
		for obs: Dictionary in _obstacles:
			var obs_pos: Vector2 = obs["pos"] as Vector2
			var min_dist: float = float(obs["radius"]) + 0.42
			var away: Vector2 = pos - obs_pos
			var d_obs: float = away.length()
			if d_obs < min_dist:
				var normal: Vector2 = Vector2.RIGHT if d_obs < 0.001 else (away / d_obs)
				pos = obs_pos + normal * min_dist
				var inward: float = vel.dot(normal)
				if inward < 0.0:
					vel -= normal * inward

		# Hard square clamping [-19.5, 19.5]
		if pos.x < -ARENA_CLAMP:
			pos.x = -ARENA_CLAMP
			vel.x = absf(vel.x) * 0.5
		elif pos.x > ARENA_CLAMP:
			pos.x = ARENA_CLAMP
			vel.x = -absf(vel.x) * 0.5
		if pos.y < ARENA_Z_MIN:
			pos.y = ARENA_Z_MIN
			vel.y = absf(vel.y) * 0.5
		elif pos.y > ARENA_CLAMP:
			pos.y = ARENA_CLAMP
			vel.y = -absf(vel.y) * 0.5

		npc.pos_2d = pos
		npc.vel_2d = vel
		npc.position = Vector3(pos.x, 0.0, pos.y)
		npc.update_animation(dt, panicking)


func trigger_panic(shot_pos: Vector3, duration: float = 12.5) -> void:
	_panic_origin = Vector2(shot_pos.x, shot_pos.z)
	_panic_timer = maxf(duration, 0.5)

	for i: int in range(_npcs.size()):
		var npc: NPCScript = _npcs[i]
		if not is_instance_valid(npc) or not npc.is_alive:
			continue
		_wait_timers[i] = 0.0
		_panic_step_timers[i] = _rng.randf_range(0.5, 1.4)
		var away: Vector2 = npc.pos_2d - _panic_origin
		var base_angle: float = _rng.randf_range(0.0, TAU) if away.length_squared() < 0.05 else away.angle()
		var scatter_angle: float = base_angle + _rng.randf_range(-0.95, 0.95)
		var burst_dir: Vector2 = Vector2(cos(scatter_angle), sin(scatter_angle))
		_panic_dirs[i] = burst_dir
		npc.vel_2d = burst_dir * _panic_speeds[i]


func is_panicking() -> bool:
	return _panic_timer > 0.0


## Запуск хореографии глобального события: "toast_ring", "shelter" или "dance".
func begin_choreo(mode: String, center: Vector2, radius: float, pose: String, no_separation: bool = false) -> void:
	_choreo_mode = mode
	_choreo_center = center
	_choreo_radius = maxf(radius, 1.0)
	_choreo_pose = pose
	_choreo_no_separation = no_separation
	_choreo_clock = 0.0
	_panic_timer = 0.0
	for npc: NPCScript in _npcs:
		if is_instance_valid(npc) and npc.is_alive:
			npc.set_choreo_pose(pose)


func end_choreo() -> void:
	_choreo_mode = ""
	_choreo_pose = ""
	_choreo_no_separation = false
	for npc: NPCScript in _npcs:
		if is_instance_valid(npc):
			npc.set_choreo_pose("")
	for i: int in range(_goal_positions.size()):
		_goal_positions[i] = _pick_poi_goal()
		_wait_timers[i] = _rng.randf_range(0.2, 1.0)


func is_choreo_active() -> bool:
	return _choreo_mode != ""


func get_choreo_mode() -> String:
	return _choreo_mode


func _choreo_desired_velocity(i: int, pos: Vector2) -> Vector2:
	var n: int = maxi(_npcs.size(), 1)
	var slot_t: float = float(i) / float(n)
	var target: Vector2 = _choreo_center
	match _choreo_mode:
		"toast_ring":
			# Плотное кольцо у входа: слоты почти на одной окружности, NPC перекрывают друг друга.
			var ang: float = slot_t * TAU + _choreo_clock * 0.15
			var r: float = _choreo_radius * (0.82 + 0.30 * float((i * 7) % 5) / 4.0)
			target = _choreo_center + Vector2(cos(ang), sin(ang)) * r
		"shelter":
			# Кучно под навесом: внутреннее кольцо + внешнее.
			var ang2: float = slot_t * TAU
			var r2: float = _choreo_radius * (0.55 + 0.45 * float((i * 3) % 4) / 3.0)
			target = _choreo_center + Vector2(cos(ang2), sin(ang2)) * r2
		"dance":
			var ang3: float = slot_t * TAU
			target = _choreo_center + Vector2(cos(ang3), sin(ang3)) * _choreo_radius
		_:
			return Vector2.ZERO
	var to_target: Vector2 = target - pos
	if to_target.length_squared() < 0.04:
		return Vector2.ZERO
	var speed: float = 2.1 if _choreo_mode == "toast_ring" else 3.8
	return to_target.normalized() * speed


func trigger_scatter(origin: Vector3, radius: float, duration: float = 6.0) -> int:
	var origin_2d: Vector2 = Vector2(origin.x, origin.z)
	var r2: float = radius * radius
	var affected: int = 0
	for i: int in range(_npcs.size()):
		var npc: NPCScript = _npcs[i]
		if not is_instance_valid(npc) or not npc.is_alive:
			continue
		if npc.pos_2d.distance_squared_to(origin_2d) <= r2:
			var away: Vector2 = npc.pos_2d - origin_2d
			var dir: Vector2 = Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU)) if away.length_squared() < 0.05 else away.normalized()
			var target_2d: Vector2 = npc.pos_2d + dir * maxf(radius, 6.0)
			target_2d.x = clampf(target_2d.x, -ARENA_CLAMP + 1.5, ARENA_CLAMP - 1.5)
			target_2d.y = clampf(target_2d.y, ARENA_Z_MIN + 1.5, ARENA_CLAMP - 1.5)
			_wait_timers[i] = 0.0
			_goal_positions[i] = target_2d
			_goal_timers[i] = maxf(duration, 1.0)
			npc.vel_2d = dir * _panic_speeds[i]
			affected += 1
	return affected


func trigger_lure(origin: Vector3, radius: float, duration: float = 6.0) -> int:
	var origin_2d: Vector2 = Vector2(origin.x, origin.z)
	var r2: float = radius * radius
	var affected: int = 0
	for i: int in range(_npcs.size()):
		var npc: NPCScript = _npcs[i]
		if not is_instance_valid(npc) or not npc.is_alive:
			continue
		if npc.pos_2d.distance_squared_to(origin_2d) <= r2:
			var ang: float = _rng.randf_range(0.0, TAU)
			var offset: Vector2 = Vector2(cos(ang), sin(ang)) * _rng.randf_range(1.2, 3.0)
			var goal: Vector2 = origin_2d + offset
			goal.x = clampf(goal.x, -ARENA_CLAMP + 1.5, ARENA_CLAMP - 1.5)
			goal.y = clampf(goal.y, ARENA_Z_MIN + 1.5, ARENA_CLAMP - 1.5)
			_wait_timers[i] = 0.0
			_goal_positions[i] = goal
			_goal_timers[i] = maxf(duration, 1.0)
			affected += 1
	return affected


func get_target_position() -> Vector3:
	if is_instance_valid(_target_npc):
		return _target_npc.global_position if _target_npc.is_inside_tree() else _target_npc.position
	return Vector3.ZERO


func reassign_target(new_target_dict: Dictionary) -> void:
	var old_target: NPCScript = _target_npc
	var candidates: Array[NPCScript] = []
	for npc: NPCScript in _npcs:
		if not is_instance_valid(npc) or not npc.is_alive:
			continue
		if npc != old_target:
			candidates.append(npc)

	if is_instance_valid(old_target):
		old_target.is_target = false
		if old_target.is_alive:
			old_target.setup(_make_guest_profile(new_target_dict), false)

	if candidates.is_empty():
		if is_instance_valid(old_target) and old_target.is_alive:
			old_target.setup(new_target_dict, true)
			_target_npc = old_target
		else:
			_target_npc = null
		return

	var picked: NPCScript = candidates[_rng.randi_range(0, candidates.size() - 1)]
	picked.setup(new_target_dict, true)
	_target_npc = picked


func get_tracker_cluster(count: int = 10) -> Dictionary:
	if not is_instance_valid(_target_npc) or not _target_npc.is_alive:
		return {"center": Vector3.ZERO, "radius": 6.0}

	var t_pos: Vector2 = _target_npc.pos_2d
	var candidates: Array[Dictionary] = []
	for npc: NPCScript in _npcs:
		if not is_instance_valid(npc) or not npc.is_alive:
			continue
		candidates.append({
			"pos": npc.pos_2d,
			"dist_sq": npc.pos_2d.distance_squared_to(t_pos),
		})

	if candidates.is_empty():
		return {"center": get_target_position(), "radius": 6.0}

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["dist_sq"]) < float(b["dist_sq"])
	)

	var take: int = mini(maxi(count, 1), candidates.size())
	var sum_pos: Vector2 = Vector2.ZERO
	for i: int in range(take):
		sum_pos += candidates[i]["pos"] as Vector2
	var center_2d: Vector2 = sum_pos / float(take)

	var max_r: float = 0.0
	for i: int in range(take):
		var d: float = (candidates[i]["pos"] as Vector2).distance_to(center_2d)
		if d > max_r:
			max_r = d

	return {
		"center": Vector3(center_2d.x, 0.0, center_2d.y),
		"radius": maxf(max_r + 1.5, 4.5),
	}


func raycast_npcs(ray_origin: Vector3, ray_dir: Vector3, max_dist: float) -> Dictionary:
	if ray_dir.length_squared() <= 0.000001 or max_dist <= 0.0:
		return {
			"hit": false,
			"npc": null,
			"is_target": false,
			"headshot": false,
			"hit_pos": ray_origin,
		}

	var dir: Vector3 = ray_dir.normalized()
	var best_dist: float = max_dist
	var best_npc: NPCScript = null
	var best_headshot: bool = false

	for npc: NPCScript in _npcs:
		if not is_instance_valid(npc) or not npc.is_alive:
			continue
		var res: Dictionary = npc.test_ray_hit(ray_origin, dir)
		if bool(res.get("hit", false)):
			var d: float = float(res.get("distance", max_dist + 1.0))
			if d <= best_dist:
				best_dist = d
				best_npc = npc
				best_headshot = bool(res.get("headshot", false))

	if best_npc != null:
		return {
			"hit": true,
			"npc": best_npc,
			"is_target": best_npc.is_target,
			"headshot": best_headshot,
			"hit_pos": ray_origin + dir * best_dist,
		}

	return {
		"hit": false,
		"npc": null,
		"is_target": false,
		"headshot": false,
		"hit_pos": ray_origin + dir * max_dist,
	}


func _spawn_single_npc(
	profile: Dictionary,
	is_target_flag: bool,
	placed_positions: Array[Vector2]
) -> void:
	var npc: NPCScript = NPCScene.instantiate() as NPCScript
	add_child(npc)
	npc.setup(profile, is_target_flag)

	var spawn_pos: Vector2 = _find_spawn_pos(placed_positions)
	placed_positions.append(spawn_pos)

	npc.pos_2d = spawn_pos
	var init_angle: float = _rng.randf_range(0.0, TAU)
	var init_speed: float = _rng.randf_range(1.5, 2.2)
	npc.vel_2d = Vector2(cos(init_angle), sin(init_angle)) * 0.4
	npc.position = Vector3(spawn_pos.x, 0.0, spawn_pos.y)
	npc.rotation.y = init_angle

	_npcs.append(npc)
	if is_target_flag:
		_target_npc = npc

	_goal_positions.append(_pick_poi_goal())
	_goal_timers.append(_rng.randf_range(3.0, 9.0))
	_wait_timers.append(_rng.randf_range(0.0, 1.5))
	_walk_speeds.append(init_speed)
	_panic_dirs.append(Vector2(cos(init_angle), sin(init_angle)))
	_panic_step_timers.append(_rng.randf_range(0.6, 1.4))
	_panic_speeds.append(_rng.randf_range(4.8, 6.2))


func _find_spawn_pos(placed: Array[Vector2]) -> Vector2:
	for _attempt: int in range(60):
		var candidate: Vector2 = Vector2(
			_rng.randf_range(-18.0, 18.0),
			_rng.randf_range(-14.0, 18.0)
		)
		if not _is_clear_of_obstacles(candidate, 0.70):
			continue
		var crowded: bool = false
		for p: Vector2 in placed:
			if candidate.distance_squared_to(p) < 1.0:
				crowded = true
				break
		if not crowded:
			return candidate
	return _pick_poi_goal()


func _pick_poi_goal() -> Vector2:
	var base: Vector2 = _poi_list[_rng.randi_range(0, _poi_list.size() - 1)]
	for _attempt: int in range(12):
		var offset: Vector2 = Vector2(
			_rng.randf_range(-2.6, 2.6),
			_rng.randf_range(-2.6, 2.6)
		)
		var cand: Vector2 = Vector2(
			clampf(base.x + offset.x, -18.5, 18.5),
			clampf(base.y + offset.y, -14.2, 18.5)
		)
		if _is_clear_of_obstacles(cand, 0.65):
			return cand
	return base


func _is_clear_of_obstacles(pos: Vector2, margin: float) -> bool:
	for obs: Dictionary in _obstacles:
		var obs_pos: Vector2 = obs["pos"] as Vector2
		var min_r: float = float(obs["radius"]) + margin
		if pos.distance_squared_to(obs_pos) < min_r * min_r:
			return false
	return true


func _rebuild_spatial_grid() -> void:
	_grid.clear()
	for i: int in range(_npcs.size()):
		var npc: NPCScript = _npcs[i]
		if not is_instance_valid(npc) or not npc.is_alive:
			continue
		var cell: Vector2i = _pos_to_cell(npc.pos_2d)
		if not _grid.has(cell):
			_grid[cell] = [i]
		else:
			var bucket: Array = _grid[cell] as Array
			bucket.append(i)


func _pos_to_cell(pos: Vector2) -> Vector2i:
	return Vector2i(int(floorf(pos.x / CELL_SIZE)), int(floorf(pos.y / CELL_SIZE)))


func _make_lookalike_profile(target: Dictionary, idx: int) -> Dictionary:
	var target_coat: Color = target.get("coat_color", COAT_PALETTE[0]) as Color
	var target_hat_type: String = String(target.get("hat_type", "tophat"))
	var target_hat_color: Color = target.get("hat_color", Color.BLACK) as Color
	var target_acc: String = String(target.get("accessory", "none"))
	var target_habit: String = String(target.get("habit_id", ""))

	var other_coat: Color = _pick_different_coat(target_coat)
	var other_hat: Dictionary = _pick_different_hat(target_hat_type)
	var other_habit: Dictionary = _pick_different_habit(target_habit)

	var coat: Color = other_coat
	var hat_type: String = String(other_hat["type"])
	var hat_color: Color = other_hat["color"] as Color
	var acc: String = String(other_habit["accessory"])
	var habit: String = String(other_habit["id"])

	# Share 1 trait only depending on lookalike slot so target remains clearly distinct
	if idx == 0:
		coat = target_coat
	elif idx == 1:
		coat = target_coat
	elif idx == 2:
		hat_type = target_hat_type
		hat_color = target_hat_color
	elif idx == 3:
		hat_type = target_hat_type
		hat_color = target_hat_color
	else:
		acc = target_acc
		habit = target_habit

	var umb_col: Color = _random_umbrella_color()
	if habit == target_habit and target.has("umbrella_color"):
		umb_col = target.get("umbrella_color") as Color

	return {
		"coat_color": coat,
		"hat_type": hat_type,
		"hat_color": hat_color,
		"accessory": acc,
		"habit_id": habit,
		"umbrella_color": umb_col,
		"skin_color": SKIN_TONES[_rng.randi_range(0, SKIN_TONES.size() - 1)],
		"hair_color": HAIR_TONES[_rng.randi_range(0, HAIR_TONES.size() - 1)],
	}


func _make_waiter_profile() -> Dictionary:
	return {
		"coat_color": Color(0.11, 0.11, 0.14),
		"hat_type": "none",
		"hat_color": Color(0.11, 0.11, 0.14),
		"accessory": "none",
		"habit_id": "",
		"skin_color": SKIN_TONES[_rng.randi_range(0, SKIN_TONES.size() - 1)],
		"hair_color": HAIR_TONES[_rng.randi_range(0, HAIR_TONES.size() - 1)],
	}


func _make_guest_profile(target: Dictionary) -> Dictionary:
	var target_coat: Color = target.get("coat_color", COAT_PALETTE[0]) as Color
	var target_hat_type: String = String(target.get("hat_type", ""))
	var target_habit: String = String(target.get("habit_id", ""))

	var all_coats: Array[Color] = []
	for c: Color in COAT_PALETTE:
		if not c.is_equal_approx(target_coat):
			all_coats.append(c)
	all_coats.append_array(GUEST_EXTRA_COATS)
	var coat: Color = all_coats[_rng.randi_range(0, all_coats.size() - 1)]

	var hat_type: String = "none"
	var hat_color: Color = Color(0.2, 0.2, 0.2)
	if _rng.randf() < 0.72:
		var hd: Dictionary = HAT_DEFS[_rng.randi_range(0, HAT_DEFS.size() - 1)]
		hat_type = String(hd["type"])
		hat_color = hd["color"] as Color

	var acc: String = "none"
	var habit: String = ""
	if _rng.randf() < 0.65:
		var hb: Dictionary = HABIT_DEFS[_rng.randi_range(0, HABIT_DEFS.size() - 1)]
		habit = String(hb["id"])
		acc = String(hb["accessory"])

	# Guarantee no random guest accidentally matches target's full signature
	if coat.is_equal_approx(target_coat) and hat_type == target_hat_type and habit == target_habit:
		coat = _pick_different_coat(target_coat)

	var umb_col: Color = _random_umbrella_color()
	if habit == target_habit and target.has("umbrella_color"):
		umb_col = target.get("umbrella_color") as Color

	return {
		"coat_color": coat,
		"hat_type": hat_type,
		"hat_color": hat_color,
		"accessory": acc,
		"habit_id": habit,
		"umbrella_color": umb_col,
		"skin_color": SKIN_TONES[_rng.randi_range(0, SKIN_TONES.size() - 1)],
		"hair_color": HAIR_TONES[_rng.randi_range(0, HAIR_TONES.size() - 1)],
	}


func _pick_different_coat(avoid: Color) -> Color:
	var choices: Array[Color] = []
	for c: Color in COAT_PALETTE:
		if not c.is_equal_approx(avoid):
			choices.append(c)
	return choices[_rng.randi_range(0, choices.size() - 1)]


func _pick_different_hat(avoid_type: String) -> Dictionary:
	var choices: Array[Dictionary] = []
	for hd: Dictionary in HAT_DEFS:
		if String(hd["type"]) != avoid_type:
			choices.append(hd)
	return choices[_rng.randi_range(0, choices.size() - 1)]


func _pick_different_habit(avoid_id: String) -> Dictionary:
	var choices: Array[Dictionary] = []
	for hb: Dictionary in HABIT_DEFS:
		if String(hb["id"]) != avoid_id:
			choices.append(hb)
	return choices[_rng.randi_range(0, choices.size() - 1)]


func _steer_around_world(pos: Vector2, desired_vel: Vector2) -> Vector2:
	if desired_vel.length_squared() < 0.01 or not is_inside_tree():
		return Vector2.ZERO
	var world: World3D = get_world_3d()
	if world == null:
		return Vector2.ZERO
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	if space == null:
		return Vector2.ZERO

	var dir_2d: Vector2 = desired_vel.normalized()
	var origin: Vector3 = Vector3(pos.x, 0.9, pos.y)
	var center_hit: Dictionary = _ray_world_2d(space, origin, dir_2d, 1.75)
	if center_hit.is_empty():
		return Vector2.ZERO

	var left_dir: Vector2 = dir_2d.rotated(-0.62)
	var right_dir: Vector2 = dir_2d.rotated(0.62)
	var left_hit: Dictionary = _ray_world_2d(space, origin, left_dir, 1.55)
	var right_hit: Dictionary = _ray_world_2d(space, origin, right_dir, 1.55)

	var tangent: Vector2
	if left_hit.is_empty() and not right_hit.is_empty():
		tangent = left_dir
	elif right_hit.is_empty() and not left_hit.is_empty():
		tangent = right_dir
	else:
		var hit_normal_3d: Vector3 = center_hit.get("normal", Vector3.ZERO) as Vector3
		var hit_normal: Vector2 = Vector2(hit_normal_3d.x, hit_normal_3d.z)
		if hit_normal.length_squared() > 0.01:
			var perp_a: Vector2 = Vector2(-hit_normal.y, hit_normal.x).normalized()
			tangent = perp_a if perp_a.dot(dir_2d) >= 0.0 else -perp_a
		else:
			tangent = left_dir

	var hit_dist: float = origin.distance_to(center_hit["position"] as Vector3)
	var urgency: float = clampf((1.75 - hit_dist) / 1.75, 0.2, 1.0)
	return tangent * (7.5 * urgency)


func _resolve_world_step(pos: Vector2, step: Vector2) -> Vector2:
	var step_len: float = step.length()
	if step_len < 0.0001 or not is_inside_tree():
		return pos + step
	var world: World3D = get_world_3d()
	if world == null:
		return pos + step
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	if space == null:
		return pos + step

	var dir_2d: Vector2 = step / step_len
	var origin: Vector3 = Vector3(pos.x, 0.9, pos.y)
	var hit: Dictionary = _ray_world_2d(space, origin, dir_2d, step_len + 0.38)
	if hit.is_empty():
		return pos + step

	var hit_pos: Vector3 = hit["position"] as Vector3
	var hit_dist: float = Vector2(hit_pos.x - pos.x, hit_pos.z - pos.y).length()
	var safe_dist: float = maxf(0.0, hit_dist - 0.38)
	var normal_3d: Vector3 = hit.get("normal", Vector3.ZERO) as Vector3
	var normal_2d: Vector2 = Vector2(normal_3d.x, normal_3d.z)
	if normal_2d.length_squared() > 0.01:
		normal_2d = normal_2d.normalized()
		var slide: Vector2 = step - normal_2d * minf(0.0, step.dot(normal_2d))
		return pos + dir_2d * minf(safe_dist, step_len) + slide * 0.35
	return pos + dir_2d * minf(safe_dist, step_len)


func _ray_world_2d(space: PhysicsDirectSpaceState3D, origin: Vector3, dir_2d: Vector2, length: float) -> Dictionary:
	var end_pos: Vector3 = origin + Vector3(dir_2d.x, 0.0, dir_2d.y) * length
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, end_pos, 3)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space.intersect_ray(query)


func _random_umbrella_color() -> Color:
	var palette: Array[Color] = [
		Color(0.14, 0.14, 0.16),
		Color(0.95, 0.78, 0.12),
		Color(0.18, 0.42, 0.85),
		Color(0.14, 0.62, 0.30),
		Color(0.84, 0.18, 0.18),
		Color(0.56, 0.22, 0.78),
	]
	return palette[_rng.randi_range(0, palette.size() - 1)]
