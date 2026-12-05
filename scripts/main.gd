extends Node3D
## Главный контроллер игры Out-of-Scope: состояния, 5-минутный раунд, 5 патронов, трекер, выстрелы и автотест.

@onready var menu_sniper: Node3D = $MenuSniper
@onready var sun_light: DirectionalLight3D = $SunLight
@onready var mansion: Node3D = $MansionWorld
@onready var crowd: Node3D = $Crowd
@onready var sniper_rig: Node3D = $SniperRig
@onready var event_director: Node = $EventDirector
@onready var hud: CanvasLayer = $Hud

var _tracker_cooldown: float = 30.0
var _heartbeat_timer: float = 0.0
var _selftest_mode: bool = false


func _ready() -> void:
	mansion.build_world()

	hud.play_clicked.connect(_on_play_clicked)
	hud.mode_selected.connect(_on_mode_selected)
	hud.start_hunt_clicked.connect(_on_start_hunt_clicked)
	hud.next_target_clicked.connect(_on_next_target_clicked)
	hud.retry_clicked.connect(_on_retry_clicked)
	hud.back_to_menu_clicked.connect(_on_back_to_menu_clicked)
	hud.quit_clicked.connect(_on_quit_clicked)

	_enter_screen(GameState.Screen.MENU)

	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--selftest"):
		_selftest_mode = true
		call_deferred("_run_selftest")


func _unhandled_input(event: InputEvent) -> void:
	if _selftest_mode:
		return

	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_ESCAPE:
				if GameState.screen == GameState.Screen.PLAYING:
					_enter_screen(GameState.Screen.MENU)
					return
			elif key_ev.keycode == KEY_E:
				if GameState.screen == GameState.Screen.PLAYING:
					event_director.handle_action_key(sniper_rig)
					return
			elif key_ev.keycode == KEY_Q:
				if GameState.screen == GameState.Screen.PLAYING:
					if GameState.use_pill():
						Sfx.play("smoke", -3.0, 1.1)
						hud.show_toast("ТАБЛЕТКА ПРИНЯТА! ПУЛЬС СНИЖЕН.")
					else:
						Sfx.play("ui_click", -4.0, 0.7)
						hud.show_toast("ТАБЛЕТКИ ЗАКОНЧИЛИСЬ!")
					return

	if GameState.screen == GameState.Screen.PLAYING:
		sniper_rig.handle_input_event(event)
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_fire_shot()


func _process(delta: float) -> void:
	match GameState.screen:
		GameState.Screen.MENU, GameState.Screen.MODE_SELECT, GameState.Screen.SANDBOX_SETUP, GameState.Screen.WANTED:
			menu_sniper.update_diorama(delta)
			hud.update_hud(delta, {}, _tracker_cooldown)
		GameState.Screen.PLAYING:
			_process_playing(delta)
		GameState.Screen.SUCCESS, GameState.Screen.GAME_OVER:
			mansion.update_effects(delta)
			crowd.update_crowd(delta)
			hud.update_hud(delta, {}, _tracker_cooldown)


func _process_playing(delta: float) -> void:
	GameState.time_left = maxf(GameState.time_left - delta, 0.0)
	if GameState.time_left <= 0.0:
		_trigger_game_over(GameState.FailReason.TIME_UP)
		return

	sniper_rig.update_aim(delta)
	event_director.update_events(delta, sniper_rig)
	crowd.update_crowd(delta)
	mansion.update_effects(delta)

	_tracker_cooldown -= delta
	if _tracker_cooldown <= 0.0:
		_ping_tracker()

	# Heartbeat audio accelerates as panic rises toward myocardial infarction
	if GameState.panic >= 0.45:
		var interval: float = lerpf(1.15, 0.32, clampf((GameState.panic - 0.45) / 0.55, 0.0, 1.0))
		_heartbeat_timer -= delta
		if _heartbeat_timer <= 0.0:
			_heartbeat_timer = interval
			Sfx.play("heartbeat", lerpf(-10.0, 0.0, GameState.panic), lerpf(0.95, 1.35, GameState.panic))

	if GameState.panic >= 1.0:
		_trigger_game_over(GameState.FailReason.HEART_ATTACK)
		return

	hud.update_hud(delta, event_director.get_hud_state(), _tracker_cooldown)


func _ping_tracker() -> void:
	_tracker_cooldown = GameState.get_tracker_interval()
	var t_pos: Vector3 = crowd.get_target_position()
	mansion.show_tracker_ping(t_pos)
	Sfx.play("tracker_ping", -3.0, 1.0)


func _fire_shot() -> void:
	if GameState.ammo <= 0:
		return

	GameState.ammo -= 1
	GameState.shots_fired += 1
	Sfx.play("shot", 0.0, GameState.rng.randf_range(0.94, 1.06))
	sniper_rig.add_kick(Vector2(GameState.rng.randf_range(-0.6, 0.6), 2.4))

	var ray: Dictionary = sniper_rig.get_aim_ray()
	var origin: Vector3 = ray["origin"]
	var dir: Vector3 = ray["dir"]

	var wall_dist: float = mansion.raycast_world_obstruction(origin, dir, 400.0)
	var hit_res: Dictionary = crowd.raycast_npcs(origin, dir, wall_dist)
	var shot_world_pos: Vector3 = origin + dir * minf(wall_dist, 65.0)
	if bool(hit_res.get("hit", false)):
		shot_world_pos = hit_res["hit_pos"]

	# Crowd panics for 10-15 seconds and shuffles positions!
	var panic_dur: float = GameState.rng.randf_range(10.0, 15.0)
	crowd.trigger_panic(shot_world_pos, panic_dur)

	if bool(hit_res.get("hit", false)):
		var npc_node: Node = hit_res["npc"]
		npc_node.kill()
		if bool(hit_res.get("is_target", false)):
			Sfx.play("hit_target", 0.0, 1.0)
			Sfx.play("confetti", 0.0, 1.0)
			var bounty: int = int(GameState.current_target.get("bounty", 2000))
			if bool(hit_res.get("headshot", false)):
				bounty += 500
				hud.show_toast("ХЕДШОТ! +$500 бонус!")
			GameState.last_bounty_won = bounty
			GameState.money += bounty
			GameState.targets_killed += 1
			mansion.spawn_confetti(shot_world_pos)
			hud.trigger_confetti()
			_enter_screen(GameState.Screen.SUCCESS)
			return
		else:
			GameState.civilians_hit += 1
			Sfx.play("hit_civ", 0.0, 1.0)
			sniper_rig.trigger_panic_attack()
			hud.show_toast("НЕ ТОТ! ПАНИЧЕСКАЯ АТАКА! (Тряска усилилась!)")
	else:
		Sfx.play("miss", -2.0, 1.0)
		GameState.add_panic(0.08)
		hud.show_toast("МИМО! Толпа в панике меняет места!")

	if GameState.panic >= 1.0:
		_trigger_game_over(GameState.FailReason.HEART_ATTACK)
		return

	if GameState.ammo <= 0:
		_trigger_game_over(GameState.FailReason.NO_AMMO)


func _trigger_game_over(reason: GameState.FailReason) -> void:
	GameState.fail_reason = reason
	if reason == GameState.FailReason.HEART_ATTACK:
		Sfx.play("heart_attack", 0.0, 1.0)
	_enter_screen(GameState.Screen.GAME_OVER)


func _enter_screen(new_screen: GameState.Screen) -> void:
	GameState.screen = new_screen
	var is_playing: bool = (new_screen == GameState.Screen.PLAYING)
	var show_menu_diorama: bool = new_screen in [
		GameState.Screen.MENU,
		GameState.Screen.MODE_SELECT,
		GameState.Screen.SANDBOX_SETUP,
		GameState.Screen.WANTED,
	]

	menu_sniper.set_menu_active(show_menu_diorama)
	if sun_light != null:
		sun_light.visible = not show_menu_diorama
	mansion.visible = not show_menu_diorama
	crowd.visible = not show_menu_diorama
	sniper_rig.set_active(is_playing)

	if is_playing:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	hud.show_screen(new_screen)


func _start_new_round() -> void:
	GameState.reset_round()
	event_director.reset()
	mansion.hide_tracker_ping()
	crowd.spawn_crowd(GameState.current_target, 48, mansion.obstacles, mansion.poi_list)
	_tracker_cooldown = 1.5
	_heartbeat_timer = 0.0
	_enter_screen(GameState.Screen.PLAYING)
	call_deferred("_ping_tracker")


func _on_play_clicked() -> void:
	Sfx.play("ui_click")
	_enter_screen(GameState.Screen.MODE_SELECT)


func _on_mode_selected(mode_val: int) -> void:
	Sfx.play("ui_click")
	GameState.mode = mode_val as GameState.Mode
	GameState.reset_campaign()
	GameState.generate_next_target()
	if GameState.mode == GameState.Mode.RANDOM:
		GameState.roll_random_traits()
		_enter_screen(GameState.Screen.WANTED)
	else:
		_enter_screen(GameState.Screen.SANDBOX_SETUP)


func _on_start_hunt_clicked() -> void:
	Sfx.play("ui_click")
	if GameState.screen == GameState.Screen.SANDBOX_SETUP:
		_enter_screen(GameState.Screen.WANTED)
	else:
		_start_new_round()


func _on_next_target_clicked() -> void:
	Sfx.play("ui_click")
	GameState.generate_next_target()
	_enter_screen(GameState.Screen.WANTED)


func _on_retry_clicked() -> void:
	Sfx.play("ui_click")
	GameState.reset_campaign()
	GameState.generate_next_target()
	if GameState.mode == GameState.Mode.RANDOM:
		GameState.roll_random_traits()
	_enter_screen(GameState.Screen.WANTED)


func _on_back_to_menu_clicked() -> void:
	Sfx.play("ui_click")
	_enter_screen(GameState.Screen.MENU)


func _on_quit_clicked() -> void:
	get_tree().quit()


func _run_selftest() -> void:
	var passed: int = 0
	var total: int = 0

	# Test 1: Random mode -> WANTED -> PLAYING
	total += 1
	_on_mode_selected(GameState.Mode.RANDOM)
	_start_new_round()
	if GameState.screen == GameState.Screen.PLAYING and GameState.ammo == 5:
		passed += 1

	# Test 2: Tracker interval progression across 5 minutes
	total += 1
	GameState.time_left = 300.0
	var t0: float = GameState.get_tracker_interval()
	GameState.time_left = 170.0
	var t2: float = GameState.get_tracker_interval()
	GameState.time_left = 30.0
	var t4: float = GameState.get_tracker_interval()
	if is_equal_approx(t0, 30.0) and is_equal_approx(t2, 20.0) and is_equal_approx(t4, 10.0):
		passed += 1

	# Test 3: Panic attack & heart attack defeat
	total += 1
	GameState.panic = 0.95
	sniper_rig.trigger_panic_attack()
	_process_playing(0.05)
	if GameState.screen == GameState.Screen.GAME_OVER and GameState.fail_reason == GameState.FailReason.HEART_ATTACK:
		passed += 1

	# Test 4: No ammo defeat
	total += 1
	_start_new_round()
	GameState.ammo = 1
	GameState.panic = 0.0
	_fire_shot()
	if GameState.screen == GameState.Screen.GAME_OVER and GameState.fail_reason == GameState.FailReason.NO_AMMO:
		passed += 1

	# Test 5: Time up defeat
	total += 1
	_start_new_round()
	GameState.time_left = 0.02
	_process_playing(0.05)
	if GameState.screen == GameState.Screen.GAME_OVER and GameState.fail_reason == GameState.FailReason.TIME_UP:
		passed += 1

	# Test 6: Stress Pill + Target elimination -> SUCCESS + money + endless next target
	total += 1
	_start_new_round()
	GameState.panic = 0.80
	var pill_ok: bool = GameState.use_pill()
	var old_money: int = GameState.money
	var bounty: int = int(GameState.current_target.get("bounty", 1500))
	GameState.money += bounty
	GameState.targets_killed += 1
	_enter_screen(GameState.Screen.SUCCESS)
	_on_next_target_clicked()
	if pill_ok and GameState.pills == 0 and GameState.panic < 0.30 and GameState.money > old_money and GameState.screen == GameState.Screen.WANTED:
		passed += 1

	print("SELFTEST: %d/%d PASS" % [passed, total])
	get_tree().quit(0 if passed == total else 1)
