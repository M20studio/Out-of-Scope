extends CanvasLayer
## Весь интерфейс и прицельный HUD игры OUT OF SCOPE (меню, режимы, песочница, WANTED, оптика, конфетти).

signal play_clicked
signal mode_selected(mode_val: int)
signal start_hunt_clicked
signal next_target_clicked
signal retry_clicked
signal back_to_menu_clicked
signal quit_clicked

var _font: SystemFont = null
var _theme: Theme = null
var _root: Control = null

# Текстуры из res://assets/
var _tex_wanted: Texture2D = null
var _tex_fly: Texture2D = null
var _tex_bee: Texture2D = null
var _tex_mosquito: Texture2D = null
var _tex_capillaries: Texture2D = null
var _tex_sweat: Texture2D = null
var _tex_phone: Texture2D = null
var _tex_smoke: Texture2D = null

# Контейнеры экранов
var _screen_menu: Control = null
var _screen_mode: Control = null
var _screen_sandbox: Control = null
var _screen_wanted: Control = null
var _screen_playing: Control = null
var _screen_success: Control = null
var _screen_gameover: Control = null

# Песочница
var _trait_checks: Dictionary = {}

# WANTED
var _wanted_portrait: _WantedPortrait = null
var _wanted_name_lbl: Label = null
var _wanted_bounty_lbl: Label = null
var _wanted_details_lbl: Label = null
var _wanted_traits_lbl: Label = null

# PLAYING оверлеи и виджеты
var _smoke_rect_a: TextureRect = null
var _smoke_rect_b: TextureRect = null
var _eye_haze: _EyeHazeDraw = null
var _capillaries_rect: TextureRect = null
var _sweat_rect: TextureRect = null
var _insect_rect: TextureRect = null
var _vignette_draw: _VignetteDraw = null
var _scope_draw: _ScopeDraw = null
var _blink_rect: ColorRect = null

var _phone_panel: PanelContainer = null
var _phone_caller_lbl: Label = null
var _phone_dialogue_lbl: Label = null
var _action_badge: PanelContainer = null
var _action_lbl: Label = null

var _timer_lbl: Label = null
var _money_lbl: Label = null
var _targets_lbl: Label = null
var _bullet_bars: Array[ColorRect] = []
var _reminder_lbl: Label = null
var _tracker_lbl: Label = null

var _panic_fill: ColorRect = null
var _panic_bg: ColorRect = null
var _panic_lbl: Label = null
var _panic_warn_lbl: Label = null

var _toast_panel: PanelContainer = null
var _toast_lbl: Label = null
var _toast_timer: float = 0.0

# SUCCESS
var _confetti: _ConfettiOverlay = null
var _success_bounty_lbl: Label = null
var _success_target_lbl: Label = null
var _success_total_lbl: Label = null

# GAME OVER
var _go_title_lbl: Label = null
var _go_sub_lbl: Label = null
var _go_stats_lbl: Label = null

# Анимация HUD
var _built: bool = false
var _hud_time: float = 0.0


func _ready() -> void:
	_ensure_built()
	show_screen(GameState.Screen.MENU)


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	layer = 10
	_init_font_and_theme()
	_load_assets()
	_build_ui()


func _init_font_and_theme() -> void:
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Segoe UI", "Arial", "Liberation Sans"])
	_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY

	_theme = Theme.new()
	_theme.default_font = _font
	_theme.default_font_size = 20

	var btn_normal: StyleBoxFlat = _make_box(Color(0.16, 0.19, 0.24, 0.94), Color(0.86, 0.65, 0.24, 0.85), 2, 8)
	var btn_hover: StyleBoxFlat = _make_box(Color(0.25, 0.29, 0.36, 0.98), Color(1.0, 0.78, 0.30, 1.0), 2, 8)
	var btn_pressed: StyleBoxFlat = _make_box(Color(0.12, 0.14, 0.18, 1.0), Color(0.95, 0.55, 0.18, 1.0), 2, 8)
	_theme.set_stylebox("normal", "Button", btn_normal)
	_theme.set_stylebox("hover", "Button", btn_hover)
	_theme.set_stylebox("pressed", "Button", btn_pressed)
	_theme.set_stylebox("focus", "Button", btn_hover)
	_theme.set_color("font_color", "Button", Color(0.96, 0.94, 0.88))
	_theme.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.76))
	_theme.set_color("font_pressed_color", "Button", Color(1.0, 0.85, 0.55))


func _load_assets() -> void:
	_tex_wanted = load("res://assets/wanted_paper.png") as Texture2D
	_tex_fly = load("res://assets/fly.png") as Texture2D
	_tex_bee = load("res://assets/bee.png") as Texture2D
	_tex_mosquito = load("res://assets/mosquito.png") as Texture2D
	_tex_capillaries = load("res://assets/capillaries.png") as Texture2D
	_tex_sweat = load("res://assets/sweat.png") as Texture2D
	_tex_phone = load("res://assets/phone.png") as Texture2D
	_tex_smoke = load("res://assets/smoke.png") as Texture2D


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _theme
	add_child(_root)

	_build_menu_screen()
	_build_mode_screen()
	_build_sandbox_screen()
	_build_wanted_screen()
	_build_playing_screen()
	_build_success_screen()
	_build_gameover_screen()


func _build_menu_screen() -> void:
	_screen_menu = _make_fullscreen_control("MenuScreen", Control.MOUSE_FILTER_IGNORE)
	_root.add_child(_screen_menu)

	var left_card: PanelContainer = PanelContainer.new()
	left_card.position = Vector2(54.0, 120.0)
	left_card.custom_minimum_size = Vector2(490.0, 460.0)
	left_card.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.09, 0.12, 0.78), Color(0.86, 0.62, 0.22, 0.80), 2, 14))
	_screen_menu.add_child(left_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	var margin: MarginContainer = _wrap_margin(vbox, 32, 32, 32, 32)
	left_card.add_child(margin)

	var badge: Label = _make_label("СИМУЛЯТОР ПОТЕРЯННОГО КОНТРОЛЯ", 14, Color(0.95, 0.72, 0.28))
	vbox.add_child(badge)

	var title: Label = _make_label("OUT OF SCOPE", 54, Color(0.98, 0.95, 0.88))
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(title)

	var accent_bar: ColorRect = ColorRect.new()
	accent_bar.custom_minimum_size = Vector2(0.0, 4.0)
	accent_bar.color = Color(0.88, 0.28, 0.22)
	vbox.add_child(accent_bar)

	var sub: Label = _make_label("Наш снайпер ковыряет в носу, паникует, забывает моргать и притягивает ос. Попади хоть в кого-нибудь нужного!", 18, Color(0.84, 0.86, 0.90))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(sub)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 14.0)
	vbox.add_child(spacer)

	var play_btn: Button = _make_cta_button("ИГРАТЬ", Color(0.76, 0.22, 0.16), Color(0.98, 0.74, 0.28))
	play_btn.custom_minimum_size = Vector2(0.0, 62.0)
	play_btn.pressed.connect(func() -> void: play_clicked.emit())
	vbox.add_child(play_btn)

	var quit_btn: Button = _make_button("ВЫХОД", 52.0)
	quit_btn.pressed.connect(func() -> void: quit_clicked.emit())
	vbox.add_child(quit_btn)


func _build_mode_screen() -> void:
	_screen_mode = _make_fullscreen_control("ModeSelectScreen", Control.MOUSE_FILTER_STOP)
	_root.add_child(_screen_mode)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.06, 0.09, 0.82)
	_screen_mode.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_mode.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(720.0, 440.0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.13, 0.17, 0.96), Color(0.86, 0.65, 0.24, 0.85), 2, 16))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 22)
	card.add_child(_wrap_margin(vbox, 36, 32, 36, 32))

	var title: Label = _make_label("ВЫБОР РЕЖИМА", 38, Color(0.98, 0.93, 0.82), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(title)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 22)
	vbox.add_child(hbox)

	var rnd_box: VBoxContainer = VBoxContainer.new()
	rnd_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rnd_box.add_theme_constant_override("separation", 10)
	hbox.add_child(rnd_box)

	var rnd_btn: Button = _make_cta_button("РАНДОМ", Color(0.68, 0.24, 0.16), Color(0.98, 0.72, 0.28))
	rnd_btn.custom_minimum_size = Vector2(0.0, 90.0)
	rnd_btn.pressed.connect(func() -> void: mode_selected.emit(GameState.Mode.RANDOM))
	rnd_box.add_child(rnd_btn)

	var rnd_desc: Label = _make_label("Случайный снайпер со случайными нервными тиками и новый контракт каждый раунд.", 16, Color(0.82, 0.85, 0.90), HORIZONTAL_ALIGNMENT_CENTER)
	rnd_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rnd_box.add_child(rnd_desc)

	var sb_box: VBoxContainer = VBoxContainer.new()
	sb_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb_box.add_theme_constant_override("separation", 10)
	hbox.add_child(sb_box)

	var sb_btn: Button = _make_cta_button("ПЕСОЧНИЦА", Color(0.18, 0.42, 0.56), Color(0.45, 0.85, 0.96))
	sb_btn.custom_minimum_size = Vector2(0.0, 90.0)
	sb_btn.pressed.connect(func() -> void: mode_selected.emit(GameState.Mode.SANDBOX))
	sb_box.add_child(sb_btn)

	var sb_desc: Label = _make_label("Ручная настройка черт снайпера: включи хоть все недуги сразу ради чистого хаоса.", 16, Color(0.82, 0.85, 0.90), HORIZONTAL_ALIGNMENT_CENTER)
	sb_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sb_box.add_child(sb_desc)

	var back_btn: Button = _make_button("НАЗАД", 48.0)
	back_btn.pressed.connect(func() -> void: back_to_menu_clicked.emit())
	vbox.add_child(back_btn)


func _build_sandbox_screen() -> void:
	_screen_sandbox = _make_fullscreen_control("SandboxScreen", Control.MOUSE_FILTER_STOP)
	_root.add_child(_screen_sandbox)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.06, 0.09, 0.86)
	_screen_sandbox.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_sandbox.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(820.0, 580.0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.13, 0.17, 0.97), Color(0.45, 0.80, 0.95, 0.85), 2, 16))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(_wrap_margin(vbox, 32, 26, 32, 26))

	var title: Label = _make_label("ПЕСОЧНИЦА: МЕДКАРТА СНАЙПЕРА", 30, Color(0.98, 0.93, 0.82), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(title)

	var list_box: VBoxContainer = VBoxContainer.new()
	list_box.add_theme_constant_override("separation", 10)
	vbox.add_child(list_box)

	for trait_id in GameState.TRAIT_ORDER:
		var def: Dictionary = GameState.TRAIT_DEFS[trait_id]
		var row_panel: PanelContainer = PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_box(Color(0.15, 0.18, 0.23, 0.90), Color(0.32, 0.36, 0.44, 0.65), 1, 8))
		list_box.add_child(row_panel)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row_panel.add_child(_wrap_margin(row, 12, 8, 12, 8))

		var cb: CheckBox = CheckBox.new()
		cb.text = String(def["title"])
		cb.button_pressed = GameState.has_trait(trait_id)
		cb.custom_minimum_size = Vector2(240.0, 0.0)
		cb.add_theme_font_size_override("font_size", 19)
		var captured_id: String = trait_id
		cb.toggled.connect(func(pressed: bool) -> void: GameState.set_trait(captured_id, pressed))
		row.add_child(cb)
		_trait_checks[trait_id] = cb

		var desc_lbl: Label = _make_label(String(def["desc"]), 16, Color(0.78, 0.82, 0.88))
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(desc_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	var back_btn: Button = _make_button("НАЗАД", 50.0)
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_btn.pressed.connect(func() -> void: play_clicked.emit())
	btn_row.add_child(back_btn)

	var roll_btn: Button = _make_button("СЛУЧАЙНЫЕ ЧЕРТЫ", 50.0)
	roll_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roll_btn.pressed.connect(func() -> void:
		GameState.roll_random_traits()
		_sync_sandbox_checks()
	)
	btn_row.add_child(roll_btn)

	var next_btn: Button = _make_cta_button("ДАЛЕЕ К КОНТРАКТУ", Color(0.72, 0.26, 0.16), Color(0.98, 0.74, 0.28))
	next_btn.custom_minimum_size = Vector2(260.0, 50.0)
	next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_btn.pressed.connect(func() -> void: start_hunt_clicked.emit())
	btn_row.add_child(next_btn)


func _build_wanted_screen() -> void:
	_screen_wanted = _make_fullscreen_control("WantedScreen", Control.MOUSE_FILTER_STOP)
	_root.add_child(_screen_wanted)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.06, 0.05, 0.92)
	_screen_wanted.add_child(bg)

	var layout: HBoxContainer = HBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 34)
	_screen_wanted.add_child(_wrap_margin(layout, 48, 24, 48, 24))

	# Левая часть: постер WANTED на бумаге
	var poster_holder: Control = Control.new()
	poster_holder.custom_minimum_size = Vector2(490.0, 650.0)
	layout.add_child(poster_holder)

	var paper_bg: TextureRect = TextureRect.new()
	paper_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper_bg.texture = _tex_wanted
	paper_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper_bg.stretch_mode = TextureRect.STRETCH_SCALE
	poster_holder.add_child(paper_bg)

	var poster_vbox: VBoxContainer = VBoxContainer.new()
	poster_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	poster_vbox.add_theme_constant_override("separation", 6)
	poster_holder.add_child(_wrap_margin(poster_vbox, 46, 36, 46, 40))

	var wanted_hdr: Label = _make_label("WANTED", 52, Color(0.20, 0.11, 0.06), HORIZONTAL_ALIGNMENT_CENTER)
	poster_vbox.add_child(wanted_hdr)

	var dead_alive: Label = _make_label("РАЗЫСКИВАЕТСЯ ЖИВЫМ ИЛИ МЁРТВЫМ", 14, Color(0.35, 0.20, 0.11), HORIZONTAL_ALIGNMENT_CENTER)
	poster_vbox.add_child(dead_alive)

	var portrait_center: CenterContainer = CenterContainer.new()
	poster_vbox.add_child(portrait_center)
	_wanted_portrait = _WantedPortrait.new()
	_wanted_portrait.custom_minimum_size = Vector2(230.0, 230.0)
	portrait_center.add_child(_wanted_portrait)

	_wanted_name_lbl = _make_label("Барон Пельмень", 30, Color(0.16, 0.09, 0.05), HORIZONTAL_ALIGNMENT_CENTER)
	poster_vbox.add_child(_wanted_name_lbl)

	_wanted_bounty_lbl = _make_label("$2500", 44, Color(0.58, 0.12, 0.08), HORIZONTAL_ALIGNMENT_CENTER)
	poster_vbox.add_child(_wanted_bounty_lbl)

	_wanted_details_lbl = _make_label("", 16, Color(0.22, 0.14, 0.08), HORIZONTAL_ALIGNMENT_CENTER)
	_wanted_details_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	poster_vbox.add_child(_wanted_details_lbl)

	# Правая часть: карточка активных черт снайпера + кнопка НАЧАТЬ ОХОТУ
	var right_card: PanelContainer = PanelContainer.new()
	right_card.custom_minimum_size = Vector2(440.0, 520.0)
	right_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_card.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.12, 0.15, 0.96), Color(0.86, 0.65, 0.24, 0.85), 2, 16))
	layout.add_child(right_card)

	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 16)
	right_card.add_child(_wrap_margin(right_vbox, 28, 28, 28, 28))

	var traits_hdr: Label = _make_label("ОСОБЕННОСТИ СНАЙПЕРА", 24, Color(0.98, 0.82, 0.42))
	right_vbox.add_child(traits_hdr)

	_wanted_traits_lbl = _make_label("", 17, Color(0.88, 0.90, 0.92))
	_wanted_traits_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wanted_traits_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_child(_wanted_traits_lbl)

	var controls_hint: Label = _make_label("Управление: Мышь — прицел | ЛКМ — выстрел | Колёсико — зум | [E] — действие (моргнуть / прихлопнуть / перекур)", 15, Color(0.72, 0.76, 0.82))
	controls_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vbox.add_child(controls_hint)

	var start_btn: Button = _make_cta_button("НАЧАТЬ ОХОТУ", Color(0.76, 0.20, 0.14), Color(0.98, 0.74, 0.28))
	start_btn.custom_minimum_size = Vector2(0.0, 64.0)
	start_btn.pressed.connect(func() -> void: start_hunt_clicked.emit())
	right_vbox.add_child(start_btn)


func _build_playing_screen() -> void:
	_screen_playing = _make_fullscreen_control("PlayingScreen", Control.MOUSE_FILTER_IGNORE)
	_root.add_child(_screen_playing)

	# 1. Дым (два сдвинутых слоя для живого дрейфа)
	_smoke_rect_a = _make_overlay_tex(_tex_smoke)
	_smoke_rect_a.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_screen_playing.add_child(_smoke_rect_a)

	_smoke_rect_b = _make_overlay_tex(_tex_smoke)
	_smoke_rect_b.modulate = Color(0.92, 0.94, 0.96, 0.0)
	_screen_playing.add_child(_smoke_rect_b)

	# 2. Мутность сухих глаз и зелёная пелена конъюнктивита
	_eye_haze = _EyeHazeDraw.new()
	_eye_haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eye_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_playing.add_child(_eye_haze)

	# 3. Капилляры
	_capillaries_rect = _make_overlay_tex(_tex_capillaries)
	_capillaries_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_screen_playing.add_child(_capillaries_rect)

	# 4. Пот
	_sweat_rect = _make_overlay_tex(_tex_sweat)
	_sweat_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_screen_playing.add_child(_sweat_rect)

	# 5. Насекомое (муха / пчела / комар)
	_insect_rect = TextureRect.new()
	_insect_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_insect_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insect_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_insect_rect.size = Vector2(96.0, 96.0)
	_insect_rect.pivot_offset = Vector2(48.0, 48.0)
	_insect_rect.visible = false
	_screen_playing.add_child(_insect_rect)

	# 6. Тёмная виньетка + красный пульс паники
	_vignette_draw = _VignetteDraw.new()
	_vignette_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_playing.add_child(_vignette_draw)

	# 7. Маска прицела (76% высоты экрана в центре) + мил-дот сетка
	_scope_draw = _ScopeDraw.new()
	_scope_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scope_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_playing.add_child(_scope_draw)

	# 8. Чёрное моргание
	_blink_rect = ColorRect.new()
	_blink_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blink_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blink_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_screen_playing.add_child(_blink_rect)

	# 9. Телефонный звонок (Crazy Dave стиль)
	_phone_panel = PanelContainer.new()
	_phone_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phone_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_phone_panel.position = Vector2(-430.0, -230.0)
	_phone_panel.custom_minimum_size = Vector2(405.0, 140.0)
	_phone_panel.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.11, 0.14, 0.94), Color(0.32, 0.85, 0.52, 0.90), 2, 12))
	_phone_panel.visible = false
	_screen_playing.add_child(_phone_panel)

	var phone_hbox: HBoxContainer = HBoxContainer.new()
	phone_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_hbox.add_theme_constant_override("separation", 12)
	_phone_panel.add_child(_wrap_margin(phone_hbox, 14, 12, 14, 12))

	var phone_icon: TextureRect = TextureRect.new()
	phone_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_icon.texture = _tex_phone
	phone_icon.custom_minimum_size = Vector2(68.0, 96.0)
	phone_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	phone_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	phone_hbox.add_child(phone_icon)

	var phone_vbox: VBoxContainer = VBoxContainer.new()
	phone_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phone_vbox.add_theme_constant_override("separation", 4)
	phone_hbox.add_child(phone_vbox)

	_phone_caller_lbl = _make_label("ВХОДЯЩИЙ ЗВОНОК", 14, Color(0.45, 0.95, 0.62))
	phone_vbox.add_child(_phone_caller_lbl)

	_phone_dialogue_lbl = _make_label("", 16, Color(0.95, 0.96, 0.98))
	_phone_dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phone_vbox.add_child(_phone_dialogue_lbl)

	# 10. Плашка действия [E] <prompt>
	_action_badge = PanelContainer.new()
	_action_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_badge.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_action_badge.offset_left = -210.0
	_action_badge.offset_top = -142.0
	_action_badge.offset_right = 210.0
	_action_badge.offset_bottom = -94.0
	_action_badge.custom_minimum_size = Vector2(420.0, 48.0)
	_action_badge.add_theme_stylebox_override("panel", _make_box(Color(0.14, 0.08, 0.04, 0.92), Color(1.0, 0.80, 0.25, 1.0), 2, 10))
	_action_badge.visible = false
	_screen_playing.add_child(_action_badge)

	_action_lbl = _make_label("[E] МОРГНУТЬ", 21, Color(1.0, 0.92, 0.52), HORIZONTAL_ALIGNMENT_CENTER)
	_action_badge.add_child(_wrap_margin(_action_lbl, 16, 8, 16, 8))

	# 11. Верхняя панель HUD
	_build_top_hud()

	# 12. Нижняя панель HUD (пульс/паника + тост)
	_build_bottom_hud()


func _build_top_hud() -> void:
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 18.0
	top_bar.offset_top = 12.0
	top_bar.offset_right = -18.0
	top_bar.offset_bottom = 96.0
	top_bar.add_theme_constant_override("separation", 14)
	_screen_playing.add_child(top_bar)

	# Левая сводка: таймер, деньги, цели
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_panel.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.11, 0.86), Color(0.45, 0.48, 0.56, 0.70), 1, 10))
	top_bar.add_child(left_panel)

	var left_hbox: HBoxContainer = HBoxContainer.new()
	left_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_hbox.add_theme_constant_override("separation", 18)
	left_panel.add_child(_wrap_margin(left_hbox, 16, 10, 16, 10))

	_timer_lbl = _make_label("05:00", 28, Color(0.98, 0.94, 0.85))
	left_hbox.add_child(_timer_lbl)

	_money_lbl = _make_label("$0", 24, Color(0.42, 0.92, 0.48))
	left_hbox.add_child(_money_lbl)

	_targets_lbl = _make_label("Цели: 0", 20, Color(0.86, 0.88, 0.92))
	left_hbox.add_child(_targets_lbl)

	# Центр: 5 иконок патронов
	var ammo_wrap: CenterContainer = CenterContainer.new()
	ammo_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(ammo_wrap)

	var ammo_panel: PanelContainer = PanelContainer.new()
	ammo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_panel.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.11, 0.84), Color(0.82, 0.65, 0.25, 0.70), 1, 10))
	ammo_wrap.add_child(ammo_panel)

	var ammo_hbox: HBoxContainer = HBoxContainer.new()
	ammo_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_hbox.add_theme_constant_override("separation", 8)
	ammo_panel.add_child(_wrap_margin(ammo_hbox, 14, 10, 14, 10))

	_bullet_bars.clear()
	for i in range(GameState.MAX_AMMO):
		var bullet_col: VBoxContainer = VBoxContainer.new()
		bullet_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bullet_col.add_theme_constant_override("separation", 1)
		ammo_hbox.add_child(bullet_col)

		var tip: ColorRect = ColorRect.new()
		tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tip.custom_minimum_size = Vector2(10.0, 8.0)
		tip.color = Color(0.92, 0.48, 0.16)
		bullet_col.add_child(tip)

		var casing: ColorRect = ColorRect.new()
		casing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		casing.custom_minimum_size = Vector2(10.0, 22.0)
		casing.color = Color(0.92, 0.76, 0.28)
		bullet_col.add_child(casing)
		_bullet_bars.append(casing)

	# Право: компактная памятка WANTED + Трекер
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_panel.custom_minimum_size = Vector2(360.0, 0.0)
	right_panel.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.11, 0.88), Color(0.86, 0.62, 0.22, 0.75), 1, 10))
	top_bar.add_child(right_panel)

	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_vbox.add_theme_constant_override("separation", 2)
	right_panel.add_child(_wrap_margin(right_vbox, 14, 8, 14, 8))

	_reminder_lbl = _make_label("", 14, Color(0.96, 0.90, 0.78))
	_reminder_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vbox.add_child(_reminder_lbl)

	_tracker_lbl = _make_label("Трекер: 30с", 15, Color(0.45, 0.86, 0.98))
	right_vbox.add_child(_tracker_lbl)


func _build_bottom_hud() -> void:
	# Тост-уведомление сверху под баром
	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.position = Vector2(-240.0, 104.0)
	_toast_panel.custom_minimum_size = Vector2(480.0, 44.0)
	_toast_panel.add_theme_stylebox_override("panel", _make_box(Color(0.12, 0.09, 0.08, 0.92), Color(0.96, 0.42, 0.24, 0.95), 2, 10))
	_toast_panel.visible = false
	_screen_playing.add_child(_toast_panel)

	_toast_lbl = _make_label("", 20, Color(1.0, 0.94, 0.84), HORIZONTAL_ALIGNMENT_CENTER)
	_toast_panel.add_child(_wrap_margin(_toast_lbl, 16, 8, 16, 8))

	# Нижний бар пульса / паники
	var panic_panel: PanelContainer = PanelContainer.new()
	panic_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panic_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panic_panel.position = Vector2(-220.0, -76.0)
	panic_panel.custom_minimum_size = Vector2(440.0, 58.0)
	panic_panel.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.11, 0.90), Color(0.45, 0.48, 0.56, 0.75), 1, 10))
	_screen_playing.add_child(panic_panel)

	var pvbox: VBoxContainer = VBoxContainer.new()
	pvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvbox.add_theme_constant_override("separation", 4)
	panic_panel.add_child(_wrap_margin(pvbox, 14, 8, 14, 8))

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvbox.add_child(top_row)

	_panic_lbl = _make_label("ПУЛЬС / ПАНИКА: 72 BPM", 15, Color(0.90, 0.92, 0.96))
	_panic_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_panic_lbl)

	_panic_warn_lbl = _make_label("ИНФАРКТ БЛИЗКО!", 15, Color(1.0, 0.25, 0.25))
	_panic_warn_lbl.visible = false
	top_row.add_child(_panic_warn_lbl)

	_panic_bg = ColorRect.new()
	_panic_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panic_bg.custom_minimum_size = Vector2(412.0, 14.0)
	_panic_bg.color = Color(0.18, 0.20, 0.24, 1.0)
	pvbox.add_child(_panic_bg)

	_panic_fill = ColorRect.new()
	_panic_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panic_fill.position = Vector2.ZERO
	_panic_fill.size = Vector2(0.0, 14.0)
	_panic_fill.color = Color(0.28, 0.84, 0.44, 1.0)
	_panic_bg.add_child(_panic_fill)


func _build_success_screen() -> void:
	_screen_success = _make_fullscreen_control("SuccessScreen", Control.MOUSE_FILTER_STOP)
	_root.add_child(_screen_success)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.08, 0.07, 0.84)
	_screen_success.add_child(bg)

	_confetti = _ConfettiOverlay.new()
	_confetti.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_success.add_child(_confetti)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_success.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(580.0, 390.0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.10, 0.14, 0.12, 0.95), Color(0.98, 0.78, 0.24, 0.95), 3, 18))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(_wrap_margin(vbox, 36, 32, 36, 32))

	var banner: Label = _make_label("УСПЕХ!", 62, Color(1.0, 0.86, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	banner.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	banner.add_theme_constant_override("shadow_offset_x", 3)
	banner.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(banner)

	_success_target_lbl = _make_label("Цель устранена!", 22, Color(0.92, 0.96, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_success_target_lbl)

	_success_bounty_lbl = _make_label("+$2500", 52, Color(0.36, 0.96, 0.48), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_success_bounty_lbl)

	_success_total_lbl = _make_label("Всего заработано: $2500", 19, Color(0.80, 0.88, 0.84), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_success_total_lbl)

	var next_btn: Button = _make_cta_button("СЛЕДУЮЩАЯ ЦЕЛЬ", Color(0.18, 0.56, 0.30), Color(0.45, 0.96, 0.55))
	next_btn.custom_minimum_size = Vector2(0.0, 62.0)
	next_btn.pressed.connect(func() -> void: next_target_clicked.emit())
	vbox.add_child(next_btn)


func _build_gameover_screen() -> void:
	_screen_gameover = _make_fullscreen_control("GameOverScreen", Control.MOUSE_FILTER_STOP)
	_root.add_child(_screen_gameover)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.04, 0.05, 0.90)
	_screen_gameover.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_gameover.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(640.0, 420.0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.13, 0.09, 0.10, 0.96), Color(0.90, 0.25, 0.22, 0.90), 3, 18))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	card.add_child(_wrap_margin(vbox, 36, 32, 36, 32))

	_go_title_lbl = _make_label("ПРОВАЛ", 44, Color(0.98, 0.32, 0.28), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_go_title_lbl)

	_go_sub_lbl = _make_label("", 20, Color(0.94, 0.88, 0.86), HORIZONTAL_ALIGNMENT_CENTER)
	_go_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_go_sub_lbl)

	_go_stats_lbl = _make_label("", 19, Color(0.82, 0.84, 0.88), HORIZONTAL_ALIGNMENT_CENTER)
	_go_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_go_stats_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	var retry_btn: Button = _make_cta_button("ЗАНОВО", Color(0.72, 0.22, 0.18), Color(0.98, 0.68, 0.28))
	retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry_btn.custom_minimum_size = Vector2(0.0, 56.0)
	retry_btn.pressed.connect(func() -> void: retry_clicked.emit())
	btn_row.add_child(retry_btn)

	var menu_btn: Button = _make_button("В МЕНЮ", 56.0)
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_btn.pressed.connect(func() -> void: back_to_menu_clicked.emit())
	btn_row.add_child(menu_btn)


func show_screen(s: int) -> void:
	_ensure_built()
	_screen_menu.visible = (s == GameState.Screen.MENU)
	_screen_mode.visible = (s == GameState.Screen.MODE_SELECT)
	_screen_sandbox.visible = (s == GameState.Screen.SANDBOX_SETUP)
	_screen_wanted.visible = (s == GameState.Screen.WANTED)
	_screen_playing.visible = (s == GameState.Screen.PLAYING)
	_screen_success.visible = (s == GameState.Screen.SUCCESS)
	_screen_gameover.visible = (s == GameState.Screen.GAME_OVER)

	if s == GameState.Screen.SANDBOX_SETUP:
		_sync_sandbox_checks()
	elif s == GameState.Screen.WANTED:
		_refresh_wanted_poster()
	elif s == GameState.Screen.PLAYING:
		_refresh_playing_static()
	elif s == GameState.Screen.SUCCESS:
		_refresh_success_screen()
	elif s == GameState.Screen.GAME_OVER:
		_refresh_gameover_screen()


func _sync_sandbox_checks() -> void:
	for trait_id in _trait_checks.keys():
		var cb: CheckBox = _trait_checks[trait_id] as CheckBox
		if cb != null:
			cb.set_pressed_no_signal(GameState.has_trait(String(trait_id)))


func _refresh_wanted_poster() -> void:
	var t: Dictionary = GameState.current_target
	if _wanted_portrait != null:
		_wanted_portrait.set_target(t)
	_wanted_name_lbl.text = String(t.get("name", "Неизвестный"))
	_wanted_bounty_lbl.text = "$%d" % int(t.get("bounty", 1500))

	var coat_name: String = String(t.get("coat_name", "пиджак"))
	var hat_name: String = String(t.get("hat_name", "шляпа"))
	var acc_name: String = String(t.get("acc_name", "предмет"))
	var habit_text: String = String(t.get("habit_text", ""))
	_wanted_details_lbl.text = "Приметы: %s, %s, %s.\nПривычка: %s" % [coat_name, hat_name, acc_name, habit_text]

	var active: Array[String] = GameState.active_trait_titles()
	if active.is_empty():
		_wanted_traits_lbl.text = "• Снайпер абсолютно здоров (почти скучно!)."
	else:
		var lines: PackedStringArray = PackedStringArray()
		for title_str in active:
			lines.append("• " + title_str)
		_wanted_traits_lbl.text = "\n".join(lines)


func _refresh_playing_static() -> void:
	var t: Dictionary = GameState.current_target
	var target_name: String = String(t.get("name", "Цель"))
	var coat_name: String = String(t.get("coat_name", ""))
	var hat_name: String = String(t.get("hat_name", ""))
	var habit_text: String = String(t.get("habit_text", ""))
	_reminder_lbl.text = "ЦЕЛЬ: %s\n%s, %s — %s" % [target_name, coat_name, hat_name, habit_text]
	_toast_panel.visible = false
	_toast_timer = 0.0


func _refresh_success_screen() -> void:
	var target_name: String = String(GameState.current_target.get("name", "Цель"))
	_success_target_lbl.text = "Ликвидирован: %s" % target_name
	_success_bounty_lbl.text = "+$%d" % GameState.last_bounty_won
	_success_total_lbl.text = "На счету: $%d  |  Устранено целей: %d" % [GameState.money, GameState.targets_killed]


func _refresh_gameover_screen() -> void:
	match GameState.fail_reason:
		GameState.FailReason.NO_AMMO:
			_go_title_lbl.text = "ПАТРОНЫ КОНЧИЛИСЬ!"
			_go_sub_lbl.text = "Все пять пуль ушли в воздух, голубей и невинных зевак. Цель помахала ручкой и скрылась в кофейне!"
		GameState.FailReason.TIME_UP:
			_go_title_lbl.text = "ВРЕМЯ ВЫШЛО!"
			_go_sub_lbl.text = "Пока ты моргал, отгонял пчёл и болтал по телефону, контракт сгорел — цель уехала на электросамокате."
		GameState.FailReason.HEART_ATTACK:
			_go_title_lbl.text = "ИНФАРКТ МИОКАРДА!"
			_go_sub_lbl.text = "ИНФАРКТ МИОКАРДА! Наш снайпер-трус не выдержал..."
		_:
			_go_title_lbl.text = "КОНТРАКТ ПРОВАЛЕН!"
			_go_sub_lbl.text = "Что-то пошло совсем не по плану."

	_go_stats_lbl.text = "Заработано: $%d   |   Целей: %d   |   Выстрелов: %d   |   По мирным: %d" % [
		GameState.money,
		GameState.targets_killed,
		GameState.shots_fired,
		GameState.civilians_hit,
	]


func update_hud(delta: float, event_state: Dictionary, tracker_cooldown: float) -> void:
	_ensure_built()
	_hud_time += delta

	if _screen_success.visible and _confetti != null:
		_confetti.step(delta)

	if not _screen_playing.visible:
		return

	# Таймер, деньги, цели
	var secs_total: int = maxi(0, int(ceilf(GameState.time_left)))
	var mins: int = secs_total / 60
	var secs: int = secs_total % 60
	_timer_lbl.text = "%02d:%02d" % [mins, secs]
	_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28) if secs_total <= 30 else Color(0.98, 0.94, 0.85))
	_money_lbl.text = "$%d" % GameState.money
	_targets_lbl.text = "Цели: %d" % GameState.targets_killed

	# Патроны
	for i in range(_bullet_bars.size()):
		var active_bullet: bool = i < GameState.ammo
		_bullet_bars[i].color = Color(0.94, 0.76, 0.26) if active_bullet else Color(0.24, 0.25, 0.28, 0.55)

	# Трекер
	var cd: int = maxi(0, int(ceilf(tracker_cooldown)))
	_tracker_lbl.text = "Трекер: %02dс" % cd if cd > 0 else "Трекер: ПИКСЕЛЬ-СКАН!"

	# Пульс / Паника
	var p: float = clampf(GameState.panic, 0.0, 1.0)
	var bpm: int = int(lerpf(72.0, 196.0, p))
	_panic_lbl.text = "ПУЛЬС / ПАНИКА: %d BPM" % bpm
	var bar_w: float = maxf(_panic_bg.size.x, _panic_bg.custom_minimum_size.x)
	_panic_fill.size.x = bar_w * p

	var high_panic: bool = p >= 0.75
	_panic_warn_lbl.visible = high_panic
	if high_panic:
		var pulse: float = 0.5 + 0.5 * sin(_hud_time * 12.0)
		_panic_fill.color = Color(1.0, 0.18 + pulse * 0.22, 0.18)
		_panic_warn_lbl.modulate.a = 0.55 + pulse * 0.45
	elif p >= 0.45:
		_panic_fill.color = Color(0.95, 0.68, 0.20)
	else:
		_panic_fill.color = Color(0.28, 0.84, 0.44)

	# Тост
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
		elif _toast_timer < 0.6:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.6, 0.0, 1.0)
		else:
			_toast_panel.modulate.a = 1.0

	# Оверлеи событий
	var capillaries_val: float = clampf(float(event_state.get("capillaries", 0.0)), 0.0, 1.0)
	var sweat_val: float = clampf(float(event_state.get("sweat", 0.0)), 0.0, 1.0)
	var darkness_val: float = clampf(float(event_state.get("darkness", 0.0)), 0.0, 1.0)
	var smoke_val: float = clampf(float(event_state.get("smoke", 0.0)), 0.0, 1.0)
	var blur_val: float = clampf(float(event_state.get("blur", event_state.get("eye_blur", 0.0))), 0.0, 1.0)
	var conj_val: float = clampf(float(event_state.get("conjunctivitis", event_state.get("green_haze", 0.0))), 0.0, 1.0)
	var blink_val: float = clampf(float(event_state.get("blink_alpha", 0.0)), 0.0, 1.0)

	_capillaries_rect.modulate.a = capillaries_val
	_sweat_rect.modulate.a = sweat_val
	_blink_rect.color.a = blink_val

	# Дрейф дыма
	var vp_size: Vector2 = _root.size
	_smoke_rect_a.modulate.a = smoke_val * 0.85
	_smoke_rect_b.modulate.a = smoke_val * 0.65
	_smoke_rect_a.position = Vector2(sin(_hud_time * 0.55) * 48.0, cos(_hud_time * 0.42) * 24.0)
	_smoke_rect_b.position = Vector2(cos(_hud_time * 0.48) * -54.0, sin(_hud_time * 0.37) * 28.0)

	_eye_haze.set_state(blur_val, conj_val, _hud_time)
	_vignette_draw.set_state(darkness_val, p, _hud_time)
	_scope_draw.set_state(p, _hud_time)

	# Насекомое: fly / bee / mosquito
	var active_id: String = String(event_state.get("active_id", event_state.get("insect_type", "")))
	if active_id == "fly" or active_id == "bee" or active_id == "mosquito":
		var tex: Texture2D = _tex_fly
		if active_id == "bee":
			tex = _tex_bee
		elif active_id == "mosquito":
			tex = _tex_mosquito
		_insect_rect.texture = tex
		var raw_pos: Vector2 = event_state.get("insect_pos", vp_size * 0.5) as Vector2
		_insect_rect.position = raw_pos - _insect_rect.size * 0.5
		_insect_rect.rotation = sin(_hud_time * 26.0) * 0.18
		var buzz_scale: float = 1.0 + sin(_hud_time * 34.0) * 0.06
		_insect_rect.scale = Vector2(buzz_scale, buzz_scale)
		_insect_rect.visible = true
	else:
		_insect_rect.visible = false

	# Телефонный звонок (Crazy Dave печатная машинка + тряска)
	var caller_line: String = String(event_state.get("caller_line", ""))
	var reply_line: String = String(event_state.get("reply_line", ""))
	var phone_active: bool = active_id == "call_krusty" or caller_line != "" or reply_line != ""
	_phone_panel.visible = phone_active
	if phone_active:
		var shake: Vector2 = event_state.get("phone_shake", Vector2.ZERO) as Vector2
		_phone_panel.offset_left = -430.0 + shake.x
		_phone_panel.offset_top = -230.0 + shake.y
		_phone_panel.offset_right = -25.0 + shake.x
		_phone_panel.offset_bottom = -90.0 + shake.y
		var full_text: String = caller_line
		if reply_line != "":
			full_text = caller_line + "\nЯ: " + reply_line
		_phone_caller_lbl.text = String(event_state.get("caller_name", "ЗВОНОК НА МОБИЛУ"))
		_phone_dialogue_lbl.text = full_text

	# Подсказка [E]
	var prompt_text: String = String(event_state.get("prompt", event_state.get("action_prompt", "")))
	if prompt_text != "":
		_action_badge.visible = true
		_action_lbl.text = prompt_text if prompt_text.begins_with("[E]") else "[E] " + prompt_text
		_action_badge.modulate.a = 0.78 + 0.22 * sin(_hud_time * 8.0)
	else:
		_action_badge.visible = false


func trigger_confetti() -> void:
	_ensure_built()
	if _confetti != null:
		_confetti.spawn(_root.size)


func show_toast(msg: String) -> void:
	_ensure_built()
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = 2.6


func _make_fullscreen_control(node_name: String, filter: Control.MouseFilter) -> Control:
	var c: Control = Control.new()
	c.name = node_name
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = filter
	return c


func _make_overlay_tex(tex: Texture2D) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	return tr


func _make_label(txt: String, font_sz: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _make_button(txt: String, min_h: float) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(0.0, min_h)
	btn.add_theme_font_size_override("font_size", 22)
	return btn


func _make_cta_button(txt: String, bg_col: Color, border_col: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.add_theme_font_size_override("font_size", 24)
	btn.add_theme_stylebox_override("normal", _make_box(bg_col, border_col, 2, 10))
	btn.add_theme_stylebox_override("hover", _make_box(bg_col.lightened(0.14), border_col.lightened(0.15), 2, 10))
	btn.add_theme_stylebox_override("pressed", _make_box(bg_col.darkened(0.15), border_col, 2, 10))
	return btn


func _make_box(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb


func _wrap_margin(child: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var mc: MarginContainer = MarginContainer.new()
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc.add_theme_constant_override("margin_left", l)
	mc.add_theme_constant_override("margin_top", t)
	mc.add_theme_constant_override("margin_right", r)
	mc.add_theme_constant_override("margin_bottom", b)
	mc.add_child(child)
	return mc


# ==============================================================================
# Вложенные классы отрисовки
# ==============================================================================

class _ScopeDraw extends Control:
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
		# Чистый просвет диаметром 76% высоты экрана
		var radius: float = h * 0.38

		# Динамическая тряска перекрестия при высокой панике
		var wobble_amp: float = 0.0
		if _panic > 0.35:
			wobble_amp = ((_panic - 0.35) / 0.65) * 7.5
		var wobble: Vector2 = Vector2(
			sin(_time * 17.0) * wobble_amp + cos(_time * 29.0) * wobble_amp * 0.4,
			cos(_time * 21.0) * wobble_amp + sin(_time * 33.0) * wobble_amp * 0.4
		)
		var aim_center: Vector2 = center + wobble * 0.35

		# Чёрная маска за пределами окружности прицела (4 чистых квадранта)
		var mask_col: Color = Color(0.02, 0.02, 0.03, 0.985)
		var steps: int = 24
		_draw_quadrant_mask(center, radius, w, h, mask_col, steps, 0.0, -PI * 0.5, Vector2(center.x, 0.0), Vector2(w, 0.0), Vector2(w, center.y))
		_draw_quadrant_mask(center, radius, w, h, mask_col, steps, PI * 0.5, 0.0, Vector2(w, center.y), Vector2(w, h), Vector2(center.x, h))
		_draw_quadrant_mask(center, radius, w, h, mask_col, steps, PI, PI * 0.5, Vector2(center.x, h), Vector2(0.0, h), Vector2(0.0, center.y))
		_draw_quadrant_mask(center, radius, w, h, mask_col, steps, -PI * 0.5, -PI, Vector2(0.0, center.y), Vector2(0.0, 0.0), Vector2(center.x, 0.0))

		# Кольцо линзы
		draw_arc(center, radius + 3.0, 0.0, TAU, 96, Color(0.10, 0.11, 0.13, 1.0), 8.0, true)
		draw_arc(center, radius, 0.0, TAU, 96, Color(0.28, 0.32, 0.36, 0.85), 2.5, true)

		# Перекрестие мил-дот
		var line_col: Color = Color(0.06, 0.06, 0.08, 0.92)
		var thick_col: Color = Color(0.04, 0.04, 0.05, 0.98)
		draw_line(Vector2(center.x - radius, aim_center.y), Vector2(center.x + radius, aim_center.y), line_col, 1.5, true)
		draw_line(Vector2(aim_center.x, center.y - radius), Vector2(aim_center.x, center.y + radius), line_col, 1.5, true)

		# Утолщённые внешние пеньки
		var outer_gap: float = radius * 0.48
		draw_line(Vector2(center.x - radius, aim_center.y), Vector2(aim_center.x - outer_gap, aim_center.y), thick_col, 4.5, true)
		draw_line(Vector2(aim_center.x + outer_gap, aim_center.y), Vector2(center.x + radius, aim_center.y), thick_col, 4.5, true)
		draw_line(Vector2(aim_center.x, center.y - radius), Vector2(aim_center.x, aim_center.y - outer_gap), thick_col, 4.5, true)
		draw_line(Vector2(aim_center.x, aim_center.y + outer_gap), Vector2(aim_center.x, center.y + radius), thick_col, 4.5, true)

		# Мил-дот точки и риски
		var step: float = radius * 0.11
		for i in range(1, 5):
			var d: float = float(i) * step
			draw_circle(Vector2(aim_center.x + d, aim_center.y), 2.6, line_col)
			draw_circle(Vector2(aim_center.x - d, aim_center.y), 2.6, line_col)
			draw_circle(Vector2(aim_center.x, aim_center.y + d), 2.6, line_col)
			draw_circle(Vector2(aim_center.x, aim_center.y - d), 2.6, line_col)

		# Точка прицеливания по центру
		draw_circle(aim_center, 3.2, Color(0.92, 0.14, 0.12, 0.95))

	func _draw_quadrant_mask(center: Vector2, r: float, _w: float, _h: float, col: Color, steps: int, a_start: float, a_end: float, p_end: Vector2, p_corner: Vector2, p_start: Vector2) -> void:
		var pts: PackedVector2Array = PackedVector2Array()
		pts.append(p_start)
		pts.append(p_corner)
		pts.append(p_end)
		for i in range(steps + 1):
			var t: float = float(i) / float(steps)
			var ang: float = lerpf(a_end, a_start, t)
			pts.append(center + Vector2(cos(ang), sin(ang)) * r)
		draw_polygon(pts, PackedColorArray([col]))


class _EyeHazeDraw extends Control:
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

		# Молочно-мутная пелена при сухих глазах
		if _blur > 0.01:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.92, 0.94, 0.96, _blur * 0.34), true)
			draw_circle(center + Vector2(sin(_time * 1.4) * 32.0, cos(_time * 1.1) * 18.0), h * 0.30, Color(0.95, 0.97, 0.98, _blur * 0.24))

		# Зеленовато-мутная угловая пелена конъюнктивита
		if _conj > 0.01:
			var g_col: Color = Color(0.45, 0.72, 0.24, _conj * 0.44)
			draw_rect(Rect2(0.0, 0.0, w * 0.52, h), g_col, true)
			draw_circle(Vector2(w * 0.24, h * 0.48), h * 0.42, Color(0.54, 0.78, 0.28, _conj * 0.36))


class _VignetteDraw extends Control:
	var _darkness: float = 0.0
	var _panic: float = 0.0
	var _time: float = 0.0

	func set_state(dark_val: float, panic_val: float, t: float) -> void:
		_darkness = dark_val
		_panic = panic_val
		_time = t
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var center: Vector2 = Vector2(w * 0.5, h * 0.5)
		var r: float = h * 0.38

		if _darkness > 0.01:
			draw_circle(center, r, Color(0.0, 0.0, 0.0, _darkness * 0.55))
			draw_arc(center, r * 0.85, 0.0, TAU, 64, Color(0.0, 0.0, 0.0, _darkness * 0.70), r * 0.32, true)

		if _panic >= 0.75:
			var pulse: float = 0.5 + 0.5 * sin(_time * 10.0)
			var red_a: float = ((_panic - 0.75) / 0.25) * (0.20 + pulse * 0.25)
			draw_arc(center, r * 0.93, 0.0, TAU, 64, Color(0.88, 0.08, 0.08, red_a), r * 0.14, true)


class _WantedPortrait extends Control:
	var _target: Dictionary = {}

	func set_target(t: Dictionary) -> void:
		_target = t
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var cx: float = w * 0.5

		# Рамка фото на листовке
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.86, 0.78, 0.62, 1.0), true)
		draw_rect(Rect2(3.0, 3.0, w - 6.0, h - 6.0), Color(0.24, 0.14, 0.08, 1.0), false, 3.0)

		# Линейка роста на фоне
		for i in range(1, 6):
			var ly: float = float(i) * (h / 6.0)
			draw_line(Vector2(10.0, ly), Vector2(w - 10.0, ly), Color(0.65, 0.56, 0.42, 0.45), 1.0)

		var skin: Color = _target.get("skin_color", Color(0.92, 0.76, 0.64)) as Color
		var hair: Color = _target.get("hair_color", Color(0.25, 0.16, 0.10)) as Color
		var coat: Color = _target.get("coat_color", Color(0.72, 0.18, 0.26)) as Color
		var hat_col: Color = _target.get("hat_color", Color(0.16, 0.16, 0.20)) as Color
		var hat_type: String = String(_target.get("hat_type", "fedora"))
		var acc: String = String(_target.get("accessory", ""))
		var ink: Color = Color(0.14, 0.09, 0.06)

		# Аксессуар на заднем плане (зонтик)
		if acc == "umbrella":
			draw_arc(Vector2(cx + 42.0, h * 0.34), 68.0, PI, TAU, 24, Color(0.88, 0.28, 0.28), 18.0)
			draw_line(Vector2(cx + 42.0, h * 0.34), Vector2(cx + 42.0, h * 0.92), ink, 4.0)

		# Плечи и пиджак/костюм
		var shoulders: PackedVector2Array = PackedVector2Array([
			Vector2(cx - 82.0, h - 4.0),
			Vector2(cx - 72.0, h * 0.68),
			Vector2(cx + 72.0, h * 0.68),
			Vector2(cx + 82.0, h - 4.0),
		])
		draw_polygon(shoulders, PackedColorArray([coat]))
		draw_polyline(shoulders, ink, 2.5)
		# Рубашка и галстук
		draw_polygon(PackedVector2Array([Vector2(cx - 18.0, h * 0.68), Vector2(cx + 18.0, h * 0.68), Vector2(cx, h * 0.94)]), PackedColorArray([Color(0.95, 0.93, 0.88)]))
		draw_line(Vector2(cx, h * 0.70), Vector2(cx, h * 0.95), coat.darkened(0.35), 7.0)

		# Шея и уши
		draw_rect(Rect2(cx - 16.0, h * 0.56, 32.0, 34.0), skin.darkened(0.08), true)
		draw_circle(Vector2(cx - 46.0, h * 0.44), 11.0, skin)
		draw_circle(Vector2(cx + 46.0, h * 0.44), 11.0, skin)

		# Голова и волосы
		var head_center: Vector2 = Vector2(cx, h * 0.44)
		draw_circle(head_center + Vector2(0.0, -8.0), 48.0, hair)
		draw_circle(head_center, 44.0, skin)
		draw_arc(head_center, 44.0, 0.0, TAU, 36, ink, 2.2)

		# Глаза и брови
		draw_circle(Vector2(cx - 16.0, h * 0.42), 5.5, Color.WHITE)
		draw_circle(Vector2(cx + 16.0, h * 0.42), 5.5, Color.WHITE)
		draw_circle(Vector2(cx - 15.0, h * 0.42), 2.8, ink)
		draw_circle(Vector2(cx + 15.0, h * 0.42), 2.8, ink)
		draw_line(Vector2(cx - 25.0, h * 0.37), Vector2(cx - 7.0, h * 0.39), hair, 3.5)
		draw_line(Vector2(cx + 7.0, h * 0.39), Vector2(cx + 25.0, h * 0.37), hair, 3.5)

		# Нос и ухмылка
		draw_line(Vector2(cx, h * 0.43), Vector2(cx + 4.0, h * 0.49), ink, 2.2)
		draw_arc(Vector2(cx, h * 0.53), 13.0, 0.2, PI - 0.2, 12, ink, 2.4)

		# Тёмные очки
		if acc == "glasses":
			draw_rect(Rect2(cx - 32.0, h * 0.38, 26.0, 15.0), Color(0.06, 0.06, 0.08), true)
			draw_rect(Rect2(cx + 6.0, h * 0.38, 26.0, 15.0), Color(0.06, 0.06, 0.08), true)
			draw_line(Vector2(cx - 35.0, h * 0.41), Vector2(cx + 35.0, h * 0.41), ink, 2.5)

		# Пышные усы
		if acc == "mustache":
			draw_circle(Vector2(cx - 12.0, h * 0.52), 11.0, hair)
			draw_circle(Vector2(cx + 12.0, h * 0.52), 11.0, hair)
			draw_arc(Vector2(cx - 24.0, h * 0.49), 10.0, 0.4, PI * 0.9, 10, hair, 5.0)
			draw_arc(Vector2(cx + 24.0, h * 0.49), 10.0, PI * 0.1, PI * 0.6, 10, hair, 5.0)

		# Головной убор
		if hat_type == "tophat":
			draw_rect(Rect2(cx - 48.0, h * 0.24, 96.0, 10.0), hat_col, true)
			draw_rect(Rect2(cx - 30.0, h * 0.07, 60.0, 40.0), hat_col, true)
			draw_rect(Rect2(cx - 30.0, h * 0.20, 60.0, 7.0), Color(0.75, 0.18, 0.18), true)
		elif hat_type == "cap":
			draw_arc(Vector2(cx, h * 0.28), 44.0, PI, TAU, 24, hat_col, 24.0)
			draw_rect(Rect2(cx - 14.0, h * 0.24, 66.0, 11.0), hat_col.darkened(0.15), true)
		elif hat_type == "beret":
			draw_circle(Vector2(cx + 8.0, h * 0.22), 40.0, hat_col)
			draw_rect(Rect2(cx - 38.0, h * 0.25, 76.0, 8.0), ink, true)
		else:
			# fedora
			draw_rect(Rect2(cx - 56.0, h * 0.25, 112.0, 9.0), hat_col, true)
			draw_rect(Rect2(cx - 34.0, h * 0.12, 68.0, 30.0), hat_col, true)
			draw_rect(Rect2(cx - 34.0, h * 0.21, 68.0, 6.0), ink, true)

		# Светящийся телефон / золотой кейс
		if acc == "phone":
			draw_rect(Rect2(cx + 50.0, h * 0.56, 24.0, 42.0), Color(0.12, 0.14, 0.18), true)
			draw_rect(Rect2(cx + 53.0, h * 0.60, 18.0, 30.0), Color(0.35, 0.88, 0.98), true)
		elif acc == "briefcase":
			draw_rect(Rect2(cx - 88.0, h * 0.72, 52.0, 38.0), Color(0.88, 0.72, 0.18), true)
			draw_rect(Rect2(cx - 88.0, h * 0.72, 52.0, 38.0), ink, false, 2.5)


class _ConfettiOverlay extends Control:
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
