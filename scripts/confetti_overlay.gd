extends Control
## 2D-конфетти на экране успеха.

var _particles: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func spawn(vp_size: Vector2) -> void:
	_rng.randomize()
	_particles.clear()
	var palette: Array[Color] = [
		Color(1.0, 0.25, 0.28),
		Color(1.0, 0.82, 0.18),
		Color(0.28, 0.90, 0.42),
		Color(0.25, 0.76, 1.0),
		Color(0.86, 0.34, 0.98),
		Color(1.0, 0.52, 0.18),
	]
	var w: float = maxf(vp_size.x, 1280.0)
	for i in range(140):
		_particles.append({
			"pos": Vector2(_rng.randf_range(0.0, w), _rng.randf_range(-320.0, 60.0)),
			"vel": Vector2(_rng.randf_range(-70.0, 70.0), _rng.randf_range(160.0, 360.0)),
			"size": Vector2(_rng.randf_range(8.0, 16.0), _rng.randf_range(5.0, 10.0)),
			"angle": _rng.randf_range(0.0, TAU),
			"spin": _rng.randf_range(-8.0, 8.0),
			"color": palette[_rng.randi_range(0, palette.size() - 1)],
		})
	queue_redraw()


func step(delta: float) -> void:
	if _particles.is_empty():
		return
	var h: float = maxf(size.y, 720.0)
	var w: float = maxf(size.x, 1280.0)
	for p in _particles:
		var pos: Vector2 = p["pos"] as Vector2
		var vel: Vector2 = p["vel"] as Vector2
		pos += vel * delta
		pos.x += sin(pos.y * 0.025 + float(p["angle"])) * 40.0 * delta
		if pos.y > h + 30.0:
			pos.y = -20.0
			pos.x = _rng.randf_range(0.0, w)
		p["pos"] = pos
		p["angle"] = float(p["angle"]) + float(p["spin"]) * delta
	queue_redraw()


func _draw() -> void:
	for p in _particles:
		var pos: Vector2 = p["pos"] as Vector2
		var sz: Vector2 = p["size"] as Vector2
		var ang: float = float(p["angle"])
		var col: Color = p["color"] as Color
		draw_set_transform(pos, ang, Vector2.ONE)
		draw_rect(Rect2(-sz * 0.5, sz), col, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
