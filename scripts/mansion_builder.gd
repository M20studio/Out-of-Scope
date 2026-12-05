extends Node3D
## Логика двора Особняка (вся 3D-геометрия, коллизии, фон и эффекты живут физически в scenes/mansion.tscn).

const ARENA_HALF: float = 22.0

var obstacles: Array[Dictionary] = []
var poi_list: Array[Vector3] = []

@onready var _tracker_ring: MeshInstance3D = $TrackerRing
@onready var _tracker_disc: MeshInstance3D = $TrackerRing/TrackerDisc
@onready var _confetti: CPUParticles3D = $ConfettiParticles

var _tracker_ring_mat: StandardMaterial3D = null
var _tracker_disc_mat: StandardMaterial3D = null
var _pulse_time: float = 0.0


func _ready() -> void:
	_init_navigation_data()
	if _tracker_ring != null:
		var base_ring_mat: Material = _tracker_ring.material_override
		if base_ring_mat is StandardMaterial3D:
			_tracker_ring_mat = (base_ring_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			_tracker_ring.material_override = _tracker_ring_mat
	if _tracker_disc != null:
		var base_disc_mat: Material = _tracker_disc.material_override
		if base_disc_mat is StandardMaterial3D:
			_tracker_disc_mat = (base_disc_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			_tracker_disc.material_override = _tracker_disc_mat


func build_world() -> void:
	# Совместимость: сцена уже физически загружена из scenes/mansion.tscn
	_init_navigation_data()


func show_tracker_ping(world_pos: Vector3) -> void:
	if _tracker_ring == null:
		return
	_tracker_ring.position = Vector3(world_pos.x, 0.08, world_pos.z)
	_tracker_ring.scale = Vector3.ONE
	_tracker_ring.visible = true
	_pulse_time = 0.0
	_apply_tracker_pulse(0.0)


func hide_tracker_ping() -> void:
	if _tracker_ring != null:
		_tracker_ring.visible = false


func update_effects(delta: float) -> void:
	if _tracker_ring != null and _tracker_ring.visible:
		_pulse_time += delta * 4.5
		_apply_tracker_pulse(_pulse_time)


func spawn_confetti(world_pos: Vector3) -> void:
	if _confetti == null:
		return
	_confetti.position = world_pos + Vector3(0.0, 1.5, 0.0)
	_confetti.restart()
	_confetti.emitting = true


func raycast_world_obstruction(ray_origin: Vector3, ray_dir: Vector3, max_dist: float) -> float:
	if max_dist <= 0.0 or ray_dir.length_squared() <= 0.000001 or not is_inside_tree():
		return max_dist
	var world: World3D = get_world_3d()
	if world == null:
		return max_dist
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	if space == null:
		return max_dist

	var dir: Vector3 = ray_dir.normalized()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		ray_origin,
		ray_origin + dir * max_dist,
		1
	)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var result: Dictionary = space.intersect_ray(query)
	if result.is_empty():
		return max_dist
	var hit_pos: Vector3 = result["position"] as Vector3
	return clampf(ray_origin.distance_to(hit_pos), 0.0, max_dist)


func _apply_tracker_pulse(t: float) -> void:
	var wave: float = 0.5 + 0.5 * sin(t)
	var ring_scale: float = lerpf(0.92, 1.24, wave)
	_tracker_ring.scale = Vector3(ring_scale, 1.0, ring_scale)
	if _tracker_ring_mat != null:
		_tracker_ring_mat.albedo_color.a = lerpf(0.70, 1.0, wave)
	if _tracker_disc_mat != null:
		_tracker_disc_mat.albedo_color.a = lerpf(0.14, 0.34, wave)


func _init_navigation_data() -> void:
	obstacles.clear()
	# Центральный фонтан
	obstacles.append({"pos": Vector2(0.0, 0.0), "radius": 3.55})
	# Фуршетные столы (широкое покрытие по углам)
	for tx: float in [-11.0, 11.0]:
		obstacles.append({"pos": Vector2(tx - 1.2, -4.0), "radius": 1.60})
		obstacles.append({"pos": Vector2(tx + 1.2, -4.0), "radius": 1.60})
		obstacles.append({"pos": Vector2(tx, -4.0), "radius": 1.65})
	# Беседка
	obstacles.append({"pos": Vector2(12.0, 10.0), "radius": 3.55})
	# Фасад и лестница особняка
	for ox: int in range(-15, 16, 3):
		obstacles.append({"pos": Vector2(float(ox), -17.2), "radius": 2.4})
	# Кусты
	var bushes: Array[Vector2] = [
		Vector2(-13.5, 11.0), Vector2(-7.0, 13.5), Vector2(6.8, 14.2),
		Vector2(-15.5, -10.5), Vector2(15.5, -10.5), Vector2(-6.8, -12.8),
		Vector2(6.8, -12.8), Vector2(-16.5, 4.0), Vector2(16.5, 4.0),
	]
	for b: Vector2 in bushes:
		obstacles.append({"pos": b, "radius": 1.05})
	# Фонарные столбы (увеличенный радиус, чтобы NPC не влипали)
	var lamps: Array[Vector2] = [
		Vector2(-3.6, 6.2), Vector2(3.6, 6.2), Vector2(-3.6, -6.2),
		Vector2(3.6, -6.2), Vector2(-7.5, 3.2), Vector2(7.5, -3.2),
	]
	for l: Vector2 in lamps:
		obstacles.append({"pos": l, "radius": 1.10})

	poi_list = [
		Vector3(0.0, 0.0, 5.2),
		Vector3(0.0, 0.0, -5.2),
		Vector3(-5.2, 0.0, 0.0),
		Vector3(5.2, 0.0, 0.0),
		Vector3(-8.4, 0.0, -4.0),
		Vector3(8.4, 0.0, -4.0),
		Vector3(-11.0, 0.0, -7.2),
		Vector3(11.0, 0.0, -7.2),
		Vector3(7.8, 0.0, 10.0),
		Vector3(-10.5, 0.0, 9.5),
		Vector3(0.0, 0.0, -12.8),
		Vector3(-12.5, 0.0, 1.5),
		Vector3(13.5, 0.0, 1.5),
	]
