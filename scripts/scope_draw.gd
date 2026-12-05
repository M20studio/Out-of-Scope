extends Control
## Маска прицела и мил-дот сетка (физ. нода ScopeOverlay в scenes/hud.tscn).

var _panic: float = 0.0
var _time: float = 0.0


func set_state(panic_val: float, t: float) -> void:
	_panic = panic_val
	_time = t
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 1.0 or h <= 1.0:
		return
	var center: Vector2 = Vector2(w * 0.5, h * 0.5)
	var radius: float = h * 0.34

	var wobble_amp: float = 0.0
	if _panic > 0.35:
		wobble_amp = ((_panic - 0.35) / 0.65) * 7.5
	var wobble: Vector2 = Vector2(
		sin(_time * 17.0) * wobble_amp + cos(_time * 29.0) * wobble_amp * 0.4,
		cos(_time * 21.0) * wobble_amp + sin(_time * 33.0) * wobble_amp * 0.4
	)
	var aim_center: Vector2 = center + wobble * 0.35

	var mask_col: Color = Color(0.02, 0.02, 0.03, 0.99)
	var steps: int = 24
	_draw_quadrant_mask(center, radius, mask_col, steps, 0.0, -PI * 0.5, Vector2(center.x, 0.0), Vector2(w, 0.0), Vector2(w, center.y))
	_draw_quadrant_mask(center, radius, mask_col, steps, PI * 0.5, 0.0, Vector2(w, center.y), Vector2(w, h), Vector2(center.x, h))
	_draw_quadrant_mask(center, radius, mask_col, steps, PI, PI * 0.5, Vector2(center.x, h), Vector2(0.0, h), Vector2(0.0, center.y))
	_draw_quadrant_mask(center, radius, mask_col, steps, -PI * 0.5, -PI, Vector2(0.0, center.y), Vector2(0.0, 0.0), Vector2(center.x, 0.0))

	draw_arc(center, radius + 3.0, 0.0, TAU, 96, Color(0.10, 0.11, 0.13, 1.0), 8.0, true)
	draw_arc(center, radius, 0.0, TAU, 96, Color(0.28, 0.32, 0.36, 0.85), 2.5, true)

	var line_col: Color = Color(0.06, 0.06, 0.08, 0.92)
	var thick_col: Color = Color(0.04, 0.04, 0.05, 0.98)
	draw_line(Vector2(center.x - radius, aim_center.y), Vector2(center.x + radius, aim_center.y), line_col, 1.5, true)
	draw_line(Vector2(aim_center.x, center.y - radius), Vector2(aim_center.x, center.y + radius), line_col, 1.5, true)

	var outer_gap: float = radius * 0.48
	draw_line(Vector2(center.x - radius, aim_center.y), Vector2(aim_center.x - outer_gap, aim_center.y), thick_col, 4.5, true)
	draw_line(Vector2(aim_center.x + outer_gap, aim_center.y), Vector2(center.x + radius, aim_center.y), thick_col, 4.5, true)
	draw_line(Vector2(aim_center.x, center.y - radius), Vector2(aim_center.x, aim_center.y - outer_gap), thick_col, 4.5, true)
	draw_line(Vector2(aim_center.x, aim_center.y + outer_gap), Vector2(aim_center.x, center.y + radius), thick_col, 4.5, true)

	var step: float = radius * 0.11
	for i in range(1, 5):
		var d: float = float(i) * step
		draw_circle(Vector2(aim_center.x + d, aim_center.y), 2.5, line_col)
		draw_circle(Vector2(aim_center.x - d, aim_center.y), 2.5, line_col)
		draw_circle(Vector2(aim_center.x, aim_center.y + d), 2.5, line_col)
		draw_circle(Vector2(aim_center.x, aim_center.y - d), 2.5, line_col)

	draw_circle(aim_center, 3.0, Color(0.92, 0.14, 0.12, 0.95))


func _draw_quadrant_mask(center: Vector2, r: float, col: Color, steps: int, a_start: float, a_end: float, p_end: Vector2, p_corner: Vector2, p_start: Vector2) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(p_start)
	pts.append(p_corner)
	pts.append(p_end)
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var ang: float = lerpf(a_end, a_start, t)
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	draw_polygon(pts, PackedColorArray([col]))
