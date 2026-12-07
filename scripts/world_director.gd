extends Node
## Event Director уровня «Особняк»: три глобальных события, мьютекс со снайперским
## директором, буфер 2.5-3 с перед QTE и проверка Main.cleared_flags.
##
## События:
## 1. owner_out  - «Владелец вышел!»: вся толпа плотным кольцом у входа с бокалами.
## 2. sprinklers - «Поливалки газона»: NPC разбегаются под навес и раскрывают зонты.
## 3. paparazzi  - «Папарацци и прожекторы»: локальные вспышки и шум трекера у танцпола.
##
## Пульс начисляется только через внешний канал GameState.add_panic(x, true),
## который держит Anti-BS кап (EXTERNAL_PANIC_CAP).

signal event_started(event_id: String)
signal event_finished(event_id: String)
signal event_blocked(event_id: String, reason: String)
signal qte_requested(event_id: String, prompt: String, timeout: float)

enum Phase { IDLE, BUFFER, ACTIVE }

const LEVEL_ID: String = "mansion"
const EVENT_IDS: Array[String] = ["owner_out", "sprinklers", "paparazzi"]

## Буфер от старта глобалки до QTE снайперу (ТЗ: 2.5-3 с).
const BUFFER_MIN: float = 2.5
const BUFFER_MAX: float = 3.0
const EVENT_DURATION: float = 9.0
const COOLDOWN: float = 10.0
const QTE_TIMEOUT: float = 4.0

## Редкие события-апокалипсисы.
const HELICOPTER_CHANCE: float = 0.001          # 0.1% на попытку запуска события
const THROMBUS_CHANCE_PER_SEC: float = 0.00001  # 0.001% каждую секунду

## Опорные точки уровня «Особняк».
const ENTRANCE_POS: Vector2 = Vector2(0.0, -12.8)
const SHELTER_POS: Vector2 = Vector2(12.0, 10.0)
const DANCE_POS: Vector2 = Vector2(0.0, 5.2)

var crowd: Node = null
var mansion: Node = null
var sniper_director: Node = null
var main: Node = null

var _phase: Phase = Phase.IDLE
var _event_id: String = ""
var _buffer_timer: float = 0.0
var _event_timer: float = 0.0
var _cooldown_timer: float = COOLDOWN
var _qte_sent: bool = false
var _rare_roll_timer: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func setup(crowd_ref: Node, mansion_ref: Node, sniper_director_ref: Node, main_ref: Node) -> void:
	crowd = crowd_ref
	mansion = mansion_ref
	sniper_director = sniper_director_ref
	main = main_ref


func reset() -> void:
	force_stop()
	_cooldown_timer = COOLDOWN
	_event_id = ""
	_rare_roll_timer = 0.0


func is_running() -> bool:
	return _phase != Phase.IDLE


func get_event_id() -> String:
	return _event_id


func get_phase_name() -> String:
	return ["idle", "buffer", "active"][int(_phase)]


func update_world(delta: float) -> void:
	if delta <= 0.0:
		return
	_roll_rare_events(delta)
	match _phase:
		Phase.IDLE:
			_cooldown_timer = maxf(_cooldown_timer - delta, 0.0)
			if _cooldown_timer <= 0.0:
				_try_auto_start()
		Phase.BUFFER:
			_buffer_timer = maxf(_buffer_timer - delta, 0.0)
			if _buffer_timer <= 0.0:
				_begin_active()
		Phase.ACTIVE:
			_event_timer = maxf(_event_timer - delta, 0.0)
			if _event_timer <= 0.0:
				_finish_event()


func try_start(event_id: String) -> bool:
	if _phase != Phase.IDLE:
		return false
	# Пока идёт отсчёт вертолёта, новые события не начинаем.
	if main != null and bool(main.call("is_helicopter_countdown")):
		return false
	# Мьютекс: не начинаем глобалку, пока идёт личное событие снайпера.
	if sniper_director != null and bool(sniper_director.call("has_active_event")):
		return false
	if not _is_event_allowed(event_id):
		event_blocked.emit(event_id, _block_reason(event_id))
		return false
	_event_id = event_id
	_phase = Phase.BUFFER
	_buffer_timer = _rng.randf_range(BUFFER_MIN, BUFFER_MAX)
	_qte_sent = false
	event_started.emit(event_id)
	return true


func force_stop() -> void:
	if _phase == Phase.IDLE:
		return
	_cleanup_event()
	var stopped_id: String = _event_id
	_phase = Phase.IDLE
	_event_id = ""
	event_finished.emit(stopped_id)


func _try_auto_start() -> void:
	# 0.1%: вместо обычного события - вертолёт-апокалипсис.
	if _rng.randf() < HELICOPTER_CHANCE and bool(main.call("start_helicopter_event")):
		_cooldown_timer = COOLDOWN
		return
	var pool: Array[String] = []
	for id: String in EVENT_IDS:
		if _is_event_allowed(id):
			pool.append(id)
	if pool.is_empty():
		_cooldown_timer = COOLDOWN
		return
	if not try_start(pool[_rng.randi_range(0, pool.size() - 1)]):
		_cooldown_timer = 1.0


## Каждую секунду: 0.001% на оторвавшийся тромб (мгновенная смерть).
func _roll_rare_events(delta: float) -> void:
	if main == null:
		return
	_rare_roll_timer += delta
	while _rare_roll_timer >= 1.0:
		_rare_roll_timer -= 1.0
		if _rng.randf() < THROMBUS_CHANCE_PER_SEC:
			main.call("trigger_thrombus_death")
			return


func _begin_active() -> void:
	_phase = Phase.ACTIVE
	_event_timer = EVENT_DURATION
	_apply_event()
	# Буфер 2.5-3 с прошёл: только теперь кидаем QTE снайперу.
	if not _qte_sent and sniper_director != null:
		var prompt: String = _qte_prompt()
		var sent: bool = bool(sniper_director.call("request_world_qte", prompt, QTE_TIMEOUT))
		_qte_sent = sent
		if sent:
			qte_requested.emit(_event_id, prompt, QTE_TIMEOUT)


func _apply_event() -> void:
	var gs: Node = _game_state()
	match _event_id:
		"owner_out":
			# Плотное кольцо: перекрытие разрешено (no_separation = true).
			if crowd != null:
				crowd.call("begin_choreo", "toast_ring", ENTRANCE_POS, 2.4, "toast", true)
			if not _is_cleared("garlands"):
				_play_sfx("crowd_cheer", -2.0)
			if gs != null:
				gs.call("add_panic", 0.04, true)
		"sprinklers":
			var can_umbrella: bool = not _is_cleared("umbrella")
			if crowd != null:
				crowd.call(
					"begin_choreo",
					"shelter",
					SHELTER_POS,
					4.4,
					"umbrella_open" if can_umbrella else "",
					false
				)
			if mansion != null:
				mansion.call("set_sprinklers", true)
			_play_sfx("sprinkler", -3.0)
			if gs != null:
				gs.call("add_panic", 0.06, true)
		"paparazzi":
			if crowd != null:
				crowd.call("begin_choreo", "dance", DANCE_POS, 3.6, "camera", false)
			if mansion != null:
				mansion.call("start_paparazzi", EVENT_DURATION)
			_play_sfx("tracker_noise", -2.0)
			if gs != null:
				gs.call("add_panic", 0.08, true)


func _finish_event() -> void:
	var finished_id: String = _event_id
	_cleanup_event()
	_phase = Phase.IDLE
	_event_id = ""
	_cooldown_timer = COOLDOWN
	event_finished.emit(finished_id)


func _cleanup_event() -> void:
	if crowd != null and bool(crowd.call("is_choreo_active")):
		crowd.call("end_choreo")
	if mansion != null:
		mansion.call("stop_paparazzi")
		mansion.call("set_sprinklers", false)
	if sniper_director != null:
		sniper_director.call("cancel_world_qte")


func _qte_prompt() -> String:
	match _event_id:
		"owner_out":
			return "Держи бокал ровно!"
		"sprinklers":
			return "Не намокни!"
		"paparazzi":
			return "Не попади в кадр!"
		_:
			return "Не шевелись!"


## --- Проверка Main.cleared_flags ---

func _is_cleared(prop_id: String) -> bool:
	if main == null:
		return false
	return bool(main.call("is_prop_cleared", prop_id))


func _is_event_allowed(event_id: String) -> bool:
	match event_id:
		"sprinklers":
			# Клапан фонтана сбит заранее -> нет давления воды.
			return not _is_cleared("fountain_valve")
		_:
			return true


func _block_reason(event_id: String) -> String:
	match event_id:
		"sprinklers":
			return "Клапан фонтана сбит заранее - поливалкам нечем работать!"
		_:
			return "Событие заблокировано."


## --- Внешние хелперы (как в event_director.gd) ---

func _game_state() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/GameState")


func _play_sfx(sound_name: String, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if not is_inside_tree():
		return
	var sfx_node: Node = get_node_or_null("/root/Sfx")
	if sfx_node != null:
		sfx_node.call("play", sound_name, volume_db, pitch_scale)
