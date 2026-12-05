extends Node3D
## 3D-диорама главного меню: снайпер опирается на винтовку, ноги крестом, палец точно в носу.

var menu_camera: Camera3D = null
var _built: bool = false
var _anim_time: float = 0.0

var _sniper_root: Node3D = null
var _torso_pivot: Node3D = null
var _head_pivot: Node3D = null
var _right_arm_node: Node3D = null
var _right_hand_pivot: Node3D = null
var _right_hand_base_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_build_diorama()


func set_menu_active(active: bool) -> void:
	_ensure_built()
	visible = active
	if menu_camera != null:
		menu_camera.current = active


func update_diorama(delta: float) -> void:
	if not visible or not _built:
		return
	_anim_time += delta

	# Лёгкое дыхание и покачивание корпуса
	var breath: float = sin(_anim_time * 1.65)
	if _torso_pivot != null:
		_torso_pivot.position.y = 0.90 + breath * 0.010

	# Задумчивый наклон головы в такт ковырянию
	if _head_pivot != null:
		_head_pivot.rotation.z = -0.05 + sin(_anim_time * 2.2) * 0.025
		_head_pivot.rotation.x = 0.04 + sin(_anim_time * 4.4) * 0.018

	# Пальцем в носу: мелкое ковыряющее движение прямо в точке ноздри
	if _right_hand_pivot != null:
		var pick: float = sin(_anim_time * 8.5)
		var twist: float = cos(_anim_time * 5.0)
		_right_hand_pivot.position = _right_hand_base_pos + Vector3(twist * 0.006, pick * 0.014, pick * 0.008)
		_right_hand_pivot.rotation.z = 0.15 + twist * 0.14


func _build_diorama() -> void:
	menu_camera = Camera3D.new()
	menu_camera.name = "MenuCamera"
	menu_camera.fov = 42.0
	add_child(menu_camera)
	menu_camera.look_at_from_position(Vector3(0.0, 1.28, 3.45), Vector3(0.0, 1.12, 0.0), Vector3.UP)

	# Строго один источник света с тенью, чтобы не было двойной тени
	var key_light: DirectionalLight3D = DirectionalLight3D.new()
	key_light.name = "MenuKeyLight"
	key_light.light_color = Color(1.0, 0.90, 0.78)
	key_light.light_energy = 1.65
	key_light.shadow_enabled = true
	key_light.rotation = Vector3(-0.56, -0.45, 0.0)
	add_child(key_light)

	var fill_light: OmniLight3D = OmniLight3D.new()
	fill_light.name = "MenuFillLight"
	fill_light.position = Vector3(-1.8, 2.2, 1.6)
	fill_light.light_color = Color(0.55, 0.70, 0.92)
	fill_light.light_energy = 1.1
	fill_light.omni_range = 10.0
	fill_light.shadow_enabled = false
	add_child(fill_light)

	var floor_mat: StandardMaterial3D = _make_mat(Color(0.15, 0.14, 0.14), 0.92, 0.0)
	var wall_mat: StandardMaterial3D = _make_mat(Color(0.22, 0.17, 0.15), 0.90, 0.0)
	var wall_trim_mat: StandardMaterial3D = _make_mat(Color(0.13, 0.11, 0.10), 0.85, 0.05)
	var crate_mat: StandardMaterial3D = _make_mat(Color(0.42, 0.28, 0.16), 0.85, 0.02)
	var crate_dark_mat: StandardMaterial3D = _make_mat(Color(0.27, 0.17, 0.09), 0.88, 0.05)

	# Широкие пол и стена (закрывают любые соотношения сторон экрана при expand)
	_add_box(self, Vector3(24.0, 0.2, 14.0), Vector3(0.0, -0.1, -1.0), Vector3.ZERO, floor_mat)
	_add_box(self, Vector3(24.0, 10.0, 0.30), Vector3(0.0, 4.8, -1.25), Vector3.ZERO, wall_mat)
	_add_box(self, Vector3(24.0, 0.18, 0.34), Vector3(0.0, 0.09, -1.20), Vector3.ZERO, wall_trim_mat)
	_add_box(self, Vector3(0.28, 10.0, 0.36), Vector3(-2.3, 4.8, -1.16), Vector3.ZERO, wall_trim_mat)
	_add_box(self, Vector3(0.28, 10.0, 0.36), Vector3(2.4, 4.8, -1.16), Vector3.ZERO, wall_trim_mat)

	# Ящик с кружкой кофе (без частиц/шариков пара!) и патронами
	var crate: Node3D = Node3D.new()
	crate.name = "AmmoCrate"
	crate.position = Vector3(1.94, 0.0, -0.32)
	crate.rotation = Vector3(0.0, -0.32, 0.0)
	add_child(crate)
	_add_box(crate, Vector3(0.76, 0.72, 0.62), Vector3(0.0, 0.36, 0.0), Vector3.ZERO, crate_mat)
	_add_box(crate, Vector3(0.80, 0.08, 0.66), Vector3(0.0, 0.69, 0.0), Vector3.ZERO, crate_dark_mat)
	_add_box(crate, Vector3(0.80, 0.08, 0.66), Vector3(0.0, 0.06, 0.0), Vector3.ZERO, crate_dark_mat)

	var mug_mat: StandardMaterial3D = _make_mat(Color(0.80, 0.20, 0.16), 0.35, 0.1)
	var coffee_mat: StandardMaterial3D = _make_mat(Color(0.10, 0.06, 0.03), 0.20, 0.0)
	_add_cylinder(crate, 0.065, 0.060, 0.13, Vector3(-0.14, 0.795, 0.08), Vector3.ZERO, mug_mat)
	_add_cylinder(crate, 0.055, 0.055, 0.01, Vector3(-0.14, 0.858, 0.08), Vector3.ZERO, coffee_mat)

	var brass_mat: StandardMaterial3D = _make_mat(Color(0.80, 0.64, 0.24), 0.30, 0.75)
	_add_box(crate, Vector3(0.22, 0.09, 0.14), Vector3(0.14, 0.775, -0.05), Vector3(0.0, 0.25, 0.0), crate_dark_mat)
	_add_cylinder(crate, 0.012, 0.012, 0.08, Vector3(0.20, 0.77, 0.14), Vector3(0.0, 0.0, 1.57), brass_mat)

	# Снайпер справа в кадре
	_sniper_root = Node3D.new()
	_sniper_root.name = "LazySniper"
	_sniper_root.position = Vector3(1.08, 0.0, 0.10)
	_sniper_root.rotation = Vector3(0.0, -0.22, 0.0)
	add_child(_sniper_root)

	_build_sniper_character(_sniper_root)


func _build_sniper_character(root: Node3D) -> void:
	var coat_mat: StandardMaterial3D = _make_mat(Color(0.22, 0.29, 0.20), 0.82, 0.04)
	var coat_dark_mat: StandardMaterial3D = _make_mat(Color(0.15, 0.20, 0.14), 0.86, 0.05)
	var pants_mat: StandardMaterial3D = _make_mat(Color(0.18, 0.19, 0.22), 0.84, 0.02)
	var boots_mat: StandardMaterial3D = _make_mat(Color(0.10, 0.08, 0.07), 0.55, 0.12)
	var skin_mat: StandardMaterial3D = _make_mat(Color(0.92, 0.75, 0.62), 0.68, 0.0)
	var beret_mat: StandardMaterial3D = _make_mat(Color(0.72, 0.14, 0.16), 0.78, 0.02)
	var glasses_mat: StandardMaterial3D = _make_mat(Color(0.05, 0.05, 0.07), 0.12, 0.65)
	var frame_mat: StandardMaterial3D = _make_mat(Color(0.75, 0.64, 0.28), 0.25, 0.85)
	var gun_metal_mat: StandardMaterial3D = _make_mat(Color(0.14, 0.15, 0.17), 0.38, 0.80)
	var gun_stock_mat: StandardMaterial3D = _make_mat(Color(0.30, 0.20, 0.12), 0.68, 0.08)
	var scope_lens_mat: StandardMaterial3D = _make_mat(Color(0.20, 0.62, 0.78), 0.10, 0.45)

	# --- Скрещённые у щиколоток ноги ---
	var left_hip: Vector3 = Vector3(-0.11, 0.86, 0.0)
	var left_ankle: Vector3 = Vector3(-0.14, 0.06, 0.02)
	_place_limb(root, left_hip, left_ankle, 0.085, 0.056, pants_mat)
	_add_box(root, Vector3(0.12, 0.10, 0.24), Vector3(-0.14, 0.05, 0.07), Vector3.ZERO, boots_mat)

	var right_hip: Vector3 = Vector3(0.11, 0.86, 0.02)
	var right_knee: Vector3 = Vector3(0.04, 0.46, 0.12)
	var right_ankle: Vector3 = Vector3(-0.18, 0.08, 0.14)
	_place_limb(root, right_hip, right_knee, 0.082, 0.068, pants_mat)
	_place_limb(root, right_knee, right_ankle, 0.066, 0.054, pants_mat)
	_add_box(root, Vector3(0.11, 0.09, 0.22), Vector3(-0.18, 0.07, 0.18), Vector3(0.18, -0.25, -0.10), boots_mat)

	# --- Вертикальная снайперская винтовка слева, на которую он опирается ---
	var rifle: Node3D = Node3D.new()
	rifle.name = "LeaningRifle"
	rifle.position = Vector3(-0.38, 0.0, 0.12)
	rifle.rotation = Vector3(0.02, 0.08, -0.06)
	root.add_child(rifle)
	_add_box(rifle, Vector3(0.07, 0.38, 0.15), Vector3(0.0, 0.19, 0.0), Vector3.ZERO, gun_stock_mat)
	_add_box(rifle, Vector3(0.075, 0.04, 0.16), Vector3(0.0, 0.02, 0.0), Vector3.ZERO, boots_mat)
	_add_box(rifle, Vector3(0.07, 0.42, 0.11), Vector3(0.0, 0.56, 0.02), Vector3.ZERO, gun_stock_mat)
	_add_box(rifle, Vector3(0.06, 0.34, 0.08), Vector3(0.0, 0.62, 0.03), Vector3.ZERO, gun_metal_mat)
	_add_cylinder(rifle, 0.018, 0.016, 0.72, Vector3(0.0, 1.08, 0.03), Vector3.ZERO, gun_metal_mat)
	_add_box(rifle, Vector3(0.045, 0.10, 0.045), Vector3(0.0, 1.45, 0.03), Vector3.ZERO, gun_metal_mat)
	_add_box(rifle, Vector3(0.03, 0.05, 0.05), Vector3(0.0, 0.65, 0.09), Vector3.ZERO, gun_metal_mat)
	_add_cylinder(rifle, 0.032, 0.026, 0.30, Vector3(0.0, 0.68, 0.12), Vector3.ZERO, gun_metal_mat)
	_add_cylinder(rifle, 0.028, 0.028, 0.02, Vector3(0.0, 0.83, 0.12), Vector3.ZERO, scope_lens_mat)

	# --- Торс в плаще ---
	_torso_pivot = Node3D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position = Vector3(-0.03, 0.90, 0.0)
	_torso_pivot.rotation = Vector3(0.02, 0.0, 0.04)
	root.add_child(_torso_pivot)

	_add_cylinder(_torso_pivot, 0.19, 0.24, 0.36, Vector3(0.0, 0.04, 0.0), Vector3.ZERO, coat_mat)
	_add_box(_torso_pivot, Vector3(0.38, 0.46, 0.24), Vector3(0.0, 0.34, 0.0), Vector3.ZERO, coat_mat)
	_add_box(_torso_pivot, Vector3(0.40, 0.06, 0.26), Vector3(0.0, 0.16, 0.0), Vector3.ZERO, boots_mat)
	_add_box(_torso_pivot, Vector3(0.08, 0.07, 0.03), Vector3(0.0, 0.16, 0.13), Vector3.ZERO, frame_mat)
	_add_box(_torso_pivot, Vector3(0.11, 0.20, 0.04), Vector3(-0.10, 0.46, 0.12), Vector3(0.0, 0.0, 0.22), coat_dark_mat)
	_add_box(_torso_pivot, Vector3(0.11, 0.20, 0.04), Vector3(0.10, 0.46, 0.12), Vector3(0.0, 0.0, -0.22), coat_dark_mat)
	_add_cylinder(_torso_pivot, 0.15, 0.17, 0.10, Vector3(0.0, 0.57, -0.01), Vector3.ZERO, coat_dark_mat)

	# --- Голова, нос, очки, берет ---
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 0.62, 0.01)
	_head_pivot.rotation = Vector3(0.04, 0.0, -0.05)
	_torso_pivot.add_child(_head_pivot)

	_add_cylinder(_head_pivot, 0.065, 0.075, 0.10, Vector3(0.0, 0.02, 0.0), Vector3.ZERO, skin_mat)
	_add_sphere(_head_pivot, 0.145, Vector3(0.0, 0.16, 0.01), skin_mat)
	# Крупный нос впереди лица
	_add_box(_head_pivot, Vector3(0.046, 0.056, 0.085), Vector3(0.0, 0.155, 0.16), Vector3(-0.20, 0.0, 0.0), skin_mat)
	_add_box(_head_pivot, Vector3(0.08, 0.018, 0.02), Vector3(0.01, 0.09, 0.135), Vector3(0.0, 0.0, 0.08), coat_dark_mat)
	_add_sphere(_head_pivot, 0.032, Vector3(-0.145, 0.16, 0.0), skin_mat)
	_add_sphere(_head_pivot, 0.032, Vector3(0.145, 0.16, 0.0), skin_mat)

	_add_box(_head_pivot, Vector3(0.095, 0.062, 0.028), Vector3(-0.062, 0.195, 0.145), Vector3(0.0, 0.08, -0.04), glasses_mat)
	_add_box(_head_pivot, Vector3(0.095, 0.062, 0.028), Vector3(0.062, 0.195, 0.145), Vector3(0.0, -0.08, 0.04), glasses_mat)
	_add_box(_head_pivot, Vector3(0.24, 0.012, 0.022), Vector3(0.0, 0.222, 0.148), Vector3.ZERO, frame_mat)

	var beret_node: Node3D = Node3D.new()
	beret_node.position = Vector3(0.03, 0.285, -0.01)
	beret_node.rotation = Vector3(-0.08, 0.0, -0.28)
	_head_pivot.add_child(beret_node)
	_add_cylinder(beret_node, 0.185, 0.145, 0.075, Vector3(0.02, 0.02, 0.0), Vector3.ZERO, beret_mat)
	_add_cylinder(beret_node, 0.148, 0.148, 0.025, Vector3(0.0, -0.02, 0.0), Vector3.ZERO, coat_dark_mat)
	_add_cylinder(beret_node, 0.012, 0.012, 0.04, Vector3(0.02, 0.07, 0.0), Vector3.ZERO, beret_mat)

	# --- Левая рука точно лежит на верхнем торце дула винтовки ---
	var l_shoulder: Vector3 = Vector3(-0.21, 0.50, 0.02)
	var l_elbow: Vector3 = Vector3(-0.34, 0.54, 0.10)
	var l_hand: Vector3 = Vector3(-0.27, 0.62, 0.16)
	_place_limb(_torso_pivot, l_shoulder, l_elbow, 0.056, 0.048, coat_mat)
	_place_limb(_torso_pivot, l_elbow, l_hand, 0.046, 0.040, coat_dark_mat)
	_add_sphere(_torso_pivot, 0.052, l_hand, skin_mat)

	# --- Правая рука: соединена точно от плеча -> локтя -> запястья -> ПАЛЕЦ ПРЯМО В НОС ---
	_right_arm_node = Node3D.new()
	_right_arm_node.name = "RightArmExact"
	_torso_pivot.add_child(_right_arm_node)

	var r_shoulder: Vector3 = Vector3(0.21, 0.50, 0.02)
	var r_elbow: Vector3 = Vector3(0.29, 0.44, 0.22)
	var r_wrist: Vector3 = Vector3(0.08, 0.68, 0.22)
	var nose_tip: Vector3 = Vector3(0.012, 0.765, 0.195)

	_place_limb(_right_arm_node, r_shoulder, r_elbow, 0.056, 0.048, coat_mat)
	_place_limb(_right_arm_node, r_elbow, r_wrist, 0.046, 0.038, coat_dark_mat)

	_right_hand_pivot = Node3D.new()
	_right_hand_pivot.name = "RightHandPivot"
	_right_hand_base_pos = r_wrist
	_right_hand_pivot.position = r_wrist
	_torso_pivot.add_child(_right_hand_pivot)

	_add_box(_right_hand_pivot, Vector3(0.062, 0.062, 0.062), Vector3.ZERO, Vector3.ZERO, skin_mat)
	# Вытянутый указательный палец идёт точно от кисти в ноздрю!
	_place_limb(_right_hand_pivot, Vector3.ZERO, nose_tip - r_wrist, 0.015, 0.010, skin_mat)


func _place_limb(parent: Node3D, p_a: Vector3, p_b: Vector3, r_top: float, r_bottom: float, mat: Material) -> void:
	var diff: Vector3 = p_b - p_a
	var length: float = diff.length()
	if length <= 0.001:
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bottom
	mesh.height = length
	mesh.radial_segments = 10
	mi.mesh = mesh
	mi.material_override = mat

	var up: Vector3 = diff / length
	var ref: Vector3 = Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT
	var right: Vector3 = ref.cross(up).normalized()
	var fwd: Vector3 = up.cross(right).normalized()
	mi.transform = Transform3D(Basis(right, up, fwd), (p_a + p_b) * 0.5)
	parent.add_child(mi)


func _make_mat(color: Color, roughness: float = 0.75, metallic: float = 0.05) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _add_cylinder(parent: Node3D, top_r: float, bottom_r: float, h: float, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bottom_r
	mesh.height = h
	mesh.radial_segments = 10
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
