extends Node
## Очередь комедийных фоновых событий снайпера:
## строго одно событие за раз, случайная клавиша из W/A/S/D/E/R/F и мягкий прирост паники.

signal event_started(event_id: String, title: String)

const INSECT_IDS: Array[String] = ["fly", "bee", "mosquito"]
const RANDOM_EVENT_IDS: Array[String] = ["fly", "bee", "mosquito", "call_krusty"]

const ACTION_KEY_POOL: Array[Dictionary] = [
	{"code": KEY_W, "label": "W"},
	{"code": KEY_A, "label": "A"},
	{"code": KEY_S, "label": "S"},
	{"code": KEY_D, "label": "D"},
	{"code": KEY_E, "label": "E"},
	{"code": KEY_R, "label": "R"},
	{"code": KEY_F, "label": "F"},
]

const CALL_VARIANTS: Array[Dictionary] = [
	{
		"caller": "Алло! Это Красти Крабс?",
		"reply": "Нет, это Снайпер!",
	},
	{
		"caller": "Алло, вы оставили утюг?",
		"reply": "Я на задании, перезвоните!",
	},
	{
		"caller": "Оцените курьера от 1 до 5!",
		"reply": "Ноль! У меня прицел дрожит!",
	},
]

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Ссылка на WorldDirector (глобальные события уровня) для мьютекса.
var world_director: Node = null
var _qte_timeout: float = 4.0

var _active_id: String = ""
var _last_random_id: String = ""
var _next_candidate: String = "fly"
var _action_text: String = ""
var _active_keycode: Key = KEY_E
var _active_key_label: String = "E"
var _last_key_label: String = ""

var _cooldown: float = 5.0
var _event_elapsed: float = 0.0
var _sfx_repeat_timer: float = 0.0

var _smoke_cooldown: float = 120.0
var _smoke_due: bool = false
var _dry_eyes_cooldown: float = 16.0
var _dry_eyes_due: bool = false

var _insect_pos: Vector2 = Vector2(640.0, 360.0)
var _insect_anchor: Vector2 = Vector2(640.0, 360.0)
var _insect_norm: Vector2 = Vector2.ZERO
var _phone_shake: Vector2 = Vector2.ZERO

var _caller_full: String = ""
var _reply_full: String = ""
var _caller_line: String = ""
var _reply_line: String = ""
var _is_replying: bool = false
var _reply_timer: float = 0.0
var _char_progress: float = 0.0
var _gibberish_tick: float = 0.0

var _capillaries: float = 0.0
var _blood_red: float = 0.0
var _sweat: float = 0.0
var _darkness: float = 0.0
var _eye_blur: float = 0.0
var _conjunctivitis: float = 0.0
var _smoke: float = 0.0
var _blink_alpha: float = 0.0

var _blink_timer: float = 0.0
var _smoke_overlay_timer: float = 0.0


func _ready() -> void:
	_rng.randomize()
	reset()


func reset() -> void:
	_active_id = ""
	_last_random_id = ""
	_action_text = ""
	_active_keycode = KEY_E
	_active_key_label = "E"
	_last_key_label = ""
	_event_elapsed = 0.0
	_sfx_repeat_timer = 0.0

	_smoke_cooldown = 120.0
	_smoke_due = false
	_dry_eyes_cooldown = _rng.randf_range(14.0, 20.0)
	_dry_eyes_due = false

	var vp_size: Vector2 = _get_viewport_size()
	_insect_pos = vp_size * 0.5
	_insect_anchor = vp_size * 0.5
	_insect_norm = Vector2.ZERO
	_phone_shake = Vector2.ZERO

	_caller_full = ""
	_reply_full = ""
	_caller_line = ""
	_reply_line = ""
	_is_replying = false
	_reply_timer = 0.0
	_char_progress = 0.0
	_gibberish_tick = 0.0

	_capillaries = 0.0
	_blood_red = 0.0
	_sweat = 0.0
	_darkness = 0.0
	_eye_blur = 0.0
	_conjunctivitis = 0.0
	_smoke = 0.0
	_blink_alpha = 0.0
	_blink_timer = 0.0
	_smoke_overlay_timer = 0.0

	_next_candidate = _pick_next_random_event()
	_cooldown = _roll_cooldown_for(_next_candidate)


func update_events(delta: float, sniper_rig: Node) -> void:
	if delta <= 0.0:
		return

	_update_trait_timers(delta)
	_update_post_effects(delta)

	if _active_id == "":
		_set_rig_insect_3d(sniper_rig, "", Vector2.ZERO, 0.0)
		_cooldown -= delta
		if _cooldown <= 0.0:
			_dispatch_next_event(sniper_rig)
		return

	_event_elapsed += delta
	_update_active_event(delta, sniper_rig)


func is_event_key(keycode: Key) -> bool:
	for entry: Dictionary in ACTION_KEY_POOL:
		if int(entry["code"]) == int(keycode):
			return true
	return false


## Есть ли сейчас активное событие (для мьютекса с WorldDirector).
func has_active_event() -> bool:
	return _active_id != ""


func _world_locked() -> bool:
	return world_director != null and bool(world_director.call("is_running"))


## WorldDirector просит QTE у снайпера после буфера 2.5-3 с.
func request_world_qte(prompt: String, timeout: float = 4.0) -> bool:
	if _active_id != "":
		return false
	_qte_timeout = maxf(timeout, 1.0)
	_start_event("world_qte", null)
	_action_text = prompt
	return true


func cancel_world_qte() -> void:
	if _active_id == "world_qte":
		_clear_active_event(null)


func handle_key(keycode: Key, sniper_rig: Node) -> bool:
	if _active_id == "":
		return false
	if keycode != _active_keycode:
		return false
	handle_action_key(sniper_rig)
	return true


func handle_action_key(sniper_rig: Node) -> void:
	if _active_id == "":
		return

	match _active_id:
		"fly":
			_play_sfx("blink", -4.0, 1.2)
			_clear_active_event(sniper_rig)
		"bee":
			_play_sfx("blink", -3.0, 0.95)
			_clear_active_event(sniper_rig)
		"mosquito":
			_play_sfx("ui_click", -1.0, 0.85)
			_clear_active_event(sniper_rig)
		"call_krusty":
			if not _is_replying:
				_is_replying = true
				_reply_timer = 1.5
				_char_progress = 0.0
				_gibberish_tick = 0.0
				_caller_line = _caller_full
				_action_text = ""
				_play_sfx("ui_click", -2.0)
				_play_gibberish()
		"dry_eyes":
			_play_sfx("blink", -2.0)
			_blink_timer = 0.22
			_eye_blur = 0.0
			_conjunctivitis = 0.0
			_clear_active_event(sniper_rig)
		"smoke_break":
			_play_sfx("smoke", -2.0)
			_reduce_panic(0.15)
			_smoke_overlay_timer = 6.0
			_clear_active_event(sniper_rig)
		"world_qte":
			_play_sfx("ui_click", -1.0, 1.15)
			_reduce_panic(0.06)
			_clear_active_event(sniper_rig)


func get_hud_state() -> Dictionary:
	var prompt_str: String = ""
	if _action_text != "":
		prompt_str = "[%s] %s" % [_active_key_label, _action_text]
	return {
		"active_id": _active_id,
		"prompt": prompt_str,
		"key_label": _active_key_label,
		"insect_pos": _insect_pos,
		"phone_shake": _phone_shake,
		"caller_line": _caller_line,
		"reply_line": _reply_line,
		"is_replying": _is_replying,
		"capillaries": _capillaries,
		"blood_red": _blood_red,
		"sweat": _sweat,
		"darkness": _darkness,
		"eye_blur": _eye_blur,
		"conjunctivitis": _conjunctivitis,
		"smoke": _smoke,
		"blink_alpha": _blink_alpha,
	}


func _update_trait_timers(delta: float) -> void:
	if _has_trait("smoker") and _active_id != "smoke_break":
		_smoke_cooldown -= delta
		if _smoke_cooldown <= 0.0:
			_smoke_due = true

	if (_has_trait("dry_eyes") or _has_trait("conjunctivitis")) and _active_id != "dry_eyes":
		_dry_eyes_cooldown -= delta
		if _dry_eyes_cooldown <= 0.0:
			_dry_eyes_due = true


func _update_post_effects(delta: float) -> void:
	var decay: float = 1.0 - exp(-2.8 * delta)

	if _active_id != "mosquito":
		_capillaries = lerpf(_capillaries, 0.0, decay)
		_blood_red = lerpf(_blood_red, 0.0, decay)
		if _capillaries < 0.005:
			_capillaries = 0.0
		if _blood_red < 0.005:
			_blood_red = 0.0

	if _active_id != "bee":
		_sweat = lerpf(_sweat, 0.0, decay)
		_darkness = lerpf(_darkness, 0.0, decay)
		if _sweat < 0.005:
			_sweat = 0.0
		if _darkness < 0.005:
			_darkness = 0.0

	if _active_id != "dry_eyes":
		_eye_blur = lerpf(_eye_blur, 0.0, 1.0 - exp(-6.0 * delta))
		_conjunctivitis = lerpf(_conjunctivitis, 0.0, 1.0 - exp(-6.0 * delta))

	if _blink_timer > 0.0:
		_blink_timer = maxf(_blink_timer - delta, 0.0)
		var u: float = clampf(_blink_timer / 0.22, 0.0, 1.0)
		_blink_alpha = sin(PI * u)
	else:
		_blink_alpha = 0.0

	if _smoke_overlay_timer > 0.0:
		_smoke_overlay_timer = maxf(_smoke_overlay_timer - delta, 0.0)
		var smoke_ratio: float = clampf(_smoke_overlay_timer / 6.0, 0.0, 1.0)
		var target_smoke: float = 0.85 * smoke_ratio
		_smoke = lerpf(_smoke, target_smoke, 1.0 - exp(-6.0 * delta))
	else:
		_smoke = lerpf(_smoke, 0.0, 1.0 - exp(-4.0 * delta))
		if _smoke < 0.005:
			_smoke = 0.0


func _dispatch_next_event(sniper_rig: Node) -> void:
	# Мьютекс: пока идёт глобальное событие уровня, личные события снайпера не стартуют.
	if _world_locked():
		_cooldown = maxf(_cooldown, 1.0)
		return

	if _smoke_due and _has_trait("smoker"):
		_smoke_due = false
		_smoke_cooldown = 120.0
		_start_event("smoke_break", sniper_rig)
		return

	if _dry_eyes_due and (_has_trait("dry_eyes") or _has_trait("conjunctivitis")):
		_dry_eyes_due = false
		_dry_eyes_cooldown = _rng.randf_range(16.0, 24.0)
		_start_event("dry_eyes", sniper_rig)
		return

	var chosen: String = _next_candidate
	_last_random_id = chosen
	_next_candidate = _pick_next_random_event()
	_start_event(chosen, sniper_rig)


func _roll_random_action_key() -> void:
	var candidates: Array[Dictionary] = []
	for entry: Dictionary in ACTION_KEY_POOL:
		if String(entry["label"]) != _last_key_label:
			candidates.append(entry)
	var picked: Dictionary = candidates[_rng.randi_range(0, candidates.size() - 1)]
	_active_keycode = int(picked["code"]) as Key
	_active_key_label = String(picked["label"])
	_last_key_label = _active_key_label


func _start_event(event_id: String, sniper_rig: Node) -> void:
	_active_id = event_id
	_event_elapsed = 0.0
	_sfx_repeat_timer = 0.0
	_phone_shake = Vector2.ZERO
	_caller_line = ""
	_reply_line = ""
	_is_replying = false
	_roll_random_action_key()

	var vp_size: Vector2 = _get_viewport_size()
	match event_id:
		"fly":
			_action_text = "Отогнать муху!"
			_insect_anchor = vp_size * 0.5
			_insect_pos = _insect_anchor
			_set_rig_fly_agitation(sniper_rig, true)
			_play_sfx("fly", -4.0)
			_sfx_repeat_timer = 0.42
		"bee":
			_action_text = "Сдуть пчелу!"
			_insect_anchor = Vector2(
				vp_size.x * _rng.randf_range(0.36, 0.64),
				vp_size.y * _rng.randf_range(0.34, 0.62)
			)
			_insect_pos = _insect_anchor
			_play_sfx("bee", -3.5)
			_sfx_repeat_timer = 0.52
		"mosquito":
			_action_text = "Прихлопнуть комара!"
			_insect_anchor = Vector2(
				vp_size.x * _rng.randf_range(0.28, 0.72),
				vp_size.y * _rng.randf_range(0.28, 0.68)
			)
			_insect_pos = _insect_anchor
			_play_sfx("mosquito", -4.0)
			_sfx_repeat_timer = 0.46
		"call_krusty":
			_action_text = "Ответить на звонок"
			var variant: Dictionary = CALL_VARIANTS[_rng.randi_range(0, CALL_VARIANTS.size() - 1)]
			_caller_full = String(variant["caller"])
			_reply_full = String(variant["reply"])
			_char_progress = 0.0
			_gibberish_tick = 0.0
			_play_sfx("ringtone", -3.0)
			_sfx_repeat_timer = 2.0
		"dry_eyes":
			_action_text = "Моргнуть"
		"smoke_break":
			_action_text = "Перекур!"
		"world_qte":
			_action_text = "Не шевелись!"

	var title: String = _event_title(event_id)
	if title != "":
		event_started.emit(event_id, title)


func _event_title(event_id: String) -> String:
	match event_id:
		"fly":
			return "МУХА НА ПРИЦЕЛЕ!"
		"bee":
			return "ПЧЕЛА АТАКУЕТ!"
		"mosquito":
			return "КОМАР ПИЩИТ!"
		"call_krusty":
			return "ВХОДЯЩИЙ ЗВОНОК!"
		"dry_eyes":
			return "ГЛАЗА СОХНУТ - МОРГНИ!"
		"smoke_break":
			return "ПЕРЕКУР!"
		_:
			return ""


func _update_active_event(delta: float, sniper_rig: Node) -> void:
	var vp_size: Vector2 = _get_viewport_size()
	# Плавный, умеренный прирост паники; при игнорировании > 10с усиливается
	var ignore_mult: float = 2.2 if _event_elapsed > 10.0 else 1.0

	match _active_id:
		"fly":
			var t: float = _event_elapsed
			_insect_norm = Vector2(
				sin(t * 7.2) * 0.42 + cos(t * 13.5) * 0.14,
				sin(t * 11.4 + 0.8) * 0.34 + cos(t * 17.0) * 0.10
			)
			_insect_pos = vp_size * 0.5 + Vector2(_insect_norm.x * vp_size.x * 0.5, _insect_norm.y * vp_size.y * 0.5)
			_set_rig_insect_3d(sniper_rig, "fly", _insect_norm, _event_elapsed)
			_set_rig_extra_tremor(sniper_rig, clampf(_event_elapsed * 0.16, 0.0, 0.90))
			_add_panic(0.042 * ignore_mult * delta)
			_sfx_repeat_timer -= delta
			if _sfx_repeat_timer <= 0.0:
				_play_sfx("fly", -5.0, _rng.randf_range(0.92, 1.12))
				_sfx_repeat_timer = 0.40
		"bee":
			_insect_norm = Vector2(
				(_insect_anchor.x - vp_size.x * 0.5) / maxf(vp_size.x * 0.5, 1.0) + sin(_event_elapsed * 22.0) * 0.03,
				(_insect_anchor.y - vp_size.y * 0.5) / maxf(vp_size.y * 0.5, 1.0) + cos(_event_elapsed * 27.0) * 0.03
			)
			_insect_pos = _insect_anchor + Vector2(
				sin(_event_elapsed * 22.0) * 5.0,
				cos(_event_elapsed * 27.0) * 4.0
			)
			_set_rig_insect_3d(sniper_rig, "bee", _insect_norm, _event_elapsed)
			_sweat = minf(_sweat + 0.18 * delta, 1.0)
			_darkness = minf(_darkness + 0.10 * delta, 0.72)
			_add_panic(0.056 * ignore_mult * delta)
			_sfx_repeat_timer -= delta
			if _sfx_repeat_timer <= 0.0:
				_play_sfx("bee", -4.0, _rng.randf_range(0.95, 1.06))
				_sfx_repeat_timer = 0.50
		"mosquito":
			_insect_norm = Vector2(
				(_insect_anchor.x - vp_size.x * 0.5) / maxf(vp_size.x * 0.5, 1.0),
				(_insect_anchor.y - vp_size.y * 0.5) / maxf(vp_size.y * 0.5, 1.0)
			)
			_insect_pos = _insect_anchor + Vector2(
				_rng.randf_range(-2.0, 2.0),
				_rng.randf_range(-2.0, 2.0)
			)
			_set_rig_insect_3d(sniper_rig, "mosquito", _insect_norm, _event_elapsed)
			_capillaries = minf(_capillaries + 0.18 * delta, 1.0)
			_blood_red = minf(_blood_red + 0.18 * delta, 1.0)
			_add_panic(0.050 * ignore_mult * delta)
			_sfx_repeat_timer -= delta
			if _sfx_repeat_timer <= 0.0:
				_play_sfx("mosquito", -4.5, _rng.randf_range(0.95, 1.08))
				_sfx_repeat_timer = 0.45
		"call_krusty":
			_set_rig_insect_3d(sniper_rig, "", Vector2.ZERO, 0.0)
			if not _is_replying:
				_add_panic(0.038 * ignore_mult * delta)
			_update_phone_call(delta, sniper_rig)
		"dry_eyes":
			_set_rig_insect_3d(sniper_rig, "", Vector2.ZERO, 0.0)
			if _has_trait("dry_eyes"):
				_eye_blur = minf(_eye_blur + 0.16 * delta, 1.0)
			if _has_trait("conjunctivitis"):
				_conjunctivitis = minf(_conjunctivitis + 0.16 * delta, 1.0)
			_add_panic(0.038 * ignore_mult * delta)
		"smoke_break":
			_set_rig_insect_3d(sniper_rig, "", Vector2.ZERO, 0.0)
			if _event_elapsed > 12.0:
				_action_text = "СРОЧНО ПЕРЕКУРИТЬ!"
				_add_panic(0.068 * delta)
				_set_rig_extra_tremor(sniper_rig, clampf((_event_elapsed - 12.0) * 0.10, 0.0, 1.2))
		"world_qte":
			_set_rig_insect_3d(sniper_rig, "", Vector2.ZERO, 0.0)
			if _event_elapsed > _qte_timeout:
				_play_sfx("miss", -3.0)
				_add_panic(0.10)
				_clear_active_event(sniper_rig)


func _update_phone_call(delta: float, sniper_rig: Node) -> void:
	if not _is_replying:
		_phone_shake = Vector2(
			_rng.randf_range(-8.0, 8.0),
			_rng.randf_range(-8.0, 8.0)
		)
		_char_progress += delta * 18.0
		var char_count: int = mini(int(floorf(_char_progress)), _caller_full.length())
		_caller_line = _caller_full.substr(0, char_count)
		if char_count < _caller_full.length():
			_gibberish_tick -= delta
			if _gibberish_tick <= 0.0:
				_play_gibberish()
				_gibberish_tick = 0.11
		else:
			_sfx_repeat_timer -= delta
			if _sfx_repeat_timer <= 0.0:
				_play_sfx("ringtone", -5.0)
				_sfx_repeat_timer = 2.1
	else:
		_phone_shake *= exp(-14.0 * delta)
		_char_progress += delta * 28.0
		var reply_count: int = mini(int(floorf(_char_progress)), _reply_full.length())
		_reply_line = _reply_full.substr(0, reply_count)
		if reply_count < _reply_full.length():
			_gibberish_tick -= delta
			if _gibberish_tick <= 0.0:
				_play_gibberish()
				_gibberish_tick = 0.10
		_reply_timer -= delta
		if _reply_timer <= 0.0:
			_clear_active_event(sniper_rig)


func _clear_active_event(sniper_rig: Node) -> void:
	_set_rig_fly_agitation(sniper_rig, false)
	_set_rig_extra_tremor(sniper_rig, 0.0)
	_set_rig_insect_3d(sniper_rig, "", Vector2.ZERO, 0.0)
	_active_id = ""
	_action_text = ""
	_phone_shake = Vector2.ZERO
	_caller_line = ""
	_reply_line = ""
	_is_replying = false
	_cooldown = _roll_cooldown_for(_next_candidate)


func _pick_next_random_event() -> String:
	var pool: Array[String] = []
	for id: String in RANDOM_EVENT_IDS:
		if id != _last_random_id:
			pool.append(id)
	if pool.is_empty():
		return "fly"
	return pool[_rng.randi_range(0, pool.size() - 1)]


func _roll_cooldown_for(candidate_id: String) -> float:
	var cd: float = _rng.randf_range(5.0, 8.0)
	if _has_trait("sweet_blood") and INSECT_IDS.has(candidate_id):
		cd = _rng.randf_range(2.8, 4.8)
	if _has_trait("paranoia"):
		cd *= 0.75
	return cd


func _get_viewport_size() -> Vector2:
	var vp: Viewport = get_viewport()
	if vp != null:
		var rect_size: Vector2 = vp.get_visible_rect().size
		if rect_size.x > 0.0 and rect_size.y > 0.0:
			return rect_size
	return Vector2(1280.0, 720.0)


func _set_rig_fly_agitation(sniper_rig: Node, active: bool) -> void:
	if sniper_rig != null and sniper_rig.has_method("set_fly_agitation"):
		sniper_rig.call("set_fly_agitation", active)


func _set_rig_extra_tremor(sniper_rig: Node, amount: float) -> void:
	if sniper_rig != null and "extra_tremor" in sniper_rig:
		sniper_rig.set("extra_tremor", amount)


func _set_rig_insect_3d(sniper_rig: Node, insect_id: String, norm_offset: Vector2, t: float) -> void:
	if sniper_rig != null and sniper_rig.has_method("set_insect_3d"):
		sniper_rig.call("set_insect_3d", insect_id, norm_offset, t)


func _has_trait(trait_id: String) -> bool:
	var gs: Node = _game_state()
	if gs == null:
		return false
	return bool(gs.call("has_trait", trait_id))


func _add_panic(amount: float) -> void:
	var gs: Node = _game_state()
	if gs != null:
		gs.call("add_panic", amount, true)


func _reduce_panic(amount: float) -> void:
	var gs: Node = _game_state()
	if gs != null:
		var current_panic: float = float(gs.get("panic"))
		gs.set("panic", clampf(current_panic - amount, 0.0, 1.0))


func _play_sfx(sound_name: String, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var sfx_node: Node = _sfx()
	if sfx_node != null:
		sfx_node.call("play", sound_name, volume_db, pitch_scale)


func _play_gibberish() -> void:
	var sfx_node: Node = _sfx()
	if sfx_node != null:
		sfx_node.call("play_blabla_gibberish")


func _game_state() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/GameState")


func _sfx() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Sfx")
