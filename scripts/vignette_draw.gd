extends Control
## Затемнение, покраснение при укусе комара и красный пульс при риске инфаркта.

var _darkness: float = 0.0
var _panic: float = 0.0
var _blood_red: float = 0.0
var _time: float = 0.0
var _blood_tex: GradientTexture2D = null
var _blood_grad: Gradient = null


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
		# Абсолютно плавная радиальная заливка красным от краёв до центра (без ступенек)
		if _blood_tex == null:
			_blood_grad = Gradient.new()
			_blood_grad.add_point(0.55, Color(0.85, 0.06, 0.08, 0.0))
			_blood_tex = GradientTexture2D.new()
			_blood_tex.gradient = _blood_grad
			_blood_tex.fill = GradientTexture2D.FILL_RADIAL
			_blood_tex.fill_from = Vector2(0.5, 0.5)
			_blood_tex.width = 128
			_blood_tex.height = 128
		_blood_grad.set_color(0, Color(0.84, 0.06, 0.08, pow(_blood_red, 1.65) * 0.42))
		_blood_grad.set_color(1, Color(0.85, 0.06, 0.08, pow(_blood_red, 1.25) * 0.54))
		_blood_grad.set_color(2, Color(0.86, 0.06, 0.08, _blood_red * 0.72))
		_blood_tex.fill_to = Vector2(0.5 + (r / maxf(w, 1.0)), 0.5)
		draw_texture_rect(_blood_tex, Rect2(Vector2.ZERO, size), false)

	if _panic >= 0.55:
		var pulse: float = 0.5 + 0.5 * sin(_time * 10.0)
		var p_norm: float = (_panic - 0.55) / 0.45
		var red_a: float = p_norm * (0.14 + pulse * 0.18)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.84, 0.06, 0.06, red_a * 0.35), true)
		draw_arc(center, r * 0.88, 0.0, TAU, 64, Color(0.88, 0.08, 0.08, red_a), r * 0.28, true)
