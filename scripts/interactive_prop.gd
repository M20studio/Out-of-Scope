class_name InteractiveProp
extends StaticBody3D

## Интерактивный проп на слое 2 (LAYER_PROP).
## Выстрел в проп НЕ поднимает панику/пульс и НЕ меняет Цель:
## цена — ровно один патрон из пяти.

enum Template { SCATTER_BURST, LURE_NOISE, STATE_TOGGLE_CLEAR, DECOY_TRAP }

const LAYER_PROP: int = 2
const GROUP: StringName = &"interactive_prop"
const SHAPE_NAME: String = "Shape"
const HINGE_NAME: String = "Hinge"

const HIT_RADIUS_MIN: float = 0.55
const GENEROSITY_MIN: float = 1.6
const GENEROSITY_MAX: float = 2.0

signal effect_fired(effect: Dictionary)
signal toggled()

@export var prop_id: StringName = &""
@export var prop_label: String = "Объект"
@export var template: Template = Template.SCATTER_BURST

@export var core_radius: float = 0.35
@export var core_height: float = 0.0
@export var core_offset: Vector3 = Vector3.ZERO
@export_range(1.6, 2.0) var generosity: float = 1.8

@export var fuse_time: float = 0.0

@export var scatter_radius: float = 0.0
@export var scatter_time: float = 0.0
@export var knockdown_radius: float = 0.0
@export var soot: float = 0.0
@export var lure_radius: float = 0.0
@export var lure_time: float = 0.0

@export var toggle_rotation_deg: Vector3 = Vector3.ZERO
@export var toggle_offset: Vector3 = Vector3.ZERO
@export var toggle_time: float = 0.35

@export var event_flag: StringName = &""
@export var reusable: bool = false

var _spent: bool = false
var _fuse_left: float = 0.0
var _toggle_t: float = 0.0
var _toggling: bool = false
var _hinge_rest_rotation: Vector3 = Vector3.ZERO
var _hinge_rest_position: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(GROUP, true)
	collision_layer = LAYER_PROP
	collision_mask = 0
	var hinge: Node3D = get_node_or_null(HINGE_NAME) as Node3D
	if hinge != null:
		_hinge_rest_rotation = hinge.rotation_degrees
		_hinge_rest_position = hinge.position
	rebuild_shape()


func _process(delta: float) -> void:
	tick(delta)


static func template_defaults(for_template: Template) -> Dictionary:
	match for_template:
		Template.SCATTER_BURST:
			return {
				"generosity": 1.9,
				"scatter_radius": 9.0,
				"scatter_time": 10.0,
				"knockdown_radius": 3.2,
				"soot": 0.75,
			}
		Template.LURE_NOISE:
			return {
				"generosity": 1.8,
				"lure_radius": 14.0,
				"lure_time": 6.0,
			}
		Template.STATE_TOGGLE_CLEAR:
			return {
				"generosity": 1.7,
				"toggle_rotation_deg": Vector3(0.0, -90.0, 0.0),
				"toggle_time": 0.45,
				"scatter_radius": 4.5,
				"scatter_time": 5.0,
			}
		Template.DECOY_TRAP:
			return {
				"generosity": 2.0,
				"toggle_rotation_deg": Vector3(-90.0, 0.0, 0.0),
				"toggle_time": 0.30,
			}
	return {}


func configure(for_template: Template, overrides: Dictionary = {}) -> void:
	template = for_template
	var known: Dictionary = {}
	for entry: Dictionary in get_property_list():
		known[entry["name"]] = true

	for source: Dictionary in [template_defaults(for_template), overrides]:
		for key: String in source:
			assert(known.has(key), "Нет такого поля у InteractiveProp: " + key)
			set(key, source[key])


func shoot() -> Dictionary:
	if _spent and not reusable:
		return {"accepted": false, "fused": false, "reason": &"spent"}
	if _fuse_left > 0.0:
		return {"accepted": false, "fused": true, "reason": &"burning"}
	if fuse_time > 0.0:
		_fuse_left = fuse_time
		return {"accepted": true, "fused": true, "reason": &"fuse"}
	_detonate()
	return {"accepted": true, "fused": false, "reason": &"fired"}


func tick(delta: float) -> void:
	if _fuse_left > 0.0:
		_fuse_left = maxf(_fuse_left - delta, 0.0)
		if is_zero_approx(_fuse_left):
			_detonate()
		return
	if _toggling:
		_advance_toggle(delta)


func is_spent() -> bool:
	return _spent


func is_burning() -> bool:
	return _fuse_left > 0.0


func fuse_left() -> float:
	return _fuse_left


func effect() -> Dictionary:
	return {
		"prop_id": prop_id,
		"prop_label": prop_label,
		"template": template,
		"position": core_center(),
		"scatter_radius": scatter_radius,
		"scatter_time": scatter_time,
		"knockdown_radius": knockdown_radius,
		"soot": soot,
		"lure_radius": lure_radius,
		"lure_time": lure_time,
		"event_flag": event_flag,
	}


func _detonate() -> void:
	_spent = true
	_fuse_left = 0.0
	if _has_toggle():
		_toggling = true
		_toggle_t = 0.0
		if toggle_time <= 0.0:
			_advance_toggle(1.0)
	emit_signal("effect_fired", effect())


func _has_toggle() -> bool:
	if get_node_or_null(HINGE_NAME) == null:
		return false
	return toggle_rotation_deg != Vector3.ZERO or toggle_offset != Vector3.ZERO


func _advance_toggle(delta: float) -> void:
	var hinge: Node3D = get_node_or_null(HINGE_NAME) as Node3D
	if hinge == null:
		_toggling = false
		return
	_toggle_t = 1.0 if toggle_time <= 0.0 else minf(_toggle_t + delta / toggle_time, 1.0)
	var eased: float = smoothstep(0.0, 1.0, _toggle_t)
	hinge.rotation_degrees = _hinge_rest_rotation + toggle_rotation_deg * eased
	hinge.position = _hinge_rest_position + toggle_offset * eased
	if _toggle_t >= 1.0:
		_toggling = false
		emit_signal("toggled")


func toggle_progress() -> float:
	return _toggle_t


func hit_radius() -> float:
	var scale_val: float = clampf(generosity, GENEROSITY_MIN, GENEROSITY_MAX)
	return maxf(core_radius * scale_val, HIT_RADIUS_MIN)


func hit_shape() -> Shape3D:
	var radius: float = hit_radius()
	if core_height <= 0.0:
		var sphere := SphereShape3D.new()
		sphere.radius = radius
		return sphere
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = core_height + radius * 2.0
	return capsule


func shape_center() -> Vector3:
	return core_offset + Vector3.UP * core_height * 0.5


func rebuild_shape() -> CollisionShape3D:
	var node: CollisionShape3D = get_node_or_null(SHAPE_NAME) as CollisionShape3D
	if node == null:
		node = CollisionShape3D.new()
		node.name = SHAPE_NAME
		add_child(node)
	node.shape = hit_shape()
	node.position = shape_center()
	return node


func core_center() -> Vector3:
	return to_global(shape_center())


func ray_hits_core(origin: Vector3, direction: Vector3, max_dist: float = 400.0) -> bool:
	var core_a: Vector3 = to_global(core_offset)
	var core_b: Vector3 = to_global(core_offset + Vector3.UP * core_height)
	var points: PackedVector3Array = Geometry3D.get_closest_points_between_segments(
		origin, origin + direction.normalized() * max_dist, core_a, core_b)
	return points[0].distance_to(points[1]) <= core_radius
