extends Node3D
## Логика и процедурная детализация 3D-диорамы главного меню (scenes/menu_sniper.tscn).

@onready var menu_camera: Camera3D = $MenuCamera
@onready var _key_light: DirectionalLight3D = $MenuKeyLight
@onready var _fill_light: OmniLight3D = $MenuFillLight
@onready var _floor_mesh: MeshInstance3D = $Floor
@onready var _back_wall: MeshInstance3D = $BackWall
@onready var _baseboard: MeshInstance3D = $Baseboard
@onready var _ammo_crate: Node3D = $AmmoCrate
@onready var _torso_pivot: Node3D = $LazySniper/TorsoPivot
@onready var _head_pivot: Node3D = $LazySniper/TorsoPivot/HeadPivot
@onready var _right_hand_pivot: Node3D = $LazySniper/TorsoPivot/RightHandPivot

var _anim_time: float = 0.0
var _right_hand_base_pos: Vector3 = Vector3.ZERO
var _lamp_light: OmniLight3D = null
var _lamp_spot: SpotLight3D = null
var _lamp_bulb_mat: StandardMaterial3D = null
var _lamp_base_energy: float = 2.4


func _ready() -> void:
	if _right_hand_pivot != null:
		_right_hand_base_pos = _right_hand_pivot.position
	_build_diorama_details()


func set_menu_active(active: bool) -> void:
	visible = active
	if menu_camera != null:
		menu_camera.current = active


func update_diorama(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta

	# Дыхание и голова героя
	var breath: float = sin(_anim_time * 1.65)
	if _torso_pivot != null:
		_torso_pivot.position.y = 0.90 + breath * 0.010

	if _head_pivot != null:
		_head_pivot.rotation.z = -0.05 + sin(_anim_time * 2.2) * 0.025
		_head_pivot.rotation.x = 0.04 + sin(_anim_time * 4.4) * 0.018

	# Цикл 2.4 с: ковыряет в носу (3-4 шевеления пальца) -> короткий отдёрг руки вниз-вбок -> обратно
	if _right_hand_pivot != null:
		var cycle: float = fmod(_anim_time, 2.4)
		if cycle < 1.75:
			var pick: float = sin(cycle * 13.5)
			var twist: float = cos(cycle * 6.8)
			_right_hand_pivot.position = _right_hand_base_pos + Vector3(twist * 0.005, pick * 0.015, pick * 0.006)
			_right_hand_pivot.rotation.z = 0.15 + twist * 0.12
		elif cycle < 2.05:
			var t_out: float = sin(((cycle - 1.75) / 0.30) * PI * 0.5)
			_right_hand_pivot.position = _right_hand_base_pos + Vector3(0.05 * t_out, -0.085 * t_out, 0.02 * t_out)
			_right_hand_pivot.rotation.z = lerpf(0.15, -0.25, t_out)
		else:
			var t_back: float = (cycle - 2.05) / 0.35
			var ease_b: float = 1.0 - pow(1.0 - t_back, 2.0)
			_right_hand_pivot.position = _right_hand_base_pos + Vector3(0.05 * (1.0 - ease_b), -0.085 * (1.0 - ease_b), 0.02 * (1.0 - ease_b))
			_right_hand_pivot.rotation.z = lerpf(-0.25, 0.15, ease_b)

	# Мерцание подвесной лампы: каждые ~6 с два коротких провала до 60-75%
	var flick_t: float = fmod(_anim_time, 6.0)
	var factor: float = 1.0
	if flick_t > 5.35 and flick_t < 5.47:
		factor = 0.64
	elif flick_t > 5.57 and flick_t < 5.68:
		factor = 0.72
	if _lamp_spot != null:
		_lamp_spot.light_energy = 3.2 * factor
	if _lamp_bulb_mat != null:
		_lamp_bulb_mat.emission_energy_multiplier = 2.6 * factor


func _build_diorama_details() -> void:
	if get_node_or_null("DioramaExtra") != null:
		return
	if _ammo_crate != null:
		_ammo_crate.visible = false

	var extra := Node3D.new()
	extra.name = "DioramaExtra"
	add_child(extra)

	_style_room(extra)
	_build_pendant_lamp(extra)
	_build_evidence_board(extra)
	_build_desk_and_boxes(extra)
	_build_floor_clutter(extra)


func _make_mat(col: Color, rough: float = 0.85, metal: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _style_room(extra: Node3D) -> void:
	# Тёплая тёмно-коричневая стена с вертикальным градиентом и двумя стыками
	if _back_wall != null:
		var wall_shader := Shader.new()
		wall_shader.code = """
shader_type spatial;
void fragment() {
	float v = clamp(UV.y, 0.0, 1.0);
	vec3 top_col = vec3(0.023, 0.016, 0.011); // #2A221B linear
	vec3 bot_col = vec3(0.044, 0.030, 0.019); // #3B3026 linear
	ALBEDO = mix(top_col, bot_col, v);
	ROUGHNESS = 0.92;
}
"""
		var smat := ShaderMaterial.new()
		smat.shader = wall_shader
		_back_wall.material_override = smat

	if _baseboard != null:
		_baseboard.material_override = _make_mat(Color.html("#1A130E"), 0.85)

	# Две горизонтальные тёмные полосы-стыки на стене
	var seam_mat := _make_mat(Color.html("#1B140F"), 0.90)
	_add_box(extra, Vector3(0.0, 1.15, -1.095), Vector3(12.0, 0.035, 0.02), seam_mat)
	_add_box(extra, Vector3(0.0, 2.25, -1.095), Vector3(12.0, 0.035, 0.02), seam_mat)

	# Пол из тёмных досок со швами (1 шейдерный меш вместо 21 отдельного бокса — для 60 FPS)
	if _floor_mesh != null:
		var floor_shader := Shader.new()
		floor_shader.code = """
shader_type spatial;
void fragment() {
	float x = UV.x * 24.0;
	float plank_id = floor(x * 2.5);
	float seam = smoothstep(0.0, 0.03, fract(x * 2.5)) * smoothstep(1.0, 0.97, fract(x * 2.5));
	float v = clamp(UV.y, 0.0, 1.0);
	vec3 col_a = vec3(0.043, 0.026, 0.016); // #3A2D22 linear
	vec3 col_b = vec3(0.026, 0.015, 0.009); // #2E231A linear
	vec3 base_c = mix(col_a, col_b, mod(plank_id, 2.0));
	vec3 near_c = vec3(0.012, 0.008, 0.005); // #1C1510 linear
	vec3 final_c = mix(base_c, near_c, v * 0.55) * mix(0.35, 1.0, seam);
	ALBEDO = final_c;
	ROUGHNESS = 0.88;
}
"""
		var fmat := ShaderMaterial.new()
		fmat.shader = floor_shader
		_floor_mesh.material_override = fmat

	# Базовый свет приглушаем, чтобы солировала подвесная тёплая лампа
	if _key_light != null:
		_key_light.light_energy = 0.55
		_key_light.light_color = Color(0.95, 0.85, 0.72)
	if _fill_light != null:
		_fill_light.light_energy = 0.45
		_fill_light.light_color = Color(0.42, 0.52, 0.72)


func _build_pendant_lamp(extra: Node3D) -> void:
	var lamp_pos := Vector3(0.95, 2.38, -0.35)
	var lamp_root := Node3D.new()
	lamp_root.name = "PendantLamp"
	lamp_root.position = lamp_pos
	extra.add_child(lamp_root)

	var cord_mat := _make_mat(Color(0.08, 0.08, 0.08), 0.7)
	_add_cyl(lamp_root, Vector3(0.0, 0.65, 0.0), 0.012, 0.012, 1.1, cord_mat)
	# Полый абажур: верхний колпак + открытый внутренний купол с белой внутренней полостью
	var shade_mat := _make_mat(Color(0.14, 0.16, 0.13), 0.55, 0.25)
	shade_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shade_mi := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 0.27
	cone.height = 0.16
	cone.cap_bottom = false
	shade_mi.mesh = cone
	shade_mi.position = Vector3(0.0, 0.06, 0.0)
	shade_mi.material_override = shade_mat
	lamp_root.add_child(shade_mi)

	# Патрон и лампочка висят внутри полости под верхним колпаком, не врезаясь в крышку
	_add_cyl(lamp_root, Vector3(0.0, 0.04, 0.0), 0.025, 0.025, 0.06, cord_mat)
	_lamp_bulb_mat = _make_mat(Color.html("#FFD98A"), 0.2)
	_lamp_bulb_mat.emission_enabled = true
	_lamp_bulb_mat.emission = Color.html("#FFD98A")
	_lamp_bulb_mat.emission_energy_multiplier = 2.6
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.048
	sm.height = 0.095
	bulb.mesh = sm
	bulb.position = Vector3(0.0, -0.02, 0.0)
	bulb.material_override = _lamp_bulb_mat
	lamp_root.add_child(bulb)

	_lamp_spot = SpotLight3D.new()
	_lamp_spot.position = Vector3(0.0, 0.0, 0.0)
	_lamp_spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_lamp_spot.light_color = Color.html("#FFD98A")
	_lamp_spot.light_energy = 3.6
	_lamp_spot.spot_range = 7.5
	_lamp_spot.spot_angle = 58.0
	lamp_root.add_child(_lamp_spot)


func _build_evidence_board(extra: Node3D) -> void:
	# Пробковая доска в тёмной деревянной раме примерно от пояса до плеч героя (ниже верха кадра)
	var board := Node3D.new()
	board.name = "EvidenceBoard"
	board.position = Vector3(0.75, 1.32, -1.06)
	extra.add_child(board)

	var frame_mat := _make_mat(Color.html("#261910"), 0.72)
	var cork_mat := _make_mat(Color.html("#8D6843"), 0.94)
	_add_box(board, Vector3.ZERO, Vector3(1.66, 0.92, 0.04), frame_mat)
	_add_box(board, Vector3(0.0, 0.0, 0.015), Vector3(1.56, 0.82, 0.025), cork_mat)

	var polaroid_mat := _make_mat(Color(0.94, 0.92, 0.87), 0.75)
	var photo_bg_mat := _make_mat(Color(0.24, 0.25, 0.28), 0.85)
	var silhouette_mat := _make_mat(Color(0.48, 0.49, 0.52), 0.90)
	var pin_mat := _make_mat(Color.html("#C8372D"), 0.35)

	var photo_positions: Array[Dictionary] = [
		{"pos": Vector2(-0.56, 0.22), "rot": -5.0},
		{"pos": Vector2(-0.22, 0.25), "rot": 4.0},
		{"pos": Vector2(0.16, 0.20), "rot": -3.5},
		{"pos": Vector2(0.54, 0.24), "rot": 5.5},
		{"pos": Vector2(-0.42, -0.18), "rot": 4.5},
		{"pos": Vector2(0.36, -0.19), "rot": -4.0},
	]
	var pin_points: Array[Vector3] = []

	for pp: Dictionary in photo_positions:
		var p2: Vector2 = pp["pos"] as Vector2
		var ph := Node3D.new()
		ph.position = Vector3(p2.x, p2.y, 0.035)
		ph.rotation_degrees.z = float(pp["rot"])
		board.add_child(ph)
		_add_box(ph, Vector3.ZERO, Vector3(0.17, 0.20, 0.006), polaroid_mat)
		_add_box(ph, Vector3(0.0, 0.016, 0.004), Vector3(0.14, 0.135, 0.004), photo_bg_mat)
		_add_cyl(ph, Vector3(0.0, 0.032, 0.007), 0.024, 0.024, 0.004, silhouette_mat, Vector3(90, 0, 0))
		_add_box(ph, Vector3(0.0, -0.018, 0.007), Vector3(0.075, 0.05, 0.004), silhouette_mat)
		_add_cyl(ph, Vector3(0.0, 0.082, 0.014), 0.012, 0.012, 0.014, pin_mat, Vector3(90, 0, 0))
		pin_points.append(Vector3(p2.x, p2.y + 0.08, 0.05))

	# Кусок карты города с красным кружком (в центре снизу)
	var map_node := Node3D.new()
	map_node.position = Vector3(-0.04, -0.15, 0.034)
	map_node.rotation_degrees.z = 2.0
	board.add_child(map_node)
	_add_box(map_node, Vector3.ZERO, Vector3(0.34, 0.24, 0.005), _make_mat(Color(0.84, 0.79, 0.67), 0.90))
	var road_mat := _make_mat(Color(0.55, 0.50, 0.42), 0.9)
	_add_box(map_node, Vector3(0.0, 0.02, 0.004), Vector3(0.28, 0.012, 0.002), road_mat)
	_add_box(map_node, Vector3(0.04, 0.0, 0.004), Vector3(0.012, 0.19, 0.002), road_mat)
	var ring_mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.036
	torus.outer_radius = 0.046
	ring_mi.mesh = torus
	ring_mi.position = Vector3(0.04, 0.02, 0.007)
	ring_mi.rotation_degrees.x = 90.0
	ring_mi.material_override = pin_mat
	map_node.add_child(ring_mi)
	_add_cyl(map_node, Vector3(0.0, 0.095, 0.012), 0.012, 0.012, 0.014, pin_mat, Vector3(90, 0, 0))
	pin_points.append(Vector3(-0.04, -0.055, 0.05))

	# Листок с машинописными строчками
	var typed_node := Node3D.new()
	typed_node.position = Vector3(0.57, -0.02, 0.034)
	typed_node.rotation_degrees.z = -3.0
	board.add_child(typed_node)
	_add_box(typed_node, Vector3.ZERO, Vector3(0.20, 0.24, 0.005), _make_mat(Color(0.86, 0.80, 0.68), 0.9))
	var ink_mat := _make_mat(Color(0.20, 0.16, 0.12), 0.9)
	for li: int in range(5):
		_add_box(typed_node, Vector3(-0.01, 0.06 - float(li) * 0.03, 0.004), Vector3(0.14 - float(li % 2) * 0.03, 0.008, 0.002), ink_mat)
	pin_points.append(Vector3(0.57, 0.08, 0.05))

	# Провисающие красные и синие нити (одним ArrayMesh вместо 56 нод — для 60 FPS)
	var red_links: Array[Array] = [[0, 1], [2, 3], [4, 6], [1, 6]]
	var blue_links: Array[Array] = [[1, 2], [0, 4], [6, 5]]
	var red_thread_mat := _make_mat(Color.html("#C8372D"), 0.7) as StandardMaterial3D
	red_thread_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var blue_thread_mat := _make_mat(Color.html("#3A6FD8"), 0.7) as StandardMaterial3D
	blue_thread_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add_threads_batch(board, pin_points, red_links, red_thread_mat, 0.055)
	_add_threads_batch(board, pin_points, blue_links, blue_thread_mat, 0.055)

	var hand_font: Font = load("res://assets/fonts/handwriting.ttf") as Font

	# 4 записки-стикера с рукописным шрифтом, строго внутри границ стикера
	var notes: Array[Dictionary] = [
		{"pos": Vector3(-0.62, -0.03, 0.038), "col": Color(0.98, 0.88, 0.35), "txt": "кто он?\nср 18:40", "tcol": Color(0.18, 0.14, 0.10), "rot": -4.0},
		{"pos": Vector3(-0.14, 0.07, 0.038), "col": Color(0.96, 0.68, 0.76), "txt": "зонт??\nмост — нет", "tcol": Color(0.18, 0.12, 0.14), "rot": 5.0},
		{"pos": Vector3(0.24, 0.02, 0.038), "col": Color(0.95, 0.94, 0.90), "txt": "НЕ ОН", "tcol": Color.html("#C8372D"), "rot": -6.0},
		{"pos": Vector3(0.14, -0.26, 0.038), "col": Color(0.62, 0.84, 0.96), "txt": "кофе,\n3 сах.", "tcol": Color(0.12, 0.16, 0.22), "rot": 3.0},
	]
	for nt: Dictionary in notes:
		var n_root := Node3D.new()
		n_root.position = nt["pos"] as Vector3
		n_root.rotation_degrees.z = float(nt["rot"])
		board.add_child(n_root)
		_add_box(n_root, Vector3.ZERO, Vector3(0.17, 0.13, 0.005), _make_mat(nt["col"] as Color, 0.85))
		var lbl := Label3D.new()
		lbl.text = String(nt["txt"])
		if hand_font != null:
			lbl.font = hand_font
		lbl.font_size = 19
		lbl.pixel_size = 0.00105
		lbl.line_spacing = -4.0
		lbl.modulate = nt["tcol"] as Color
		lbl.position = Vector3(0.0, 0.0, 0.005)
		lbl.outline_size = 0
		n_root.add_child(lbl)


func _add_threads_batch(parent: Node3D, pts: Array[Vector3], links: Array[Array], mat: Material, sag: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: float = 0.0042
	var segs: int = 8
	for lk: Array in links:
		var p0: Vector3 = pts[int(lk[0])]
		var p1: Vector3 = pts[int(lk[1])]
		for s: int in range(segs):
			var t0: float = float(s) / float(segs)
			var t1: float = float(s + 1) / float(segs)
			var a: Vector3 = p0.lerp(p1, t0) - Vector3(0.0, sin(t0 * PI) * sag, 0.0)
			var b: Vector3 = p0.lerp(p1, t1) - Vector3(0.0, sin(t1 * PI) * sag, 0.0)
			var dir: Vector3 = (b - a).normalized()
			var side: Vector3 = dir.cross(Vector3.FORWARD).normalized() * r
			if side.length_squared() < 0.000001:
				side = Vector3.UP * r
			st.add_vertex(a - side)
			st.add_vertex(b - side)
			st.add_vertex(b + side)
			st.add_vertex(a - side)
			st.add_vertex(b + side)
			st.add_vertex(a + side)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)


func _build_desk_and_boxes(extra: Node3D) -> void:
	var desk := Node3D.new()
	desk.name = "SniperDesk"
	desk.position = Vector3(1.98, 0.0, -0.30)
	desk.rotation_degrees.y = -18.0
	extra.add_child(desk)

	var wood_mat := _make_mat(Color(0.30, 0.21, 0.14), 0.78)
	var dark_wood := _make_mat(Color(0.20, 0.14, 0.09), 0.82)
	# Столешница
	_add_box(desk, Vector3(0.0, 0.76, 0.0), Vector3(1.20, 0.05, 0.62), wood_mat)
	# 4 ножки + перекладина
	for lx: float in [-0.52, 0.52]:
		for lz: float in [-0.24, 0.24]:
			_add_box(desk, Vector3(lx, 0.37, lz), Vector3(0.055, 0.74, 0.055), dark_wood)
	_add_box(desk, Vector3(0.0, 0.24, -0.22), Vector3(1.04, 0.04, 0.04), dark_wood)

	# На столе: красная кружка с кофе + 2 струйки пара
	var mug_pos := Vector3(-0.36, 0.785, 0.12)
	var mug_mat := _make_mat(Color.html("#B3261E"), 0.35)
	_add_cyl(desk, mug_pos + Vector3(0.0, 0.055, 0.0), 0.048, 0.044, 0.11, mug_mat)
	_add_cyl(desk, mug_pos + Vector3(0.0, 0.098, 0.0), 0.040, 0.040, 0.02, _make_mat(Color(0.14, 0.08, 0.05), 0.2))
	_add_box(desk, mug_pos + Vector3(0.052, 0.055, 0.0), Vector3(0.026, 0.055, 0.015), mug_mat)

	for s_idx: int in range(2):
		var steam := CPUParticles3D.new()
		steam.position = mug_pos + Vector3(-0.012 + float(s_idx) * 0.024, 0.12, 0.0)
		steam.amount = 10
		steam.lifetime = 2.8
		steam.preprocess = float(s_idx) * 1.3
		steam.direction = Vector3(0.0, 1.0, 0.0)
		steam.spread = 10.0
		steam.initial_velocity_min = 0.08
		steam.initial_velocity_max = 0.14
		steam.gravity = Vector3(0.02, 0.04, 0.0)
		var sm := SphereMesh.new()
		sm.radius = 0.011
		sm.height = 0.022
		sm.material = _make_mat(Color(0.95, 0.94, 0.90), 1.0, 0.0, 0.18)
		steam.mesh = sm
		desk.add_child(steam)

	# На столе: тёмно-зелёный жёсткий кейс от винтовки (#2D332C) с 2 серыми защёлками и ручкой
	var case_root := Node3D.new()
	case_root.position = Vector3(0.18, 0.785, -0.04)
	case_root.rotation_degrees.y = 11.0
	desk.add_child(case_root)
	var case_mat := _make_mat(Color.html("#2D332C"), 0.65, 0.1)
	var latch_mat := _make_mat(Color(0.62, 0.64, 0.66), 0.35, 0.6)
	_add_box(case_root, Vector3(0.0, 0.055, 0.0), Vector3(0.76, 0.11, 0.24), case_mat)
	_add_box(case_root, Vector3(-0.18, 0.055, 0.122), Vector3(0.05, 0.045, 0.015), latch_mat)
	_add_box(case_root, Vector3(0.18, 0.055, 0.122), Vector3(0.05, 0.045, 0.015), latch_mat)
	_add_box(case_root, Vector3(0.0, 0.055, 0.135), Vector3(0.13, 0.025, 0.025), case_mat)

	# Стопка разъехавшихся бумаг СВЕРХУ НА КЕЙСЕ, чтобы кейс не перекрывал их
	var paper_mat := _make_mat(Color(0.90, 0.87, 0.80), 0.88)
	for pi: int in range(4):
		_add_box(
			case_root,
			Vector3(-0.12 + float(pi) * 0.014, 0.114 + float(pi) * 0.005, float(pi) * 0.008),
			Vector3(0.24, 0.004, 0.19),
			paper_mat,
			Vector3(0.0, -8.0 + float(pi) * 6.5, 0.0)
		)

	# ПОД столом: две картонные коробки друг на друге Redbook со скотчем (один отклеившийся уголок)
	var hand_font: Font = load("res://assets/fonts/handwriting.ttf") as Font
	var card_a := _make_mat(Color(0.56, 0.42, 0.28), 0.90)
	var card_b := _make_mat(Color(0.52, 0.38, 0.25), 0.92)
	var tape_mat := _make_mat(Color(0.76, 0.67, 0.46), 0.45)

	# Нижняя коробка
	var box1 := Node3D.new()
	box1.position = Vector3(-0.08, 0.18, 0.02)
	box1.rotation_degrees.y = 6.0
	desk.add_child(box1)
	_add_box(box1, Vector3.ZERO, Vector3(0.46, 0.36, 0.38), card_a)
	_add_box(box1, Vector3(0.0, 0.182, 0.0), Vector3(0.47, 0.008, 0.055), tape_mat)
	_add_box(box1, Vector3(0.232, 0.12, 0.0), Vector3(0.008, 0.12, 0.055), tape_mat)
	var lbl1 := Label3D.new()
	lbl1.text = "Redbook"
	if hand_font != null:
		lbl1.font = hand_font
	lbl1.font_size = 38
	lbl1.pixel_size = 0.0022
	lbl1.modulate = Color(0.62, 0.16, 0.14)
	lbl1.position = Vector3(0.0, 0.0, 0.193)
	lbl1.rotation_degrees.z = -3.0
	lbl1.outline_size = 4
	lbl1.outline_modulate = Color(0.45, 0.10, 0.09)
	box1.add_child(lbl1)

	# Верхняя коробка (меньше), со скотчем и отклеившимся уголком
	var box2 := Node3D.new()
	box2.position = Vector3(0.02, 0.49, 0.0)
	box2.rotation_degrees.y = -9.0
	desk.add_child(box2)
	_add_box(box2, Vector3.ZERO, Vector3(0.36, 0.26, 0.30), card_b)
	_add_box(box2, Vector3(0.0, 0.132, 0.0), Vector3(0.37, 0.008, 0.05), tape_mat)
	_add_box(box2, Vector3(-0.185, 0.146, 0.015), Vector3(0.05, 0.006, 0.05), tape_mat, Vector3(14.0, 0.0, 28.0))
	var lbl2 := Label3D.new()
	lbl2.text = "Redbook"
	if hand_font != null:
		lbl2.font = hand_font
	lbl2.font_size = 32
	lbl2.pixel_size = 0.0020
	lbl2.modulate = Color(0.60, 0.15, 0.13)
	lbl2.position = Vector3(0.0, 0.0, 0.153)
	lbl2.rotation_degrees.z = 2.5
	lbl2.outline_size = 4
	lbl2.outline_modulate = Color(0.45, 0.10, 0.09)
	box2.add_child(lbl2)


func _build_floor_clutter(extra: Node3D) -> void:
	# Следы ботинок: по всей длине пола от левого края к доске и у стола
	var print_mat := _make_mat(Color(0.04, 0.03, 0.02), 0.95, 0.0, 0.44)
	var steps: Array[Dictionary] = [
		{"pos": Vector3(-2.45, 0.011, 1.15), "rot": 58.0},
		{"pos": Vector3(-2.05, 0.011, 1.05), "rot": 60.0},
		{"pos": Vector3(-1.6, 0.011, 0.95), "rot": 62.0},
		{"pos": Vector3(-1.1, 0.011, 0.78), "rot": 66.0},
		{"pos": Vector3(-0.6, 0.011, 0.62), "rot": 64.0},
		{"pos": Vector3(-0.1, 0.011, 0.48), "rot": 68.0},
		{"pos": Vector3(0.35, 0.011, 0.34), "rot": 70.0},
		{"pos": Vector3(1.52, 0.011, 0.28), "rot": -22.0},
		{"pos": Vector3(1.68, 0.011, 0.16), "rot": -18.0},
	]
	for st: Dictionary in steps:
		_add_box(extra, st["pos"] as Vector3, Vector3(0.11, 0.004, 0.26), print_mat, Vector3(0.0, float(st["rot"]), 0.0))

	# Разноцветные мелки по всему полу (лево, центр, право)
	var chalks: Array[Dictionary] = [
		{"pos": Vector3(-2.30, 0.014, 0.85), "col": Color.html("#FFCF1F"), "rot": -35.0},
		{"pos": Vector3(-1.82, 0.014, 1.28), "col": Color.html("#3A6FD8"), "rot": 48.0},
		{"pos": Vector3(-1.15, 0.014, 1.15), "col": Color.html("#C8372D"), "rot": 24.0},
		{"pos": Vector3(-0.35, 0.014, 0.92), "col": Color.html("#3A6FD8"), "rot": -42.0},
		{"pos": Vector3(0.22, 0.014, 0.72), "col": Color.html("#FFCF1F"), "rot": 68.0},
		{"pos": Vector3(1.38, 0.014, 0.45), "col": Color(0.22, 0.72, 0.34), "rot": -15.0},
	]
	for ch: Dictionary in chalks:
		_add_cyl(extra, ch["pos"] as Vector3, 0.011, 0.011, 0.085, _make_mat(ch["col"] as Color, 0.92), Vector3(90.0, float(ch["rot"]), 0.0))

	# Ручки раскиданы по всему полу
	var pen_mat := _make_mat(Color(0.14, 0.16, 0.24), 0.45, 0.2)
	for pn: Array in [
		[Vector3(-2.15, 0.010, 0.65), -24.0],
		[Vector3(-1.55, 0.010, 1.24), 65.0],
		[Vector3(-0.78, 0.010, 1.08), 35.0],
		[Vector3(0.12, 0.010, 0.88), -52.0],
		[Vector3(1.85, 0.010, 0.42), 12.0],
	]:
		_add_cyl(extra, pn[0] as Vector3, 0.006, 0.006, 0.13, pen_mat, Vector3(90.0, float(pn[1]), 0.0))

	# Скомканные бумажки и смятая банка по всей поверхности пола
	var crump_mat := _make_mat(Color(0.86, 0.83, 0.76), 0.95)
	for cp: Vector3 in [
		Vector3(-2.55, 0.032, 0.95),
		Vector3(-1.95, 0.030, 0.72),
		Vector3(-1.42, 0.032, 0.84),
		Vector3(-0.42, 0.030, 1.18),
		Vector3(0.48, 0.030, 0.22),
		Vector3(1.42, 0.032, -0.08),
		Vector3(2.15, 0.032, 0.76),
	]:
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.034
		sm.height = 0.056
		sm.radial_segments = 6
		sm.rings = 3
		sp.mesh = sm
		sp.position = cp
		sp.material_override = crump_mat
		extra.add_child(sp)

	var can_mat := _make_mat(Color(0.74, 0.20, 0.18), 0.35, 0.5)
	_add_cyl(extra, Vector3(-0.08, 0.032, 1.05), 0.028, 0.032, 0.095, can_mat, Vector3(84.0, 48.0, 0.0))
