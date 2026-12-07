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
var _tracker_base_scale: float = 1.0
var _interactive_props: Array[InteractiveProp] = []
var _water_mesh: MeshInstance3D = null
var _water_time: float = 0.0

## Папарацци: локальные вспышки без стробоскопа.
var _flash_lights: Array[OmniLight3D] = []
var _flash_energy: Array[float] = []
var _flash_cooldown: float = 0.0
var _paparazzi_time: float = 0.0
var _paparazzi_rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Поливалки газона.
var _sprinkler_particles: CPUParticles3D = null

## Вертолёт-апокалипсис и взрыв особняка.
var _helicopter: Node3D = null
var _heli_rotor: Node3D = null
var _heli_progress: float = 0.0
var _heli_duration: float = 10.0
var _heli_active: bool = false
var _explosion_light: OmniLight3D = null
var _explosion_energy: float = 0.0
var _explosion_particles: CPUParticles3D = null

## Якорь «танцпола» для события с папарацци.
const DANCE_FLOOR_POS: Vector3 = Vector3(0.0, 0.0, 5.2)


func _ready() -> void:
	_init_navigation_data()
	_ensure_interactive_props()
	_water_mesh = get_node_or_null("CentralFountain/FountainWater/WaterDisc_0") as MeshInstance3D
	_populate_grass_multimesh()
	_create_flash_lights()
	_create_sprinklers()


func _populate_grass_multimesh() -> void:
	var mmi := get_node_or_null("MansionModels/GrassMultiMesh") as MultiMeshInstance3D
	if mmi == null or mmi.multimesh != null:
		return
	var blade := PrismMesh.new()
	blade.size = Vector3(0.09, 0.24, 0.06)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade
	var patches: Array[Rect2] = [
		Rect2(-18.5, 4.2, 13.0, 13.0),
		Rect2(5.5, 4.2, 13.0, 13.0),
		Rect2(-18.5, -13.2, 13.0, 9.0),
		Rect2(5.5, -13.2, 13.0, 9.0),
	]
	var per_patch: int = 380
	mm.instance_count = patches.size() * per_patch
	var rng := RandomNumberGenerator.new()
	rng.seed = 4207
	var idx: int = 0
	for r: Rect2 in patches:
		for _j: int in range(per_patch):
			var gx: float = rng.randf_range(r.position.x, r.position.x + r.size.x)
			var gz: float = rng.randf_range(r.position.y, r.position.y + r.size.y)
			if Vector2(gx, gz).distance_to(Vector2(12.0, 10.0)) < 3.2:
				gx -= 4.5
			var sc: float = rng.randf_range(0.75, 1.35)
			var b := Basis().rotated(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(1.0, sc, 1.0))
			mm.set_instance_transform(idx, Transform3D(b, Vector3(gx, 0.12 * sc, gz)))
			var shade: float = rng.randf_range(0.82, 1.18)
			mm.set_instance_color(idx, Color(0.26 * shade, 0.50 * shade, 0.22 * shade))
			idx += 1
	mmi.multimesh = mm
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
	_ensure_interactive_props()


func show_tracker_ping(world_pos: Vector3, radius: float = 6.0) -> void:
	if _tracker_ring == null:
		return
	_tracker_base_scale = maxf(radius, 1.5) / 1.32
	_tracker_ring.position = Vector3(world_pos.x, 0.08, world_pos.z)
	_tracker_ring.scale = Vector3(_tracker_base_scale, 1.0, _tracker_base_scale)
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
	if _water_mesh != null:
		_water_time += delta
		_water_mesh.position.y = 0.42 + sin(_water_time * 2.2) * 0.012
	_update_flashes(delta)
	_update_helicopter(delta)
	_update_explosion(delta)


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


func raycast_interactive_prop(ray_origin: Vector3, ray_dir: Vector3, max_dist: float) -> Dictionary:
	if max_dist <= 0.0 or ray_dir.length_squared() <= 0.000001 or not is_inside_tree():
		return {"hit": false}
	var world: World3D = get_world_3d()
	if world == null:
		return {"hit": false}
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	if space == null:
		return {"hit": false}

	var dir: Vector3 = ray_dir.normalized()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		ray_origin,
		ray_origin + dir * max_dist,
		InteractiveProp.LAYER_PROP
	)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var result: Dictionary = space.intersect_ray(query)
	if result.is_empty():
		return {"hit": false}
	var collider: Object = result.get("collider")
	if not (collider is InteractiveProp):
		return {"hit": false}
	var prop: InteractiveProp = collider as InteractiveProp
	var hit_pos: Vector3 = result["position"] as Vector3
	return {
		"hit": true,
		"prop": prop,
		"distance": ray_origin.distance_to(hit_pos),
		"hit_pos": hit_pos,
		"core_hit": prop.ray_hits_core(ray_origin, dir, max_dist),
	}


func get_interactive_props() -> Array[InteractiveProp]:
	return _interactive_props


func _ensure_interactive_props() -> void:
	_interactive_props.clear()
	var container: Node3D = get_node_or_null("InteractiveProps") as Node3D
	if container != null:
		for child: Node in container.get_children():
			if child is InteractiveProp:
				_interactive_props.append(child as InteractiveProp)
		if not _interactive_props.is_empty():
			return
	else:
		container = Node3D.new()
		container.name = "InteractiveProps"
		add_child(container)

	var specs: Array[Dictionary] = [
		{
			"id": &"gazebo_bell",
			"label": "Колокол беседки",
			"pos": Vector3(9.8, 0.0, 7.8),
			"template": InteractiveProp.Template.LURE_NOISE,
			"color": Color(0.85, 0.65, 0.20),
			"core_radius": 0.35,
			"core_height": 0.70,
		},
		{
			"id": &"fountain_valve",
			"label": "Вентиль фонтана",
			"pos": Vector3(0.0, 0.0, 2.95),
			"template": InteractiveProp.Template.STATE_TOGGLE_CLEAR,
			"color": Color(0.75, 0.22, 0.20),
			"core_radius": 0.30,
			"core_height": 0.50,
		},
		{
			"id": &"umbrella",
			"label": "Зонт-стойка",
			"pos": Vector3(12.0, 0.0, 13.2),
			"template": InteractiveProp.Template.STATE_TOGGLE_CLEAR,
			"color": Color(0.86, 0.22, 0.52),
			"core_radius": 0.40,
			"core_height": 2.40,
		},
		{
			"id": &"garlands",
			"label": "Гирлянды",
			"pos": Vector3(0.0, 2.60, 6.2),
			"template": InteractiveProp.Template.STATE_TOGGLE_CLEAR,
			"color": Color(1.0, 0.85, 0.30),
			"core_radius": 0.45,
			"core_height": 0.60,
		},
		{
			"id": &"decoy_vase",
			"label": "Хрустальная ваза",
			"pos": Vector3(-11.0, 0.96, -4.0),
			"template": InteractiveProp.Template.DECOY_TRAP,
			"color": Color(0.45, 0.78, 0.92),
			"core_radius": 0.30,
			"core_height": 0.72,
		},
	]

	for s: Dictionary in specs:
		var prop: InteractiveProp = InteractiveProp.new()
		prop.name = String(s["id"])
		prop.position = s["pos"] as Vector3
		prop.configure(s["template"] as InteractiveProp.Template, {
			"prop_id": s["id"],
			"prop_label": s["label"],
			"core_radius": float(s["core_radius"]),
			"core_height": float(s["core_height"]),
			"event_flag": s["id"],
		})
		var hinge := Node3D.new()
		hinge.name = InteractiveProp.HINGE_NAME
		prop.add_child(hinge)

		var mesh_inst := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = float(s["core_radius"]) * 0.85
		cyl.bottom_radius = float(s["core_radius"])
		cyl.height = float(s["core_height"])
		mesh_inst.mesh = cyl
		mesh_inst.position = Vector3(0.0, float(s["core_height"]) * 0.5, 0.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = s["color"] as Color
		mat.roughness = 0.35
		mesh_inst.material_override = mat
		hinge.add_child(mesh_inst)

		container.add_child(prop)
		_interactive_props.append(prop)


func _apply_tracker_pulse(t: float) -> void:
	var wave: float = 0.5 + 0.5 * sin(t)
	var ring_scale: float = _tracker_base_scale * lerpf(0.96, 1.06, wave)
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
	# Беседка: проходимая внутрь, препятствия только по 6 колоннам
	var gazebo_center := Vector2(12.0, 10.0)
	for g_idx: int in range(6):
		var ang: float = deg_to_rad(float(g_idx) * 60.0 - 135.0)
		obstacles.append({"pos": gazebo_center + Vector2(cos(ang), sin(ang)) * 2.65, "radius": 0.55})
	# Скамейки у площади
	for sx: float in [-5.3, 5.3]:
		for sz: float in [-5.3, 5.3]:
			obstacles.append({"pos": Vector2(sx, sz), "radius": 1.25})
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
		Vector3(12.0, 0.0, 10.0),
		Vector3(8.6, 0.0, 7.6),
		Vector3(-10.5, 0.0, 9.5),
		Vector3(0.0, 0.0, -12.8),
		Vector3(-12.5, 0.0, 1.5),
		Vector3(13.5, 0.0, 1.5),
		get_wine_stand_approach(),
	]


func get_wine_stand_approach() -> Vector3:
	return Vector3(11.4, 0.0, -2.5)


func get_wine_stand_pos() -> Vector3:
	return Vector3(11.4, 0.96, -4.0)


## --- Папарацци: локальные вспышки без опасного стробоскопа ---

func _create_flash_lights() -> void:
	_paparazzi_rng.randomize()
	for i: int in range(2):
		var light: OmniLight3D = OmniLight3D.new()
		light.name = "PaparazziFlash_%d" % i
		light.light_energy = 0.0
		light.omni_range = 7.0
		light.light_color = Color(1.0, 0.98, 0.92)
		light.visible = false
		add_child(light)
		_flash_lights.append(light)
		_flash_energy.append(0.0)


func start_paparazzi(duration: float) -> void:
	_paparazzi_time = maxf(duration, 0.5)
	_flash_cooldown = 0.0


func stop_paparazzi() -> void:
	_paparazzi_time = 0.0
	for i: int in range(_flash_lights.size()):
		_flash_energy[i] = 0.0
		_flash_lights[i].visible = false
		_flash_lights[i].light_energy = 0.0


func is_paparazzi_active() -> bool:
	return _paparazzi_time > 0.0


func get_active_flash_count() -> int:
	var count: int = 0
	for i: int in range(_flash_lights.size()):
		if _flash_lights[i].visible and _flash_energy[i] > 0.02:
			count += 1
	return count


func _update_flashes(delta: float) -> void:
	if _paparazzi_time > 0.0:
		_paparazzi_time = maxf(_paparazzi_time - delta, 0.0)
		_flash_cooldown -= delta
		# Не чаще одной вспышки в 0.5-0.9 с на источник: никакого стробоскопа.
		if _flash_cooldown <= 0.0:
			var idx: int = _paparazzi_rng.randi_range(0, _flash_lights.size() - 1)
			if _flash_energy[idx] <= 0.05:
				var offset: Vector3 = Vector3(
					_paparazzi_rng.randf_range(-4.0, 4.0),
					_paparazzi_rng.randf_range(1.4, 2.6),
					_paparazzi_rng.randf_range(-4.0, 4.0)
				)
				_flash_lights[idx].position = DANCE_FLOOR_POS + offset
				_flash_energy[idx] = 1.6
				_flash_cooldown = _paparazzi_rng.randf_range(0.5, 0.9)
	for i: int in range(_flash_lights.size()):
		if _flash_energy[i] > 0.0:
			_flash_energy[i] = maxf(_flash_energy[i] - delta * 6.5, 0.0)
			_flash_lights[i].light_energy = _flash_energy[i]
			_flash_lights[i].visible = _flash_energy[i] > 0.02
		elif _flash_lights[i].visible:
			_flash_lights[i].visible = false
			_flash_lights[i].light_energy = 0.0


## --- Поливалки газона ---

func _create_sprinklers() -> void:
	_sprinkler_particles = CPUParticles3D.new()
	_sprinkler_particles.name = "SprinklerSpray"
	_sprinkler_particles.position = Vector3(0.0, 3.4, 0.0)
	_sprinkler_particles.emitting = false
	_sprinkler_particles.amount = 42
	_sprinkler_particles.lifetime = 1.4
	_sprinkler_particles.direction = Vector3.UP
	_sprinkler_particles.spread = 38.0
	_sprinkler_particles.initial_velocity_min = 2.0
	_sprinkler_particles.initial_velocity_max = 4.6
	_sprinkler_particles.gravity = Vector3(0.0, -9.8, 0.0)
	_sprinkler_particles.scale_amount_min = 0.04
	_sprinkler_particles.scale_amount_max = 0.09
	_sprinkler_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sprinkler_particles.emission_sphere_radius = 0.35
	add_child(_sprinkler_particles)


func set_sprinklers(active: bool) -> void:
	if _sprinkler_particles != null:
		_sprinkler_particles.emitting = active


func are_sprinklers_active() -> bool:
	return _sprinkler_particles != null and _sprinkler_particles.emitting


## --- Вертолёт-апокалипсис и взрыв особняка ---

func start_helicopter(duration: float) -> void:
	stop_helicopter()
	_heli_duration = maxf(duration, 0.5)
	_heli_progress = 0.0
	_heli_active = true
	_helicopter = Node3D.new()
	_helicopter.name = "Helicopter"
	add_child(_helicopter)
	var hull_mat: StandardMaterial3D = _make_simple_mat(Color(0.16, 0.17, 0.20), 0.5, 0.4)
	var body: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(2.6, 1.1, 1.3)
	body.mesh = box
	body.material_override = hull_mat
	_helicopter.add_child(body)
	var tail: MeshInstance3D = MeshInstance3D.new()
	var tail_box: BoxMesh = BoxMesh.new()
	tail_box.size = Vector3(0.25, 0.22, 2.6)
	tail.mesh = tail_box
	tail.position = Vector3(0.0, 0.2, 1.8)
	tail.material_override = hull_mat
	_helicopter.add_child(tail)
	var fin: MeshInstance3D = MeshInstance3D.new()
	var fin_box: BoxMesh = BoxMesh.new()
	fin_box.size = Vector3(0.12, 0.9, 0.5)
	fin.mesh = fin_box
	fin.position = Vector3(0.0, 0.7, 3.0)
	fin.material_override = hull_mat
	_helicopter.add_child(fin)
	_heli_rotor = Node3D.new()
	_heli_rotor.position = Vector3(0.0, 0.85, 0.0)
	_helicopter.add_child(_heli_rotor)
	for b: int in range(2):
		var blade: MeshInstance3D = MeshInstance3D.new()
		var blade_mesh: BoxMesh = BoxMesh.new()
		blade_mesh.size = Vector3(5.2, 0.06, 0.30)
		blade.mesh = blade_mesh
		blade.rotation.y = float(b) * PI * 0.5
		blade.material_override = _make_simple_mat(Color(0.08, 0.08, 0.09), 0.6)
		_heli_rotor.add_child(blade)
	_helicopter.position = Vector3(-55.0, 26.0, 45.0)
	_helicopter.rotation = Vector3(0.0, deg_to_rad(-35.0), 0.0)


func _update_helicopter(delta: float) -> void:
	if not _heli_active or _helicopter == null:
		return
	_heli_progress = minf(_heli_progress + delta / _heli_duration, 1.0)
	_helicopter.position = Vector3(-55.0, 26.0, 45.0).lerp(Vector3(0.0, 8.0, -3.0), _heli_progress)
	if _heli_rotor != null:
		_heli_rotor.rotation.y += delta * 42.0


func stop_helicopter() -> void:
	_heli_active = false
	if is_instance_valid(_helicopter):
		_helicopter.queue_free()
	_helicopter = null
	_heli_rotor = null


func is_helicopter_active() -> bool:
	return _heli_active


func explode_mansion() -> void:
	stop_helicopter()
	if _explosion_light == null:
		_explosion_light = OmniLight3D.new()
		_explosion_light.name = "ExplosionLight"
		_explosion_light.omni_range = 55.0
		_explosion_light.light_color = Color(1.0, 0.55, 0.20)
		add_child(_explosion_light)
	_explosion_light.position = Vector3(0.0, 6.0, -2.0)
	_explosion_energy = 9.0

	if _explosion_particles == null:
		_explosion_particles = CPUParticles3D.new()
		_explosion_particles.name = "ExplosionBurst"
		_explosion_particles.one_shot = true
		_explosion_particles.amount = 90
		_explosion_particles.lifetime = 1.6
		_explosion_particles.explosiveness = 1.0
		_explosion_particles.direction = Vector3.UP
		_explosion_particles.spread = 180.0
		_explosion_particles.initial_velocity_min = 6.0
		_explosion_particles.initial_velocity_max = 16.0
		_explosion_particles.gravity = Vector3(0.0, -9.8, 0.0)
		_explosion_particles.scale_amount_min = 0.15
		_explosion_particles.scale_amount_max = 0.45
		_explosion_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_explosion_particles.emission_sphere_radius = 2.5
		add_child(_explosion_particles)
	_explosion_particles.position = Vector3(0.0, 5.0, -2.0)
	_explosion_particles.restart()
	_explosion_particles.emitting = true


func _update_explosion(delta: float) -> void:
	if _explosion_energy > 0.0:
		_explosion_energy = maxf(_explosion_energy - delta * 5.0, 0.0)
		if _explosion_light != null:
			_explosion_light.light_energy = _explosion_energy


func _make_simple_mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat
