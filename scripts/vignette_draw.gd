extends Control
## Затемнение, покраснение при укусе комара и красный пульс при риске инфаркта.

var _darkness: float = 0.0
var _panic: float = 0.0
var _blood_red: float = 0.0
var _time: float = 0.0


func set_state(dark_val: float, panic_val: float, blood_val: float, t: float) -> void:
	_darkness = dark_val
	_panic = panic_val
	_blood_red = blood_val
	_time = t
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var center: Vector2 = Vector2(w * 0.5, h * 0.5)
	var r: float = h * 0.34

	if _darkness > 0.01:
		draw_circle(center, r, Color(0.0, 0.0, 0.0, _darkness * 0.50))
		draw_arc(center, r * 0.85, 0.0, TAU, 64, Color(0.0, 0.0, 0.0, _darkness * 0.72), r * 0.32, true)

	if _blood_red > 0.01:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.82, 0.08, 0.08, _blood_red * 0.22), true)
		draw_arc(center, r * 0.90, 0.0, TAU, 64, Color(0.88, 0.08, 0.10, _blood_red * 0.48), r * 0.22, true)

	if _panic >= 0.55:
		var pulse: float = 0.5 + 0.5 * sin(_time * 10.0)
		var red_a: float = ((_panic - 0.55) / 0.45) * (0.20 + pulse * 0.25)
		draw_arc(center, r * 0.93, 0.0, TAU, 64, Color(0.88, 0.08, 0.08, red_a), r * 0.14, true)
