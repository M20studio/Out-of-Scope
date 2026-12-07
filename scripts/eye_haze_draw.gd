extends Control
## Эффекты сухости глаз и конъюнктивита (гладкая радиальная пелена от краёв до центра).

var _blur: float = 0.0
var _conj: float = 0.0
var _time: float = 0.0
var _blur_tex: GradientTexture2D = null
var _blur_grad: Gradient = null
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
	if w <= 1.0 or h <= 1.0:
		return
	var r: float = h * 0.34
	var fill_to := Vector2(0.5 + (r / maxf(w, 1.0)), 0.5)

	if _blur > 0.01:
		if _blur_tex == null:
			_blur_grad = Gradient.new()
			_blur_grad.add_point(0.55, Color(0.94, 0.96, 0.98, 0.0))
			_blur_tex = _make_radial_tex(_blur_grad)
		_blur_grad.set_color(0, Color(0.92, 0.94, 0.96, pow(_blur, 1.45) * 0.34))
		_blur_grad.set_color(1, Color(0.94, 0.95, 0.97, pow(_blur, 1.15) * 0.44))
		_blur_grad.set_color(2, Color(0.95, 0.96, 0.98, _blur * 0.56))
		_blur_tex.fill_to = fill_to
		draw_texture_rect(_blur_tex, Rect2(Vector2.ZERO, size), false)

	if _conj > 0.01:
		if _conj_tex == null:
			_conj_grad = Gradient.new()
			_conj_grad.add_point(0.55, Color(0.86, 0.12, 0.12, 0.0))
			_conj_tex = _make_radial_tex(_conj_grad)
		_conj_grad.set_color(0, Color(0.86, 0.12, 0.12, pow(_conj, 1.65) * 0.36))
		_conj_grad.set_color(1, Color(0.86, 0.12, 0.12, pow(_conj, 1.25) * 0.48))
		_conj_grad.set_color(2, Color(0.86, 0.12, 0.12, _conj * 0.68))
		_conj_tex.fill_to = fill_to
		draw_texture_rect(_conj_tex, Rect2(Vector2.ZERO, size), false)


func _make_radial_tex(grad: Gradient) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.width = 128
	tex.height = 128
	return tex
