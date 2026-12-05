extends Control
## Эффекты сухости глаз и конъюнктивита (красноватое раздражение и мутность без зелёного пятна).

var _blur: float = 0.0
var _conj: float = 0.0
var _time: float = 0.0
var _conj_tex: GradientTexture2D = null
var _conj_grad: Gradient = null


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
		# Гладкая красная пелена при воспалении/моргании от краёв до центра (без ступенек)
		if _conj_tex == null:
			_conj_grad = Gradient.new()
			_conj_grad.add_point(0.55, Color(0.86, 0.12, 0.12, 0.0))
			_conj_tex = GradientTexture2D.new()
			_conj_tex.gradient = _conj_grad
			_conj_tex.fill = GradientTexture2D.FILL_RADIAL
			_conj_tex.fill_from = Vector2(0.5, 0.5)
			_conj_tex.width = 128
			_conj_tex.height = 128
		_conj_grad.set_color(0, Color(0.86, 0.12, 0.12, pow(_conj, 1.65) * 0.36))
		_conj_grad.set_color(1, Color(0.86, 0.12, 0.12, pow(_conj, 1.25) * 0.48))
		_conj_grad.set_color(2, Color(0.86, 0.12, 0.12, _conj * 0.68))
		_conj_tex.fill_to = Vector2(0.5 + (r / maxf(w, 1.0)), 0.5)
		draw_texture_rect(_conj_tex, Rect2(Vector2.ZERO, size), false)
