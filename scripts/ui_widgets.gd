extends Node
## Кастомные UI-виджеты для меню, досье и интерактивного портрета Out of Scope.


class RadialBgControl extends Control:
	var outer_col: Color = Color.html("#0B0907")
	var inner_col: Color = Color.html("#1C1713")

	func _draw() -> void:
		var sz: Vector2 = size
		draw_rect(Rect2(Vector2.ZERO, sz), outer_col, true)
		var center: Vector2 = sz * 0.5
		var max_r: float = sz.length() * 0.55
		var steps: int = 12
		for i: int in range(steps, 0, -1):
			var t: float = float(i) / float(steps)
			var col: Color = inner_col.lerp(outer_col, t)
			col.a = 0.22
			draw_circle(center, max_r * t, col)


class MenuVignetteControl extends Control:
	func _draw() -> void:
		var sz: Vector2 = size
		if sz.x <= 1.0 or sz.y <= 1.0:
			return
		# Сильная тёмная виньетка по краям кадра в главном меню
		var edge_w: float = sz.x * 0.22
		var edge_h: float = sz.y * 0.20
		var steps: int = 10
		for i: int in range(steps):
			var t: float = float(i) / float(steps)
			var alpha: float = pow(1.0 - t, 2.0) * 0.14
			var col := Color(0.03, 0.02, 0.015, alpha)
			var dx: float = edge_w * t
			var dy: float = edge_h * t
			draw_rect(Rect2(0.0, 0.0, dx + 24.0, sz.y), col, true)
			draw_rect(Rect2(sz.x - dx - 24.0, 0.0, dx + 24.0, sz.y), col, true)
			draw_rect(Rect2(0.0, 0.0, sz.x, dy + 16.0), col, true)
			draw_rect(Rect2(0.0, sz.y - dy - 16.0, sz.x, dy + 16.0), col, true)


class AtletLogoWidget extends Control:
	var _glow_rect: TextureRect
	var _rays_rect: TextureRect
	var _static_rect: TextureRect
	var _time: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glow_rect = _make_layer("res://assets/ui/atlet_star_glow.png")
		_rays_rect = _make_layer("res://assets/ui/atlet_star_rays.png")
		_static_rect = _make_layer("res://assets/ui/atlet_logo_static.png")
		add_child(_glow_rect)
		add_child(_rays_rect)
		add_child(_static_rect)
		resized.connect(_sync_pivots)
		call_deferred("_sync_pivots")

	func _make_layer(path: String) -> TextureRect:
		var tr := TextureRect.new()
		tr.anchor_right = 1.0
		tr.anchor_bottom = 1.0
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(path):
			tr.texture = load(path) as Texture2D
		return tr

	func _sync_pivots() -> void:
		# Центр звезды в фрейме 520x464 находится на (260, 184) -> (0.5, 184/464 = 0.39655)
		var p := Vector2(size.x * 0.5, size.y * (184.0 / 464.0))
		if _glow_rect != null:
			_glow_rect.pivot_offset = p
		if _rays_rect != null:
			_rays_rect.pivot_offset = p

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		# Лучи: 360 град за 40 с
		if _rays_rect != null:
			_rays_rect.rotation = fmod(_time * (TAU / 40.0), TAU)
		# Сияние: масштаб 1.00 -> 1.06 -> 1.00 и прозрачность 85% -> 70% -> 85%, период 2.6 с ease-in-out
		if _glow_rect != null:
			var wave: float = 0.5 - 0.5 * cos(_time * (TAU / 2.6))
			var sc: float = lerpf(1.00, 1.06, wave)
			_glow_rect.scale = Vector2(sc, sc)
			_glow_rect.modulate.a = lerpf(0.85, 0.70, wave)


class PaperSheetControl extends PanelContainer:
	func _init() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color.html("#A8977A")
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color.html("#6A5840")
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		sb.shadow_size = 18
		sb.shadow_offset = Vector2(0, 8)
		add_theme_stylebox_override("panel", sb)

	func _draw() -> void:
		# Внутренняя виньетка #4A3B25 ~50% по краям листа
		var sz: Vector2 = size
		var v_col := Color.html("#4A3B25")
		for i: int in range(6):
			var t: float = float(i) / 6.0
			var a: float = (1.0 - t) * 0.10
			var c := Color(v_col.r, v_col.g, v_col.b, a)
			var w: float = 16.0 + t * 28.0
			draw_rect(Rect2(0.0, 0.0, sz.x, w * 0.5), c, true)
			draw_rect(Rect2(0.0, sz.y - w * 0.5, sz.x, w * 0.5), c, true)
			draw_rect(Rect2(0.0, 0.0, w * 0.5, sz.y), c, true)
			draw_rect(Rect2(sz.x - w * 0.5, 0.0, w * 0.5, sz.y), c, true)


class TargetStampControl extends Control:
	var stamp_text: String = "ЦЕЛЬ"
	var font: Font = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(118, 48)

	func _draw() -> void:
		var col := Color(0.75, 0.14, 0.12, 0.80)
		var center: Vector2 = size * 0.5
		draw_set_transform(center, deg_to_rad(8.0), Vector2.ONE)
		var rect := Rect2(-52.0, -20.0, 104.0, 40.0)
		draw_rect(rect, col, false, 3.0)
		draw_rect(rect.grow(-4.0), Color(col.r, col.g, col.b, 0.45), false, 1.0)
		if font != null:
			draw_string(font, Vector2(-38.0, 9.0), stamp_text, HORIZONTAL_ALIGNMENT_CENTER, 76.0, 24, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class PortraitReticleOverlay extends Control:
	var show_crosshair: bool = false
	var crosshair_pos: Vector2 = Vector2.ZERO
	var show_highlight: bool = false
	var highlight_pos: Vector2 = Vector2.ZERO
	var highlight_radius: float = 34.0
	var _dash_phase: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		if show_highlight:
			_dash_phase = fmod(_dash_phase + delta * TAU, TAU)
			queue_redraw()
		elif show_crosshair:
			queue_redraw()

	func _draw() -> void:
		if show_highlight:
			var c := Color.html("#E0251B")
			var r: float = highlight_radius
			# Пунктирный бегущий круг: штрих 10 / пробел 7 (~14 штрихов по окружности), 4 px
			var circum: float = TAU * r
			var count: int = maxi(8, int(roundf(circum / 17.0)))
			var step_ang: float = TAU / float(count)
			var dash_ang: float = step_ang * (10.0 / 17.0)
			for i: int in range(count):
				var a0: float = _dash_phase + float(i) * step_ang
				draw_arc(highlight_pos, r, a0, a0 + dash_ang, 8, c, 4.0, true)

		if show_crosshair:
			var p: Vector2 = crosshair_pos
			var ret := Color(0.88, 0.16, 0.14, 0.85)
			draw_arc(p, 16.0, 0.0, TAU, 24, ret, 1.6, true)
			draw_line(p - Vector2(22.0, 0.0), p - Vector2(6.0, 0.0), ret, 1.6)
			draw_line(p + Vector2(6.0, 0.0), p + Vector2(22.0, 0.0), ret, 1.6)
			draw_line(p - Vector2(0.0, 22.0), p - Vector2(0.0, 6.0), ret, 1.6)
			draw_line(p + Vector2(0.0, 6.0), p + Vector2(0.0, 22.0), ret, 1.6)
			draw_circle(p, 2.2, ret)


class TraitMarkerBadge extends Control:
	signal hovered_changed(anchor_key: String, active: bool)
	signal pinned_toggled(anchor_key: String)

	var anchor_key: String = ""
	var prefix_text: String = ""
	var keyword_text: String = ""
	var suffix_text: String = ""
	var body_font: Font = null
	var font_size: int = 16
	var is_pinned: bool = false
	var _is_hovered: bool = false

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(180, 34)
		mouse_entered.connect(_on_hover_in)
		mouse_exited.connect(_on_hover_out)
		focus_entered.connect(_on_hover_in)
		focus_exited.connect(_on_hover_out)

	func _on_hover_in() -> void:
		_is_hovered = true
		queue_redraw()
		hovered_changed.emit(anchor_key, true)

	func _on_hover_out() -> void:
		_is_hovered = false
		queue_redraw()
		hovered_changed.emit(anchor_key, false)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				is_pinned = not is_pinned
				queue_redraw()
				pinned_toggled.emit(anchor_key)
				accept_event()
		elif event.is_action_pressed("ui_accept"):
			is_pinned = not is_pinned
			queue_redraw()
			pinned_toggled.emit(anchor_key)
			accept_event()

	func set_pinned(val: bool) -> void:
		is_pinned = val
		queue_redraw()

	func refresh_width() -> void:
		if body_font == null:
			return
		var full: String = prefix_text + keyword_text + suffix_text
		var w: float = body_font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 24.0
		custom_minimum_size = Vector2(maxf(110.0, w), 34.0)
		queue_redraw()

	func _draw() -> void:
		var active: bool = _is_hovered or is_pinned
		var bg: Color = Color.html("#2A2018") if active else Color.html("#C9BB9C")
		var border: Color = Color.html("#E0251B") if is_pinned else Color.html("#3E3324")
		var text_col: Color = Color.html("#FFCF1F") if active else Color.html("#2A2018")
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, bg, true)
		draw_rect(rect, border, false, 2.0)

		if body_font == null:
			return
		var x: float = 10.0
		var baseline_y: float = size.y * 0.5 + float(font_size) * 0.34
		if not prefix_text.is_empty():
			draw_string(body_font, Vector2(x, baseline_y), prefix_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_col)
			x += body_font.get_string_size(prefix_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

		if not keyword_text.is_empty():
			var kw_w: float = body_font.get_string_size(keyword_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			if not active:
				# Жёлтый маркер под нижней половиной строки
				draw_rect(Rect2(x - 1.0, size.y * 0.50, kw_w + 2.0, float(font_size) * 0.55), Color.html("#FFD21A"), true)
			draw_string(body_font, Vector2(x, baseline_y), keyword_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_col)
			x += kw_w

		if not suffix_text.is_empty():
			draw_string(body_font, Vector2(x, baseline_y), suffix_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_col)


class SmallVectorIcon extends Control:
	var icon_kind: String = "tremor"
	var accent_color: Color = Color.html("#FFCF1F")

	func _init(kind: String = "tremor", sz: float = 26.0, acc_col: Color = Color.html("#FFCF1F")) -> void:
		icon_kind = kind
		accent_color = acc_col
		custom_minimum_size = Vector2(sz, sz)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s: float = minf(size.x, size.y)
		var c: Vector2 = size * 0.5
		var dark := Color.html("#2A2018")
		var light := Color.html("#EFE6D6")
		var red := Color.html("#E0251B")

		match icon_kind:
			"tremor":
				var pts := PackedVector2Array()
				for i: int in range(7):
					var px: float = lerpf(s * 0.12, s * 0.88, float(i) / 6.0)
					var py: float = c.y + ((-1.0 if i % 2 == 0 else 1.0) * s * 0.18)
					pts.append(Vector2(px, py))
				draw_polyline(pts, dark, 2.5, true)
			"dry_eyes":
				draw_arc(c, s * 0.34, 0.2, PI - 0.2, 16, dark, 2.2)
				draw_arc(c, s * 0.34, PI + 0.2, TAU - 0.2, 16, dark, 2.2)
				draw_circle(c, s * 0.14, dark)
			"conjunctivitis":
				draw_arc(c, s * 0.34, 0.0, TAU, 18, red, 2.2)
				draw_circle(c, s * 0.14, red)
				draw_line(c - Vector2(s * 0.28, 0), c - Vector2(s * 0.14, 0), red, 1.5)
				draw_line(c + Vector2(s * 0.14, 0), c + Vector2(s * 0.28, 0), red, 1.5)
			"smoker":
				draw_rect(Rect2(s * 0.14, c.y, s * 0.56, s * 0.18), light, true)
				draw_rect(Rect2(s * 0.14, c.y, s * 0.56, s * 0.18), dark, false, 1.4)
				draw_rect(Rect2(s * 0.66, c.y, s * 0.10, s * 0.18), Color(0.95, 0.38, 0.12), true)
				draw_arc(Vector2(s * 0.72, c.y - s * 0.16), s * 0.12, 0.5, 2.8, 10, Color(0.45, 0.42, 0.38), 1.8)
			"coffee":
				draw_rect(Rect2(s * 0.22, s * 0.42, s * 0.44, s * 0.40), Color.html("#B3261E"), true)
				draw_arc(Vector2(s * 0.68, s * 0.60), s * 0.12, -PI * 0.5, PI * 0.5, 10, dark, 2.2)
				draw_line(Vector2(s * 0.36, s * 0.34), Vector2(s * 0.40, s * 0.16), dark, 1.8)
				draw_line(Vector2(s * 0.52, s * 0.34), Vector2(s * 0.56, s * 0.16), dark, 1.8)
			"hypochondriac":
				draw_circle(Vector2(c.x - s * 0.13, c.y - s * 0.08), s * 0.16, red)
				draw_circle(Vector2(c.x + s * 0.13, c.y - s * 0.08), s * 0.16, red)
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x - s * 0.29, c.y - s * 0.04),
					Vector2(c.x + s * 0.29, c.y - s * 0.04),
					Vector2(c.x, c.y + s * 0.30)
				]), red)
				var ecg := PackedVector2Array([
					Vector2(c.x - s * 0.22, c.y), Vector2(c.x - s * 0.08, c.y),
					Vector2(c.x - s * 0.02, c.y - s * 0.16), Vector2(c.x + s * 0.06, c.y + s * 0.14),
					Vector2(c.x + s * 0.12, c.y), Vector2(c.x + s * 0.24, c.y)
				])
				draw_polyline(ecg, light, 1.6)
			"sweet_blood":
				var drop := PackedVector2Array([
					Vector2(c.x, s * 0.14),
					Vector2(c.x + s * 0.24, s * 0.58),
					Vector2(c.x, s * 0.84),
					Vector2(c.x - s * 0.24, s * 0.58)
				])
				draw_colored_polygon(drop, red)
				draw_circle(Vector2(c.x, s * 0.60), s * 0.20, red)
			"sclerosis":
				draw_arc(c, s * 0.30, 0.0, TAU, 18, dark, 2.0)
				draw_line(c, c + Vector2(0, -s * 0.18), dark, 2.0)
				draw_line(c, c + Vector2(s * 0.14, 0), dark, 2.0)
			"hiccups":
				draw_line(Vector2(c.x, s * 0.78), Vector2(c.x, s * 0.22), red, 2.4)
				draw_line(Vector2(c.x, s * 0.22), Vector2(c.x - s * 0.16, s * 0.38), red, 2.4)
				draw_line(Vector2(c.x, s * 0.22), Vector2(c.x + s * 0.16, s * 0.38), red, 2.4)
			"paranoia":
				draw_circle(c, s * 0.28, Color(0.85, 0.55, 0.15))
				draw_circle(c, s * 0.10, dark)
			"heavy_breath":
				draw_arc(c - Vector2(s * 0.14, 0), s * 0.18, 0.0, TAU, 12, Color(0.32, 0.60, 0.85), 2.2)
				draw_arc(c + Vector2(s * 0.14, 0), s * 0.18, 0.0, TAU, 12, Color(0.32, 0.60, 0.85), 2.2)
			# Иконки привычек (44 px на тёмной плашке)
			"umbrella":
				draw_arc(Vector2(c.x, c.y + s * 0.04), s * 0.36, PI, TAU, 16, accent_color, 4.0)
				draw_colored_polygon(PackedVector2Array([
					Vector2(c.x - s * 0.36, c.y + s * 0.04),
					Vector2(c.x, c.y - s * 0.32),
					Vector2(c.x + s * 0.36, c.y + s * 0.04),
				]), accent_color)
				draw_line(Vector2(c.x, c.y - s * 0.32), Vector2(c.x, s * 0.82), light, 2.6)
				draw_arc(Vector2(c.x + s * 0.08, s * 0.82), s * 0.08, 0.0, PI, 10, light, 2.6)
			"checks_phone":
				draw_rect(Rect2(c.x - s * 0.20, s * 0.16, s * 0.40, s * 0.68), Color(0.22, 0.25, 0.30), true)
				draw_rect(Rect2(c.x - s * 0.15, s * 0.24, s * 0.30, s * 0.48), Color(0.35, 0.78, 0.98), true)
			"waves_hands":
				draw_rect(Rect2(s * 0.16, s * 0.32, s * 0.68, s * 0.46), Color(0.86, 0.68, 0.24), true)
				draw_rect(Rect2(s * 0.36, s * 0.20, s * 0.28, s * 0.12), Color(0.86, 0.68, 0.24), false, 2.5)
			"dances":
				draw_rect(Rect2(s * 0.14, c.y - s * 0.12, s * 0.30, s * 0.20), light, false, 2.5)
				draw_rect(Rect2(s * 0.56, c.y - s * 0.12, s * 0.30, s * 0.20), light, false, 2.5)
				draw_line(Vector2(s * 0.44, c.y - s * 0.04), Vector2(s * 0.56, c.y - s * 0.04), light, 2.5)
			"spins_hat":
				draw_rect(Rect2(s * 0.22, s * 0.22, s * 0.56, s * 0.36), Color(0.76, 0.62, 0.42), true)
				draw_rect(Rect2(s * 0.12, s * 0.54, s * 0.76, s * 0.10), Color(0.64, 0.48, 0.30), true)
			_:
				draw_circle(c, s * 0.25, accent_color)
