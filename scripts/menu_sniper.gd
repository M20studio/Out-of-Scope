extends Node3D
## Логика 3D-диорамы главного меню (вся сцена собрана физически в scenes/menu_sniper.tscn).

@onready var menu_camera: Camera3D = $MenuCamera
@onready var _torso_pivot: Node3D = $LazySniper/TorsoPivot
@onready var _head_pivot: Node3D = $LazySniper/TorsoPivot/HeadPivot
@onready var _right_hand_pivot: Node3D = $LazySniper/TorsoPivot/RightHandPivot

var _anim_time: float = 0.0
var _right_hand_base_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	if _right_hand_pivot != null:
		_right_hand_base_pos = _right_hand_pivot.position


func set_menu_active(active: bool) -> void:
	visible = active
	if menu_camera != null:
		menu_camera.current = active


func update_diorama(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta

	var breath: float = sin(_anim_time * 1.65)
	if _torso_pivot != null:
		_torso_pivot.position.y = 0.90 + breath * 0.010

	if _head_pivot != null:
		_head_pivot.rotation.z = -0.05 + sin(_anim_time * 2.2) * 0.025
		_head_pivot.rotation.x = 0.04 + sin(_anim_time * 4.4) * 0.018

	if _right_hand_pivot != null:
		var pick: float = sin(_anim_time * 8.5)
		var twist: float = cos(_anim_time * 5.0)
		_right_hand_pivot.position = _right_hand_base_pos + Vector3(twist * 0.006, pick * 0.014, pick * 0.008)
		_right_hand_pivot.rotation.z = 0.15 + twist * 0.14
