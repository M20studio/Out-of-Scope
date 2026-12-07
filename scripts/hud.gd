extends CanvasLayer
## Логика HUD и экранов меню (вся иерархия UI-нод физически находится в scenes/hud.tscn).

const GS = preload("res://scripts/game_state.gd")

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
@onready var _play_btn: Button = $HudRoot/MenuScreen/LeftCard/MenuMargin/MenuVBox/PlayButton
@onready var _quit_btn: Button = $HudRoot/MenuScreen/LeftCard/MenuMargin/MenuVBox/QuitButton

# Режим
@onready var _random_btn: Button = $HudRoot/ModeSelectScreen/CenterBox/Card/Margin/VBox/HBox/RandomButton
@onready var _sandbox_btn: Button = $HudRoot/ModeSelectScreen/CenterBox/Card/Margin/VBox/HBox/SandboxButton
@onready var _mode_back_btn: Button = $HudRoot/ModeSelectScreen/CenterBox/Card/Margin/VBox/BackButton

# Песочница
@onready var _trait_list: VBoxContainer = $HudRoot/SandboxScreen/CenterBox/Card/Margin/VBox/TraitList
@onready var _sb_back_btn: Button = $HudRoot/SandboxScreen/CenterBox/Card/Margin/VBox/BtnRow/BackButton
@onready var _sb_roll_btn: Button = $HudRoot/SandboxScreen/CenterBox/Card/Margin/VBox/BtnRow/RollButton
@onready var _sb_next_btn: Button = $HudRoot/SandboxScreen/CenterBox/Card/Margin/VBox/BtnRow/NextButton

# Досье
@onready var _portrait_npc: Node3D = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/LeftCol/PortraitFrame/SubViewportContainer/PortraitViewport/NpcHolder/NpcModel
@onready var _wanted_name_lbl: Label = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/LeftCol/TargetName
@onready var _wanted_bounty_lbl: Label = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/LeftCol/TargetBounty
@onready var _wanted_details_lbl: Label = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/LeftCol/TargetDetails
@onready var _wanted_traits_lbl: Label = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/RightCol/TraitsLabel
@onready var _start_hunt_btn: Button = $HudRoot/WantedScreen/CenterBox/DossierCard/Margin/MainHBox/RightCol/StartHuntButton

# Боевой HUD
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


func _gs() -> Node:
	return get_node_or_null("/root/GameState")


func _ready() -> void:
	_play_btn.pressed.connect(func() -> void: play_clicked.emit())
	_quit_btn.pressed.connect(func() -> void: quit_clicked.emit())

	_random_btn.pressed.connect(func() -> void: mode_selected.emit(GS.Mode.RANDOM))
	_sandbox_btn.pressed.connect(func() -> void: mode_selected.emit(GS.Mode.SANDBOX))
	_mode_back_btn.pressed.connect(func() -> void: back_to_menu_clicked.emit())

	_sb_back_btn.pressed.connect(func() -> void: play_clicked.emit())
	_sb_roll_btn.pressed.connect(func() -> void:
		var gs: Node = _gs()
		if gs != null:
			gs.call("roll_random_traits")
		_sync_sandbox_checks()
	)
	_sb_next_btn.pressed.connect(func() -> void: start_hunt_clicked.emit())

	_start_hunt_btn.pressed.connect(func() -> void: start_hunt_clicked.emit())
	_next_target_btn.pressed.connect(func() -> void: next_target_clicked.emit())
	_retry_btn.pressed.connect(func() -> void: retry_clicked.emit())
	_menu_btn.pressed.connect(func() -> void: back_to_menu_clicked.emit())

	# Привязка предсобранных строк черт песочницы из hud.tscn
	for row_panel: Node in _trait_list.get_children():
		var trait_id: String = row_panel.name.replace("TraitRow_", "")
		var cb: CheckBox = row_panel.get_node_or_null("Margin/Row/CheckBox") as CheckBox
		if cb != null:
			_trait_checks[trait_id] = cb
			var captured_id: String = trait_id
			cb.toggled.connect(func(pressed: bool) -> void:
				var gs: Node = _gs()
				if gs != null:
					gs.call("set_trait", captured_id, pressed)
			)

	# Привязка 5 патронов из hud.tscn
	_bullet_bars.clear()
	for bcol: Node in _ammo_hbox.get_children():
		var casing: ColorRect = bcol.get_node_or_null("Casing") as ColorRect
		if casing != null:
			_bullet_bars.append(casing)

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
	_event_banner.add_theme_font_size_override("font_size", 42)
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


func show_screen(s: int) -> void:
	_screen_menu.visible = (s == GS.Screen.MENU)
	_screen_mode.visible = (s == GS.Screen.MODE_SELECT)
	_screen_sandbox.visible = (s == GS.Screen.SANDBOX_SETUP)
	_screen_wanted.visible = (s == GS.Screen.WANTED)
	_screen_playing.visible = (s == GS.Screen.PLAYING)
	_screen_success.visible = (s == GS.Screen.SUCCESS)
	_screen_gameover.visible = (s == GS.Screen.GAME_OVER)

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


func _sync_sandbox_checks() -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	for trait_id: Variant in _trait_checks.keys():
		var cb: CheckBox = _trait_checks[trait_id] as CheckBox
		if cb != null:
			cb.set_pressed_no_signal(bool(gs.call("has_trait", String(trait_id))))


func _refresh_wanted_poster() -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	var t: Dictionary = gs.get("current_target") as Dictionary
	if _portrait_npc != null:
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
	for id: String in GS.TRAIT_ORDER:
		if bool(gs.call("has_trait", id)):
			var def: Dictionary = GS.TRAIT_DEFS[id]
			lines.append("• %s — %s" % [String(def["title"]), String(def["desc"])])
	if lines.is_empty():
		lines.append("• Без усложнений (чистая стрельба).")
	lines.append("")
	lines.append("Патроны: 5  |  Время: 05:00  |  Таблетка [Q]: 1 шт.")
	lines.append("Задержать дыхание: [Space]  |  События: случайная [W/A/S/D/E/R/F]")
	_wanted_traits_lbl.text = "\n".join(lines)


func _refresh_playing_static() -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	var t: Dictionary = gs.get("current_target") as Dictionary
	var target_name: String = String(t.get("name", "Цель"))
	var coat_name: String = String(t.get("coat_name", ""))
	var hat_name: String = String(t.get("hat_name", ""))
	var habit_text: String = String(t.get("habit_text", ""))
	_reminder_lbl.text = "ЦЕЛЬ: %s\n%s, %s — %s" % [target_name, coat_name, hat_name, habit_text]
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
		_portrait_npc.rotation.y = 0.25 + sin(_hud_time * 1.1) * 0.35
		_portrait_npc.call("update_animation", delta, false)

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
	var bpm: int = int(gs.call("get_pulse_bpm"))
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
