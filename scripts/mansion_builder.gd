extends Node3D
## Builds the 3D Mansion courtyard, cover colliders, distant PNG panorama backdrop,
## target tracker ping ring, 3D confetti bursts, and world obstruction raycasts.

const ARENA_HALF: float = 22.0
const PANORAMA_PATH: String = "res://assets/bg_panorama.png"

var obstacles: Array[Dictionary] = []
var poi_list: Array[Vector3] = []

var _tracker_ring: MeshInstance3D = null
var _tracker_disc: MeshInstance3D = null
var _tracker_ring_mat: StandardMaterial3D = null
var _tracker_disc_mat: StandardMaterial3D = null
var _pulse_time: float = 0.0
var _materials: Dictionary = {}


func build_world() -> void:
	for child: Node in get_children():
		child.queue_free()

	obstacles.clear()
	poi_list.clear()
	_materials.clear()
	_tracker_ring = null
	_tracker_disc = null

	_init_shared_materials()
	_build_ground_and_paths()
	_build_perimeter_walls()
	_build_mansion_facade()
	_build_fountain()
	_build_buffet_table(Vector3(-11.0, 0.0, -4.0), Color(0.76, 0.16, 0.22))
	_build_buffet_table(Vector3(11.0, 0.0, -4.0), Color(0.18, 0.34, 0.62))
	_build_gazebo(Vector3(12.0, 0.0, 10.0))
	_build_decorations()
	_build_panorama_backdrop()
	_build_tracker_ring()
	_populate_poi_list()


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
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.position = world_pos + Vector3(0.0, 1.5, 0.0)
	particles.amount = 96
	particles.lifetime = 3.2
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.randomness = 0.45
	particles.emitting = true

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.14, 0.09)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = mat
	particles.mesh = quad

	particles.direction = Vector3(0.0, 1.0, 0.0)
	particles.spread = 62.0
	particles.initial_velocity_min = 5.5
	particles.initial_velocity_max = 11.0
	particles.gravity = Vector3(0.0, -7.8, 0.0)
	particles.damping_min = 0.8
	particles.damping_max = 1.8
	particles.angular_velocity_min = -420.0
	particles.angular_velocity_max = 420.0
	particles.scale_amount_min = 0.8
	particles.scale_amount_max = 1.4
	particles.color = Color(1.0, 0.35, 0.35, 1.0)
	particles.hue_variation_min = -1.0
	particles.hue_variation_max = 1.0

	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.95),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	particles.color_ramp = ramp

	var cleanup_timer: Timer = Timer.new()
	cleanup_timer.wait_time = 4.0
	cleanup_timer.one_shot = true
	cleanup_timer.autostart = true
	cleanup_timer.timeout.connect(particles.queue_free)
	particles.add_child(cleanup_timer)

	add_child(particles)


func raycast_world_obstruction(ray_origin: Vector3, ray_dir: Vector3, max_dist: float) -> float:
	if max_dist <= 0.0 or ray_dir.length_squared() <= 0.000001:
		return max_dist
	if not is_inside_tree():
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


func _init_shared_materials() -> void:
	_materials["grass"] = _make_mat(Color(0.24, 0.50, 0.22), 0.92, 0.0)
	_materials["grass_trim"] = _make_mat(Color(0.19, 0.42, 0.17), 0.95, 0.0)
	_materials["stone_light"] = _make_mat(Color(0.76, 0.74, 0.69), 0.85, 0.0)
	_materials["stone_mid"] = _make_mat(Color(0.62, 0.60, 0.56), 0.88, 0.0)
	_materials["stone_dark"] = _make_mat(Color(0.42, 0.41, 0.39), 0.90, 0.0)
	_materials["marble"] = _make_mat(Color(0.92, 0.90, 0.86), 0.45, 0.05)
	_materials["mansion_wall"] = _make_mat(Color(0.93, 0.89, 0.80), 0.72, 0.0)
	_materials["mansion_trim"] = _make_mat(Color(0.98, 0.97, 0.94), 0.60, 0.0)
	_materials["roof_slate"] = _make_mat(Color(0.22, 0.25, 0.32), 0.65, 0.1)
	_materials["roof_copper"] = _make_mat(Color(0.26, 0.58, 0.50), 0.45, 0.25)
	_materials["wood_dark"] = _make_mat(Color(0.32, 0.19, 0.10), 0.65, 0.0)
	_materials["gold"] = _make_mat(Color(0.92, 0.74, 0.24), 0.24, 0.85)
	_materials["silver"] = _make_mat(Color(0.84, 0.86, 0.89), 0.20, 0.90)
	_materials["iron"] = _make_mat(Color(0.14, 0.15, 0.17), 0.50, 0.65)
	_materials["bottle_green"] = _make_mat(Color(0.12, 0.36, 0.18), 0.20, 0.10)
	_materials["bush_light"] = _make_mat(Color(0.18, 0.48, 0.18), 0.92, 0.0)
	_materials["bush_dark"] = _make_mat(Color(0.13, 0.36, 0.14), 0.92, 0.0)
	_materials["terracotta"] = _make_mat(Color(0.68, 0.35, 0.22), 0.82, 0.0)

	var water_mat: StandardMaterial3D = _make_mat(Color(0.22, 0.62, 0.84, 0.82), 0.12, 0.05)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials["water"] = water_mat

	var window_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.86, 0.52), 0.25, 0.0)
	window_mat.emission_enabled = true
	window_mat.emission = Color(1.0, 0.80, 0.42)
	window_mat.emission_energy_multiplier = 1.65
	_materials["window_glow"] = window_mat

	var lamp_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.94, 0.72), 0.20, 0.0)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.88, 0.55)
	lamp_mat.emission_energy_multiplier = 2.0
	_materials["lamp_glow"] = lamp_mat


func _make_mat(albedo: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _get_mat(key: String) -> StandardMaterial3D:
	return _materials[key] as StandardMaterial3D


func _build_ground_and_paths() -> void:
	var courtyard: Node3D = Node3D.new()
	courtyard.name = "CourtyardFloor"
	add_child(courtyard)

	# 44x44m manicured grass floor (top surface at y = 0.0)
	var floor_body: StaticBody3D = _add_box_collider(
		courtyard,
		Vector3(0.0, -0.25, 0.0),
		Vector3(ARENA_HALF * 2.0, 0.5, ARENA_HALF * 2.0),
		_get_mat("grass")
	)
	floor_body.name = "GrassGround"

	# Subtle darker grass lawn borders
	var lawn_positions: Array[Vector3] = [
		Vector3(-12.5, 0.005, 11.5),
		Vector3(12.5, 0.005, 11.5),
		Vector3(-12.5, 0.005, -9.5),
		Vector3(12.5, 0.005, -9.5),
	]
	for p: Vector3 in lawn_positions:
		_add_box_visual(courtyard, p, Vector3(13.0, 0.01, 13.0), _get_mat("grass_trim"))

	# Stone cross paths
	_add_box_visual(courtyard, Vector3(0.0, 0.014, 1.5), Vector3(5.2, 0.028, 37.0), _get_mat("stone_light"))
	_add_box_visual(courtyard, Vector3(0.0, 0.014, 0.0), Vector3(41.0, 0.028, 4.6), _get_mat("stone_light"))

	# Path border trims
	_add_box_visual(courtyard, Vector3(-2.75, 0.018, 1.5), Vector3(0.35, 0.036, 37.0), _get_mat("stone_mid"))
	_add_box_visual(courtyard, Vector3(2.75, 0.018, 1.5), Vector3(0.35, 0.036, 37.0), _get_mat("stone_mid"))
	_add_box_visual(courtyard, Vector3(0.0, 0.018, -2.45), Vector3(41.0, 0.036, 0.35), _get_mat("stone_mid"))
	_add_box_visual(courtyard, Vector3(0.0, 0.018, 2.45), Vector3(41.0, 0.036, 0.35), _get_mat("stone_mid"))

	# Central circular stone plaza around fountain
	_add_cylinder_visual(courtyard, Vector3(0.0, 0.02, 0.0), 6.2, 6.4, 0.04, _get_mat("stone_light"), 28)
	_add_cylinder_visual(courtyard, Vector3(0.0, 0.024, 0.0), 5.4, 5.4, 0.045, _get_mat("marble"), 28)

	# Mansion front promenade stone apron
	_add_box_visual(courtyard, Vector3(0.0, 0.016, -14.2), Vector3(28.0, 0.032, 4.4), _get_mat("stone_light"))


func _build_perimeter_walls() -> void:
	var walls: Node3D = Node3D.new()
	walls.name = "PerimeterWalls"
	add_child(walls)

	var wall_h: float = 1.15
	var wall_t: float = 0.75
	var edge: float = ARENA_HALF - 0.4

	# South, East, West walls
	_add_wall_segment(walls, Vector3(0.0, wall_h * 0.5, edge), Vector3(ARENA_HALF * 2.0, wall_h, wall_t))
	_add_wall_segment(walls, Vector3(-edge, wall_h * 0.5, 0.0), Vector3(wall_t, wall_h, ARENA_HALF * 2.0))
	_add_wall_segment(walls, Vector3(edge, wall_h * 0.5, 0.0), Vector3(wall_t, wall_h, ARENA_HALF * 2.0))

	# North wing walls flanking the Mansion
	_add_wall_segment(walls, Vector3(-18.5, wall_h * 0.5, -edge), Vector3(7.0, wall_h, wall_t))
	_add_wall_segment(walls, Vector3(18.5, wall_h * 0.5, -edge), Vector3(7.0, wall_h, wall_t))

	# Corner and interval stone pillars
	var pillar_coords: Array[Vector2] = [
		Vector2(-edge, -edge), Vector2(edge, -edge),
		Vector2(-edge, edge), Vector2(edge, edge),
		Vector2(-10.5, edge), Vector2(10.5, edge),
		Vector2(-edge, -10.5), Vector2(-edge, 10.5),
		Vector2(edge, -10.5), Vector2(edge, 10.5),
	]
	for c: Vector2 in pillar_coords:
		_add_box_collider(walls, Vector3(c.x, 0.85, c.y), Vector3(1.1, 1.7, 1.1), _get_mat("stone_mid"))
		_add_box_visual(walls, Vector3(c.x, 1.76, c.y), Vector3(1.26, 0.14, 1.26), _get_mat("marble"))
		_add_sphere_visual(walls, Vector3(c.x, 2.02, c.y), 0.24, _get_mat("stone_light"))


func _add_wall_segment(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	_add_box_collider(parent, pos, size, _get_mat("stone_mid"))
	_add_box_visual(
		parent,
		Vector3(pos.x, size.y + 0.08, pos.z),
		Vector3(size.x + 0.14, 0.16, size.z + 0.14),
		_get_mat("stone_light")
	)


func _build_mansion_facade() -> void:
	var mansion: Node3D = Node3D.new()
	mansion.name = "MansionFacade"
	add_child(mansion)

	# Main limestone block centered at z = -21.2 (front face around z = -18.7)
	_add_box_collider(mansion, Vector3(0.0, 5.75, -21.2), Vector3(30.0, 11.5, 5.0), _get_mat("mansion_wall"))
	# Side wings slightly projecting forward
	_add_box_collider(mansion, Vector3(-11.8, 5.25, -18.8), Vector3(6.4, 10.5, 3.2), _get_mat("mansion_wall"))
	_add_box_collider(mansion, Vector3(11.8, 5.25, -18.8), Vector3(6.4, 10.5, 3.2), _get_mat("mansion_wall"))

	# Cornice & roof
	_add_box_visual(mansion, Vector3(0.0, 11.75, -20.8), Vector3(31.2, 0.65, 5.8), _get_mat("mansion_trim"))
	_add_box_collider(mansion, Vector3(0.0, 13.0, -21.2), Vector3(29.0, 2.0, 4.8), _get_mat("roof_slate"))
	_add_box_visual(mansion, Vector3(0.0, 14.3, -21.3), Vector3(25.0, 0.9, 3.4), _get_mat("roof_slate"))

	# Central Portico Pediment & Porch Roof
	_add_box_collider(mansion, Vector3(0.0, 9.5, -17.7), Vector3(12.8, 0.75, 2.6), _get_mat("mansion_trim"))
	var pediment: MeshInstance3D = _add_cylinder_visual(
		mansion,
		Vector3(0.0, 11.1, -17.7),
		0.15,
		6.6,
		2.5,
		_get_mat("mansion_trim"),
		4
	)
	pediment.rotation.y = PI * 0.25
	pediment.scale = Vector3(1.4, 1.0, 0.35)

	# Raised Marble Plinth & Grand Entrance Stairs
	_add_box_collider(mansion, Vector3(0.0, 0.45, -17.6), Vector3(14.0, 0.9, 2.8), _get_mat("marble"))
	_add_box_collider(mansion, Vector3(0.0, 0.30, -16.1), Vector3(10.0, 0.60, 0.9), _get_mat("stone_light"))
	_add_box_collider(mansion, Vector3(0.0, 0.15, -15.4), Vector3(10.6, 0.30, 0.8), _get_mat("stone_light"))

	# 6 Grand Classical Columns along z = -16.85
	var col_xs: Array[float] = [-5.5, -3.3, -1.35, 1.35, 3.3, 5.5]
	for cx: float in col_xs:
		_add_cylinder_collider(mansion, Vector3(cx, 5.05, -16.85), 0.34, 8.3, _get_mat("marble"))
		_add_box_visual(mansion, Vector3(cx, 1.05, -16.85), Vector3(0.95, 0.34, 0.95), _get_mat("mansion_trim"))
		_add_box_visual(mansion, Vector3(cx, 9.05, -16.85), Vector3(1.02, 0.36, 1.02), _get_mat("mansion_trim"))

	# Grand Mahogany Double Doors
	_add_box_visual(mansion, Vector3(0.0, 2.7, -18.65), Vector3(2.5, 3.6, 0.24), _get_mat("wood_dark"))
	_add_box_visual(mansion, Vector3(0.0, 2.7, -18.58), Vector3(2.8, 3.85, 0.12), _get_mat("mansion_trim"))
	_add_sphere_visual(mansion, Vector3(-0.22, 2.5, -18.50), 0.07, _get_mat("gold"))
	_add_sphere_visual(mansion, Vector3(0.22, 2.5, -18.50), 0.07, _get_mat("gold"))

	# Glowing Mansion Windows (2 stories across center & wings)
	var center_win_xs: Array[float] = [-7.0, -4.4, 4.4, 7.0]
	for wx: float in center_win_xs:
		_add_window(mansion, Vector3(wx, 3.0, -18.66), Vector2(1.45, 2.2))
		_add_window(mansion, Vector3(wx, 7.2, -18.66), Vector2(1.45, 2.1))
	_add_window(mansion, Vector3(0.0, 7.2, -18.66), Vector2(2.0, 2.2))

	var wing_win_xs: Array[float] = [-13.2, -10.4, 10.4, 13.2]
	for wx: float in wing_win_xs:
		_add_window(mansion, Vector3(wx, 3.0, -17.16), Vector2(1.35, 2.1))
		_add_window(mansion, Vector3(wx, 7.0, -17.16), Vector2(1.35, 2.0))

	# Obstacle entries keeping crowd cleanly in front of Mansion stairs
	for ox: int in range(-15, 16, 3):
		obstacles.append({"pos": Vector2(float(ox), -17.2), "radius": 2.3})


func _add_window(parent: Node3D, pos: Vector3, size: Vector2) -> void:
	_add_box_visual(parent, pos, Vector3(size.x + 0.28, size.y + 0.28, 0.14), _get_mat("mansion_trim"))
	_add_box_visual(parent, pos + Vector3(0.0, 0.0, 0.04), Vector3(size.x, size.y, 0.12), _get_mat("window_glow"))


func _build_fountain() -> void:
	var fountain: Node3D = Node3D.new()
	fountain.name = "CentralFountain"
	add_child(fountain)

	# Outer stone basin with collider
	_add_cylinder_collider(fountain, Vector3(0.0, 0.38, 0.0), 3.05, 0.76, _get_mat("stone_light"))
	_add_cylinder_visual(fountain, Vector3(0.0, 0.74, 0.0), 3.18, 3.12, 0.14, _get_mat("marble"), 24)
	# Sparkling water surface
	_add_cylinder_visual(fountain, Vector3(0.0, 0.62, 0.0), 2.78, 2.78, 0.12, _get_mat("water"), 24)

	# Center pedestal & upper basin with collider
	_add_cylinder_collider(fountain, Vector3(0.0, 1.45, 0.0), 0.72, 2.6, _get_mat("marble"))
	_add_cylinder_visual(fountain, Vector3(0.0, 1.75, 0.0), 1.32, 0.92, 0.35, _get_mat("stone_light"), 20)
	_add_cylinder_visual(fountain, Vector3(0.0, 1.88, 0.0), 1.12, 1.12, 0.08, _get_mat("water"), 20)
	_add_cylinder_visual(fountain, Vector3(0.0, 2.55, 0.0), 0.24, 0.42, 1.1, _get_mat("marble"), 14)
	_add_sphere_visual(fountain, Vector3(0.0, 3.22, 0.0), 0.28, _get_mat("gold"))
	# Decorative water spray column
	_add_cylinder_visual(fountain, Vector3(0.0, 2.65, 0.0), 0.16, 0.55, 1.4, _get_mat("water"), 14)

	obstacles.append({"pos": Vector2(0.0, 0.0), "radius": 3.5})


func _build_buffet_table(origin: Vector3, cloth_color: Color) -> void:
	var table: Node3D = Node3D.new()
	table.name = "BuffetTable"
	table.position = origin
	add_child(table)

	var cloth_mat: StandardMaterial3D = _make_mat(cloth_color, 0.85, 0.0)
	var white_cloth: StandardMaterial3D = _get_mat("mansion_trim")

	# Main solid table body + collider
	_add_box_collider(table, Vector3(0.0, 0.48, 0.0), Vector3(3.8, 0.96, 1.3), cloth_mat)
	_add_box_visual(table, Vector3(0.0, 0.95, 0.0), Vector3(3.92, 0.10, 1.42), white_cloth)

	# Silver platters, champagne bottles, glasses, tiered centerpiece
	_add_cylinder_visual(table, Vector3(-1.25, 1.04, 0.15), 0.36, 0.36, 0.06, _get_mat("silver"), 16)
	_add_cylinder_visual(table, Vector3(-1.25, 1.12, 0.15), 0.24, 0.24, 0.12, _get_mat("terracotta"), 14)

	# Tiered cake / centerpiece
	_add_cylinder_visual(table, Vector3(0.0, 1.12, 0.0), 0.36, 0.38, 0.22, _get_mat("mansion_trim"), 16)
	_add_cylinder_visual(table, Vector3(0.0, 1.32, 0.0), 0.24, 0.26, 0.18, cloth_mat, 16)
	_add_sphere_visual(table, Vector3(0.0, 1.48, 0.0), 0.10, _get_mat("gold"))

	# Champagne bottles & flutes
	var bottle_offsets: Array[Vector3] = [
		Vector3(0.95, 1.18, -0.22),
		Vector3(1.22, 1.18, 0.16),
		Vector3(1.48, 1.18, -0.10),
	]
	for bo: Vector3 in bottle_offsets:
		_add_cylinder_visual(table, bo, 0.06, 0.07, 0.36, _get_mat("bottle_green"), 10)
		_add_cylinder_visual(table, bo + Vector3(0.0, 0.22, 0.0), 0.025, 0.035, 0.14, _get_mat("gold"), 8)

	_add_cylinder_visual(table, Vector3(-0.62, 1.14, -0.25), 0.04, 0.04, 0.26, _get_mat("gold"), 8)
	_add_sphere_visual(table, Vector3(-0.62, 1.30, -0.25), 0.06, _get_mat("lamp_glow"))

	obstacles.append({"pos": Vector2(origin.x - 1.2, origin.z), "radius": 1.55})
	obstacles.append({"pos": Vector2(origin.x + 1.2, origin.z), "radius": 1.55})
	obstacles.append({"pos": Vector2(origin.x, origin.z), "radius": 1.65})


func _build_gazebo(origin: Vector3) -> void:
	var gazebo: Node3D = Node3D.new()
	gazebo.name = "Gazebo"
	gazebo.position = origin
	add_child(gazebo)

	# Raised octagonal floor platform
	_add_cylinder_collider(gazebo, Vector3(0.0, 0.18, 0.0), 3.2, 0.36, _get_mat("stone_light"))
	_add_cylinder_visual(gazebo, Vector3(0.0, 0.37, 0.0), 2.95, 3.05, 0.06, _get_mat("marble"), 8)

	# 6 Pillars around perimeter (with individual colliders so gaps remain shootable)
	var pillar_radius: float = 2.65
	var pillar_count: int = 6
	for i: int in range(pillar_count):
		var angle: float = float(i) * TAU / float(pillar_count)
		var px: float = cos(angle) * pillar_radius
		var pz: float = sin(angle) * pillar_radius
		_add_cylinder_collider(gazebo, Vector3(px, 1.96, pz), 0.18, 3.2, _get_mat("mansion_trim"))
		_add_box_visual(gazebo, Vector3(px, 0.45, pz), Vector3(0.46, 0.22, 0.46), _get_mat("marble"))

		# Add decorative low railing on 5 of 6 sides (leave west entrance angle ~PI open)
		var next_angle: float = float(i + 1) * TAU / float(pillar_count)
		var mid_angle: float = (angle + next_angle) * 0.5
		if absf(wrapf(mid_angle - PI, -PI, PI)) > 0.65:
			var mx: float = cos(mid_angle) * (pillar_radius * 0.86)
			var mz: float = sin(mid_angle) * (pillar_radius * 0.86)
			var rail: StaticBody3D = _add_box_collider(
				gazebo,
				Vector3(mx, 0.78, mz),
				Vector3(2.3, 0.68, 0.14),
				_get_mat("mansion_trim")
			)
			rail.rotation.y = -mid_angle + PI * 0.5

	# Gazebo Conical Roof + Collider
	_add_cylinder_collider(gazebo, Vector3(0.0, 3.72, 0.0), 3.35, 0.36, _get_mat("mansion_trim"))
	_add_cylinder_visual(gazebo, Vector3(0.0, 4.75, 0.0), 0.12, 3.55, 1.95, _get_mat("roof_copper"), 8)
	_add_sphere_visual(gazebo, Vector3(0.0, 5.82, 0.0), 0.22, _get_mat("gold"))

	obstacles.append({"pos": Vector2(origin.x, origin.z), "radius": 3.55})


func _build_decorations() -> void:
	var deco: Node3D = Node3D.new()
	deco.name = "Decorations"
	add_child(deco)

	# Manicured topiary bushes in stone planters
	var bush_positions: Array[Vector3] = [
		Vector3(-13.5, 0.0, 11.0),
		Vector3(-7.0, 0.0, 13.5),
		Vector3(6.8, 0.0, 14.2),
		Vector3(-15.5, 0.0, -10.5),
		Vector3(15.5, 0.0, -10.5),
		Vector3(-6.8, 0.0, -12.8),
		Vector3(6.8, 0.0, -12.8),
		Vector3(-16.5, 0.0, 4.0),
		Vector3(16.5, 0.0, 4.0),
	]
	for bp: Vector3 in bush_positions:
		_add_cylinder_collider(deco, bp + Vector3(0.0, 0.32, 0.0), 0.72, 0.64, _get_mat("stone_mid"))
		_add_sphere_visual(deco, bp + Vector3(0.0, 1.05, 0.0), 0.68, _get_mat("bush_dark"))
		_add_sphere_visual(deco, bp + Vector3(0.0, 1.78, 0.0), 0.44, _get_mat("bush_light"))
		obstacles.append({"pos": Vector2(bp.x, bp.z), "radius": 1.05})

	# Vintage Courtyard Street Lamps
	var lamp_positions: Array[Vector3] = [
		Vector3(-3.6, 0.0, 6.2),
		Vector3(3.6, 0.0, 6.2),
		Vector3(-3.6, 0.0, -6.2),
		Vector3(3.6, 0.0, -6.2),
		Vector3(-7.5, 0.0, 3.2),
		Vector3(7.5, 0.0, -3.2),
	]
	for lp: Vector3 in lamp_positions:
		_add_cylinder_collider(deco, lp + Vector3(0.0, 1.75, 0.0), 0.12, 3.5, _get_mat("iron"))
		_add_cylinder_visual(deco, lp + Vector3(0.0, 0.25, 0.0), 0.20, 0.30, 0.50, _get_mat("iron"), 8)
		_add_sphere_visual(deco, lp + Vector3(0.0, 3.68, 0.0), 0.28, _get_mat("lamp_glow"))
		_add_cylinder_visual(deco, lp + Vector3(0.0, 4.02, 0.0), 0.04, 0.34, 0.22, _get_mat("iron"), 8)
		obstacles.append({"pos": Vector2(lp.x, lp.z), "radius": 1.05})


func _build_panorama_backdrop() -> void:
	var backdrop: Node3D = Node3D.new()
	backdrop.name = "PanoramaBackdrop"
	add_child(backdrop)

	var tex: Texture2D = load(PANORAMA_PATH) as Texture2D
	var bg_mat: StandardMaterial3D = StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if tex != null:
		bg_mat.albedo_texture = tex
	else:
		bg_mat.albedo_color = Color(0.60, 0.78, 0.90)

	var panel_size: Vector2 = Vector2(140.0, 78.75)

	# North center panel behind the Mansion
	_add_panorama_panel(backdrop, Vector3(0.0, 24.0, -62.0), 0.0, panel_size, bg_mat)
	# Left & right angled side wings framing the horizon
	_add_panorama_panel(backdrop, Vector3(-82.0, 24.0, -22.0), deg_to_rad(55.0), panel_size, bg_mat)
	_add_panorama_panel(backdrop, Vector3(82.0, 24.0, -22.0), deg_to_rad(-55.0), panel_size, bg_mat)


func _add_panorama_panel(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	size: Vector2,
	mat: StandardMaterial3D
) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.mesh = quad
	mesh_inst.material_override = mat
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_inst.position = pos
	mesh_inst.rotation.y = rot_y
	parent.add_child(mesh_inst)


func _build_tracker_ring() -> void:
	_tracker_ring = MeshInstance3D.new()
	_tracker_ring.name = "TrackerRing"
	_tracker_ring.position = Vector3(0.0, 0.08, 0.0)
	_tracker_ring.visible = false
	_tracker_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 1.05
	torus.outer_radius = 1.32
	torus.rings = 32
	torus.ring_segments = 12
	_tracker_ring.mesh = torus

	_tracker_ring_mat = StandardMaterial3D.new()
	_tracker_ring_mat.albedo_color = Color(1.0, 0.14, 0.14, 0.95)
	_tracker_ring_mat.emission_enabled = true
	_tracker_ring_mat.emission = Color(1.0, 0.12, 0.12)
	_tracker_ring_mat.emission_energy_multiplier = 2.6
	_tracker_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracker_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracker_ring.material_override = _tracker_ring_mat

	_tracker_disc = MeshInstance3D.new()
	_tracker_disc.name = "TrackerDisc"
	_tracker_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var disc_mesh: CylinderMesh = CylinderMesh.new()
	disc_mesh.top_radius = 1.12
	disc_mesh.bottom_radius = 1.12
	disc_mesh.height = 0.02
	disc_mesh.radial_segments = 28
	_tracker_disc.mesh = disc_mesh

	_tracker_disc_mat = StandardMaterial3D.new()
	_tracker_disc_mat.albedo_color = Color(1.0, 0.12, 0.12, 0.24)
	_tracker_disc_mat.emission_enabled = true
	_tracker_disc_mat.emission = Color(1.0, 0.10, 0.10)
	_tracker_disc_mat.emission_energy_multiplier = 1.2
	_tracker_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracker_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracker_disc.material_override = _tracker_disc_mat

	_tracker_ring.add_child(_tracker_disc)
	add_child(_tracker_ring)


func _apply_tracker_pulse(t: float) -> void:
	var wave: float = 0.5 + 0.5 * sin(t)
	var ring_scale: float = lerpf(0.92, 1.24, wave)
	_tracker_ring.scale = Vector3(ring_scale, 1.0, ring_scale)
	if _tracker_ring_mat != null:
		_tracker_ring_mat.albedo_color.a = lerpf(0.70, 1.0, wave)
	if _tracker_disc_mat != null:
		_tracker_disc_mat.albedo_color.a = lerpf(0.14, 0.34, wave)


func _populate_poi_list() -> void:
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
		Vector3(0.0, 0.0, -13.4),
		Vector3(-6.0, 0.0, 12.5),
		Vector3(0.0, 0.0, 15.0),
		Vector3(-15.0, 0.0, -2.0),
		Vector3(15.0, 0.0, 2.0),
	]


func _add_box_visual(parent: Node3D, pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	parent.add_child(inst)
	return inst


func _add_box_collider(parent: Node3D, pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos

	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	body.add_child(inst)

	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)

	parent.add_child(body)
	return body


func _add_cylinder_visual(
	parent: Node3D,
	pos: Vector3,
	top_radius: float,
	bottom_radius: float,
	height: float,
	mat: StandardMaterial3D,
	segments: int = 16
) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = segments
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	parent.add_child(inst)
	return inst


func _add_cylinder_collider(
	parent: Node3D,
	pos: Vector3,
	radius: float,
	height: float,
	mat: StandardMaterial3D
) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos

	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 18
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	body.add_child(inst)

	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)

	parent.add_child(body)
	return body


func _add_sphere_visual(parent: Node3D, pos: Vector3, radius: float, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 8
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	parent.add_child(inst)
	return inst
