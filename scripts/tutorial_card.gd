extends PanelContainer
## Интерактивная анимированная карточка 4:3 для окна «Обучение».

var card_id: String = ""
var card_title: String = ""
var card_desc: String = ""
var bold_font: Font = null
var body_font: Font = null

var _canvas: Control = null
var _playing: bool = false
var _pinned_play: bool = false
var _hovered: bool = false
var _anim_t: float = 0.0
var _border_sb: StyleBoxFlat = null


func setup(p_id: String, p_title: String, p_desc: String, p_bold: Font, p_body: Font) -> void:
	card_id = p_id
	card_title = p_title
	card_desc = p_desc
	bold_font = p_bold
	body_font = p_body


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(260, 250)

	_border_sb = StyleBoxFlat.new()
	_border_sb.bg_color = Color.html("#1D1814")
	_border_sb.border_width_left = 2
	_border_sb.border_width_top = 2
	_border_sb.border_width_right = 2
	_border_sb.border_width_bottom = 2
	_border_sb.border_color = Color.html("#4A3D30")
	add_theme_stylebox_override("panel", _border_sb)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	_canvas = _CardCanvas.new()
	_canvas.owner_card = self
	_canvas.custom_minimum_size = Vector2(240, 174)
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_canvas)

	var title_lbl := Label.new()
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.text = card_title
	if bold_font != null:
		title_lbl.add_theme_font_override("font", bold_font)
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color.html("#EFE6D6"))
	vbox.add_child(title_lbl)

	var desc_lbl := Label.new()
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_lbl.text = card_desc
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if body_font != null:
		desc_lbl.add_theme_font_override("font", body_font)
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.add_theme_color_override("font_color", Color.html("#A89A84"))
	vbox.add_child(desc_lbl)

	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)
	focus_entered.connect(_on_enter)
	focus_exited.connect(_on_exit)


func _on_enter() -> void:
	_hovered = true
	_sync_state()


func _on_exit() -> void:
	_hovered = false
	_sync_state()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_pinned_play = not _pinned_play
			_sync_state()
			accept_event()
	elif event.is_action_pressed("ui_accept"):
		_pinned_play = not _pinned_play
		_sync_state()
		accept_event()


func _sync_state() -> void:
	_playing = _hovered or _pinned_play
	if _border_sb != null:
		_border_sb.border_color = Color.html("#FFCF1F") if _playing else Color.html("#4A3D30")
	if _canvas != null:
		_canvas.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _playing:
		_anim_t += delta
		if _canvas != null:
			_canvas.queue_redraw()


class _CardCanvas extends Control:
	var owner_card: Node = null

	func _draw() -> void:
		if owner_card == null:
			return
		var sz: Vector2 = size
		var t: float = float(owner_card.get("_anim_t"))
		var is_play: bool = bool(owner_card.get("_playing"))
		var cid: String = String(owner_card.get("card_id"))
		var b_font: Font = owner_card.get("bold_font") as Font

		# Фон 4:3
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.07, 0.06), true)
		var c: Vector2 = sz * 0.5

		match cid:
			"sweet_mosquito":
				# Кожа + бегущие капилляры + комар наливается красным за 2.4 с
				draw_rect(Rect2(Vector2.ZERO, sz), Color(0.84, 0.67, 0.56), true)
				_draw_capillaries(sz, t, is_play)
				var bite := Vector2(c.x - 10.0, c.y + 18.0)
				draw_circle(bite, 5.0, Color(0.85, 0.14, 0.14))
				var fill: float = fmod(t, 2.4) / 2.4 if is_play else 0.35
				var wing_jit: float = sin(t * 58.0) * 5.0 if is_play else 0.0
				# Хоботок
				draw_line(bite + Vector2(22.0, -24.0), bite, Color(0.18, 0.14, 0.12), 2.5)
				# Брюшко наливается
				var belly_pos := bite + Vector2(44.0, -34.0)
				var belly_col := Color(0.24, 0.22, 0.20).lerp(Color(0.86, 0.10, 0.12), fill)
				draw_circle(belly_pos, lerpf(11.0, 17.0, fill), belly_col)
				draw_circle(bite + Vector2(22.0, -24.0), 8.0, Color(0.20, 0.18, 0.16))
				# Крылья
				draw_line(bite + Vector2(24.0, -28.0), bite + Vector2(10.0, -56.0 + wing_jit), Color(0.95, 0.96, 1.0, 0.75), 5.0)
				draw_line(bite + Vector2(28.0, -28.0), bite + Vector2(48.0, -54.0 - wing_jit), Color(0.95, 0.96, 1.0, 0.75), 5.0)

			"sweet_bee":
				# Кожа со стекающими каплями пота + подлетающая пчела
				draw_rect(Rect2(Vector2.ZERO, sz), Color(0.82, 0.64, 0.52), true)
				for k: int in range(5):
					var dx: float = sz.x * (0.18 + float(k) * 0.16)
					var dy: float = fmod(t * (28.0 + float(k) * 6.0) + float(k) * 35.0, sz.y + 18.0) - 9.0
					draw_circle(Vector2(dx, dy), 5.5, Color(0.55, 0.85, 1.0, 0.85))
					draw_colored_polygon(PackedVector2Array([
						Vector2(dx, dy - 10.0), Vector2(dx - 4.5, dy), Vector2(dx + 4.5, dy)
					]), Color(0.55, 0.85, 1.0, 0.85))
				var hover_u: float = 0.5 - 0.5 * cos(t * 3.0) if is_play else 0.5
				var bee_p := Vector2(lerpf(sz.x * 0.78, sz.x * 0.44, hover_u), c.y + sin(t * 7.0) * 8.0)
				draw_circle(bee_p + Vector2(8.0, 0.0), 14.0, Color(0.96, 0.78, 0.12))
				draw_rect(Rect2(bee_p.x + 2.0, bee_p.y - 11.0, 5.0, 22.0), Color(0.14, 0.12, 0.10), true)
				draw_rect(Rect2(bee_p.x + 11.0, bee_p.y - 10.0, 5.0, 20.0), Color(0.14, 0.12, 0.10), true)
				draw_circle(bee_p - Vector2(6.0, 0.0), 9.0, Color(0.18, 0.16, 0.14))
				var wj: float = sin(t * 50.0) * 4.0 if is_play else 0.0
				draw_circle(bee_p + Vector2(4.0, -16.0 + wj), 8.0, Color(0.95, 0.98, 1.0, 0.7))

			"sweet_fly":
				# Вид в прицел + тряска + муха на краю
				var shake := Vector2(sin(t * 48.0), cos(t * 54.0)) * (4.0 if is_play else 0.0)
				_draw_mini_scope(c + shake, sz.y * 0.38, Color(0.25, 0.38, 0.25))
				var fly_p := c + Vector2(sz.y * 0.25, -sz.y * 0.16)
				draw_circle(fly_p, 11.0, Color(0.14, 0.15, 0.16))
				draw_circle(fly_p + Vector2(-8.0, -3.0), 6.5, Color(0.55, 0.14, 0.14))
				var fw: float = sin(t * 62.0) * 4.0 if is_play else 0.0
				draw_circle(fly_p + Vector2(6.0, -11.0 + fw), 8.0, Color(0.9, 0.94, 0.98, 0.72))

			"tremor_jerks":
				var jump := Vector2.ZERO
				if is_play:
					var step: int = int(floorf(t * 4.2))
					jump = Vector2(sin(float(step) * 19.3) * 18.0, cos(float(step) * 31.7) * 14.0)
				_draw_mini_scope(c + jump, sz.y * 0.38, Color(0.24, 0.30, 0.34))

			"tremor_panic":
				var p_fill: float = 0.5 - 0.5 * cos(t * 1.8) if is_play else 0.6
				var j2 := Vector2(sin(t * 36.0), cos(t * 41.0)) * (p_fill * 7.0 if is_play else 0.0)
				_draw_mini_scope(c + Vector2(0.0, 12.0) + j2, sz.y * 0.30, Color(0.28, 0.22, 0.20))
				draw_rect(Rect2(18.0, 14.0, sz.x - 36.0, 14.0), Color(0.18, 0.16, 0.14), true)
				draw_rect(Rect2(18.0, 14.0, (sz.x - 36.0) * p_fill, 14.0), Color.html("#E0251B"), true)
				if b_font != null:
					draw_string(b_font, Vector2(20.0, 42.0), "ПУЛЬС / ПАНИКА", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.html("#EFE6D6"))

			"dry_blur":
				var blur_a: float = (0.5 - 0.5 * cos(t * 2.2)) * 0.75 if is_play else 0.45
				_draw_mini_scope(c, sz.y * 0.38, Color(0.24, 0.34, 0.30))
				draw_circle(c, sz.y * 0.38, Color(0.88, 0.90, 0.94, blur_a))

			"dry_blink", "conj_blink":
				var tint := Color(0.45, 0.06, 0.06) if cid == "conj_blink" else Color(0.04, 0.04, 0.05)
				_draw_mini_scope(c, sz.y * 0.38, Color(0.26, 0.32, 0.28))
				var shut: float = maxf(0.0, sin(t * 3.2)) if is_play else 0.35
				var lid_h: float = sz.y * 0.5 * shut
				draw_rect(Rect2(0.0, 0.0, sz.x, lid_h), tint, true)
				draw_rect(Rect2(0.0, sz.y - lid_h, sz.x, lid_h), tint, true)

			"conj_red":
				var pulse_r: float = 0.5 + 0.5 * sin(t * 4.5) if is_play else 0.6
				_draw_mini_scope(c, sz.y * 0.38, Color(0.32, 0.22, 0.22))
				draw_circle(c, sz.y * 0.38, Color(0.85, 0.16, 0.14, 0.22 + pulse_r * 0.25))
				draw_arc(c, sz.y * 0.38, 0.0, TAU, 32, Color(0.95, 0.18, 0.16, 0.5 + pulse_r * 0.4), 6.0)

			"smoker_smoke":
				_draw_mini_scope(c, sz.y * 0.38, Color(0.24, 0.28, 0.26))
				for si: int in range(5):
					var phase: float = fmod(t * 0.5 + float(si) * 0.22, 1.0) if is_play else float(si) * 0.18
					var sc_p := Vector2(c.x - 35.0 + float(si) * 18.0, c.y + 28.0 - phase * 55.0)
					draw_circle(sc_p, lerpf(16.0, 34.0, phase), Color(0.84, 0.86, 0.88, (1.0 - phase) * 0.55))

			"smoker_cig":
				draw_rect(Rect2(c.x - 52.0, c.y + 8.0, 84.0, 14.0), Color(0.92, 0.90, 0.86), true)
				draw_rect(Rect2(c.x - 52.0, c.y + 8.0, 22.0, 14.0), Color(0.80, 0.54, 0.26), true)
				var glow: float = 0.6 + 0.4 * sin(t * 6.0) if is_play else 0.8
				draw_rect(Rect2(c.x + 32.0, c.y + 8.0, 8.0, 14.0), Color(1.0 * glow, 0.28, 0.08), true)
				for si: int in range(4):
					var ph: float = fmod(t * 0.8 + float(si) * 0.25, 1.0) if is_play else float(si) * 0.22
					draw_circle(Vector2(c.x + 36.0 + sin(ph * 5.0) * 6.0, c.y - ph * 55.0), 7.0 + ph * 8.0, Color(0.75, 0.76, 0.78, (1.0 - ph) * 0.55))
				if b_font != null:
					draw_string(b_font, Vector2(14.0, 26.0), "таймер 02:00", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.html("#FFCF1F"))

			"coffee_shake":
				var vib := Vector2(sin(t * 58.0), cos(t * 64.0)) * (3.5 if is_play else 0.0)
				_draw_mini_scope(c + vib, sz.y * 0.38, Color(0.28, 0.24, 0.20))

			"coffee_mug":
				var jx: float = sin(t * 48.0) * (3.2 if is_play else 0.0)
				var mp := c + Vector2(jx, 10.0)
				draw_rect(Rect2(mp.x - 24.0, mp.y - 26.0, 48.0, 52.0), Color.html("#B3261E"), true)
				draw_arc(mp + Vector2(24.0, 0.0), 13.0, -PI * 0.5, PI * 0.5, 12, Color.html("#B3261E"), 5.0)
				draw_line(mp + Vector2(-8.0, -34.0), mp + Vector2(-4.0, -54.0 + sin(t * 5.0) * 4.0), Color(0.85, 0.82, 0.78, 0.6), 3.0)
				draw_line(mp + Vector2(8.0, -34.0), mp + Vector2(12.0, -54.0 + cos(t * 5.0) * 4.0), Color(0.85, 0.82, 0.78, 0.6), 3.0)

			"hypo_pulse":
				var beat: float = 1.0 + 0.15 * maxf(0.0, sin(fmod(t, 0.45) / 0.45 * PI)) if is_play else 1.0
				var hr: float = 20.0 * beat
				draw_circle(c + Vector2(-hr * 0.55, -8.0), hr * 0.65, Color.html("#E0251B"))
				draw_circle(c + Vector2(hr * 0.55, -8.0), hr * 0.65, Color.html("#E0251B"))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-hr * 1.15, -4.0), c + Vector2(hr * 1.15, -4.0), c + Vector2(0.0, hr * 1.25)
				]), Color.html("#E0251B"))
				if b_font != null:
					draw_string(b_font, Vector2(14.0, 26.0), "72 → 140 BPM", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.html("#EFE6D6"))

			"hypo_pill":
				var pf: float = fmod(t * 0.45, 1.0) if is_play else 0.75
				draw_rect(Rect2(20.0, c.y - 10.0, sz.x - 40.0, 20.0), Color(0.18, 0.16, 0.14), true)
				draw_rect(Rect2(20.0, c.y - 10.0, (sz.x - 40.0) * pf, 20.0), Color.html("#E0251B"), true)
				if b_font != null:
					draw_string(b_font, Vector2(20.0, c.y + 34.0), "[Q] Таблетка", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.html("#FFCF1F"))

			"basics_ammo_time":
				for bi: int in range(5):
					var bx: float = c.x - 52.0 + float(bi) * 22.0
					draw_rect(Rect2(bx, c.y - 26.0, 14.0, 38.0), Color(0.94, 0.76, 0.26), true)
				if b_font != null:
					draw_string(b_font, Vector2(18.0, sz.y - 18.0), "5 патронов · 05:00 на раунд", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.html("#EFE6D6"))

			"basics_controls":
				var breath: float = 0.5 + 0.5 * sin(t * 2.5) if is_play else 0.75
				draw_rect(Rect2(20.0, c.y - 18.0, sz.x - 40.0, 14.0), Color(0.18, 0.22, 0.28), true)
				draw_rect(Rect2(20.0, c.y - 18.0, (sz.x - 40.0) * breath, 14.0), Color(0.32, 0.76, 0.96), true)
				if b_font != null:
					draw_string(b_font, Vector2(20.0, c.y - 26.0), "[Space] Задержка дыхания", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.html("#EFE6D6"))
					draw_string(b_font, Vector2(20.0, c.y + 22.0), "[W/A/S/D/E/R/F] Отмахнуться от ЧП", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.html("#FFCF1F"))

			_:
				_draw_mini_scope(c, sz.y * 0.36, Color(0.24, 0.28, 0.32))
				if b_font != null:
					draw_string(b_font, Vector2(16.0, sz.y - 18.0), String(owner_card.get("card_title")), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.html("#FFCF1F"))

		if not is_play and b_font != null:
			draw_rect(Rect2(sz.x - 86.0, 8.0, 78.0, 22.0), Color(0.08, 0.07, 0.06, 0.78), true)
			draw_string(b_font, Vector2(sz.x - 80.0, 24.0), "▶ НАВЕДИ", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.html("#A89A84"))

	func _draw_mini_scope(center: Vector2, r: float, tint: Color) -> void:
		draw_circle(center, r, tint)
		draw_circle(center + Vector2(-r * 0.2, 4.0), 10.0, Color(0.84, 0.24, 0.20))
		draw_arc(center, r, 0.0, TAU, 28, Color(0.05, 0.05, 0.06), 4.0)
		draw_line(center - Vector2(r, 0.0), center + Vector2(r, 0.0), Color(0.05, 0.05, 0.06), 1.8)
		draw_line(center - Vector2(0.0, r), center + Vector2(0.0, r), Color(0.05, 0.05, 0.06), 1.8)
		draw_circle(center, 2.5, Color(0.95, 0.18, 0.16))

	func _draw_capillaries(sz: Vector2, t: float, is_play: bool) -> void:
		var phase: float = fmod(t * 28.0, 18.0) if is_play else 0.0
		for row: int in range(3):
			var y0: float = sz.y * (0.25 + float(row) * 0.24)
			for seg: int in range(7):
				var x0: float = phase + float(seg) * 28.0 - 16.0
				var x1: float = x0 + 14.0
				if x1 < 0.0 or x0 > sz.x:
					continue
				draw_line(Vector2(x0, y0 + sin(float(seg) + float(row)) * 8.0), Vector2(x1, y0 + cos(float(seg)) * 8.0), Color(0.82, 0.14, 0.14, 0.75), 2.2)
