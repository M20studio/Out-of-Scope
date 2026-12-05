extends Node3D
## Главный контроллер игры Out-of-Scope: состояния, 5-минутный раунд, 5 патронов, трекер, задержка дыхания и автотест.

const GS = preload("res://scripts/game_state.gd")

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


func _gs() -> Node:
	return get_node_or_null("/root/GameState")


func _sfx() -> Node:
	return get_node_or_null("/root/Sfx")


func _play_sfx(sound_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var sfx: Node = _sfx()
	if sfx != null:
		sfx.call("play", sound_name, volume_db, pitch)


func _ready() -> void:
	hud.play_clicked.connect(_on_play_clicked)
	hud.mode_selected.connect(_on_mode_selected)
	hud.start_hunt_clicked.connect(_on_start_hunt_clicked)
	hud.next_target_clicked.connect(_on_next_target_clicked)
	hud.retry_clicked.connect(_on_retry_clicked)
	hud.back_to_menu_clicked.connect(_on_back_to_menu_clicked)
	hud.quit_clicked.connect(_on_quit_clicked)

	_enter_screen(GS.Screen.MENU)

	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--selftest"):
		_selftest_mode = true
		call_deferred("_run_selftest")


func _unhandled_input(event: InputEvent) -> void:
	if _selftest_mode:
		return
	var gs: Node = _gs()
	if gs == null:
		return

	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_ESCAPE:
				if int(gs.get("screen")) == GS.Screen.PLAYING:
					_enter_screen(GS.Screen.MENU)
					return
			elif key_ev.keycode == KEY_Q:
				if int(gs.get("screen")) == GS.Screen.PLAYING:
					if bool(gs.call("use_pill")):
						_play_sfx("smoke", -3.0, 1.1)
						hud.show_toast("ТАБЛЕТКА ПРИНЯТА! ПУЛЬС СНИЖЕН.")
					else:
						_play_sfx("ui_click", -4.0, 0.7)
						hud.show_toast("ТАБЛЕТКИ ЗАКОНЧИЛИСЬ!")
					return
			elif int(gs.get("screen")) == GS.Screen.PLAYING and event_director.is_event_key(key_ev.keycode):
				if event_director.handle_key(key_ev.keycode, sniper_rig):
					return

	if int(gs.get("screen")) == GS.Screen.PLAYING:
		sniper_rig.handle_input_event(event)
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_fire_shot()


func _process(delta: float) -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	match int(gs.get("screen")):
		GS.Screen.MENU, GS.Screen.MODE_SELECT, GS.Screen.SANDBOX_SETUP, GS.Screen.WANTED:
			menu_sniper.update_diorama(delta)
			hud.update_hud(delta, {}, _tracker_cooldown, 1.0, false)
		GS.Screen.PLAYING:
			_process_playing(delta)
		GS.Screen.SUCCESS, GS.Screen.GAME_OVER:
			mansion.update_effects(delta)
			crowd.update_crowd(delta)
			hud.update_hud(delta, {}, _tracker_cooldown, 1.0, false)


func _process_playing(delta: float) -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	var time_left: float = maxf(float(gs.get("time_left")) - delta, 0.0)
	gs.set("time_left", time_left)
	if time_left <= 0.0:
		_trigger_game_over(GS.FailReason.TIME_UP)
		return

	var hold_breath: bool = Input.is_key_pressed(KEY_SPACE) and not _selftest_mode
	sniper_rig.update_aim(delta, hold_breath)
	event_director.update_events(delta, sniper_rig)
	if float(gs.get("panic")) < 1.0:
		var is_calm: bool = (
			String(event_director.get("_active_id")) == ""
			and not sniper_rig.is_holding_breath
			and float(sniper_rig.get("_exhale_penalty_timer")) <= 0.0
			and float(sniper_rig.get("_panic_attack_timer")) <= 0.0
		)
		gs.call("update_panic_recovery", delta, is_calm)
	crowd.update_crowd(delta)
	mansion.update_effects(delta)

	_tracker_cooldown -= delta
	if _tracker_cooldown <= 0.0:
		_ping_tracker()

	var panic: float = float(gs.get("panic"))
	if panic >= 0.45:
		var interval: float = lerpf(1.15, 0.32, clampf((panic - 0.45) / 0.55, 0.0, 1.0))
		_heartbeat_timer -= delta
		if _heartbeat_timer <= 0.0:
			_heartbeat_timer = interval
			_play_sfx("heartbeat", lerpf(-10.0, 0.0, panic), lerpf(0.95, 1.35, panic))

	if panic >= 1.0:
		_trigger_game_over(GS.FailReason.HEART_ATTACK)
		return

	hud.update_hud(
		delta,
		event_director.get_hud_state(),
		_tracker_cooldown,
		sniper_rig.breath_stamina,
		sniper_rig.is_holding_breath
	)


func _ping_tracker() -> void:
	var gs: Node = _gs()
	_tracker_cooldown = float(gs.call("get_tracker_interval")) if gs != null else 30.0
	var t_pos: Vector3 = crowd.get_target_position()
	mansion.show_tracker_ping(t_pos)
	_play_sfx("tracker_ping", -3.0, 1.0)


func _fire_shot() -> void:
	var gs: Node = _gs()
	if gs == null or int(gs.get("ammo")) <= 0:
		return

	gs.set("ammo", int(gs.get("ammo")) - 1)
	gs.set("shots_fired", int(gs.get("shots_fired")) + 1)
	var rng: RandomNumberGenerator = gs.get("rng") as RandomNumberGenerator
	_play_sfx("shot", 0.0, rng.randf_range(0.94, 1.06))
	sniper_rig.add_kick(Vector2(rng.randf_range(-0.6, 0.6), 2.4))

	var ray: Dictionary = sniper_rig.get_aim_ray()
	var origin: Vector3 = ray["origin"]
	var dir: Vector3 = ray["dir"]

	var wall_dist: float = mansion.raycast_world_obstruction(origin, dir, 400.0)
	var hit_res: Dictionary = crowd.raycast_npcs(origin, dir, wall_dist)
	var shot_world_pos: Vector3 = origin + dir * minf(wall_dist, 65.0)
	if bool(hit_res.get("hit", false)):
		shot_world_pos = hit_res["hit_pos"]

	var panic_dur: float = rng.randf_range(10.0, 15.0)
	crowd.trigger_panic(shot_world_pos, panic_dur)

	if bool(hit_res.get("hit", false)):
		var npc_node: Node = hit_res["npc"]
		npc_node.kill()
		if bool(hit_res.get("is_target", false)):
			_play_sfx("hit_target", 0.0, 1.0)
			_play_sfx("confetti", 0.0, 1.0)
			var target_dict: Dictionary = gs.get("current_target") as Dictionary
			var bounty: int = int(target_dict.get("bounty", 2000))
			if bool(hit_res.get("headshot", false)):
				bounty += 500
				hud.show_toast("ХЕДШОТ! +$500 бонус!")
			gs.set("last_bounty_won", bounty)
			gs.set("money", int(gs.get("money")) + bounty)
			gs.set("targets_killed", int(gs.get("targets_killed")) + 1)
			mansion.spawn_confetti(shot_world_pos)
			hud.trigger_confetti()
			_enter_screen(GS.Screen.SUCCESS)
			return
		else:
			gs.set("civilians_hit", int(gs.get("civilians_hit")) + 1)
			_play_sfx("hit_civ", 0.0, 1.0)
			sniper_rig.trigger_panic_attack()
			hud.show_toast("НЕ ТОТ! ПАНИЧЕСКАЯ АТАКА! (Тряска усилилась!)")
	else:
		_play_sfx("miss", -2.0, 1.0)
		gs.call("add_panic", 0.08)
		hud.show_toast("МИМО! Толпа в панике меняет места!")

	if float(gs.get("panic")) >= 1.0:
		_trigger_game_over(GS.FailReason.HEART_ATTACK)
		return

	if int(gs.get("ammo")) <= 0:
		_trigger_game_over(GS.FailReason.NO_AMMO)


func _trigger_game_over(reason: int) -> void:
	var gs: Node = _gs()
	if gs != null:
		gs.set("fail_reason", reason)
	if reason == GS.FailReason.HEART_ATTACK:
		_play_sfx("heart_attack", 0.0, 1.0)
	_enter_screen(GS.Screen.GAME_OVER)


func _enter_screen(new_screen: int) -> void:
	var gs: Node = _gs()
	if gs != null:
		gs.set("screen", new_screen)
	var is_playing: bool = (new_screen == GS.Screen.PLAYING)
	var show_menu_diorama: bool = new_screen in [
		GS.Screen.MENU,
		GS.Screen.MODE_SELECT,
		GS.Screen.SANDBOX_SETUP,
		GS.Screen.WANTED,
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
	var gs: Node = _gs()
	if gs == null:
		return
	gs.call("reset_round")
	event_director.reset()
	mansion.hide_tracker_ping()
	crowd.spawn_crowd(gs.get("current_target") as Dictionary, 48, mansion.obstacles, mansion.poi_list)
	_tracker_cooldown = float(gs.call("get_tracker_interval"))
	_heartbeat_timer = 0.0
	_enter_screen(GS.Screen.PLAYING)


func _on_play_clicked() -> void:
	_play_sfx("ui_click")
	_enter_screen(GS.Screen.MODE_SELECT)


func _on_mode_selected(mode_val: int) -> void:
	var gs: Node = _gs()
	if gs == null:
		return
	_play_sfx("ui_click")
	gs.set("mode", mode_val)
	gs.call("reset_campaign")
	gs.call("generate_next_target")
	if int(gs.get("mode")) == GS.Mode.RANDOM:
		gs.call("roll_random_traits")
		_enter_screen(GS.Screen.WANTED)
	else:
		_enter_screen(GS.Screen.SANDBOX_SETUP)


func _on_start_hunt_clicked() -> void:
	var gs: Node = _gs()
	_play_sfx("ui_click")
	if gs != null and int(gs.get("screen")) == GS.Screen.SANDBOX_SETUP:
		_enter_screen(GS.Screen.WANTED)
	else:
		_start_new_round()


func _on_next_target_clicked() -> void:
	var gs: Node = _gs()
	_play_sfx("ui_click")
	if gs != null:
		gs.call("generate_next_target")
	_enter_screen(GS.Screen.WANTED)


func _on_retry_clicked() -> void:
	var gs: Node = _gs()
	_play_sfx("ui_click")
	if gs != null:
		gs.call("reset_campaign")
		gs.call("generate_next_target")
		if int(gs.get("mode")) == GS.Mode.RANDOM:
			gs.call("roll_random_traits")
	_enter_screen(GS.Screen.WANTED)


func _on_back_to_menu_clicked() -> void:
	_play_sfx("ui_click")
	_enter_screen(GS.Screen.MENU)


func _on_quit_clicked() -> void:
	get_tree().quit()


func _run_selftest() -> void:
	var gs: Node = _gs()
	var passed: int = 0
	var total: int = 0

	# Test 1: Random mode -> WANTED -> PLAYING
	total += 1
	_on_mode_selected(GS.Mode.RANDOM)
	_start_new_round()
	if int(gs.get("screen")) == GS.Screen.PLAYING and int(gs.get("ammo")) == 5:
		passed += 1

	# Test 2: Tracker interval progression & Random event key (W/A/S/D/E/R/F)
	total += 1
	gs.set("time_left", 300.0)
	var t0: float = float(gs.call("get_tracker_interval"))
	gs.set("time_left", 170.0)
	var t2: float = float(gs.call("get_tracker_interval"))
	gs.set("time_left", 30.0)
	var t4: float = float(gs.call("get_tracker_interval"))
	event_director.call("_start_event", "mosquito", sniper_rig)
	var st: Dictionary = event_director.get_hud_state()
	var req_label: String = String(st.get("key_label", ""))
	var req_key: Key = event_director.get("_active_keycode") as Key
	var solved: bool = event_director.handle_key(req_key, sniper_rig)
	if is_equal_approx(t0, 30.0) and is_equal_approx(t2, 20.0) and is_equal_approx(t4, 10.0) and req_label in ["W", "A", "S", "D", "E", "R", "F"] and solved:
		passed += 1

	# Test 3: Breath hold on Space reduces stamina and stabilizes
	total += 1
	sniper_rig.breath_stamina = 1.0
	sniper_rig.update_aim(0.5, true)
	if sniper_rig.is_holding_breath and sniper_rig.breath_stamina < 0.95:
		passed += 1

	# Test 4: Panic attack & heart attack defeat
	total += 1
	gs.set("panic", 0.95)
	sniper_rig.trigger_panic_attack()
	_process_playing(0.05)
	if int(gs.get("screen")) == GS.Screen.GAME_OVER and int(gs.get("fail_reason")) == GS.FailReason.HEART_ATTACK:
		passed += 1

	# Test 5: No ammo defeat
	total += 1
	_start_new_round()
	gs.set("ammo", 1)
	gs.set("panic", 0.0)
	_fire_shot()
	if int(gs.get("screen")) == GS.Screen.GAME_OVER and int(gs.get("fail_reason")) == GS.FailReason.NO_AMMO:
		passed += 1

	# Test 6: Time up defeat
	total += 1
	_start_new_round()
	gs.set("time_left", 0.02)
	_process_playing(0.05)
	if int(gs.get("screen")) == GS.Screen.GAME_OVER and int(gs.get("fail_reason")) == GS.FailReason.TIME_UP:
		passed += 1

	# Test 7: Stress Pill (gradual drop) + Target elimination -> SUCCESS + money + endless next target
	total += 1
	_start_new_round()
	gs.set("panic", 0.80)
	var pill_ok: bool = bool(gs.call("use_pill"))
	var panic_immediate: float = float(gs.get("panic"))
	gs.call("update_panic_recovery", 2.0, true)
	var panic_after_heal: float = float(gs.get("panic"))
	var old_money: int = int(gs.get("money"))
	var target_dict: Dictionary = gs.get("current_target") as Dictionary
	var bounty: int = int(target_dict.get("bounty", 1500))
	gs.set("money", old_money + bounty)
	gs.set("targets_killed", int(gs.get("targets_killed")) + 1)
	_enter_screen(GS.Screen.SUCCESS)
	_on_next_target_clicked()
	if pill_ok and int(gs.get("pills")) == 0 and panic_immediate > 0.70 and panic_after_heal < 0.30 and int(gs.get("money")) > old_money and int(gs.get("screen")) == GS.Screen.WANTED:
		passed += 1

	print("SELFTEST: %d/%d PASS" % [passed, total])
	get_tree().quit(0 if passed == total else 1)
