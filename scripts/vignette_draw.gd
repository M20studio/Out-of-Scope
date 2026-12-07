extends Control
## Затемнение, покраснение при укусе комара и красный пульс при риске инфаркта.

var _darkness: float = 0.0
var _panic: float = 0.0
var _blood_red: float = 0.0
var _time: float = 0.0
var _dark_tex: GradientTexture2D = null
var _dark_grad: Gradient = null
var _blood_tex: GradientTexture2D = null
var _blood_grad: Gradient = null
var _panic_tex: GradientTexture2D = null
var _panic_grad: Gradient = null


func set_state(dark_val: float, panic_val: float, blood_val: float, t: float) -> void:
	_darkness = dark_val
	_panic = panic_val
	_blood_red = blood_val
	_time = t
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 1.0 or h <= 1.0:
		return
	var r: float = h * 0.34
	var fill_to := Vector2(0.5 + (r / maxf(w, 1.0)), 0.5)

	if _darkness > 0.01:
		if _dark_tex == null:
			_dark_grad = Gradient.new()
			_dark_grad.add_point(0.55, Color(0.0, 0.0, 0.0, 0.0))
			_dark_tex = _make_radial_tex(_dark_grad)
		_dark_grad.set_color(0, Color(0.0, 0.0, 0.0, pow(_darkness, 1.55) * 0.48))
		_dark_grad.set_color(1, Color(0.0, 0.0, 0.0, pow(_darkness, 1.2) * 0.68))
		_dark_grad.set_color(2, Color(0.0, 0.0, 0.0, _darkness * 0.88))
		_dark_tex.fill_to = fill_to
		draw_texture_rect(_dark_tex, Rect2(Vector2.ZERO, size), false)

	if _blood_red > 0.01:
		if _blood_tex == null:
			_blood_grad = Gradient.new()
			_blood_grad.add_point(0.55, Color(0.85, 0.06, 0.08, 0.0))
			_blood_tex = _make_radial_tex(_blood_grad)
		_blood_grad.set_color(0, Color(0.84, 0.06, 0.08, pow(_blood_red, 1.65) * 0.42))
		_blood_grad.set_color(1, Color(0.85, 0.06, 0.08, pow(_blood_red, 1.25) * 0.54))
		_blood_grad.set_color(2, Color(0.86, 0.06, 0.08, _blood_red * 0.72))
		_blood_tex.fill_to = fill_to
		draw_texture_rect(_blood_tex, Rect2(Vector2.ZERO, size), false)

	if _panic >= 0.55:
		var pulse: float = 0.5 + 0.5 * sin(_time * 10.0)
		var p_norm: float = (_panic - 0.55) / 0.45
		var red_a: float = p_norm * (0.16 + pulse * 0.22)
		if _panic_tex == null:
			_panic_grad = Gradient.new()
			_panic_grad.add_point(0.55, Color(0.86, 0.06, 0.08, 0.0))
			_panic_tex = _make_radial_tex(_panic_grad)
		_panic_grad.set_color(0, Color(0.84, 0.06, 0.06, red_a * 0.35))
		_panic_grad.set_color(1, Color(0.86, 0.06, 0.08, red_a * 0.65))
		_panic_grad.set_color(2, Color(0.88, 0.08, 0.08, red_a))
		_panic_tex.fill_to = fill_to
		draw_texture_rect(_panic_tex, Rect2(Vector2.ZERO, size), false)


func _make_radial_tex(grad: Gradient) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.width = 128
	tex.height = 128
	return tex
