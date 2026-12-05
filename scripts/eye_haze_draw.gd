extends Control
## Эффекты сухости глаз и конъюнктивита (красноватое раздражение и мутность без зелёного пятна).

var _blur: float = 0.0
var _conj: float = 0.0
var _time: float = 0.0


func set_state(blur_val: float, conj_val: float, t: float) -> void:
	_blur = blur_val
	_conj = conj_val
	_time = t
	queue_redraw()


func _draw() -> void:
	if _blur <= 0.01 and _conj <= 0.01:
		return
	var w: float = size.x
	var h: float = size.y
	var center: Vector2 = Vector2(w * 0.5, h * 0.5)
	var r: float = h * 0.34

	if _blur > 0.01:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.92, 0.94, 0.96, _blur * 0.30), true)
		draw_arc(center, r * 0.92, 0.0, TAU, 48, Color(0.95, 0.96, 0.98, _blur * 0.32), r * 0.25, true)

	if _conj > 0.01:
		draw_arc(center, r * 0.88, 0.0, TAU, 64, Color(0.84, 0.18, 0.16, _conj * 0.42), r * 0.24, true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.86, 0.65, 0.62, _conj * 0.18), true)
