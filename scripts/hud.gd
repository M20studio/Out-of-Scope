extends CanvasLayer
## Интерфейс и прицельный HUD игры OUT OF SCOPE (строгий прямоугольный стиль, жирный шрифт, 3D-досье цели).

signal play_clicked
signal mode_selected(mode_val: int)
signal start_hunt_clicked
signal next_target_clicked
signal retry_clicked
signal back_to_menu_clicked
signal quit_clicked

const NPCScript = preload("res://scripts/npc.gd")

var _font_bold: SystemFont = null
var _font_body: SystemFont = null
var _theme: Theme = null
var _root: Control = null

# Текстуры оверлеев из res://assets/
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

# Досье (3D-портрет в SubViewport + инфо)
var _portrait_vp: SubViewport = null
var _portrait_npc_holder: Node3D = null
var _portrait_npc: Node3D = null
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
var _pill_lbl: Label = null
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
	_font_bold = SystemFont.new()
	_font_bold.font_names = PackedStringArray(["Arial Black", "Impact", "Segoe UI Black", "Bahnschrift", "Arial"])
	_font_bold.font_weight = 900
	_font_bold.antialiasing = TextServer.FONT_ANTIALIASING_GRAY

	_font_body = SystemFont.new()
	_font_body.font_names = PackedStringArray(["Segoe UI", "Arial", "Liberation Sans"])
	_font_body.font_weight = 700
	_font_body.antialiasing = TextServer.FONT_ANTIALIASING_GRAY

	_theme = Theme.new()
	_theme.default_font = _font_body
	_theme.default_font_size = 20

	var btn_normal: StyleBoxFlat = _make_box(Color(0.16, 0.18, 0.22, 0.98), Color(0.36, 0.39, 0.46, 1.0), 2)
	var btn_hover: StyleBoxFlat = _make_box(Color(0.24, 0.27, 0.33, 1.0), Color(0.78, 0.82, 0.88, 1.0), 2)
	var btn_pressed: StyleBoxFlat = _make_box(Color(0.11, 0.13, 0.16, 1.0), Color(0.86, 0.22, 0.18, 1.0), 2)
	_theme.set_stylebox("normal", "Button", btn_normal)
	_theme.set_stylebox("hover", "Button", btn_hover)
	_theme.set_stylebox("pressed", "Button", btn_pressed)
	_theme.set_stylebox("focus", "Button", btn_hover)
	_theme.set_font("font", "Button", _font_bold)
	_theme.set_color("font_color", "Button", Color(0.95, 0.96, 0.98))
	_theme.set_color("font_hover_color", "Button", Color(1.0, 1.0, 1.0))
	_theme.set_color("font_pressed_color", "Button", Color(0.95, 0.72, 0.70))


func _load_assets() -> void:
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
	left_card.anchor_left = 0.0
	left_card.anchor_top = 0.5
	left_card.anchor_right = 0.0
	left_card.anchor_bottom = 0.5
	left_card.offset_left = 56.0
	left_card.offset_top = -170.0
	left_card.offset_right = 566.0
	left_card.offset_bottom = 170.0
	left_card.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.09, 0.11, 0.94), Color(0.32, 0.35, 0.40, 1.0), 2))
	_screen_menu.add_child(left_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 24)
	left_card.add_child(_wrap_margin(vbox, 36, 36, 36, 36))

	# Логотип: OUT OF SC[🎯]PE с иконкой прицела вместо буквы O
	var logo_row: HBoxContainer = HBoxContainer.new()
	logo_row.add_theme_constant_override("separation", 4)
	logo_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	vbox.add_child(logo_row)

	var logo_left: Label = _make_bold_label("OUT OF SC", 48, Color(0.96, 0.97, 0.98))
	logo_row.add_child(logo_left)

	var scope_glyph: _ScopeLogoGlyph = _ScopeLogoGlyph.new()
	scope_glyph.custom_minimum_size = Vector2(46.0, 56.0)
	logo_row.add_child(scope_glyph)

	var logo_right: Label = _make_bold_label("PE", 48, Color(0.96, 0.97, 0.98))
	logo_row.add_child(logo_right)

	var play_btn: Button = _make_cta_button("ИГРАТЬ", Color(0.76, 0.18, 0.14), Color(0.95, 0.32, 0.24))
	play_btn.custom_minimum_size = Vector2(0.0, 64.0)
	play_btn.pressed.connect(func() -> void: play_clicked.emit())
	vbox.add_child(play_btn)

	var quit_btn: Button = _make_button("ВЫХОД", 54.0)
	quit_btn.pressed.connect(func() -> void: quit_clicked.emit())
	vbox.add_child(quit_btn)


func _build_mode_screen() -> void:
	_screen_mode = _make_fullscreen_control("ModeSelectScreen", Control.MOUSE_FILTER_STOP)
	_root.add_child(_screen_mode)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.06, 0.08, 0.88)
	_screen_mode.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_mode.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(680.0, 320.0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.10, 0.13, 0.98), Color(0.32, 0.35, 0.40, 1.0), 2))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 24)
	card.add_child(_wrap_margin(vbox, 36, 32, 36, 32))

	var title: Label = _make_bold_label("ВЫБОР РЕЖИМА", 36, Color(0.96, 0.97, 0.98), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(title)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 20)
	vbox.add_child(hbox)

	var rnd_btn: Button = _make_cta_button("РАНДОМ", Color(0.74, 0.20, 0.15), Color(0.94, 0.32, 0.24))
	rnd_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rnd_btn.custom_minimum_size = Vector2(0.0, 92.0)
	rnd_btn.pressed.connect(func() -> void: mode_selected.emit(GameState.Mode.RANDOM))
	hbox.add_child(rnd_btn)

	var sb_btn: Button = _make_cta_button("ПЕСОЧНИЦА", Color(0.16, 0.36, 0.54), Color(0.36, 0.64, 0.88))
	sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb_btn.custom_minimum_size = Vector2(0.0, 92.0)
	sb_btn.pressed.connect(func() -> void: mode_selected.emit(GameState.Mode.SANDBOX))
	hbox.add_child(sb_btn)

	var back_btn: Button = _make_button("НАЗАД", 50.0)
	back_btn.pressed.connect(func() -> void: back_to_menu_clicked.emit())
	vbox.add_child(back_btn)


func _build_sandbox_screen() -> void:
	_screen_sandbox = _make_fullscreen_control("SandboxScreen", Control.MOUSE_FILTER_STOP)
	_root.add_child(_screen_sandbox)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.06, 0.08, 0.90)
	_screen_sandbox.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_sandbox.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(840.0, 580.0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.10, 0.13, 0.98), Color(0.32, 0.35, 0.40, 1.0), 2))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(_wrap_margin(vbox, 32, 26, 32, 26))

	var title: Label = _make_bold_label("ПЕСОЧНИЦА: МЕДКАРТА СНАЙПЕРА", 28, Color(0.96, 0.97, 0.98), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(title)

	var list_box: VBoxContainer = VBoxContainer.new()
	list_box.add_theme_constant_override("separation", 8)
	vbox.add_child(list_box)

	for trait_id in GameState.TRAIT_ORDER:
		var def: Dictionary = GameState.TRAIT_DEFS[trait_id]
		var row_panel: PanelContainer = PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_box(Color(0.13, 0.15, 0.19, 1.0), Color(0.25, 0.28, 0.34, 1.0), 1))
		list_box.add_child(row_panel)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row_panel.add_child(_wrap_margin(row, 12, 8, 12, 8))

		var cb: CheckBox = CheckBox.new()
		cb.text = String(def["title"])
		cb.button_pressed = GameState.has_trait(trait_id)
		cb.custom_minimum_size = Vector2(240.0, 0.0)
		cb.add_theme_font_override("font", _font_bold)
		cb.add_theme_font_size_override("font_size", 18)
		var captured_id: String = trait_id
		cb.toggled.connect(func(pressed: bool) -> void: GameState.set_trait(captured_id, pressed))
		row.add_child(cb)
		_trait_checks[trait_id] = cb

		var desc_lbl: Label = _make_label(String(def["desc"]), 16, Color(0.80, 0.84, 0.88))
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(desc_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	var back_btn: Button = _make_button("НАЗАД", 52.0)
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_btn.pressed.connect(func() -> void: play_clicked.emit())
	btn_row.add_child(back_btn)

	var roll_btn: Button = _make_button("СЛУЧАЙНЫЕ ЧЕРТЫ", 52.0)
	roll_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roll_btn.pressed.connect(func() -> void:
		GameState.roll_random_traits()
		_sync_sandbox_checks()
	)
	btn_row.add_child(roll_btn)

	var next_btn: Button = _make_cta_button("К ДОСЬЕ ЦЕЛИ", Color(0.74, 0.20, 0.15), Color(0.94, 0.32, 0.24))
	next_btn.custom_minimum_size = Vector2(260.0, 52.0)
	next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_btn.pressed.connect(func() -> void: start_hunt_clicked.emit())
	btn_row.add_child(next_btn)


func _build_wanted_screen() -> void:
	_screen_wanted = _make_fullscreen_control("WantedScreen", Control.MOUSE_FILTER_STOP)
	_root.add_child(_screen_wanted)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.07, 0.09, 0.94)
	_screen_wanted.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_wanted.add_child(center)

	# Единое строгое досье без пергамента и скруглений
	var dossier_card: PanelContainer = PanelContainer.new()
	dossier_card.custom_minimum_size = Vector2(960.0, 590.0)
	dossier_card.add_theme_stylebox_override("panel", _make_box(Color(0.10, 0.11, 0.14, 0.98), Color(0.32, 0.35, 0.42, 1.0), 2))
	center.add_child(dossier_card)

	var main_hbox: HBoxContainer = HBoxContainer.new()
	main_hbox.add_theme_constant_override("separation", 28)
	dossier_card.add_child(_wrap_margin(main_hbox, 32, 28, 32, 28))

	# Левая колонка: 3D-рендер цели + приметы
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(400.0, 0.0)
	left_col.add_theme_constant_override("separation", 10)
	main_hbox.add_child(left_col)

	var hdr_left: Label = _make_bold_label("ДОСЬЕ НА ЦЕЛЬ", 24, Color(0.88, 0.28, 0.24))
	left_col.add_child(hdr_left)

	# 3D-портрет цели через SubViewport (единый low-poly стиль!)
	var portrait_frame: PanelContainer = PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(260.0, 280.0)
	portrait_frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	portrait_frame.add_theme_stylebox_override("panel", _make_box(Color(0.15, 0.17, 0.21, 1.0), Color(0.35, 0.38, 0.44, 1.0), 2))
	left_col.add_child(portrait_frame)

	var vpc: SubViewportContainer = SubViewportContainer.new()
	vpc.stretch = true
	vpc.custom_minimum_size = Vector2(256.0, 276.0)
	portrait_frame.add_child(vpc)

	_portrait_vp = SubViewport.new()
	_portrait_vp.size = Vector2i(256, 276)
	_portrait_vp.own_world_3d = true
	_portrait_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(_portrait_vp)

	var p_env: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.19, 0.24)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.85, 0.90)
	env.ambient_light_energy = 0.85
	p_env.environment = env
	_portrait_vp.add_child(p_env)

	var p_light: DirectionalLight3D = DirectionalLight3D.new()
	p_light.rotation_degrees = Vector3(-35.0, 28.0, 0.0)
	p_light.light_energy = 1.35
	_portrait_vp.add_child(p_light)

	var p_cam: Camera3D = Camera3D.new()
	p_cam.fov = 34.0
	p_cam.position = Vector3(0.0, 1.56, 2.25)
	p_cam.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
	_portrait_vp.add_child(p_cam)

	_portrait_npc_holder = Node3D.new()
	_portrait_vp.add_child(_portrait_npc_holder)

	_wanted_name_lbl = _make_bold_label("Барон Пельмень", 28, Color(0.96, 0.97, 0.98))
	left_col.add_child(_wanted_name_lbl)

	_wanted_bounty_lbl = _make_bold_label("НАГРАДА: $2500", 24, Color(0.42, 0.90, 0.48))
	left_col.add_child(_wanted_bounty_lbl)

	_wanted_details_lbl = _make_label("", 17, Color(0.84, 0.87, 0.91))
	_wanted_details_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_col.add_child(_wanted_details_lbl)

	# Вертикальный разделитель
	var sep: ColorRect = ColorRect.new()
	sep.custom_minimum_size = Vector2(2.0, 0.0)
	sep.color = Color(0.24, 0.27, 0.32, 1.0)
	main_hbox.add_child(sep)

	# Правая колонка: особенности снайпера с расшифровкой + кнопка старта
	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 16)
	main_hbox.add_child(right_col)

	var traits_hdr: Label = _make_bold_label("ОСОБЕННОСТИ СНАЙПЕРА", 24, Color(0.95, 0.96, 0.98))
	right_col.add_child(traits_hdr)

	_wanted_traits_lbl = _make_label("", 17, Color(0.84, 0.87, 0.92))
	_wanted_traits_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wanted_traits_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_child(_wanted_traits_lbl)

	var start_btn: Button = _make_cta_button("НАЧАТЬ ОХОТУ", Color(0.76, 0.18, 0.14), Color(0.95, 0.32, 0.24))
	start_btn.custom_minimum_size = Vector2(0.0, 64.0)
	start_btn.pressed.connect(func() -> void: start_hunt_clicked.emit())
	right_col.add_child(start_btn)


func _build_playing_screen() -> void:
	_screen_playing = _make_fullscreen_control("PlayingScreen", Control.MOUSE_FILTER_IGNORE)
	_root.add_child(_screen_playing)

	# 1. Дым
	_smoke_rect_a = _make_overlay_tex(_tex_smoke)
	_smoke_rect_a.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_screen_playing.add_child(_smoke_rect_a)

	_smoke_rect_b = _make_overlay_tex(_tex_smoke)
	_smoke_rect_b.modulate = Color(0.92, 0.94, 0.96, 0.0)
	_screen_playing.add_child(_smoke_rect_b)

	# 2. Мутность и покраснение глаз / кровеносная пелена (БЕЗ ядовитого зелёного круга!)
	_eye_haze = _EyeHazeDraw.new()
	_eye_haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eye_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_playing.add_child(_eye_haze)

	# 3. Капилляры от укуса комара
	_capillaries_rect = _make_overlay_tex(_tex_capillaries)
	_capillaries_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_screen_playing.add_child(_capillaries_rect)

	# 4. Пот при испуге от пчелы
	_sweat_rect = _make_overlay_tex(_tex_sweat)
	_sweat_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_screen_playing.add_child(_sweat_rect)

	# 5. Виньетка темноты + красный пульс паники + покраснение от комара
	_vignette_draw = _VignetteDraw.new()
	_vignette_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_playing.add_child(_vignette_draw)

	# 6. Прицел (компактный радиус 34% высоты экрана -> свободные полосы сверху/снизу под HUD)
	_scope_draw = _ScopeDraw.new()
	_scope_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scope_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_playing.add_child(_scope_draw)

	# 7. Чёрное моргание
	_blink_rect = ColorRect.new()
	_blink_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blink_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blink_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_screen_playing.add_child(_blink_rect)

	# 8. Телефонный звонок (Crazy Dave стиль, правый нижний угол)
	_phone_panel = PanelContainer.new()
	_phone_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phone_panel.anchor_left = 1.0
	_phone_panel.anchor_top = 1.0
	_phone_panel.anchor_right = 1.0
	_phone_panel.anchor_bottom = 1.0
	_phone_panel.offset_left = -410.0
	_phone_panel.offset_top = -158.0
	_phone_panel.offset_right = -18.0
	_phone_panel.offset_bottom = -18.0
	_phone_panel.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.10, 0.12, 0.98), Color(0.32, 0.85, 0.52, 1.0), 2))
	_phone_panel.visible = false
	_screen_playing.add_child(_phone_panel)

	var phone_hbox: HBoxContainer = HBoxContainer.new()
	phone_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_hbox.add_theme_constant_override("separation", 12)
	_phone_panel.add_child(_wrap_margin(phone_hbox, 14, 12, 14, 12))

	var phone_icon: TextureRect = TextureRect.new()
	phone_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_icon.texture = _tex_phone
	phone_icon.custom_minimum_size = Vector2(64.0, 90.0)
	phone_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	phone_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	phone_hbox.add_child(phone_icon)

	var phone_vbox: VBoxContainer = VBoxContainer.new()
	phone_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phone_vbox.add_theme_constant_override("separation", 4)
	phone_hbox.add_child(phone_vbox)

	_phone_caller_lbl = _make_bold_label("ВХОДЯЩИЙ ЗВОНОК", 14, Color(0.45, 0.95, 0.62))
	phone_vbox.add_child(_phone_caller_lbl)

	_phone_dialogue_lbl = _make_label("", 16, Color(0.96, 0.97, 0.98))
	_phone_dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phone_vbox.add_child(_phone_dialogue_lbl)

	# 9. Верхняя панель HUD (свободный зазор до круга прицела!)
	_build_top_hud()

	# 10. Нижняя панель HUD (пульс/паника + плашка [E] + тост без конфликта с прицелом)
	_build_bottom_hud()


func _build_top_hud() -> void:
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 18.0
	top_bar.offset_top = 10.0
	top_bar.offset_right = -18.0
	top_bar.offset_bottom = 86.0
	top_bar.add_theme_constant_override("separation", 14)
	_screen_playing.add_child(top_bar)

	# Левая сводка: таймер, деньги, цели, таблетка
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_panel.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.10, 0.96), Color(0.32, 0.35, 0.42, 1.0), 2))
	top_bar.add_child(left_panel)

	var left_hbox: HBoxContainer = HBoxContainer.new()
	left_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_hbox.add_theme_constant_override("separation", 16)
	left_panel.add_child(_wrap_margin(left_hbox, 16, 10, 16, 10))

	_timer_lbl = _make_bold_label("05:00", 26, Color(0.96, 0.96, 0.96))
	left_hbox.add_child(_timer_lbl)

	_money_lbl = _make_bold_label("$0", 22, Color(0.42, 0.92, 0.48))
	left_hbox.add_child(_money_lbl)

	_targets_lbl = _make_label("Цели: 0", 18, Color(0.86, 0.88, 0.92))
	left_hbox.add_child(_targets_lbl)

	_pill_lbl = _make_bold_label("[Q] Таблетка: 1", 16, Color(0.55, 0.88, 1.0))
	left_hbox.add_child(_pill_lbl)

	# Центр: 5 патронов высоко в шапке (зазор >= 30px над прицелом)
	var ammo_wrap: CenterContainer = CenterContainer.new()
	ammo_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(ammo_wrap)

	var ammo_panel: PanelContainer = PanelContainer.new()
	ammo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_panel.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.10, 0.96), Color(0.32, 0.35, 0.42, 1.0), 2))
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
		tip.custom_minimum_size = Vector2(10.0, 7.0)
		tip.color = Color(0.90, 0.42, 0.16)
		bullet_col.add_child(tip)

		var casing: ColorRect = ColorRect.new()
		casing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		casing.custom_minimum_size = Vector2(10.0, 20.0)
		casing.color = Color(0.88, 0.72, 0.24)
		bullet_col.add_child(casing)
		_bullet_bars.append(casing)

	# Право: компактная памятка досье + понятный таймер трекера
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_panel.custom_minimum_size = Vector2(390.0, 0.0)
	right_panel.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.10, 0.96), Color(0.32, 0.35, 0.42, 1.0), 2))
	top_bar.add_child(right_panel)

	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_vbox.add_theme_constant_override("separation", 3)
	right_panel.add_child(_wrap_margin(right_vbox, 14, 8, 14, 8))

	_reminder_lbl = _make_label("", 14, Color(0.95, 0.95, 0.96))
	_reminder_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vbox.add_child(_reminder_lbl)

	_tracker_lbl = _make_bold_label("Трекер обновится через: 30с", 14, Color(0.45, 0.86, 0.98))
	right_vbox.add_child(_tracker_lbl)


func _build_bottom_hud() -> void:
	# Высококонтрастный тост в отдельной левой верхней зоне (никогда не касается патронов и прицела)
	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.anchor_left = 0.0
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_right = 0.0
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = 18.0
	_toast_panel.offset_top = 112.0
	_toast_panel.offset_right = 408.0
	_toast_panel.offset_bottom = 178.0
	_toast_panel.add_theme_stylebox_override("panel", _make_box(Color(0.62, 0.12, 0.12, 0.98), Color(0.96, 0.42, 0.34, 1.0), 2))
	_toast_panel.visible = false
	_screen_playing.add_child(_toast_panel)

	_toast_lbl = _make_bold_label("", 16, Color(1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_wrap_margin(_toast_lbl, 14, 10, 14, 10))

	# Плашка активного действия [E] слева внизу (вне окружности прицела, непрозрачный фон)
	_action_badge = PanelContainer.new()
	_action_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_badge.anchor_left = 0.0
	_action_badge.anchor_top = 1.0
	_action_badge.anchor_right = 0.0
	_action_badge.anchor_bottom = 1.0
	_action_badge.offset_left = 18.0
	_action_badge.offset_top = -84.0
	_action_badge.offset_right = 380.0
	_action_badge.offset_bottom = -20.0
	_action_badge.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.13, 0.16, 0.98), Color(0.92, 0.34, 0.24, 1.0), 2))
	_action_badge.visible = false
	_screen_playing.add_child(_action_badge)

	_action_lbl = _make_bold_label("[E] МОРГНУТЬ", 19, Color(1.0, 0.96, 0.88), HORIZONTAL_ALIGNMENT_CENTER)
	_action_badge.add_child(_wrap_margin(_action_lbl, 14, 10, 14, 10))

	# Нижний бар пульса / паники строго по центру под кругом прицела
	var panic_panel: PanelContainer = PanelContainer.new()
	panic_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panic_panel.anchor_left = 0.5
	panic_panel.anchor_top = 1.0
	panic_panel.anchor_right = 0.5
	panic_panel.anchor_bottom = 1.0
	panic_panel.offset_left = -220.0
	panic_panel.offset_top = -78.0
	panic_panel.offset_right = 220.0
	panic_panel.offset_bottom = -16.0
	panic_panel.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.10, 0.98), Color(0.32, 0.35, 0.42, 1.0), 2))
	_screen_playing.add_child(panic_panel)

	var pvbox: VBoxContainer = VBoxContainer.new()
	pvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvbox.add_theme_constant_override("separation", 5)
	panic_panel.add_child(_wrap_margin(pvbox, 14, 8, 14, 8))

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvbox.add_child(top_row)

	_panic_lbl = _make_bold_label("ПУЛЬС / ПАНИКА: 72 BPM", 15, Color(0.94, 0.95, 0.97))
	_panic_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_panic_lbl)

	_panic_warn_lbl = _make_bold_label("ИНФАРКТ БЛИЗКО!", 15, Color(1.0, 0.25, 0.25))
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
	_panic_fill.color = Color(0.28, 0.65, 0.92, 1.0)
	_panic_bg.add_child(_panic_fill)


func _build_success_screen() -> void:
	_screen_success = _make_fullscreen_control("SuccessScreen", Control.MOUSE_FILTER_STOP)
	_root.add_child(_screen_success)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.08, 0.07, 0.86)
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
	card.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.12, 0.11, 0.98), Color(0.32, 0.78, 0.42, 1.0), 2))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(_wrap_margin(vbox, 36, 32, 36, 32))

	var banner: Label = _make_bold_label("УСПЕХ!", 58, Color(0.96, 0.97, 0.98), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(banner)

	_success_target_lbl = _make_label("Цель устранена!", 22, Color(0.90, 0.94, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_success_target_lbl)

	_success_bounty_lbl = _make_bold_label("+$2500", 50, Color(0.36, 0.96, 0.48), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_success_bounty_lbl)

	_success_total_lbl = _make_label("Всего заработано: $2500", 19, Color(0.80, 0.88, 0.84), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_success_total_lbl)

	var next_btn: Button = _make_cta_button("СЛЕДУЮЩАЯ ЦЕЛЬ", Color(0.16, 0.52, 0.28), Color(0.36, 0.84, 0.46))
	next_btn.custom_minimum_size = Vector2(0.0, 62.0)
	next_btn.pressed.connect(func() -> void: next_target_clicked.emit())
	vbox.add_child(next_btn)


func _build_gameover_screen() -> void:
	_screen_gameover = _make_fullscreen_control("GameOverScreen", Control.MOUSE_FILTER_STOP)
	_root.add_child(_screen_gameover)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.04, 0.05, 0.92)
	_screen_gameover.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_gameover.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(640.0, 420.0)
	card.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.09, 0.10, 0.98), Color(0.86, 0.22, 0.20, 1.0), 2))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	card.add_child(_wrap_margin(vbox, 36, 32, 36, 32))

	_go_title_lbl = _make_bold_label("ПРОВАЛ", 42, Color(0.98, 0.30, 0.26), HORIZONTAL_ALIGNMENT_CENTER)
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

	var retry_btn: Button = _make_cta_button("ЗАНОВО", Color(0.74, 0.20, 0.16), Color(0.94, 0.34, 0.26))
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
	# Пересоздаём 3D-NPC в SubViewport досье для идеального совпадения со сценой
	if _portrait_npc_holder != null:
		for c: Node in _portrait_npc_holder.get_children():
			c.queue_free()
		_portrait_npc = NPCScript.new()
		_portrait_npc_holder.add_child(_portrait_npc)
		_portrait_npc.call("setup", t, true)
		_portrait_npc.rotation.y = 0.25

	_wanted_name_lbl.text = String(t.get("name", "Неизвестный"))
	_wanted_bounty_lbl.text = "НАГРАДА: $%d" % int(t.get("bounty", 1500))

	var coat_name: String = String(t.get("coat_name", "пиджак"))
	var hat_name: String = String(t.get("hat_name", "шляпа"))
	var acc_name: String = String(t.get("acc_name", "предмет"))
	var habit_text: String = String(t.get("habit_text", ""))
	_wanted_details_lbl.text = "Приметы: %s, %s, %s.\nПривычка: %s" % [coat_name, hat_name, acc_name, habit_text]

	var lines: PackedStringArray = PackedStringArray()
	for id: String in GameState.TRAIT_ORDER:
		if GameState.has_trait(id):
			var def: Dictionary = GameState.TRAIT_DEFS[id]
			lines.append("• %s — %s" % [String(def["title"]), String(def["desc"])])
	if lines.is_empty():
		lines.append("• Без усложнений (чистая стрельба).")
	lines.append("")
	lines.append("Патроны: 5  |  Время: 05:00  |  Таблетка [Q]: 1 шт.")
	lines.append("Клавиша [E] решает текущую активную помеху.")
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
			_go_sub_lbl.text = "Все пять пуль ушли в воздух, голубей и невинных зевак. Цель помахала ручкой и скрылась!"
		GameState.FailReason.TIME_UP:
			_go_title_lbl.text = "ВРЕМЯ ВЫШЛО!"
			_go_sub_lbl.text = "Пока ты моргал, отгонял насекомых и болтал по телефону, контракт сгорел."
		GameState.FailReason.HEART_ATTACK:
			_go_title_lbl.text = "ИНФАРКТ МИОКАРДА!"
			_go_sub_lbl.text = "Наш снайпер-трус перенервничал и не выдержал!"
		_:
			_go_title_lbl.text = "КОНТРАКТ ПРОВАЛЕН!"
			_go_sub_lbl.text = "Что-то пошло не по плану."

	_go_stats_lbl.text = "Заработано: $%d   |   Целей: %d   |   Выстрелов: %d   |   По мирным: %d" % [
		GameState.money,
		GameState.targets_killed,
		GameState.shots_fired,
		GameState.civilians_hit,
	]


func update_hud(delta: float, event_state: Dictionary, tracker_cooldown: float) -> void:
	_ensure_built()
	_hud_time += delta

	if _screen_wanted.visible and is_instance_valid(_portrait_npc):
		_portrait_npc.rotation.y = 0.25 + sin(_hud_time * 1.1) * 0.35
		_portrait_npc.call("update_animation", delta, false)

	if _screen_success.visible and _confetti != null:
		_confetti.step(delta)

	if not _screen_playing.visible:
		return

	var secs_total: int = maxi(0, int(ceilf(GameState.time_left)))
	var mins: int = secs_total / 60
	var secs: int = secs_total % 60
	_timer_lbl.text = "%02d:%02d" % [mins, secs]
	_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28) if secs_total <= 30 else Color(0.96, 0.96, 0.96))
	_money_lbl.text = "$%d" % GameState.money
	_targets_lbl.text = "Цели: %d" % GameState.targets_killed
	_pill_lbl.text = "[Q] Таблетка: %d" % GameState.pills
	_pill_lbl.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0) if GameState.pills > 0 else Color(0.45, 0.48, 0.54))

	for i in range(_bullet_bars.size()):
		var active_bullet: bool = i < GameState.ammo
		_bullet_bars[i].color = Color(0.94, 0.76, 0.26) if active_bullet else Color(0.24, 0.25, 0.28, 0.55)

	var cd: int = maxi(0, int(ceilf(tracker_cooldown)))
	_tracker_lbl.text = "Трекер обновится через: %02dс" % cd if cd > 0 else "Трекер: СКАНИРОВАНИЕ..."

	# Пульс / Паника (без зелёной заливки на 100 BPM!)
	var p: float = clampf(GameState.panic, 0.0, 1.0)
	var bpm: int = int(lerpf(72.0, 196.0, p))
	_panic_lbl.text = "ПУЛЬС / ПАНИКА: %d BPM" % bpm
	var bar_w: float = maxf(_panic_bg.size.x, _panic_bg.custom_minimum_size.x)
	_panic_fill.size.x = bar_w * p

	var high_panic: bool = p >= 0.55
	_panic_warn_lbl.visible = high_panic
	if high_panic:
		var pulse: float = 0.5 + 0.5 * sin(_hud_time * 12.0)
		_panic_fill.color = Color(0.98, 0.16 + pulse * 0.16, 0.16)
		_panic_warn_lbl.modulate.a = 0.55 + pulse * 0.45
	elif p >= 0.12:
		_panic_fill.color = Color(0.95, 0.56, 0.14)
	else:
		_panic_fill.color = Color(0.28, 0.65, 0.92)

	# Тост
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
		elif _toast_timer < 0.5:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.5, 0.0, 1.0)
		else:
			_toast_panel.modulate.a = 1.0

	# Оверлеи событий
	var capillaries_val: float = clampf(float(event_state.get("capillaries", 0.0)), 0.0, 1.0)
	var blood_red_val: float = clampf(float(event_state.get("blood_red", 0.0)), 0.0, 1.0)
	var sweat_val: float = clampf(float(event_state.get("sweat", 0.0)), 0.0, 1.0)
	var darkness_val: float = clampf(float(event_state.get("darkness", 0.0)), 0.0, 1.0)
	var smoke_val: float = clampf(float(event_state.get("smoke", 0.0)), 0.0, 1.0)
	var blur_val: float = clampf(float(event_state.get("blur", event_state.get("eye_blur", 0.0))), 0.0, 1.0)
	var conj_val: float = clampf(float(event_state.get("conjunctivitis", 0.0)), 0.0, 1.0)
	var blink_val: float = clampf(float(event_state.get("blink_alpha", 0.0)), 0.0, 1.0)

	_capillaries_rect.modulate.a = capillaries_val
	_sweat_rect.modulate.a = sweat_val
	_blink_rect.color.a = blink_val

	_smoke_rect_a.modulate.a = smoke_val * 0.85
	_smoke_rect_b.modulate.a = smoke_val * 0.65
	_smoke_rect_a.position = Vector2(sin(_hud_time * 0.55) * 48.0, cos(_hud_time * 0.42) * 24.0)
	_smoke_rect_b.position = Vector2(cos(_hud_time * 0.48) * -54.0, sin(_hud_time * 0.37) * 28.0)

	_eye_haze.set_state(blur_val, conj_val, _hud_time)
	_vignette_draw.set_state(darkness_val, p, blood_red_val, _hud_time)
	_scope_draw.set_state(p, _hud_time)

	# Телефонный звонок
	var active_id: String = String(event_state.get("active_id", ""))
	var caller_line: String = String(event_state.get("caller_line", ""))
	var reply_line: String = String(event_state.get("reply_line", ""))
	var phone_active: bool = active_id == "call_krusty" or caller_line != "" or reply_line != ""
	_phone_panel.visible = phone_active
	if phone_active:
		var shake: Vector2 = event_state.get("phone_shake", Vector2.ZERO) as Vector2
		_phone_panel.offset_left = -410.0 + shake.x
		_phone_panel.offset_top = -158.0 + shake.y
		_phone_panel.offset_right = -18.0 + shake.x
		_phone_panel.offset_bottom = -18.0 + shake.y
		var full_text: String = caller_line
		if reply_line != "":
			full_text = caller_line + "\nЯ: " + reply_line
		_phone_caller_lbl.text = "ВХОДЯЩИЙ ЗВОНОК"
		_phone_dialogue_lbl.text = full_text

	# Плашка [E]
	var prompt_text: String = String(event_state.get("prompt", ""))
	if prompt_text != "":
		_action_badge.visible = true
		_action_lbl.text = prompt_text if prompt_text.begins_with("[E]") else "[E] " + prompt_text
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
	_toast_timer = 2.8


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


func _make_bold_label(txt: String, font_sz: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = align
	lbl.add_theme_font_override("font", _font_bold)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _make_label(txt: String, font_sz: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = align
	lbl.add_theme_font_override("font", _font_body)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _make_button(txt: String, min_h: float) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(0.0, min_h)
	btn.add_theme_font_override("font", _font_bold)
	btn.add_theme_font_size_override("font_size", 22)
	return btn


func _make_cta_button(txt: String, bg_col: Color, border_col: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.add_theme_font_override("font", _font_bold)
	btn.add_theme_font_size_override("font_size", 24)
	btn.add_theme_stylebox_override("normal", _make_box(bg_col, border_col, 2))
	btn.add_theme_stylebox_override("hover", _make_box(bg_col.lightened(0.14), border_col.lightened(0.15), 2))
	btn.add_theme_stylebox_override("pressed", _make_box(bg_col.darkened(0.15), border_col, 2))
	return btn


func _make_box(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(0)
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

class _ScopeLogoGlyph extends Control:
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.38
		draw_arc(c, r, 0.0, TAU, 32, Color(0.88, 0.24, 0.20), 5.0, true)
		draw_line(Vector2(c.x - r - 5.0, c.y), Vector2(c.x + r + 5.0, c.y), Color(0.96, 0.97, 0.98), 2.5, true)
		draw_line(Vector2(c.x, c.y - r - 5.0), Vector2(c.x, c.y + r + 5.0), Color(0.96, 0.97, 0.98), 2.5, true)
		draw_circle(c, 4.0, Color(0.88, 0.24, 0.20))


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
		# Диаметр 68% высоты экрана — оставляет свободный зазор для патронов и полосы пульса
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
		var r: float = h * 0.34

		# Сухость глаз: мягкое слезливое помутнение
		if _blur > 0.01:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.92, 0.94, 0.96, _blur * 0.32), true)
			draw_arc(center, r * 0.92, 0.0, TAU, 48, Color(0.95, 0.96, 0.98, _blur * 0.34), r * 0.25, true)

		# Конъюнктивит: красноватое воспаление краёв + раздражение (без зелёного пятна!)
		if _conj > 0.01:
			draw_arc(center, r * 0.88, 0.0, TAU, 64, Color(0.84, 0.18, 0.16, _conj * 0.42), r * 0.24, true)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.86, 0.65, 0.62, _conj * 0.18), true)


class _VignetteDraw extends Control:
	var _darkness: float = 0.0
	var _panic: float = 0.0
	var _blood_red: float = 0.0
	var _time: float = 0.0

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

		# Покраснение глаз и краёв при укусе комара
		if _blood_red > 0.01:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.82, 0.08, 0.08, _blood_red * 0.22), true)
			draw_arc(center, r * 0.90, 0.0, TAU, 64, Color(0.88, 0.08, 0.10, _blood_red * 0.48), r * 0.22, true)

		if _panic >= 0.60:
			var pulse: float = 0.5 + 0.5 * sin(_time * 10.0)
			var red_a: float = ((_panic - 0.60) / 0.40) * (0.20 + pulse * 0.25)
			draw_arc(center, r * 0.93, 0.0, TAU, 64, Color(0.88, 0.08, 0.08, red_a), r * 0.14, true)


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
