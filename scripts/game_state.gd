extends Node
## Глобальное состояние игры Out-of-Scope: режимы, черты снайпера, цели WANTED, раунд.

enum Mode { RANDOM, SANDBOX }
enum Screen { MENU, MODE_SELECT, SANDBOX_SETUP, WANTED, PLAYING, SUCCESS, GAME_OVER }
enum FailReason { NONE, NO_AMMO, TIME_UP, HEART_ATTACK, THROMBUS, HELICOPTER }

const ROUND_DURATION: float = 300.0
const MAX_AMMO: int = 5
const MAX_PILLS: int = 1

## Пульс: базовый BPM в покое и потолок паники.
const BASE_BPM: float = 72.0
const MAX_BPM: float = 196.0
## Anti-BS: максимум +32 BPM за скользящие 5 секунд от внешних событий.
const ANTI_BS_WINDOW: float = 5.0
const ANTI_BS_CAP: float = 32.0

const TRAIT_ORDER: Array[String] = [
	"tremor",
	"dry_eyes",
	"conjunctivitis",
	"smoker",
	"coffee",
	"hypochondriac",
	"sweet_blood",
]

const TRAIT_DEFS: Dictionary = {
	"tremor": {
		"title": "Тремор рук",
		"desc": "Резкие неровные рывки прицела, усиливаются от паники.",
	},
	"dry_eyes": {
		"title": "Сухие глаза",
		"desc": "Экран периодически мутнеет — нужно моргать случайной клавишей.",
	},
	"conjunctivitis": {
		"title": "Конъюнктивит",
		"desc": "Глаза краснеют и мутнеют — моргай случайной клавишей.",
	},
	"smoker": {
		"title": "Курильщик",
		"desc": "Периодически требует перекур (дым vs паника).",
	},
	"coffee": {
		"title": "Кофеман",
		"desc": "Ускоренная мелкая тряска прицела с самой первой секунды.",
	},
	"hypochondriac": {
		"title": "Ипохондрик",
		"desc": "Паника и пульс растут в 1.7 раза быстрее — близко к инфаркту.",
	},
	"sweet_blood": {
		"title": "Сладкая кровь",
		"desc": "Мухи, пчёлы и комары прилетают вдвое чаще.",
	},
}

const FIRST_NAMES: Array[String] = [
	"Барон", "Аркадий", "Дон", "Зинаида", "Маркиз",
	"Виктор", "Мадам", "Граф", "Жора", "Эдуард",
]

const LAST_NAMES: Array[String] = [
	"Пельмень", "де Фуагра", "Шпрот", "Хрусталь", "Фонтанский",
	"Курочкин", "Бриллиант", "Оливье", "Кастрюля", "Сквозняк",
]

const COAT_OPTIONS: Array[Dictionary] = [
	{"name": "красный пиджак", "color": Color(0.84, 0.14, 0.20)},
	{"name": "лимонный костюм", "color": Color(0.95, 0.86, 0.12)},
	{"name": "синий фрак", "color": Color(0.14, 0.36, 0.88)},
	{"name": "изумрудный смокинг", "color": Color(0.12, 0.66, 0.30)},
	{"name": "фиолетовый бархат", "color": Color(0.58, 0.18, 0.78)},
	{"name": "белый костюм", "color": Color(0.94, 0.94, 0.96)},
]

const HAT_OPTIONS: Array[Dictionary] = [
	{"type": "tophat", "name": "цилиндр", "color": Color(0.14, 0.14, 0.18)},
	{"type": "cap", "name": "яркая кепка", "color": Color(0.88, 0.20, 0.18)},
	{"type": "beret", "name": "берет", "color": Color(0.20, 0.42, 0.82)},
	{"type": "fedora", "name": "шляпа федора", "color": Color(0.62, 0.44, 0.24)},
]

const HABIT_OPTIONS: Array[Dictionary] = [
	{
		"id": "checks_phone",
		"accessory": "phone",
		"acc_name": "светящийся телефон",
		"text": "Каждые пару секунд залипает в телефон.",
	},
	{
		"id": "waves_hands",
		"accessory": "briefcase",
		"acc_name": "золотой кейс",
		"text": "Вспыльчивый: размахивает руками в толпе.",
	},
	{
		"id": "umbrella",
		"accessory": "umbrella",
		"acc_name": "розовый трость-зонт",
		"text": "Ходит с раскрытым розовым зонтом даже в солнце.",
	},
	{
		"id": "dances",
		"accessory": "glasses",
		"acc_name": "тёмные очки",
		"text": "Пританцовывает на месте под воображаемый бит.",
	},
	{
		"id": "spins_hat",
		"accessory": "mustache",
		"acc_name": "пышные усы",
		"text": "Нервно подпрыгивает и оглядывается по сторонам.",
	},
]

var screen: Screen = Screen.MENU
var mode: Mode = Mode.RANDOM
var enabled_traits: Dictionary = {
	"tremor": true,
	"dry_eyes": true,
	"conjunctivitis": false,
	"smoker": false,
	"coffee": false,
	"hypochondriac": false,
	"sweet_blood": false,
}

var money: int = 0
var targets_killed: int = 0
var shots_fired: int = 0
var civilians_hit: int = 0
var time_left: float = ROUND_DURATION
var ammo: int = MAX_AMMO
var pills: int = MAX_PILLS
var panic: float = 0.0
var fail_reason: FailReason = FailReason.NONE
var last_bounty_won: int = 0
var pill_heal_remaining: float = 0.0
var current_target: Dictionary = {}

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Внешний пульс от глобальных событий уровня (под Anti-BS капом) и от действий снайпера.
var external_bpm: float = 0.0
var action_bpm: float = 0.0
var _ext_window_bpm: float = 0.0
var _ext_window_time: float = 0.0


func _ready() -> void:
	rng.randomize()
	generate_next_target()


func has_trait(id: String) -> bool:
	return bool(enabled_traits.get(id, false))


func set_trait(id: String, value: bool) -> void:
	enabled_traits[id] = value


func active_trait_titles() -> Array[String]:
	var out: Array[String] = []
	for id in TRAIT_ORDER:
		if has_trait(id):
			var def: Dictionary = TRAIT_DEFS[id]
			out.append(String(def["title"]))
	return out


func roll_random_traits() -> void:
	for id in TRAIT_ORDER:
		enabled_traits[id] = false
	enabled_traits["tremor"] = true
	var pool: Array[String] = []
	for id in TRAIT_ORDER:
		if id != "tremor":
			pool.append(id)
	# Shuffle manually with rng
	for i in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: String = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var extra_count: int = rng.randi_range(2, 3)
	for i in range(extra_count):
		enabled_traits[pool[i]] = true


func reset_campaign() -> void:
	money = 0
	targets_killed = 0
	shots_fired = 0
	civilians_hit = 0
	fail_reason = FailReason.NONE
	last_bounty_won = 0
	reset_round()


func reset_round() -> void:
	time_left = ROUND_DURATION
	ammo = MAX_AMMO
	pills = MAX_PILLS
	panic = 0.0
	pill_heal_remaining = 0.0
	fail_reason = FailReason.NONE
	reset_bpm()


func use_pill() -> bool:
	if pills <= 0:
		return false
	pills -= 1
	pill_heal_remaining += 0.55
	return true


func update_panic_recovery(delta: float, is_calm: bool) -> void:
	if delta <= 0.0:
		return
	if pill_heal_remaining > 0.0:
		var heal_step: float = minf(pill_heal_remaining, 0.36 * delta)
		pill_heal_remaining -= heal_step
		panic = maxf(0.0, panic - heal_step)
	elif is_calm and panic > 0.0:
		panic = maxf(0.0, panic - 0.008 * delta)


func generate_next_target() -> void:
	var fname: String = FIRST_NAMES[rng.randi_range(0, FIRST_NAMES.size() - 1)]
	var lname: String = LAST_NAMES[rng.randi_range(0, LAST_NAMES.size() - 1)]
	var coat: Dictionary = COAT_OPTIONS[rng.randi_range(0, COAT_OPTIONS.size() - 1)]
	var hat: Dictionary = HAT_OPTIONS[rng.randi_range(0, HAT_OPTIONS.size() - 1)]
	var habit: Dictionary = HABIT_OPTIONS[rng.randi_range(0, HABIT_OPTIONS.size() - 1)]
	var bounty: int = (15 + targets_killed * 5 + rng.randi_range(0, 10)) * 100
	var skin_tones: Array[Color] = [
		Color(0.95, 0.80, 0.68),
		Color(0.86, 0.67, 0.52),
		Color(0.66, 0.45, 0.32),
	]
	var hair_tones: Array[Color] = [
		Color(0.15, 0.10, 0.08),
		Color(0.45, 0.28, 0.14),
		Color(0.82, 0.72, 0.35),
		Color(0.75, 0.25, 0.12),
	]
	current_target = {
		"name": fname + " " + lname,
		"bounty": bounty,
		"coat_color": coat["color"],
		"coat_name": coat["name"],
		"hat_type": hat["type"],
		"hat_color": hat["color"],
		"hat_name": hat["name"],
		"accessory": habit["accessory"],
		"acc_name": habit["acc_name"],
		"habit_id": habit["id"],
		"habit_text": habit["text"],
		"skin_color": skin_tones[rng.randi_range(0, skin_tones.size() - 1)],
		"hair_color": hair_tones[rng.randi_range(0, hair_tones.size() - 1)],
	}


func get_tracker_interval() -> float:
	var elapsed: float = clampf(ROUND_DURATION - time_left, 0.0, ROUND_DURATION)
	var minutes_passed: int = int(floorf(elapsed / 60.0))
	var interval: float = 30.0 - float(minutes_passed) * 5.0
	return maxf(interval, 10.0)


func add_panic(delta_panic: float) -> void:
	var mult: float = 1.7 if has_trait("hypochondriac") else 1.0
	panic = clampf(panic + delta_panic * mult, 0.0, 1.0)


## Внешний пульс (глобальные события уровня). Единственный разрешённый путь для WorldDirector.
## Возвращает, сколько BPM реально начислено после Anti-BS капа (+32 BPM за 5 с).
func add_external_bpm(amount: float) -> float:
	if amount <= 0.0:
		return 0.0
	if _ext_window_time <= 0.0:
		_ext_window_time = ANTI_BS_WINDOW
		_ext_window_bpm = 0.0
	var allowed: float = clampf(ANTI_BS_CAP - _ext_window_bpm, 0.0, ANTI_BS_CAP)
	var granted: float = minf(amount, allowed)
	_ext_window_bpm += granted
	external_bpm = clampf(external_bpm + granted, 0.0, ANTI_BS_CAP)
	return granted


## Пульс от личных действий снайпера. НЕ под Anti-BS капом и НЕ должен использоваться
## глобальными событиями уровня (им разрешён только add_external_bpm).
func add_action_bpm(amount: float) -> float:
	var before: float = action_bpm
	action_bpm = clampf(action_bpm + amount, 0.0, ANTI_BS_CAP * 2.0)
	return action_bpm - before


func update_bpm(delta: float) -> void:
	if delta <= 0.0:
		return
	if _ext_window_time > 0.0:
		_ext_window_time = maxf(_ext_window_time - delta, 0.0)
		if _ext_window_time <= 0.0:
			_ext_window_bpm = 0.0
	# Пульс плавно успокаивается, чтобы события не копили BPM навсегда.
	external_bpm = move_toward(external_bpm, 0.0, 4.0 * delta)
	action_bpm = move_toward(action_bpm, 0.0, 8.0 * delta)


func get_pulse_bpm() -> float:
	return clampf(
		BASE_BPM + panic * (MAX_BPM - BASE_BPM) + external_bpm + action_bpm,
		BASE_BPM,
		MAX_BPM + ANTI_BS_CAP
	)


func reset_bpm() -> void:
	external_bpm = 0.0
	action_bpm = 0.0
	_ext_window_bpm = 0.0
	_ext_window_time = 0.0
