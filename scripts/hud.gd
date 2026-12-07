extends CanvasLayer
## Логика HUD и экранов меню, настроек, выбора режима, медкарты, досье и обучения.

const GS = preload("res://scripts/game_state.gd")
const UiWidgets = preload("res://scripts/ui_widgets.gd")
const TutorialCardScript = preload("res://scripts/tutorial_card.gd")

signal play_clicked
signal mode_selected(mode_val: int)
signal start_hunt_clicked
signal next_target_clicked
signal retry_clicked
signal back_to_menu_clicked
signal quit_clicked

@onready var _root: Control = $HudRoot

# Экраны
@onready var _screen_menu: Control = $HudRoot/MenuScreen
@onready var _screen_mode: Control = $HudRoot/ModeSelectScreen
@onready var _screen_sandbox: Control = $HudRoot/SandboxScreen
@onready var _screen_wanted: Control = $HudRoot/WantedScreen
@onready var _screen_playing: Control = $HudRoot/PlayingScreen
@onready var _screen_success: Control = $HudRoot/SuccessScreen
@onready var _screen_gameover: Control = $HudRoot/GameOverScreen

# Меню
@onready var _menu_left_card: PanelContainer = $HudRoot/MenuScreen/LeftCard
@onready var _menu_vbox: VBoxContainer = $HudRoot/MenuScreen/LeftCard/MenuMargin/MenuVBox
@onready var _play_btn: Button = $HudRoot/MenuScreen/LeftCard/MenuMargin/MenuVBox/PlayButton
@onready var _quit_btn: Button = $HudRoot/MenuScreen/LeftCard/MenuMargin/MenuVBox/QuitButton
var _settings_btn: Button = null
var _atlet_logo: Control = null

# Модалка Настройки
var _settings_modal: Control = null
var _win_mode_btns: Array[Button] = []
var _shadow_btns: Array[Button] = []
var _music_slider: HSlider = null
var _music_pct_lbl: Label = null

# Режим
@onready var _mode_card: PanelContainer = $HudRoot/ModeSelectScreen/CenterBox/Card
@onready var _mode_title_lbl: Label = $HudRoot/ModeSelectScreen/CenterBox/Card/Margin/VBox/Title
@onready var _random_btn: Button = $HudRoot/ModeSelectScreen/CenterBox/Card/Margin/VBox/HBox/RandomButton
@onready var _sandbox_btn: Button = $HudRoot/ModeSelectScreen/CenterBox/Card/Margin/VBox/HBox/SandboxButton
@onready var _mode_back_btn: Button = $HudRoot/ModeSelectScreen/CenterBox/Card/Margin/VBox/BackButton

# Песочница
@onready var _sandbox_card: PanelContainer = $HudRoot/SandboxScreen/CenterBox/Card
@onready var _sandbox_title_lbl: Label = $HudRoot/SandboxScreen/CenterBox/Card/Margin/VBox/Title
@onready var _trait_list: VBoxContainer = $HudRoot/SandboxScreen/CenterBox/Card/Margin/VBox/TraitList
@onready var _sb_back_btn: Button = $HudRoot/SandboxScreen/CenterBox/Card/Margin/VBox/BtnRow/BackButton
@onready var _sb_roll_btn: Button = $HudRoot/SandboxScreen/CenterBox/Card/Margin/VBox/BtnRow/RollButton
@onready var _sb_next_btn: Button = $HudRoot/SandboxScreen/CenterBox/Card/Margin/VBox/BtnRow/NextButton
var _sb_warn_lbl: Label = null
var _trait_row_panels: Dictionary = {}

# Досье (legacy портрет-ресурсы из hud.tscn переиспользуются внутри нового двухлистового досье)
@onready var _portrait_box: SubViewportContainer = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/LeftCol/PortraitFrame/SubViewportContainer
@onready var _portrait_vp: SubViewport = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/LeftCol/PortraitFrame/SubViewportContainer/PortraitViewport
@onready var _portrait_cam: Camera3D = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/LeftCol/PortraitFrame/SubViewportContainer/PortraitViewport/Cam
@onready var _portrait_npc: Node3D = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/LeftCol/PortraitFrame/SubViewportContainer/PortraitViewport/NpcHolder/NpcModel
@onready var _wanted_name_lbl: Label = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/LeftCol/TargetName
@onready var _wanted_bounty_lbl: Label = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/LeftCol/TargetBounty
@onready var _wanted_details_lbl: Label = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/LeftCol/TargetDetails
@onready var _wanted_traits_lbl: Label = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/RightCol/TraitsLabel
@onready var _start_hunt_btn: Button = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/RightCol/StartHuntButton

var _portrait_overlay: UiWidgets.PortraitReticleOverlay = null
var _portrait_look_norm: Vector2 = Vector2.ZERO
var _portrait_hovered: bool = false
var _dossier_age_lbl: Label = null
var _dossier_mode_lbl: Label = null
var _clues_flow: HFlowContainer = null
var _habit_block: PanelContainer = null
var _habit_icon_wrap: CenterContainer = null
var _habit_rich: RichTextLabel = null
var _sniper_traits_grid: GridContainer = null
var _tutorial_btn: Button = null
var _clue_badges: Array[UiWidgets.TraitMarkerBadge] = []
var _hovered_clue_key: String = ""
var _pinned_clue_key: String = ""

# Модалка Обучение
var _tutorial_modal: Control = null
var _tut_tabs_hbox: HBoxContainer = null
var _tut_desc_lbl: Label = null
var _tut_grid: GridContainer = null
var _tut_active_tab: String = ""

# Боевой HUD (НЕ ТРОГАТЬ)
@onready var _smoke_rect_a: TextureRect = $HudRoot/PlayingScreen/SmokeA
@onready var _smoke_rect_b: TextureRect = $HudRoot/PlayingScreen/SmokeB
@onready var _eye_haze: Control = $HudRoot/PlayingScreen/EyeHaze
@onready var _capillaries_rect: TextureRect = $HudRoot/PlayingScreen/Capillaries
@onready var _sweat_rect: TextureRect = $HudRoot/PlayingScreen/Sweat
@onready var _vignette_draw: Control = $HudRoot/PlayingScreen/Vignette
@onready var _scope_draw: Control = $HudRoot/PlayingScreen/ScopeOverlay
@onready var _blink_rect: ColorRect = $HudRoot/PlayingScreen/BlinkRect

@onready var _phone_panel: PanelContainer = $HudRoot/PlayingScreen/PhonePanel
@onready var _phone_caller_lbl: Label = $HudRoot/PlayingScreen/PhonePanel/Margin/HBox/VBox/CallerLabel
@onready var _phone_dialogue_lbl: Label = $HudRoot/PlayingScreen/PhonePanel/Margin/HBox/VBox/DialogueLabel
@onready var _action_badge: PanelContainer = $HudRoot/PlayingScreen/ActionBadge
@onready var _action_lbl: Label = $HudRoot/PlayingScreen/ActionBadge/Margin/ActionLabel

@onready var _timer_lbl: Label = $HudRoot/PlayingScreen/TopBar/LeftPanel/Margin/HBox/TimerLabel
@onready var _money_lbl: Label = $HudRoot/PlayingScreen/TopBar/LeftPanel/Margin/HBox/MoneyLabel
@onready var _targets_lbl: Label = $HudRoot/PlayingScreen/TopBar/LeftPanel/Margin/HBox/TargetsLabel
@onready var _pill_lbl: Label = $HudRoot/PlayingScreen/TopBar/LeftPanel/Margin/HBox/PillLabel
@onready var _ammo_hbox: HBoxContainer = $HudRoot/PlayingScreen/TopBar/AmmoWrap/AmmoPanel/Margin/AmmoHBox
@onready var _reminder_lbl: Label = $HudRoot/PlayingScreen/TopBar/RightPanel/Margin/VBox/ReminderLabel
@onready var _tracker_lbl: Label = $HudRoot/PlayingScreen/TopBar/RightPanel/Margin/VBox/TrackerLabel

@onready var _toast_panel: PanelContainer = $HudRoot/PlayingScreen/ToastPanel
@onready var _toast_lbl: Label = $HudRoot/PlayingScreen/ToastPanel/Margin/ToastLabel

@onready var _panic_lbl: Label = $HudRoot/PlayingScreen/PanicPanel/Margin/VBox/TopRow/PanicLabel
@onready var _panic_warn_lbl: Label = $HudRoot/PlayingScreen/PanicPanel/Margin/VBox/TopRow/PanicWarnLabel
@onready var _panic_bg: ColorRect = $HudRoot/PlayingScreen/PanicPanel/Margin/VBox/PanicBg
@onready var _panic_fill: ColorRect = $HudRoot/PlayingScreen/PanicPanel/Margin/VBox/PanicBg/PanicFill
@onready var _breath_lbl: Label = $HudRoot/PlayingScreen/PanicPanel/Margin/VBox/BreathRow/BreathLabel
@onready var _breath_bg: ColorRect = $HudRoot/PlayingScreen/PanicPanel/Margin/VBox/BreathBg
@onready var _breath_fill: ColorRect = $HudRoot/PlayingScreen/PanicPanel/Margin/VBox/BreathBg/BreathFill

# Успех и провал
@onready var _confetti: Control = $HudRoot/SuccessScreen/ConfettiOverlay
@onready var _success_target_lbl: Label = $HudRoot/SuccessScreen/CenterBox/Card/Margin/VBox/TargetLabel
@onready var _success_bounty_lbl: Label = $HudRoot/SuccessScreen/CenterBox/Card/Margin/VBox/BountyLabel
@onready var _success_total_lbl: Label = $HudRoot/SuccessScreen/CenterBox/Card/Margin/VBox/TotalLabel
@onready var _next_target_btn: Button = $HudRoot/SuccessScreen/CenterBox/Card/Margin/VBox/NextButton

@onready var _go_title_lbl: Label = $HudRoot/GameOverScreen/CenterBox/Card/Margin/VBox/TitleLabel
@onready var _go_sub_lbl: Label = $HudRoot/GameOverScreen/CenterBox/Card/Margin/VBox/SubLabel
@onready var _go_stats_lbl: Label = $HudRoot/GameOverScreen/CenterBox/Card/Margin/VBox/StatsLabel
@onready var _retry_btn: Button = $HudRoot/GameOverScreen/CenterBox/Card/Margin/VBox/BtnRow/RetryButton
@onready var _menu_btn: Button = $HudRoot/GameOverScreen/CenterBox/Card/Margin/VBox/BtnRow/MenuButton

var _trait_checks: Dictionary = {}
var _bullet_bars: Array[ColorRect] = []
var _toast_timer: float = 0.0
var _hud_time: float = 0.0
var _event_banner: Label = null
var _event_banner_timer: float = 0.0
var _bold_font: Font = null
var _body_font: Font = null
var _mono_font: Font = null


func _gs() -> Node:
	return get_node_or_null("/root/GameState")


func _ready() -> void:
	_init_fonts()
	_play_btn.pressed.connect(func() -> void: play_clicked.emit())
	_quit_btn.pressed.connect(func() -> void: quit_clicked.emit())

	_random_btn.pressed.connect(func() -> void: mode_selected.emit(GS.Mode.RANDOM))
	_sandbox_btn.pressed.connect(func() -> void: mode_selected.emit(GS.Mode.SANDBOX))
	_mode_back_btn.pressed.connect(func() -> void: back_to_menu_clicked.emit())

	_sb_back_btn.pressed.connect(func() -> void: play_clicked.emit())
	_sb_roll_btn.pressed.connect(_on_sandbox_roll_3)
	_sb_next_btn.pressed.connect(_on_sandbox_to_dossier)

	_start_hunt_btn.pressed.connect(func() -> void: start_hunt_clicked.emit())
	_next_target_btn.pressed.connect(func() -> void: next_target_clicked.emit())
	_retry_btn.pressed.connect(func() -> void: retry_clicked.emit())
	_menu_btn.pressed.connect(func() -> void: back_to_menu_clicked.emit())

	# Привязка черт песочницы
	var template_row: Node = null
	for row_panel: Node in _trait_list.get_children():
		if template_row == null:
			template_row = row_panel
		var trait_id: String = row_panel.name.replace("TraitRow_", "")
		_bind_trait_row(row_panel, trait_id)

	if template_row != null:
		for trait_id: String in GS.TRAIT_ORDER:
			if _trait_checks.has(trait_id):
				continue
			var cloned: Node = template_row.duplicate()
			cloned.name = "TraitRow_" + trait_id
			var def: Dictionary = GS.TRAIT_DEFS.get(trait_id, {}) as Dictionary
			var cb: CheckBox = cloned.get_node_or_null("Margin/Row/CheckBox") as CheckBox
			if cb != null:
				cb.text = String(def.get("title", trait_id))
			var desc_lbl: Label = cloned.get_node_or_null("Margin/Row/Desc") as Label
			if desc_lbl != null:
				desc_lbl.text = String(def.get("desc", ""))
			_trait_list.add_child(cloned)
			_bind_trait_row(cloned, trait_id)

	# Привязка 5 патронов из hud.tscn
	_bullet_bars.clear()
	for bcol: Node in _ammo_hbox.get_children():
		var casing: ColorRect = bcol.get_node_or_null("Casing") as ColorRect
		if casing != null:
			_bullet_bars.append(casing)

	# Апгрейд экранов по спецификации
	_setup_menu_ui()
	_build_settings_modal()
	_setup_mode_select_ui()
	_setup_sandbox_ui()
	_setup_wanted_ui()
	_build_tutorial_modal()

	_root.resized.connect(_layout_responsive)
	call_deferred("_layout_responsive")
	_create_event_banner()
	show_screen(GS.Screen.MENU)


func _create_event_banner() -> void:
	_event_banner = Label.new()
	_event_banner.name = "EventBanner"
	_event_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_event_banner.offset_left = 0.0
	_event_banner.offset_right = 0.0
	_event_banner.offset_top = 96.0
	_event_banner.offset_bottom = 176.0
	_event_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_event_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_event_banner.add_theme_font_size_override("font_size", 36)
	_event_banner.add_theme_color_override("font_color", Color.WHITE)
	_event_banner.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.92))
	_event_banner.add_theme_constant_override("outline_size", 12)
	_event_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_banner.visible = false
	_screen_playing.add_child(_event_banner)


## Крупный баннер сверху: что конкретно произошло. Белый по умолчанию, красный для угроз.
func show_event_banner(text: String, color: Color = Color.WHITE, duration: float = 3.0) -> void:
	if _event_banner == null or text == "":
		return
	_event_banner.text = text
	_event_banner.add_theme_color_override("font_color", color)
	_event_banner.visible = true
	_event_banner.modulate.a = 1.0
	_event_banner_timer = maxf(duration, 0.5)


func _init_fonts() -> void:
	_bold_font = load("res://resources/font_bold.tres") as Font
	_body_font = load("res://resources/font_body.tres") as Font
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(["Courier New", "Consolas", "DejaVu Sans Mono", "Liberation Mono"])
	sys.font_weight = 600
	_mono_font = sys


func _layout_responsive() -> void:
	var sz: Vector2 = _root.size
	if sz.x <= 10.0 or sz.y <= 10.0:
		return
	if _menu_left_card != null:
		var left_x: float = sz.x * 0.044
		var card_w: float = minf(420.0, sz.x * 0.34)
		var card_h: float = _menu_left_card.get_combined_minimum_size().y
		card_h = maxf(card_h, 330.0)
		_menu_left_card.offset_left = left_x
		_menu_left_card.offset_right = left_x + card_w
		_menu_left_card.offset_top = -card_h * 0.5
		_menu_left_card.offset_bottom = card_h * 0.5
	if _atlet_logo != null:
		var lw: float = clampf(sz.x * 0.15, 140.0, 230.0)
		var lh: float = lw * (464.0 / 520.0)
		var pad_x: float = sz.x * 0.025
		var pad_y: float = sz.y * 0.025
		_atlet_logo.position = Vector2(sz.x - lw - pad_x, pad_y)
		_atlet_logo.size = Vector2(lw, lh)


func _make_dark_panel_style(bg_hex: String = "#1D1814", border_hex: String = "#4A3D30", alpha: float = 1.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	var bg := Color.html(bg_hex)
	bg.a = alpha
	sb.bg_color = bg
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color.html(border_hex)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 6)
	return sb


func _setup_menu_ui() -> void:
	var vig := UiWidgets.MenuVignetteControl.new()
	vig.name = "MenuVignette"
	vig.anchor_right = 1.0
	vig.anchor_bottom = 1.0
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_menu.add_child(vig)
	_screen_menu.move_child(vig, 0)

	_atlet_logo = UiWidgets.AtletLogoWidget.new()
	_atlet_logo.name = "AtletStudioLogo"
	_screen_menu.add_child(_atlet_logo)
	_screen_menu.move_child(_atlet_logo, 1)

	# Карточка меню слева: #120E0B ~87%, рамка #3A2F25
	var card_sb := _make_dark_panel_style("#120E0B", "#3A2F25", 0.87)
	_menu_left_card.add_theme_stylebox_override("panel", card_sb)
	_menu_vbox.add_theme_constant_override("separation", 14)

	# Кнопка Настройки между Играть и Выход
	_settings_btn = Button.new()
	_settings_btn.name = "SettingsButton"
	_settings_btn.custom_minimum_size = Vector2(0, 54)
	if _bold_font != null:
		_settings_btn.add_theme_font_override("font", _bold_font)
	_settings_btn.add_theme_font_size_override("font_size", 22)
	_settings_btn.text = "Настройки"
	_menu_vbox.add_child(_settings_btn)
	_menu_vbox.move_child(_settings_btn, _quit_btn.get_index())
	_settings_btn.pressed.connect(_open_settings)

	_play_btn.text = "Играть"
	_quit_btn.text = "Выход"
	_style_menu_button(_play_btn, true)
	_style_menu_button(_settings_btn, false)
	_style_menu_button(_quit_btn, false)

	var ver := Label.new()
	ver.text = "v0.9 · Out of Scope"
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = 24.0
	ver.offset_top = -30.0
	ver.offset_right = 260.0
	ver.offset_bottom = -8.0
	if _body_font != null:
		ver.add_theme_font_override("font", _body_font)
	ver.add_theme_font_size_override("font_size", 13)
	ver.add_theme_color_override("font_color", Color.html("#A89A84"))
	ver.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_menu.add_child(ver)


func _style_menu_button(btn: Button, is_primary: bool) -> void:
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var g_tex := GradientTexture2D.new()
	g_tex.width = 256
	g_tex.height = 8
	var grad := Gradient.new()
	var c0: Color = Color.html("#8E2A22") if is_primary else Color(0.18, 0.14, 0.11, 0.88)
	var c1: Color = Color(c0.r, c0.g, c0.b, 0.08)
	grad.colors = PackedColorArray([c0, c1])
	g_tex.gradient = grad

	var norm_sb := StyleBoxTexture.new()
	norm_sb.texture = g_tex
	norm_sb.content_margin_left = 18.0
	norm_sb.content_margin_right = 18.0

	var g_hov := GradientTexture2D.new()
	g_hov.width = 256
	g_hov.height = 8
	var grad_h := Gradient.new()
	var ch0: Color = Color.html("#B3261E") if is_primary else Color.html("#3A3027")
	grad_h.colors = PackedColorArray([ch0, Color(ch0.r, ch0.g, ch0.b, 0.22)])
	g_hov.gradient = grad_h

	var hov_sb := StyleBoxTexture.new()
	hov_sb.texture = g_hov
	hov_sb.content_margin_left = 18.0
	hov_sb.content_margin_right = 18.0

	btn.add_theme_stylebox_override("normal", norm_sb)
	btn.add_theme_stylebox_override("hover", hov_sb)
	btn.add_theme_stylebox_override("focus", hov_sb)
	btn.add_theme_stylebox_override("pressed", hov_sb)
	btn.add_theme_color_override("font_color", Color.html("#EFE6D6"))
	btn.add_theme_color_override("font_hover_color", Color.html("#FFCF1F"))
	btn.add_theme_color_override("font_focus_color", Color.html("#FFCF1F"))
	btn.add_theme_color_override("font_pressed_color", Color.html("#FFCF1F"))

	# Жёлтая полоса 4 px слева (прозрачная в обычном состоянии) + плавный сдвиг вправо 12 px за 0.15 с
	var bar := ColorRect.new()
	bar.name = "AccentBar"
	bar.color = Color.html("#FFCF1F")
	bar.modulate.a = 0.0
	bar.anchor_bottom = 1.0
	bar.offset_right = 4.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(bar)

	var anim_fn := func(active: bool) -> void:
		var tw := btn.create_tween()
		tw.set_parallel(true)
		tw.tween_property(bar, "modulate:a", 1.0 if active else 0.0, 0.15)
		tw.tween_property(norm_sb, "content_margin_left", 30.0 if active else 18.0, 0.15)
		tw.tween_property(hov_sb, "content_margin_left", 30.0 if active else 18.0, 0.15)
		if active:
			btn.add_theme_color_override("font_color", Color.html("#FFCF1F"))
		else:
			btn.add_theme_color_override("font_color", Color.html("#EFE6D6"))

	btn.mouse_entered.connect(func() -> void: anim_fn.call(true))
	btn.mouse_exited.connect(func() -> void:
		if not btn.has_focus():
			anim_fn.call(false)
	)
	btn.focus_entered.connect(func() -> void: anim_fn.call(true))
	btn.focus_exited.connect(func() -> void: anim_fn.call(false))


func _build_settings_modal() -> void:
	_settings_modal = Control.new()
	_settings_modal.name = "SettingsModal"
	_settings_modal.z_index = 20
	_settings_modal.anchor_right = 1.0
	_settings_modal.anchor_bottom = 1.0
	_settings_modal.visible = false
	_root.add_child(_settings_modal)

	var dim := ColorRect.new()
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	dim.color = Color(0.0, 0.0, 0.0, 0.70)
	_settings_modal.add_child(dim)

	var center := CenterContainer.new()
	center.anchor_right = 1.0
	center.anchor_bottom = 1.0
	_settings_modal.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 0)
	card.add_theme_stylebox_override("panel", _make_dark_panel_style("#1D1814", "#4A3D30"))
	center.add_child(card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	var top_row := HBoxContainer.new()
	vbox.add_child(top_row)

	var title := Label.new()
	title.text = "Настройки"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _bold_font != null:
		title.add_theme_font_override("font", _bold_font)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color.html("#EFE6D6"))
	top_row.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 36)
	_apply_flat_btn_style(close_btn, "#3A3027", "#4A3D30", "#EFE6D6", "#FFCF1F")
	close_btn.pressed.connect(_close_settings)
	top_row.add_child(close_btn)

	# Режим экрана
	var mode_lbl := Label.new()
	mode_lbl.text = "Режим экрана"
	if _bold_font != null:
		mode_lbl.add_theme_font_override("font", _bold_font)
	mode_lbl.add_theme_font_size_override("font_size", 18)
	mode_lbl.add_theme_color_override("font_color", Color.html("#EFE6D6"))
	vbox.add_child(mode_lbl)

	var seg_row := HBoxContainer.new()
	seg_row.add_theme_constant_override("separation", 8)
	vbox.add_child(seg_row)

	_win_mode_btns.clear()
	var mode_names: Array[String] = ["Окно", "Окно без рамки", "Полноэкранный"]
	for i: int in range(mode_names.size()):
		var mb := Button.new()
		mb.text = mode_names[i]
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 42)
		if _body_font != null:
			mb.add_theme_font_override("font", _body_font)
		mb.add_theme_font_size_override("font_size", 15)
		var idx: int = i
		mb.pressed.connect(func() -> void:
			var gs: Node = _gs()
			if gs != null:
				gs.call("apply_window_mode", idx)
			_sync_settings_ui()
		)
		seg_row.add_child(mb)
		_win_mode_btns.append(mb)

	# Громкость музыки
	var mus_lbl := Label.new()
	mus_lbl.text = "Громкость музыки"
	if _bold_font != null:
		mus_lbl.add_theme_font_override("font", _bold_font)
	mus_lbl.add_theme_font_size_override("font_size", 18)
	mus_lbl.add_theme_color_override("font_color", Color.html("#EFE6D6"))
	vbox.add_child(mus_lbl)

	var mus_row := HBoxContainer.new()
	mus_row.add_theme_constant_override("separation", 12)
	vbox.add_child(mus_row)

	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 100.0
	_music_slider.step = 1.0
	_music_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_music_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_music_slider.value_changed.connect(func(val: float) -> void:
		var gs: Node = _gs()
		if gs != null:
			gs.call("set_music_volume", val)
		if _music_pct_lbl != null:
			_music_pct_lbl.text = "%d%%" % int(roundf(val))
	)
	mus_row.add_child(_music_slider)

	var pct_box := PanelContainer.new()
	var pct_sb := StyleBoxFlat.new()
	pct_sb.bg_color = Color.html("#120E0B")
	pct_sb.border_width_left = 1
	pct_sb.border_width_top = 1
	pct_sb.border_width_right = 1
	pct_sb.border_width_bottom = 1
	pct_sb.border_color = Color.html("#EFE6D6")
	pct_sb.content_margin_left = 10.0
	pct_sb.content_margin_right = 10.0
	pct_sb.content_margin_top = 4.0
	pct_sb.content_margin_bottom = 4.0
	pct_box.add_theme_stylebox_override("panel", pct_sb)
	mus_row.add_child(pct_box)

	_music_pct_lbl = Label.new()
	_music_pct_lbl.custom_minimum_size = Vector2(46, 0)
	_music_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_music_pct_lbl.add_theme_font_override("font", _bold_font)
	_music_pct_lbl.add_theme_font_size_override("font_size", 18)
	_music_pct_lbl.add_theme_color_override("font_color", Color.html("#EFE6D6"))
	pct_box.add_child(_music_pct_lbl)

	# Тени
	var sh_lbl := Label.new()
	sh_lbl.text = "Тени"
	if _bold_font != null:
		sh_lbl.add_theme_font_override("font", _bold_font)
	sh_lbl.add_theme_font_size_override("font_size", 18)
	sh_lbl.add_theme_color_override("font_color", Color.html("#EFE6D6"))
	vbox.add_child(sh_lbl)

	var sh_row := HBoxContainer.new()
	sh_row.add_theme_constant_override("separation", 8)
	vbox.add_child(sh_row)

	_shadow_btns.clear()
	var sh_labels: Array[String] = ["Включены", "Выключены"]
	for i: int in range(sh_labels.size()):
		var sb := Button.new()
		sb.text = sh_labels[i]
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 42)
		if _body_font != null:
			sb.add_theme_font_override("font", _body_font)
		sb.add_theme_font_size_override("font_size", 15)
		var enable_shadows: bool = (i == 0)
		sb.pressed.connect(func() -> void:
			var gs: Node = _gs()
			if gs != null:
				gs.call("set_shadows_enabled", enable_shadows)
			_sync_settings_ui()
		)
		sh_row.add_child(sb)
		_shadow_btns.append(sb)


func _open_settings() -> void:
	_sync_settings_ui()
	if _settings_modal != null:
		_settings_modal.visible = true


func _close_settings() -> void:
	if _settings_modal != null:
		_settings_modal.visible = false


func _sync_settings_ui() -> void:
	var gs: Node = _gs()
	var w_mode: int = int(gs.get("window_mode")) if gs != null else 0
	var m_vol: float = float(gs.get("music_volume")) if gs != null else 70.0
	var sh_on: bool = bool(gs.get("shadows_enabled")) if gs != null else true
	for i: int in range(_win_mode_btns.size()):
		var active: bool = (i == w_mode)
		if active:
			_apply_flat_btn_style(_win_mode_btns[i], "#FFCF1F", "#FFCF1F", "#1D1814", "#1D1814")
		else:
			_apply_flat_btn_style(_win_mode_btns[i], "#3A3027", "#4A3D30", "#EFE6D6", "#FFCF1F")
	for i: int in range(_shadow_btns.size()):
		var active: bool = ((i == 0) == sh_on)
		if active:
			_apply_flat_btn_style(_shadow_btns[i], "#FFCF1F", "#FFCF1F", "#1D1814", "#1D1814")
		else:
			_apply_flat_btn_style(_shadow_btns[i], "#3A3027", "#4A3D30", "#EFE6D6", "#FFCF1F")
	if _music_slider != null:
		_music_slider.set_value_no_signal(m_vol)
	if _music_pct_lbl != null:
		_music_pct_lbl.text = "%d%%" % int(roundf(m_vol))


func _apply_flat_btn_style(btn: Button, bg_hex: String, hov_hex: String, txt_hex: String, hov_txt_hex: String) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color.html(bg_hex)
	norm.border_width_left = 1
	norm.border_width_top = 1
	norm.border_width_right = 1
	norm.border_width_bottom = 1
	norm.border_color = Color.html("#4A3D30")
	norm.content_margin_left = 14.0
	norm.content_margin_right = 14.0
	norm.content_margin_top = 6.0
	norm.content_margin_bottom = 6.0
	var hov := StyleBoxFlat.new()
	hov.bg_color = Color.html(hov_hex)
	hov.border_width_left = 1
	hov.border_width_top = 1
	hov.border_width_right = 1
	hov.border_width_bottom = 1
	hov.border_color = Color.html("#FFCF1F")
	hov.content_margin_left = 14.0
	hov.content_margin_right = 14.0
	hov.content_margin_top = 6.0
	hov.content_margin_bottom = 6.0
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("focus", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_color_override("font_color", Color.html(txt_hex))
	btn.add_theme_color_override("font_hover_color", Color.html(hov_txt_hex))
	btn.add_theme_color_override("font_focus_color", Color.html(hov_txt_hex))


func _setup_mode_select_ui() -> void:
	_mode_card.add_theme_stylebox_override("panel", _make_dark_panel_style("#1D1814", "#4A3D30"))
	_mode_card.custom_minimum_size = Vector2(720, 320)
	_mode_title_lbl.text = "Выбрать режим..."
	_mode_title_lbl.add_theme_color_override("font_color", Color.html("#EFE6D6"))

	_style_mode_card_button(_random_btn, "Кампания", "")
	_style_mode_card_button(_sandbox_btn, "Песочница", "")
	_mode_back_btn.text = "Назад"
	_apply_flat_btn_style(_mode_back_btn, "#3A3027", "#4A3D30", "#EFE6D6", "#FFCF1F")


func _style_mode_card_button(btn: Button, title_str: String, sub_str: String) -> void:
	btn.text = ""
	btn.custom_minimum_size = Vector2(310, 128)
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var norm := StyleBoxFlat.new()
	norm.bg_color = Color.html("#2A221B")
	norm.border_width_left = 2
	norm.border_width_top = 2
	norm.border_width_right = 2
	norm.border_width_bottom = 2
	norm.border_color = Color.html("#4A3D30")
	var hov := StyleBoxFlat.new()
	hov.bg_color = Color.html("#352B22")
	hov.border_width_left = 2
	hov.border_width_top = 2
	hov.border_width_right = 2
	hov.border_width_bottom = 2
	hov.border_color = Color.html("#FFCF1F")

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("focus", hov)
	btn.add_theme_stylebox_override("pressed", hov)

	var bar := ColorRect.new()
	bar.color = Color.html("#FFCF1F")
	bar.modulate.a = 0.0
	bar.anchor_bottom = 1.0
	bar.offset_right = 4.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(bar)

	var margin := MarginContainer.new()
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	btn.add_child(margin)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)

	var tl := Label.new()
	tl.text = title_str
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if sub_str.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _bold_font != null:
		tl.add_theme_font_override("font", _bold_font)
	tl.add_theme_font_size_override("font_size", 28 if sub_str.is_empty() else 26)
	tl.add_theme_color_override("font_color", Color.html("#EFE6D6"))
	vb.add_child(tl)

	if not sub_str.is_empty():
		var sl := Label.new()
		sl.text = sub_str
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _body_font != null:
			sl.add_theme_font_override("font", _body_font)
		sl.add_theme_font_size_override("font_size", 15)
		sl.add_theme_color_override("font_color", Color.html("#A89A84"))
		vb.add_child(sl)

	var set_active := func(on: bool) -> void:
		bar.modulate.a = 1.0 if on else 0.0
		tl.add_theme_color_override("font_color", Color.html("#FFCF1F") if on else Color.html("#EFE6D6"))

	btn.mouse_entered.connect(func() -> void: set_active.call(true))
	btn.mouse_exited.connect(func() -> void:
		if not btn.has_focus():
			set_active.call(false)
	)
	btn.focus_entered.connect(func() -> void: set_active.call(true))
	btn.focus_exited.connect(func() -> void: set_active.call(false))


func _setup_sandbox_ui() -> void:
	_sandbox_card.add_theme_stylebox_override("panel", _make_dark_panel_style("#1D1814", "#4A3D30"))
	_sandbox_card.custom_minimum_size = Vector2(860, 0)
	_sandbox_title_lbl.text = "Песочница: медкарта снайпера"
	_sandbox_title_lbl.add_theme_color_override("font_color", Color.html("#EFE6D6"))

	# Оборачиваем TraitList в ScrollContainer, чтобы не вылезал на 1280x720
	var vbox: VBoxContainer = _trait_list.get_parent() as VBoxContainer
	if vbox != null:
		var idx: int = _trait_list.get_index()
		var sc := ScrollContainer.new()
		sc.custom_minimum_size = Vector2(0, 400)
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		vbox.remove_child(_trait_list)
		sc.add_child(_trait_list)
		_trait_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_child(sc)
		vbox.move_child(sc, idx)

		_sb_warn_lbl = Label.new()
		_sb_warn_lbl.text = "Отметь хотя бы одну черту"
		_sb_warn_lbl.visible = false
		_sb_warn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if _body_font != null:
			_sb_warn_lbl.add_theme_font_override("font", _body_font)
		_sb_warn_lbl.add_theme_font_size_override("font_size", 15)
		_sb_warn_lbl.add_theme_color_override("font_color", Color.html("#FFCF1F"))
		vbox.add_child(_sb_warn_lbl)
		vbox.move_child(_sb_warn_lbl, idx + 1)

	for row_panel: Node in _trait_list.get_children():
		var tid: String = row_panel.name.replace("TraitRow_", "")
		_trait_row_panels[tid] = row_panel
		var p := row_panel as PanelContainer
		if p != null:
			var cb: CheckBox = p.get_node_or_null("Margin/Row/CheckBox") as CheckBox
			var dl: Label = p.get_node_or_null("Margin/Row/Desc") as Label
			if dl != null:
				dl.add_theme_color_override("font_color", Color.html("#A89A84"))
			var strip := ColorRect.new()
			strip.name = "LeftStrip"
			strip.color = Color.html("#B3261E")
			strip.custom_minimum_size = Vector2(4, 0)
			var row_h: HBoxContainer = p.get_node_or_null("Margin/Row") as HBoxContainer
			if row_h != null:
				row_h.add_child(strip)
				row_h.move_child(strip, 0)
			if cb != null:
				cb.mouse_entered.connect(func() -> void: _style_trait_row(tid, true))
				cb.mouse_exited.connect(func() -> void: _style_trait_row(tid, false))
				cb.focus_entered.connect(func() -> void: _style_trait_row(tid, true))
				cb.focus_exited.connect(func() -> void: _style_trait_row(tid, false))
				cb.toggled.connect(func(_on: bool) -> void:
					if _sb_warn_lbl != null:
						_sb_warn_lbl.visible = false
					_style_trait_row(tid, false)
				)

	_sb_back_btn.text = "Назад"
	_sb_roll_btn.text = "Случайные черты"
	_sb_next_btn.text = "К досье цели"
	_apply_flat_btn_style(_sb_back_btn, "#3A3027", "#4A3D30", "#EFE6D6", "#FFCF1F")
	_apply_flat_btn_style(_sb_roll_btn, "#3A3027", "#4A3D30", "#EFE6D6", "#FFCF1F")
	_apply_flat_btn_style(_sb_next_btn, "#B3261E", "#D0342A", "#EFE6D6", "#FFCF1F")


func _style_trait_row(tid: String, hovered: bool) -> void:
	var p: PanelContainer = _trait_row_panels.get(tid) as PanelContainer
	if p == null:
		return
	var gs: Node = _gs()
	var checked: bool = bool(gs.call("has_trait", tid)) if gs != null else false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.html("#2D241C") if checked else Color.html("#1D1814")
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color.html("#FFCF1F") if hovered else Color.html("#3A3027")
	p.add_theme_stylebox_override("panel", sb)

	var strip: ColorRect = p.get_node_or_null("Margin/Row/LeftStrip") as ColorRect
	if strip != null:
		if hovered:
			strip.color = Color.html("#FFCF1F")
			strip.modulate.a = 1.0
		elif checked:
			strip.color = Color.html("#B3261E")
			strip.modulate.a = 1.0
		else:
			strip.modulate.a = 0.0

	var cb: CheckBox = p.get_node_or_null("Margin/Row/CheckBox") as CheckBox
	if cb != null:
		var t_col: Color = Color.html("#FFB4A8") if checked else Color.html("#EFE6D6")
		cb.add_theme_color_override("font_color", t_col)
		cb.add_theme_color_override("font_hover_color", Color.html("#FFCF1F"))
		cb.add_theme_color_override("font_focus_color", Color.html("#FFCF1F"))


func _on_sandbox_roll_3() -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	for id: String in GS.TRAIT_ORDER:
		gs.call("set_trait", id, false)
	var pool: Array[String] = GS.TRAIT_ORDER.duplicate()
	var rng: RandomNumberGenerator = gs.get("rng") as RandomNumberGenerator
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: String = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	for k: int in range(mini(3, pool.size())):
		gs.call("set_trait", pool[k], true)
	if _sb_warn_lbl != null:
		_sb_warn_lbl.visible = false
	_sync_sandbox_checks()


func _on_sandbox_to_dossier() -> void:
	var gs: Node = _gs()
	if gs != null:
		var any_on: bool = false
		for id: String in GS.TRAIT_ORDER:
			if bool(gs.call("has_trait", id)):
				any_on = true
				break
		if not any_on:
			if _sb_warn_lbl != null:
				_sb_warn_lbl.visible = true
			return
	start_hunt_clicked.emit()


func _setup_wanted_ui() -> void:
	# Заменяем внутренность WantedScreen на радиальный фон, кнопку "<- Меню" и 2 листа бумаги
	for ch: Node in _screen_wanted.get_children():
		if ch.name != "CenterBox":
			ch.visible = false

	var rbg := UiWidgets.RadialBgControl.new()
	rbg.name = "RadialBg"
	rbg.anchor_right = 1.0
	rbg.anchor_bottom = 1.0
	_screen_wanted.add_child(rbg)
	_screen_wanted.move_child(rbg, 0)

	var menu_back := Button.new()
	menu_back.name = "WantedMenuBack"
	menu_back.text = "← Меню"
	menu_back.position = Vector2(24, 18)
	menu_back.custom_minimum_size = Vector2(124, 38)
	if _bold_font != null:
		menu_back.add_theme_font_override("font", _bold_font)
	menu_back.add_theme_font_size_override("font_size", 17)
	_apply_flat_btn_style(menu_back, "#1D1814", "#3A3027", "#EFE6D6", "#FFCF1F")
	menu_back.pressed.connect(func() -> void: back_to_menu_clicked.emit())
	_screen_wanted.add_child(menu_back)

	# Скрываем старый CenterBox и отключаем его mouse_filter, чтобы не перехватывал клики по новому досье!
	var old_center: CenterContainer = _screen_wanted.get_node("CenterBox") as CenterContainer
	old_center.visible = false
	old_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var old_card: Node = old_center.get_node("DossierCard")
	old_card.visible = false

	var new_center := CenterContainer.new()
	new_center.anchor_right = 1.0
	new_center.anchor_bottom = 1.0
	new_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_wanted.add_child(new_center)
	_screen_wanted.move_child(new_center, 1)

	var sheets_row := HBoxContainer.new()
	sheets_row.add_theme_constant_override("separation", 24)
	new_center.add_child(sheets_row)

	# ЛЕВЫЙ ЛИСТ (Цель)
	var left_wrap := Control.new()
	left_wrap.custom_minimum_size = Vector2(340, 560)
	sheets_row.add_child(left_wrap)

	var left_sheet := UiWidgets.PaperSheetControl.new()
	left_sheet.anchor_right = 1.0
	left_sheet.anchor_bottom = 1.0
	left_wrap.add_child(left_sheet)

	var left_margin := MarginContainer.new()
	left_margin.add_theme_constant_override("margin_left", 24)
	left_margin.add_theme_constant_override("margin_top", 22)
	left_margin.add_theme_constant_override("margin_right", 24)
	left_margin.add_theme_constant_override("margin_bottom", 22)
	left_sheet.add_child(left_margin)

	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 10)
	left_margin.add_child(left_vbox)

	var stamp := UiWidgets.TargetStampControl.new()
	stamp.font = _bold_font
	stamp.z_index = 2
	stamp.anchor_left = 1.0
	stamp.anchor_right = 1.0
	stamp.offset_left = -128.0
	stamp.offset_top = 10.0
	stamp.offset_right = -10.0
	stamp.offset_bottom = 58.0
	left_wrap.add_child(stamp)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0, 26)
	left_vbox.add_child(spacer_top)

	var photo_frame := PanelContainer.new()
	photo_frame.custom_minimum_size = Vector2(252, 260)
	photo_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color.html("#EFE6D6")
	frame_sb.set_content_margin_all(6)
	frame_sb.shadow_color = Color(0, 0, 0, 0.35)
	frame_sb.shadow_size = 8
	photo_frame.add_theme_stylebox_override("panel", frame_sb)
	left_vbox.add_child(photo_frame)

	_portrait_box.get_parent().remove_child(_portrait_box)
	_portrait_box.custom_minimum_size = Vector2(240, 248)
	_portrait_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_portrait_box.mouse_default_cursor_shape = Control.CURSOR_CROSS
	photo_frame.add_child(_portrait_box)

	if _portrait_cam != null:
		# Фокус портрета: голова + шляпа целиком + плечи
		_portrait_cam.position = Vector3(0.0, 1.50, 2.08)
		_portrait_cam.fov = 34.0

	_portrait_overlay = UiWidgets.PortraitReticleOverlay.new()
	_portrait_overlay.anchor_right = 1.0
	_portrait_overlay.anchor_bottom = 1.0
	_portrait_box.add_child(_portrait_overlay)

	_portrait_box.mouse_entered.connect(func() -> void: _portrait_hovered = true)
	_portrait_box.mouse_exited.connect(func() -> void:
		_portrait_hovered = false
		_portrait_look_norm = Vector2.ZERO
		if _portrait_overlay != null:
			_portrait_overlay.show_crosshair = false
	)
	_portrait_box.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion:
			var mm := ev as InputEventMouseMotion
			var sz: Vector2 = _portrait_box.size
			if sz.x > 1.0 and sz.y > 1.0:
				_portrait_look_norm = Vector2(
					(mm.position.x / sz.x - 0.5) * 2.0,
					(mm.position.y / sz.y - 0.5) * 2.0
				)
				if _portrait_overlay != null:
					_portrait_overlay.show_crosshair = true
					_portrait_overlay.crosshair_pos = mm.position
	)

	_wanted_name_lbl.get_parent().remove_child(_wanted_name_lbl)
	if _mono_font != null:
		_wanted_name_lbl.add_theme_font_override("font", _mono_font)
	_wanted_name_lbl.add_theme_font_size_override("font_size", 26)
	_wanted_name_lbl.add_theme_color_override("font_color", Color.html("#2A2018"))
	_wanted_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_vbox.add_child(_wanted_name_lbl)

	_dossier_age_lbl = Label.new()
	if _mono_font != null:
		_dossier_age_lbl.add_theme_font_override("font", _mono_font)
	_dossier_age_lbl.add_theme_font_size_override("font_size", 15)
	_dossier_age_lbl.add_theme_color_override("font_color", Color.html("#3E3324"))
	_dossier_age_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_vbox.add_child(_dossier_age_lbl)

	_wanted_bounty_lbl.get_parent().remove_child(_wanted_bounty_lbl)
	if _bold_font != null:
		_wanted_bounty_lbl.add_theme_font_override("font", _bold_font)
	_wanted_bounty_lbl.add_theme_font_size_override("font_size", 24)
	_wanted_bounty_lbl.add_theme_color_override("font_color", Color(0.11, 0.36, 0.16))
	left_vbox.add_child(_wanted_bounty_lbl)

	# ПРАВЫЙ ЛИСТ (Досье)
	var right_sheet := UiWidgets.PaperSheetControl.new()
	right_sheet.custom_minimum_size = Vector2(580, 560)
	sheets_row.add_child(right_sheet)

	var right_margin := MarginContainer.new()
	right_margin.add_theme_constant_override("margin_left", 28)
	right_margin.add_theme_constant_override("margin_top", 22)
	right_margin.add_theme_constant_override("margin_right", 28)
	right_margin.add_theme_constant_override("margin_bottom", 22)
	right_sheet.add_child(right_margin)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 10)
	right_margin.add_child(right_vbox)

	var dossier_title := Label.new()
	dossier_title.text = "Досье"
	if _bold_font != null:
		dossier_title.add_theme_font_override("font", _bold_font)
	dossier_title.add_theme_font_size_override("font_size", 32)
	dossier_title.add_theme_color_override("font_color", Color.html("#2A2018"))
	right_vbox.add_child(dossier_title)

	var clues_hdr := Label.new()
	clues_hdr.text = "ПРИМЕТЫ"
	if _bold_font != null:
		clues_hdr.add_theme_font_override("font", _bold_font)
	clues_hdr.add_theme_font_size_override("font_size", 14)
	clues_hdr.add_theme_color_override("font_color", Color.html("#3E3324"))
	right_vbox.add_child(clues_hdr)

	_clues_flow = HFlowContainer.new()
	_clues_flow.add_theme_constant_override("h_separation", 8)
	_clues_flow.add_theme_constant_override("v_separation", 8)
	right_vbox.add_child(_clues_flow)

	var habit_hdr := Label.new()
	habit_hdr.text = "ПРИВЫЧКА"
	if _bold_font != null:
		habit_hdr.add_theme_font_override("font", _bold_font)
	habit_hdr.add_theme_font_size_override("font_size", 14)
	habit_hdr.add_theme_color_override("font_color", Color.html("#3E3324"))
	right_vbox.add_child(habit_hdr)

	_habit_block = PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color.html("#2A2018")
	hsb.border_width_left = 6
	hsb.border_color = Color.html("#B3261E")
	hsb.set_content_margin_all(12)
	_habit_block.add_theme_stylebox_override("panel", hsb)
	right_vbox.add_child(_habit_block)

	var habit_row := HBoxContainer.new()
	habit_row.add_theme_constant_override("separation", 12)
	_habit_block.add_child(habit_row)

	_habit_icon_wrap = CenterContainer.new()
	_habit_icon_wrap.custom_minimum_size = Vector2(44, 44)
	habit_row.add_child(_habit_icon_wrap)

	_habit_rich = RichTextLabel.new()
	_habit_rich.bbcode_enabled = true
	_habit_rich.fit_content = true
	_habit_rich.scroll_active = false
	_habit_rich.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_habit_rich.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _mono_font != null:
		_habit_rich.add_theme_font_override("normal_font", _mono_font)
	_habit_rich.add_theme_font_size_override("normal_font_size", 16)
	_habit_rich.add_theme_color_override("default_color", Color.html("#EFE6D6"))
	habit_row.add_child(_habit_rich)

	var st_hdr := Label.new()
	st_hdr.text = "ОСОБЕННОСТИ СНАЙПЕРА"
	if _bold_font != null:
		st_hdr.add_theme_font_override("font", _bold_font)
	st_hdr.add_theme_font_size_override("font_size", 14)
	st_hdr.add_theme_color_override("font_color", Color.html("#3E3324"))
	right_vbox.add_child(st_hdr)

	_sniper_traits_grid = GridContainer.new()
	_sniper_traits_grid.columns = 2
	_sniper_traits_grid.add_theme_constant_override("h_separation", 14)
	_sniper_traits_grid.add_theme_constant_override("v_separation", 6)
	_sniper_traits_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_child(_sniper_traits_grid)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	right_vbox.add_child(btn_row)

	_tutorial_btn = Button.new()
	_tutorial_btn.text = "Обучение"
	_tutorial_btn.custom_minimum_size = Vector2(150, 56)
	if _bold_font != null:
		_tutorial_btn.add_theme_font_override("font", _bold_font)
	_tutorial_btn.add_theme_font_size_override("font_size", 20)
	_apply_flat_btn_style(_tutorial_btn, "#5A5145", "#6B6052", "#EFE6D6", "#FFCF1F")
	_tutorial_btn.pressed.connect(_open_tutorial)
	btn_row.add_child(_tutorial_btn)

	_start_hunt_btn.get_parent().remove_child(_start_hunt_btn)
	_start_hunt_btn.text = "Начать охоту"
	_start_hunt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_hunt_btn.custom_minimum_size = Vector2(0, 56)
	_apply_flat_btn_style(_start_hunt_btn, "#B3261E", "#D0342A", "#EFE6D6", "#FFCF1F")
	btn_row.add_child(_start_hunt_btn)


func _build_tutorial_modal() -> void:
	_tutorial_modal = Control.new()
	_tutorial_modal.name = "TutorialModal"
	_tutorial_modal.z_index = 20
	_tutorial_modal.anchor_right = 1.0
	_tutorial_modal.anchor_bottom = 1.0
	_tutorial_modal.visible = false
	_root.add_child(_tutorial_modal)

	var dim := ColorRect.new()
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	dim.color = Color(0.0, 0.0, 0.0, 0.78)
	_tutorial_modal.add_child(dim)

	var center := CenterContainer.new()
	center.anchor_right = 1.0
	center.anchor_bottom = 1.0
	_tutorial_modal.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(960, 0)
	card.add_theme_stylebox_override("panel", _make_dark_panel_style("#1D1814", "#4A3D30"))
	center.add_child(card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var title := Label.new()
	title.text = "Обучение"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _bold_font != null:
		title.add_theme_font_override("font", _bold_font)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color.html("#EFE6D6"))
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 36)
	_apply_flat_btn_style(close_btn, "#3A3027", "#4A3D30", "#EFE6D6", "#FFCF1F")
	close_btn.pressed.connect(_close_tutorial)
	top.add_child(close_btn)

	_tut_tabs_hbox = HBoxContainer.new()
	_tut_tabs_hbox.add_theme_constant_override("separation", 8)
	vbox.add_child(_tut_tabs_hbox)

	_tut_desc_lbl = Label.new()
	_tut_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _body_font != null:
		_tut_desc_lbl.add_theme_font_override("font", _body_font)
	_tut_desc_lbl.add_theme_font_size_override("font_size", 15)
	_tut_desc_lbl.add_theme_color_override("font_color", Color.html("#A89A84"))
	vbox.add_child(_tut_desc_lbl)

	_tut_grid = GridContainer.new()
	_tut_grid.columns = 3
	_tut_grid.add_theme_constant_override("h_separation", 14)
	_tut_grid.add_theme_constant_override("v_separation", 14)
	vbox.add_child(_tut_grid)

	var hunt_btn := Button.new()
	hunt_btn.text = "Начать охоту"
	hunt_btn.custom_minimum_size = Vector2(0, 52)
	if _bold_font != null:
		hunt_btn.add_theme_font_override("font", _bold_font)
	hunt_btn.add_theme_font_size_override("font_size", 22)
	_apply_flat_btn_style(hunt_btn, "#B3261E", "#D0342A", "#EFE6D6", "#FFCF1F")
	hunt_btn.pressed.connect(func() -> void:
		_close_tutorial()
		start_hunt_clicked.emit()
	)
	vbox.add_child(hunt_btn)


func _open_tutorial() -> void:
	if _tutorial_modal == null:
		return
	var gs: Node = _gs()
	var active_ids: Array[String] = []
	if gs != null:
		for id: String in GS.TRAIT_ORDER:
			if bool(gs.call("has_trait", id)):
				active_ids.append(id)
	if active_ids.is_empty():
		active_ids.append("basics")

	for ch: Node in _tut_tabs_hbox.get_children():
		ch.queue_free()

	for tid: String in active_ids:
		var tb := Button.new()
		var t_title: String = "Основы боя" if tid == "basics" else String((GS.TRAIT_DEFS[tid] as Dictionary)["title"])
		tb.text = t_title
		tb.custom_minimum_size = Vector2(0, 38)
		if _bold_font != null:
			tb.add_theme_font_override("font", _bold_font)
		tb.add_theme_font_size_override("font_size", 16)
		var cap_id: String = tid
		tb.pressed.connect(func() -> void: _select_tutorial_tab(cap_id, active_ids))
		_tut_tabs_hbox.add_child(tb)

	# Всегда добавляем в конец вкладку Основ (патроны, время, [Space], [Q], события)
	if not active_ids.has("basics"):
		var b_tab := Button.new()
		b_tab.text = "Основы"
		b_tab.custom_minimum_size = Vector2(0, 38)
		if _bold_font != null:
			b_tab.add_theme_font_override("font", _bold_font)
		b_tab.add_theme_font_size_override("font_size", 16)
		var all_tabs: Array[String] = active_ids.duplicate()
		all_tabs.append("basics")
		b_tab.pressed.connect(func() -> void: _select_tutorial_tab("basics", all_tabs))
		_tut_tabs_hbox.add_child(b_tab)
		active_ids = all_tabs

	_select_tutorial_tab(active_ids[0], active_ids)
	_tutorial_modal.visible = true


func _close_tutorial() -> void:
	if _tutorial_modal != null:
		_tutorial_modal.visible = false


func _select_tutorial_tab(tid: String, tab_ids: Array[String]) -> void:
	_tut_active_tab = tid
	var btns: Array[Node] = _tut_tabs_hbox.get_children()
	for i: int in range(mini(btns.size(), tab_ids.size())):
		var b := btns[i] as Button
		if b != null:
			if tab_ids[i] == tid:
				_apply_flat_btn_style(b, "#FFCF1F", "#FFCF1F", "#1D1814", "#1D1814")
			else:
				_apply_flat_btn_style(b, "#3A3027", "#4A3D30", "#EFE6D6", "#FFCF1F")

	var desc_base: String = "Патроны: 5 · Время: 05:00 · Дыхание [Space] · Таблетка [Q] · События [W/A/S/D/E/R/F]"
	if tid != "basics" and GS.TRAIT_DEFS.has(tid):
		desc_base = String((GS.TRAIT_DEFS[tid] as Dictionary).get("desc", ""))
	_tut_desc_lbl.text = desc_base

	for ch: Node in _tut_grid.get_children():
		ch.queue_free()

	var cards: Array[Dictionary] = _tutorial_cards_for(tid)
	_tut_grid.columns = 3 if cards.size() >= 3 else maxi(1, cards.size())
	for cdef: Dictionary in cards:
		var card_panel: PanelContainer = TutorialCardScript.new() as PanelContainer
		card_panel.call("setup", String(cdef["id"]), String(cdef["title"]), String(cdef["desc"]), _bold_font, _body_font)
		_tut_grid.add_child(card_panel)


func _tutorial_cards_for(tid: String) -> Array[Dictionary]:
	match tid:
		"sweet_blood":
			return [
				{"id": "sweet_mosquito", "title": "Комар", "desc": "Пьёт кровь — капилляры наливаются, начинается зуд."},
				{"id": "sweet_bee", "title": "Пчела", "desc": "Летит на пот — дёрнешься, ужалит и собьёт прицел."},
				{"id": "sweet_fly", "title": "Муха", "desc": "Садится на прицел — картинку явно трясёт."},
			]
		"tremor":
			return [
				{"id": "tremor_jerks", "title": "Рывки", "desc": "Прицел дёргается резкими скачками без плавности."},
				{"id": "tremor_panic", "title": "Паника усиливает", "desc": "Чем выше пульс и паника, тем сильнее кидает прицел."},
			]
		"dry_eyes":
			return [
				{"id": "dry_blur", "title": "Мутный экран", "desc": "В глазах периодически всё расплывается."},
				{"id": "dry_blink", "title": "Моргни", "desc": "Нажми клавишу события, чтобы моргнуть и вернуть фокус."},
			]
		"conjunctivitis":
			return [
				{"id": "conj_red", "title": "Красная пелена", "desc": "Прицел мутнеет, а по краям пульсирует красное кольцо."},
				{"id": "conj_blink", "title": "Моргни", "desc": "Своевременное моргание снимает красную пелену."},
			]
		"smoker":
			return [
				{"id": "smoker_smoke", "title": "Перекур", "desc": "Клубы дыма застилают прицел, но успокаивают нервы."},
				{"id": "smoker_cig", "title": "Дым или паника", "desc": "Каждые 2 минуты нужна затяжка, иначе растёт пульс."},
			]
		"coffee":
			return [
				{"id": "coffee_shake", "title": "Мелкая тряска", "desc": "Высокочастотная дрожь прицела мешает целиться."},
				{"id": "coffee_mug", "title": "С первой секунды", "desc": "Трясёт сразу с начала раунда — спасает задержка дыхания."},
			]
		"hypochondriac":
			return [
				{"id": "hypo_pulse", "title": "Пульс скачет", "desc": "Любой стресс разгоняет сердце в 1.7 раза быстрее."},
				{"id": "hypo_pill", "title": "Близко к инфаркту", "desc": "Пей таблетку [Q], чтобы не довести до сердечного приступа."},
			]
		_:
			return [
				{"id": "basics_ammo_time", "title": "5 патронов и 05:00", "desc": "Промах или мирный труп — цель меняется, толпа в панике."},
				{"id": "basics_controls", "title": "Дыхание и ЧП", "desc": "Удерживай [Space] перед выстрелом; жми [W/A/S/D/E/R/F] на событиях."},
			]


func handle_escape() -> bool:
	if _tutorial_modal != null and _tutorial_modal.visible:
		_close_tutorial()
		return true
	if _settings_modal != null and _settings_modal.visible:
		_close_settings()
		return true
	var gs: Node = _gs()
	if gs == null:
		return false
	match int(gs.get("screen")):
		GS.Screen.MODE_SELECT:
			back_to_menu_clicked.emit()
			return true
		GS.Screen.SANDBOX_SETUP:
			play_clicked.emit()
			return true
		GS.Screen.WANTED:
			if int(gs.get("mode")) == GS.Mode.SANDBOX:
				mode_selected.emit(GS.Mode.SANDBOX)
			else:
				play_clicked.emit()
			return true
	return false


func show_screen(s: int) -> void:
	_close_settings()
	_close_tutorial()
	_screen_menu.visible = (s == GS.Screen.MENU)
	_screen_mode.visible = (s == GS.Screen.MODE_SELECT)
	_screen_sandbox.visible = (s == GS.Screen.SANDBOX_SETUP)
	_screen_wanted.visible = (s == GS.Screen.WANTED)
	_screen_playing.visible = (s == GS.Screen.PLAYING)
	_screen_success.visible = (s == GS.Screen.SUCCESS)
	_screen_gameover.visible = (s == GS.Screen.GAME_OVER)

	if _portrait_vp != null:
		_portrait_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if s == GS.Screen.WANTED else SubViewport.UPDATE_DISABLED

	if s == GS.Screen.SANDBOX_SETUP:
		_sync_sandbox_checks()
	elif s == GS.Screen.WANTED:
		_refresh_wanted_poster()
	elif s == GS.Screen.PLAYING:
		_refresh_playing_static()
	elif s == GS.Screen.SUCCESS:
		_refresh_success_screen()
	elif s == GS.Screen.GAME_OVER:
		_refresh_gameover_screen()


func _bind_trait_row(row_panel: Node, trait_id: String) -> void:
	var cb: CheckBox = row_panel.get_node_or_null("Margin/Row/CheckBox") as CheckBox
	if cb == null:
		return
	_trait_checks[trait_id] = cb
	var captured_id: String = trait_id
	cb.toggled.connect(func(pressed: bool) -> void:
		var gs: Node = _gs()
		if gs != null:
			gs.call("set_trait", captured_id, pressed)
	)


func _sync_sandbox_checks() -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	for trait_id: Variant in _trait_checks.keys():
		var tid: String = String(trait_id)
		var cb: CheckBox = _trait_checks[trait_id] as CheckBox
		if cb != null:
			cb.set_pressed_no_signal(bool(gs.call("has_trait", tid)))
		_style_trait_row(tid, false)


func _refresh_wanted_poster() -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	var t: Dictionary = gs.get("current_target") as Dictionary
	if _portrait_npc != null:
		_portrait_npc.call("setup", t, true)
		_portrait_npc.rotation.y = 0.08

	_wanted_name_lbl.text = String(t.get("name", "Неизвестный"))
	if _dossier_age_lbl != null:
		_dossier_age_lbl.text = "%d лет · %s" % [int(t.get("age", 42)), String(t.get("profession", "гость"))]
	_wanted_bounty_lbl.text = "Награда: $%d" % int(t.get("bounty", 1500))

	if _dossier_mode_lbl != null:
		var m_str: String = "Режим: Кампания (пока случайная цель)" if int(gs.get("mode")) == GS.Mode.RANDOM else "Режим: Песочница"
		_dossier_mode_lbl.text = m_str

	# Плашки примет с жёлтым маркером и наведением на портрет
	_hovered_clue_key = ""
	_pinned_clue_key = ""
	_clue_badges.clear()
	if _clues_flow != null:
		for ch: Node in _clues_flow.get_children():
			ch.queue_free()

		var coat_name: String = String(t.get("coat_name", "пиджак"))
		var hat_name: String = String(t.get("hat_name", "шляпа"))
		var acc_key: String = String(t.get("accessory", "glasses"))
		var acc_name: String = String(t.get("acc_name", "аксессуар"))

		var clues: Array[Dictionary] = [
			{"key": "coat", "pre": "", "kw": coat_name, "suf": ""},
			{"key": "hat", "pre": "", "kw": hat_name, "suf": ""},
			{"key": acc_key, "pre": "", "kw": acc_name, "suf": ""},
		]
		for cl: Dictionary in clues:
			var badge := UiWidgets.TraitMarkerBadge.new()
			badge.anchor_key = String(cl["key"])
			badge.prefix_text = String(cl["pre"])
			badge.keyword_text = String(cl["kw"])
			badge.suffix_text = String(cl["suf"])
			badge.body_font = _mono_font
			badge.font_size = 15
			badge.refresh_width()
			badge.hovered_changed.connect(func(key: String, active: bool) -> void:
				_hovered_clue_key = key if active else ""
			)
			badge.pinned_toggled.connect(func(key: String) -> void:
				_pinned_clue_key = "" if _pinned_clue_key == key else key
				for b: UiWidgets.TraitMarkerBadge in _clue_badges:
					b.set_pinned(b.anchor_key == _pinned_clue_key)
			)
			_clues_flow.add_child(badge)
			_clue_badges.append(badge)

	# Блок ПРИВЫЧКА
	if _habit_icon_wrap != null and _habit_rich != null:
		for ch: Node in _habit_icon_wrap.get_children():
			ch.queue_free()
		var hid: String = String(t.get("habit_id", "umbrella"))
		var umb_col: Color = t.get("umbrella_color", Color.html("#8E34BA")) as Color
		_habit_icon_wrap.add_child(UiWidgets.SmallVectorIcon.new(hid, 42.0, umb_col))

		var htext: String = String(t.get("habit_text", ""))
		if hid == "umbrella":
			var prep: String = String(t.get("umbrella_color_prep", "цветным"))
			htext = htext.replace(prep, "[color=#FFCF1F]%s[/color]" % prep)
		elif hid == "checks_phone":
			htext = htext.replace("телефон", "[color=#FFCF1F]телефон[/color]")
		elif hid == "waves_hands":
			htext = htext.replace("размахивает руками", "[color=#FFCF1F]размахивает руками[/color]")
		elif hid == "dances":
			htext = htext.replace("Пританцовывает", "[color=#FFCF1F]Пританцовывает[/color]")
		elif hid == "spins_hat":
			htext = htext.replace("подпрыгивает", "[color=#FFCF1F]подпрыгивает[/color]")
		_habit_rich.text = htext

	# Особенности снайпера (без точек, без описаний, без строки патронов/времени)
	if _sniper_traits_grid != null:
		for ch: Node in _sniper_traits_grid.get_children():
			ch.queue_free()
		var any_trait: bool = false
		for id: String in GS.TRAIT_ORDER:
			if bool(gs.call("has_trait", id)):
				any_trait = true
				var def: Dictionary = GS.TRAIT_DEFS[id]
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				row.add_child(UiWidgets.SmallVectorIcon.new(id, 26.0))
				var lbl := Label.new()
				lbl.text = String(def["title"])
				if _mono_font != null:
					lbl.add_theme_font_override("font", _mono_font)
				lbl.add_theme_font_size_override("font_size", 15)
				lbl.add_theme_color_override("font_color", Color.html("#2A2018"))
				row.add_child(lbl)
				_sniper_traits_grid.add_child(row)
		if not any_trait:
			var clean := Label.new()
			clean.text = "Здоров как бык"
			if _mono_font != null:
				clean.add_theme_font_override("font", _mono_font)
			clean.add_theme_font_size_override("font_size", 15)
			clean.add_theme_color_override("font_color", Color.html("#3E3324"))
			_sniper_traits_grid.add_child(clean)


func refresh_target_reminder() -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	var t: Dictionary = gs.get("current_target") as Dictionary
	var target_name: String = String(t.get("name", "Цель"))
	var coat_name: String = String(t.get("coat_name", ""))
	var hat_name: String = String(t.get("hat_name", ""))
	var habit_text: String = String(t.get("habit_text", ""))
	_reminder_lbl.text = "ЦЕЛЬ: %s\n%s, %s — %s" % [target_name, coat_name, hat_name, habit_text]


func _refresh_playing_static() -> void:
	refresh_target_reminder()
	_toast_panel.visible = false
	_toast_timer = 0.0


func _refresh_success_screen() -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	var t: Dictionary = gs.get("current_target") as Dictionary
	var target_name: String = String(t.get("name", "Цель"))
	_success_target_lbl.text = "Ликвидирован: %s" % target_name
	_success_bounty_lbl.text = "+$%d" % int(gs.get("last_bounty_won"))
	_success_total_lbl.text = "На счету: $%d  |  Устранено целей: %d" % [int(gs.get("money")), int(gs.get("targets_killed"))]


func _refresh_gameover_screen() -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	match int(gs.get("fail_reason")):
		GS.FailReason.NO_AMMO:
			_go_title_lbl.text = "ПАТРОНЫ КОНЧИЛИСЬ!"
			_go_sub_lbl.text = "Все пять пуль ушли в воздух, голубей и невинных зевак. Цель помахала ручкой и скрылась!"
		GS.FailReason.TIME_UP:
			_go_title_lbl.text = "ВРЕМЯ ВЫШЛО!"
			_go_sub_lbl.text = "Пока ты моргал, отгонял насекомых и болтал по телефону, контракт сгорел."
		GS.FailReason.HEART_ATTACK:
			_go_title_lbl.text = "ИНФАРКТ МИОКАРДА!"
			_go_sub_lbl.text = "Наш снайпер-трус перенервничал и не выдержал!"
		GS.FailReason.THROMBUS:
			_go_title_lbl.text = "ОТОРВАЛСЯ ТРОМБ!"
			_go_sub_lbl.text = "Внезапный тромб решил исход охоты раньше снайпера. Медицина бессильна."
		GS.FailReason.HELICOPTER:
			_go_title_lbl.text = "ВЕРТОЛЕТ ВРЕЗАЛСЯ В ОСОБНЯК!"
			_go_sub_lbl.text = "Всё взорвалось: особняк, гости, бокалы. За 10 секунд задание закончить не успели."
		_:
			_go_title_lbl.text = "КОНТРАКТ ПРОВАЛЕН!"
			_go_sub_lbl.text = "Что-то пошло не по плану."

	_go_stats_lbl.text = "Заработано: $%d   |   Целей: %d   |   Выстрелов: %d   |   По мирным: %d" % [
		int(gs.get("money")),
		int(gs.get("targets_killed")),
		int(gs.get("shots_fired")),
		int(gs.get("civilians_hit")),
	]


func update_hud(
	delta: float,
	event_state: Dictionary,
	tracker_cooldown: float,
	breath_stamina: float = 1.0,
	holding_breath: bool = false
) -> void:
	_hud_time += delta

	if _screen_wanted.visible and is_instance_valid(_portrait_npc):
		_portrait_npc.call("update_portrait_idle", delta, _portrait_look_norm)
		if _portrait_overlay != null and _portrait_cam != null and _portrait_vp != null:
			var active_key: String = _hovered_clue_key if not _hovered_clue_key.is_empty() else _pinned_clue_key
			_portrait_overlay.show_highlight = not active_key.is_empty()
			if _portrait_overlay.show_highlight:
				var world_p: Vector3 = _portrait_npc.call("get_trait_anchor_world", active_key) as Vector3
				var vp_pos: Vector2 = _portrait_cam.unproject_position(world_p)
				var vp_sz := Vector2(_portrait_vp.size)
				var box_sz: Vector2 = _portrait_box.size
				if vp_sz.x > 1.0 and vp_sz.y > 1.0:
					_portrait_overlay.highlight_pos = Vector2(
						vp_pos.x * (box_sz.x / vp_sz.x),
						vp_pos.y * (box_sz.y / vp_sz.y)
					)
				_portrait_overlay.highlight_radius = 44.0 if active_key == "coat" else (48.0 if active_key == "umbrella" else 34.0)

	if _screen_success.visible and _confetti != null:
		_confetti.call("step", delta)

	if not _screen_playing.visible:
		return

	var gs: Node = _gs()
	if gs == null:
		return

	var secs_total: int = maxi(0, int(ceilf(float(gs.get("time_left")))))
	var mins: int = int(floorf(float(secs_total) / 60.0))
	var secs: int = secs_total % 60
	_timer_lbl.text = "%02d:%02d" % [mins, secs]
	_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28) if secs_total <= 30 else Color(0.96, 0.96, 0.96))
	_money_lbl.text = "$%d" % int(gs.get("money"))
	_targets_lbl.text = "Цели: %d" % int(gs.get("targets_killed"))
	var pills_left: int = int(gs.get("pills"))
	_pill_lbl.text = "[Q] Таблетка: %d" % pills_left
	_pill_lbl.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0) if pills_left > 0 else Color(0.45, 0.48, 0.54))

	var ammo_left: int = int(gs.get("ammo"))
	for i in range(_bullet_bars.size()):
		var active_bullet: bool = i < ammo_left
		_bullet_bars[i].color = Color(0.94, 0.76, 0.26) if active_bullet else Color(0.24, 0.25, 0.28, 0.55)

	var cd: int = maxi(0, int(ceilf(tracker_cooldown)))
	_tracker_lbl.text = "Трекер обновится через: %02dс" % cd if cd > 0 else "Трекер: СКАНИРОВАНИЕ..."

	# Пульс / Паника
	var p: float = clampf(float(gs.get("panic")), 0.0, 1.0)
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

	# Задержка дыхания [Space]
	var b_w: float = maxf(_breath_bg.size.x, _breath_bg.custom_minimum_size.x)
	_breath_fill.size.x = b_w * clampf(breath_stamina, 0.0, 1.0)
	_breath_lbl.text = "ДЫХАНИЕ [Space]: ЗАДЕРЖАНО" if holding_breath else "ДЫХАНИЕ [Space]"
	_breath_fill.color = Color(0.96, 0.86, 0.34) if holding_breath else Color(0.42, 0.78, 0.96)

	# Тост
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
		elif _toast_timer < 0.5:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.5, 0.0, 1.0)
		else:
			_toast_panel.modulate.a = 1.0

	# Крупный баннер событий сверху
	if _event_banner != null and _event_banner_timer > 0.0:
		_event_banner_timer -= delta
		if _event_banner_timer <= 0.0:
			_event_banner.visible = false
		elif _event_banner_timer < 0.4:
			_event_banner.modulate.a = clampf(_event_banner_timer / 0.4, 0.0, 1.0)

	# Оверлеи событий
	var capillaries_val: float = clampf(float(event_state.get("capillaries", 0.0)), 0.0, 1.0)
	var blood_red_val: float = clampf(float(event_state.get("blood_red", 0.0)), 0.0, 1.0)
	var sweat_val: float = clampf(float(event_state.get("sweat", 0.0)), 0.0, 1.0)
	var darkness_val: float = clampf(float(event_state.get("darkness", 0.0)), 0.0, 1.0)
	var smoke_val: float = clampf(float(event_state.get("smoke", 0.0)), 0.0, 1.0)
	var blur_val: float = clampf(float(event_state.get("eye_blur", 0.0)), 0.0, 1.0)
	var conj_val: float = clampf(float(event_state.get("conjunctivitis", 0.0)), 0.0, 1.0)
	var blink_val: float = clampf(float(event_state.get("blink_alpha", 0.0)), 0.0, 1.0)

	_capillaries_rect.modulate.a = capillaries_val
	_sweat_rect.modulate.a = sweat_val
	_blink_rect.color.a = blink_val

	_smoke_rect_a.modulate.a = smoke_val * 0.85
	_smoke_rect_b.modulate.a = smoke_val * 0.65
	_smoke_rect_a.position = Vector2(sin(_hud_time * 0.55) * 48.0, cos(_hud_time * 0.42) * 24.0)
	_smoke_rect_b.position = Vector2(cos(_hud_time * 0.48) * -54.0, sin(_hud_time * 0.37) * 28.0)

	_eye_haze.call("set_state", blur_val, conj_val, _hud_time)
	_vignette_draw.call("set_state", darkness_val, p, blood_red_val, _hud_time)
	_scope_draw.call("set_state", p, _hud_time)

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

	# Плашка случайной клавиши [W/A/S/D/E/R/F]
	var prompt_text: String = String(event_state.get("prompt", ""))
	if prompt_text != "":
		_action_badge.visible = true
		_action_lbl.text = prompt_text
	else:
		_action_badge.visible = false


func trigger_confetti() -> void:
	if _confetti != null:
		_confetti.call("spawn", _root.size)


func show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = 2.8
