extends Node3D
## 3D-диорама главного меню: ленивый снайпер в очках и берете ковыряет в носу, опёршись на винтовку.

var menu_camera: Camera3D = null
var _built: bool = false
var _anim_time: float = 0.0

var _sniper_root: Node3D = null
var _torso_pivot: Node3D = null
var _head_pivot: Node3D = null
var _right_arm_pivot: Node3D = null
var _right_forearm_pivot: Node3D = null
var _right_hand_pivot: Node3D = null
var _mug_steam_1: MeshInstance3D = null
var _mug_steam_2: MeshInstance3D = null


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

	# Ленивое дыхание и покачивание корпуса
	var breath: float = sin(_anim_time * 1.65)
	if _torso_pivot != null:
		_torso_pivot.position.y = 0.90 + breath * 0.012
		_torso_pivot.rotation.z = 0.075 + sin(_anim_time * 0.9) * 0.015

	# Задумчивый наклон головы в такт ковырянию
	if _head_pivot != null:
		_head_pivot.rotation.z = -0.10 + sin(_anim_time * 2.1) * 0.045
		_head_pivot.rotation.x = 0.08 + sin(_anim_time * 4.4) * 0.035

	# Анимация ковыряния в носу: активный цикл с короткими паузами "проверки"
	var cycle: float = fmod(_anim_time, 4.2)
	var pick_intensity: float = 1.0
	if cycle > 3.2:
		pick_intensity = 0.25
	var wiggle: float = sin(_anim_time * 7.8) * pick_intensity
	var bob: float = cos(_anim_time * 5.2) * pick_intensity

	if _right_arm_pivot != null:
		_right_arm_pivot.rotation.x = -0.82 + bob * 0.045
		_right_arm_pivot.rotation.z = -0.34 + wiggle * 0.04
	if _right_forearm_pivot != null:
		_right_forearm_pivot.rotation.x = -1.42 + wiggle * 0.09
		_right_forearm_pivot.rotation.z = 0.36 + bob * 0.06
	if _right_hand_pivot != null:
		_right_hand_pivot.rotation.z = wiggle * 0.16
		_right_hand_pivot.rotation.x = bob * 0.12

	# Пар над кружкой на ящике
	if _mug_steam_1 != null:
		_mug_steam_1.position.y = 0.89 + fmod(_anim_time * 0.18, 0.24)
		_mug_steam_1.rotation.y = _anim_time * 1.1
	if _mug_steam_2 != null:
		_mug_steam_2.position.y = 0.94 + fmod(_anim_time * 0.18 + 0.12, 0.24)
		_mug_steam_2.rotation.y = -_anim_time * 0.9


func _build_diorama() -> void:
	# Камера смотрит чуть левее центра, чтобы снайпер оказался в правой половине кадра (x = 1.1)
	menu_camera = Camera3D.new()
	menu_camera.name = "MenuCamera"
	menu_camera.fov = 42.0
	add_child(menu_camera)
	menu_camera.look_at_from_position(Vector3(0.05, 1.30, 3.35), Vector3(0.05, 1.12, 0.0), Vector3.UP)

	# Освещение диорамы: тёплый закатный ключ + мягкий контровой свет
	var key_light: DirectionalLight3D = DirectionalLight3D.new()
	key_light.name = "MenuKeyLight"
	key_light.light_color = Color(1.0, 0.87, 0.72)
	key_light.light_energy = 1.65
	key_light.shadow_enabled = true
	key_light.rotation = Vector3(-0.62, -0.55, 0.0)
	add_child(key_light)

	var warm_lamp: OmniLight3D = OmniLight3D.new()
	warm_lamp.name = "MenuWarmLamp"
	warm_lamp.position = Vector3(2.2, 2.3, 1.4)
	warm_lamp.light_color = Color(1.0, 0.68, 0.38)
	warm_lamp.light_energy = 2.6
	warm_lamp.omni_range = 8.0
	add_child(warm_lamp)

	var rim_light: OmniLight3D = OmniLight3D.new()
	rim_light.name = "MenuRimLight"
	rim_light.position = Vector3(-1.4, 2.1, -0.8)
	rim_light.light_color = Color(0.45, 0.64, 0.95)
	rim_light.light_energy = 1.4
	rim_light.omni_range = 7.5
	add_child(rim_light)

	# Материалы окружения
	var floor_mat: StandardMaterial3D = _make_mat(Color(0.16, 0.14, 0.13), 0.92, 0.0)
	var wall_mat: StandardMaterial3D = _make_mat(Color(0.24, 0.17, 0.15), 0.90, 0.0)
	var wall_trim_mat: StandardMaterial3D = _make_mat(Color(0.14, 0.11, 0.10), 0.85, 0.05)
	var crate_mat: StandardMaterial3D = _make_mat(Color(0.42, 0.28, 0.16), 0.85, 0.02)
	var crate_dark_mat: StandardMaterial3D = _make_mat(Color(0.27, 0.17, 0.09), 0.88, 0.05)

	# Пол (бетонная крыша / дощатый настил)
	_add_box(self, Vector3(9.0, 0.2, 6.0), Vector3(0.0, -0.1, -0.5), Vector3.ZERO, floor_mat)

	# Тёплая фактурная стена позади (левая часть свободна для кнопок меню)
	_add_box(self, Vector3(9.5, 4.8, 0.25), Vector3(0.0, 2.3, -1.25), Vector3.ZERO, wall_mat)
	_add_box(self, Vector3(9.5, 0.18, 0.30), Vector3(0.0, 0.09, -1.20), Vector3.ZERO, wall_trim_mat)
	_add_box(self, Vector3(0.28, 4.8, 0.32), Vector3(-2.3, 2.3, -1.16), Vector3.ZERO, wall_trim_mat)
	_add_box(self, Vector3(0.28, 4.8, 0.32), Vector3(2.4, 2.3, -1.16), Vector3.ZERO, wall_trim_mat)

	# Небольшая доска/ящик справа позади снайпера для уюта
	var crate: Node3D = Node3D.new()
	crate.name = "AmmoCrate"
	crate.position = Vector3(1.92, 0.0, -0.35)
	crate.rotation = Vector3(0.0, -0.32, 0.0)
	add_child(crate)
	_add_box(crate, Vector3(0.76, 0.72, 0.62), Vector3(0.0, 0.36, 0.0), Vector3.ZERO, crate_mat)
	_add_box(crate, Vector3(0.80, 0.08, 0.66), Vector3(0.0, 0.69, 0.0), Vector3.ZERO, crate_dark_mat)
	_add_box(crate, Vector3(0.80, 0.08, 0.66), Vector3(0.0, 0.06, 0.0), Vector3.ZERO, crate_dark_mat)

	# Кружка кофе и лёгкий пар на ящике
	var mug_mat: StandardMaterial3D = _make_mat(Color(0.82, 0.24, 0.18), 0.35, 0.1)
	var coffee_mat: StandardMaterial3D = _make_mat(Color(0.12, 0.07, 0.04), 0.2, 0.0)
	var steam_mat: StandardMaterial3D = _make_mat(Color(0.92, 0.92, 0.94, 0.32), 1.0, 0.0)
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_cylinder(crate, 0.065, 0.060, 0.13, Vector3(-0.14, 0.795, 0.08), Vector3.ZERO, mug_mat)
	_add_cylinder(crate, 0.055, 0.055, 0.01, Vector3(-0.14, 0.858, 0.08), Vector3.ZERO, coffee_mat)
	_mug_steam_1 = _add_sphere(crate, 0.032, Vector3(-0.14, 0.90, 0.08), steam_mat)
	_mug_steam_2 = _add_sphere(crate, 0.025, Vector3(-0.12, 0.96, 0.07), steam_mat)

	# Патронташ / коробка с патронами на ящике
	var brass_mat: StandardMaterial3D = _make_mat(Color(0.80, 0.64, 0.24), 0.30, 0.75)
	_add_box(crate, Vector3(0.22, 0.09, 0.14), Vector3(0.14, 0.775, -0.05), Vector3(0.0, 0.25, 0.0), crate_dark_mat)
	_add_cylinder(crate, 0.012, 0.012, 0.08, Vector3(0.20, 0.77, 0.14), Vector3(0.0, 0.0, 1.57), brass_mat)

	# Персонаж-снайпер на правой половине кадра (x = 1.1)
	_sniper_root = Node3D.new()
	_sniper_root.name = "LazySniper"
	_sniper_root.position = Vector3(1.10, 0.0, 0.08)
	_sniper_root.rotation = Vector3(0.0, -0.26, 0.0)
	add_child(_sniper_root)

	_build_sniper_character(_sniper_root)


func _build_sniper_character(root: Node3D) -> void:
	var coat_mat: StandardMaterial3D = _make_mat(Color(0.22, 0.29, 0.20), 0.82, 0.04)
	var coat_dark_mat: StandardMaterial3D = _make_mat(Color(0.15, 0.20, 0.14), 0.86, 0.05)
	var pants_mat: StandardMaterial3D = _make_mat(Color(0.18, 0.19, 0.22), 0.84, 0.02)
	var boots_mat: StandardMaterial3D = _make_mat(Color(0.10, 0.08, 0.07), 0.55, 0.12)
	var skin_mat: StandardMaterial3D = _make_mat(Color(0.92, 0.75, 0.62), 0.68, 0.0)
	var beret_mat: StandardMaterial3D = _make_mat(Color(0.68, 0.14, 0.18), 0.78, 0.02)
	var glasses_mat: StandardMaterial3D = _make_mat(Color(0.05, 0.05, 0.07), 0.12, 0.65)
	var frame_mat: StandardMaterial3D = _make_mat(Color(0.75, 0.64, 0.28), 0.25, 0.85)
	var gun_metal_mat: StandardMaterial3D = _make_mat(Color(0.14, 0.15, 0.17), 0.38, 0.80)
	var gun_stock_mat: StandardMaterial3D = _make_mat(Color(0.30, 0.20, 0.12), 0.68, 0.08)
	var scope_lens_mat: StandardMaterial3D = _make_mat(Color(0.20, 0.62, 0.78), 0.10, 0.45)

	# --- Скрещённые у щиколоток ноги (небрежная поза) ---
	# Опорная левая нога
	var left_leg: Node3D = Node3D.new()
	left_leg.name = "LeftLeg"
	left_leg.position = Vector3(-0.11, 0.86, 0.0)
	left_leg.rotation = Vector3(0.02, 0.0, -0.04)
	root.add_child(left_leg)
	_add_cylinder(left_leg, 0.085, 0.072, 0.42, Vector3(0.0, -0.21, 0.0), Vector3.ZERO, pants_mat)
	_add_cylinder(left_leg, 0.068, 0.056, 0.40, Vector3(0.0, -0.60, 0.0), Vector3.ZERO, pants_mat)
	_add_box(left_leg, Vector3(0.12, 0.10, 0.24), Vector3(0.0, -0.81, 0.05), Vector3.ZERO, boots_mat)

	# Правая нога скрещена поверх левой у щиколотки
	var right_hip: Node3D = Node3D.new()
	right_hip.name = "RightLegCrossed"
	right_hip.position = Vector3(0.11, 0.86, 0.02)
	right_hip.rotation = Vector3(-0.14, 0.10, -0.26)
	root.add_child(right_hip)
	_add_cylinder(right_hip, 0.082, 0.070, 0.42, Vector3(0.0, -0.20, 0.04), Vector3.ZERO, pants_mat)
	var right_shin: Node3D = Node3D.new()
	right_shin.position = Vector3(-0.02, -0.40, 0.07)
	right_shin.rotation = Vector3(0.20, 0.0, 0.56)
	right_hip.add_child(right_shin)
	_add_cylinder(right_shin, 0.066, 0.054, 0.41, Vector3(0.0, -0.20, 0.0), Vector3.ZERO, pants_mat)
	_add_box(right_shin, Vector3(0.11, 0.09, 0.22), Vector3(0.0, -0.42, 0.06), Vector3(0.28, -0.20, -0.15), boots_mat)

	# --- Вертикальная снайперская винтовка, на которую он опирается слева ---
	var rifle: Node3D = Node3D.new()
	rifle.name = "LeaningRifle"
	rifle.position = Vector3(-0.44, 0.0, 0.10)
	rifle.rotation = Vector3(0.02, 0.08, -0.05)
	root.add_child(rifle)
	# Приклад стоит на полу
	_add_box(rifle, Vector3(0.07, 0.38, 0.15), Vector3(0.0, 0.19, 0.0), Vector3.ZERO, gun_stock_mat)
	_add_box(rifle, Vector3(0.075, 0.04, 0.16), Vector3(0.0, 0.02, 0.0), Vector3.ZERO, boots_mat)
	# Ресивер и цевьё
	_add_box(rifle, Vector3(0.07, 0.42, 0.11), Vector3(0.0, 0.56, 0.02), Vector3.ZERO, gun_stock_mat)
	_add_box(rifle, Vector3(0.06, 0.34, 0.08), Vector3(0.0, 0.62, 0.03), Vector3.ZERO, gun_metal_mat)
	# Длинный ствол + ДТК
	_add_cylinder(rifle, 0.018, 0.016, 0.80, Vector3(0.0, 1.12, 0.03), Vector3.ZERO, gun_metal_mat)
	_add_box(rifle, Vector3(0.045, 0.10, 0.045), Vector3(0.0, 1.53, 0.03), Vector3.ZERO, gun_metal_mat)
	# Сложенные сошки
	_add_cylinder(rifle, 0.010, 0.010, 0.24, Vector3(-0.03, 0.96, 0.07), Vector3(0.08, 0.0, 0.0), gun_metal_mat)
	_add_cylinder(rifle, 0.010, 0.010, 0.24, Vector3(0.03, 0.96, 0.07), Vector3(0.08, 0.0, 0.0), gun_metal_mat)
	# Оптический прицел сбоку
	_add_box(rifle, Vector3(0.03, 0.05, 0.05), Vector3(0.0, 0.65, 0.09), Vector3.ZERO, gun_metal_mat)
	_add_cylinder(rifle, 0.032, 0.026, 0.30, Vector3(0.0, 0.68, 0.12), Vector3.ZERO, gun_metal_mat)
	_add_cylinder(rifle, 0.028, 0.028, 0.02, Vector3(0.0, 0.83, 0.12), Vector3.ZERO, scope_lens_mat)

	# --- Торс в плаще ---
	_torso_pivot = Node3D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position = Vector3(-0.03, 0.90, 0.0)
	_torso_pivot.rotation = Vector3(0.02, 0.0, 0.075)
	root.add_child(_torso_pivot)

	# Полы плаща и тело
	_add_cylinder(_torso_pivot, 0.19, 0.24, 0.36, Vector3(0.0, 0.04, 0.0), Vector3.ZERO, coat_mat)
	_add_box(_torso_pivot, Vector3(0.38, 0.46, 0.24), Vector3(0.0, 0.34, 0.0), Vector3.ZERO, coat_mat)
	# Пояс и пряжка
	_add_box(_torso_pivot, Vector3(0.40, 0.06, 0.26), Vector3(0.0, 0.16, 0.0), Vector3.ZERO, boots_mat)
	_add_box(_torso_pivot, Vector3(0.08, 0.07, 0.03), Vector3(0.0, 0.16, 0.13), Vector3.ZERO, frame_mat)
	# Лацканы и воротник
	_add_box(_torso_pivot, Vector3(0.11, 0.20, 0.04), Vector3(-0.10, 0.46, 0.12), Vector3(0.0, 0.0, 0.22), coat_dark_mat)
	_add_box(_torso_pivot, Vector3(0.11, 0.20, 0.04), Vector3(0.10, 0.46, 0.12), Vector3(0.0, 0.0, -0.22), coat_dark_mat)
	_add_cylinder(_torso_pivot, 0.15, 0.17, 0.10, Vector3(0.0, 0.57, -0.01), Vector3.ZERO, coat_dark_mat)

	# --- Голова, нос, очки, берет ---
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 0.62, 0.01)
	_head_pivot.rotation = Vector3(0.08, 0.0, -0.10)
	_torso_pivot.add_child(_head_pivot)

	# Шея и голова
	_add_cylinder(_head_pivot, 0.065, 0.075, 0.10, Vector3(0.0, 0.02, 0.0), Vector3.ZERO, skin_mat)
	_add_sphere(_head_pivot, 0.145, Vector3(0.0, 0.16, 0.01), skin_mat)
	# Выразительный крупный нос (мишень для пальца!)
	_add_box(_head_pivot, Vector3(0.045, 0.055, 0.075), Vector3(0.0, 0.155, 0.155), Vector3(-0.20, 0.0, 0.0), skin_mat)
	# Ухмылка
	_add_box(_head_pivot, Vector3(0.08, 0.018, 0.02), Vector3(0.01, 0.09, 0.135), Vector3(0.0, 0.0, 0.08), coat_dark_mat)
	# Уши
	_add_sphere(_head_pivot, 0.032, Vector3(-0.145, 0.16, 0.0), skin_mat)
	_add_sphere(_head_pivot, 0.032, Vector3(0.145, 0.16, 0.0), skin_mat)

	# Крутые тёмные очки-авиаторы
	_add_box(_head_pivot, Vector3(0.095, 0.062, 0.028), Vector3(-0.062, 0.195, 0.145), Vector3(0.0, 0.08, -0.04), glasses_mat)
	_add_box(_head_pivot, Vector3(0.095, 0.062, 0.028), Vector3(0.062, 0.195, 0.145), Vector3(0.0, -0.08, 0.04), glasses_mat)
	_add_box(_head_pivot, Vector3(0.24, 0.012, 0.022), Vector3(0.0, 0.222, 0.148), Vector3.ZERO, frame_mat)

	# Красный берет набекрень
	var beret_node: Node3D = Node3D.new()
	beret_node.position = Vector3(0.03, 0.285, -0.01)
	beret_node.rotation = Vector3(-0.08, 0.0, -0.28)
	_head_pivot.add_child(beret_node)
	_add_cylinder(beret_node, 0.185, 0.145, 0.075, Vector3(0.02, 0.02, 0.0), Vector3.ZERO, beret_mat)
	_add_cylinder(beret_node, 0.148, 0.148, 0.025, Vector3(0.0, -0.02, 0.0), Vector3.ZERO, coat_dark_mat)
	_add_cylinder(beret_node, 0.012, 0.012, 0.04, Vector3(0.02, 0.07, 0.0), Vector3.ZERO, beret_mat)

	# --- Левая рука опирается на ствол винтовки ---
	var left_arm: Node3D = Node3D.new()
	left_arm.name = "LeftArm"
	left_arm.position = Vector3(-0.22, 0.49, 0.01)
	left_arm.rotation = Vector3(-0.22, 0.0, -0.62)
	_torso_pivot.add_child(left_arm)
	_add_cylinder(left_arm, 0.056, 0.048, 0.27, Vector3(0.0, -0.13, 0.0), Vector3.ZERO, coat_mat)

	var left_forearm: Node3D = Node3D.new()
	left_forearm.position = Vector3(0.0, -0.25, 0.0)
	left_forearm.rotation = Vector3(-0.62, 0.0, 0.85)
	left_arm.add_child(left_forearm)
	_add_cylinder(left_forearm, 0.046, 0.040, 0.25, Vector3(0.0, -0.11, 0.0), Vector3.ZERO, coat_dark_mat)
	# Кисть, лежащая на верхнем торце приклада/ствола
	_add_sphere(left_forearm, 0.046, Vector3(0.0, -0.24, 0.01), skin_mat)

	# --- Правая рука согнута к лицу — указательный палец в носу! ---
	_right_arm_pivot = Node3D.new()
	_right_arm_pivot.name = "RightArmPivot"
	_right_arm_pivot.position = Vector3(0.22, 0.49, 0.02)
	_right_arm_pivot.rotation = Vector3(-0.82, 0.0, -0.34)
	_torso_pivot.add_child(_right_arm_pivot)
	_add_cylinder(_right_arm_pivot, 0.056, 0.048, 0.27, Vector3(0.0, -0.13, 0.0), Vector3.ZERO, coat_mat)

	_right_forearm_pivot = Node3D.new()
	_right_forearm_pivot.name = "RightForearmPivot"
	_right_forearm_pivot.position = Vector3(0.0, -0.25, 0.0)
	_right_forearm_pivot.rotation = Vector3(-1.42, 0.0, 0.36)
	_right_arm_pivot.add_child(_right_forearm_pivot)
	_add_cylinder(_right_forearm_pivot, 0.046, 0.038, 0.24, Vector3(0.0, -0.11, 0.0), Vector3.ZERO, coat_dark_mat)

	_right_hand_pivot = Node3D.new()
	_right_hand_pivot.name = "RightHandPivot"
	_right_hand_pivot.position = Vector3(0.0, -0.24, 0.0)
	_right_forearm_pivot.add_child(_right_hand_pivot)
	# Кулак + вытянутый указательный палец прямо к ноздре
	_add_box(_right_hand_pivot, Vector3(0.065, 0.065, 0.065), Vector3(0.0, -0.02, 0.0), Vector3.ZERO, skin_mat)
	_add_cylinder(_right_hand_pivot, 0.013, 0.010, 0.085, Vector3(-0.015, -0.065, 0.015), Vector3(0.25, 0.0, 0.25), skin_mat)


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
