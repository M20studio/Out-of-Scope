extends Control
## Иконка прицела вместо буквы O в логотипе OUT OF SCOPE.


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.38
	draw_arc(c, r, 0.0, TAU, 32, Color(0.88, 0.24, 0.20), 5.0, true)
	draw_line(Vector2(c.x - r - 5.0, c.y), Vector2(c.x + r + 5.0, c.y), Color(0.96, 0.97, 0.98), 2.5, true)
	draw_line(Vector2(c.x, c.y - r - 5.0), Vector2(c.x, c.y + r + 5.0), Color(0.96, 0.97, 0.98), 2.5, true)
	draw_circle(c, 4.0, Color(0.88, 0.24, 0.20))
