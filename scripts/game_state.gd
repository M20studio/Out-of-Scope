extends Node
## Глобальное состояние игры Out-of-Scope: режимы, черты снайпера, цели WANTED, раунд.

enum Mode { RANDOM, SANDBOX }
enum Screen { MENU, MODE_SELECT, SANDBOX_SETUP, WANTED, PLAYING, SUCCESS, GAME_OVER }
enum FailReason { NONE, NO_AMMO, TIME_UP, HEART_ATTACK, THROMBUS, HELICOPTER }

signal settings_changed

const ROUND_DURATION: float = 300.0
const MAX_AMMO: int = 5
const MAX_PILLS: int = 1
const EXTERNAL_PANIC_CAP: float = 0.88

const LOCATIONS: Array[Dictionary] = [
	{"id": "mansion", "title": "Особняк"},
]

const TRAIT_ORDER: Array[String] = [
	"tremor",
	"dry_eyes",
	"conjunctivitis",
	"smoker",
	"coffee",
	"hypochondriac",
	"sweet_blood",
	"sclerosis",
	"hiccups",
	"paranoia",
	"heavy_breath",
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
	"sclerosis": {
		"title": "Склероз",
		"desc": "Трекер обновляется на 5 секунд реже.",
	},
	"hiccups": {
		"title": "Икота",
		"desc": "Периодический резкий подброс прицела вверх.",
	},
	"paranoia": {
		"title": "Паранойя",
		"desc": "Отвлекающие события происходят на 25% чаще.",
	},
	"heavy_breath": {
		"title": "Одышка",
		"desc": "Запас задержки дыхания расходуется быстрее.",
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
		"acc_name": "трость-зонт",
		"text": "Всегда ходит под зонтом, даже в солнце.",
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

const SETTINGS_PATH: String = "user://settings.cfg"

const UMBRELLA_COLORS: Array[Dictionary] = [
	{"name": "чёрный", "prep": "чёрным", "color": Color(0.14, 0.14, 0.16)},
	{"name": "жёлтый", "prep": "жёлтым", "color": Color(0.95, 0.78, 0.12)},
	{"name": "синий", "prep": "синим", "color": Color(0.18, 0.42, 0.85)},
	{"name": "зелёный", "prep": "зелёным", "color": Color(0.14, 0.62, 0.30)},
	{"name": "красный", "prep": "красным", "color": Color(0.84, 0.18, 0.18)},
	{"name": "фиолетовый", "prep": "фиолетовым", "color": Color(0.56, 0.22, 0.78)},
]

const PROFESSIONS: Array[String] = [
	"дегустатор трюфелей",
	"коллекционер ложек",
	"бывший бухгалтер мафии",
	"эксперт по диванам",
	"почётный суетолог",
	"мастер спорта по домино",
	"владелец трёх голубей",
	"критик фуршетов",
]

var screen: Screen = Screen.MENU
var mode: Mode = Mode.RANDOM
var selected_location: String = "random"
var active_location: String = "mansion"
var window_mode: int = 0
var music_volume: float = 70.0
var shadows_enabled: bool = true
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


func _ready() -> void:
	rng.randomize()
	load_settings()
	generate_next_target()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		window_mode = clampi(int(cfg.get_value("display", "window_mode", 0)), 0, 2)
		music_volume = clampf(float(cfg.get_value("audio", "music_volume", 70.0)), 0.0, 100.0)
		shadows_enabled = bool(cfg.get_value("display", "shadows_enabled", true))
	if not DisplayServer.get_name().begins_with("headless"):
		apply_window_mode(window_mode, false)
	set_music_volume(music_volume, false)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "window_mode", window_mode)
	cfg.set_value("display", "shadows_enabled", shadows_enabled)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.save(SETTINGS_PATH)


func apply_window_mode(mode_idx: int, persist: bool = true) -> void:
	window_mode = clampi(mode_idx, 0, 2)
	if not DisplayServer.get_name().begins_with("headless"):
		match window_mode:
			0:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			1:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			2:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	if persist:
		save_settings()


func set_music_volume(percent: float, persist: bool = true) -> void:
	music_volume = clampf(percent, 0.0, 100.0)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null and sfx.has_method("set_music_volume"):
		sfx.call("set_music_volume", music_volume)
	if persist:
		save_settings()


func set_shadows_enabled(enabled: bool, persist: bool = true) -> void:
	shadows_enabled = enabled
	if persist:
		save_settings()
	settings_changed.emit()


func resolve_round_location() -> String:
	if mode == Mode.RANDOM or selected_location == "random":
		var entry: Dictionary = LOCATIONS[rng.randi_range(0, LOCATIONS.size() - 1)]
		active_location = String(entry["id"])
	else:
		active_location = selected_location
	return active_location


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
		panic = maxf(0.0, panic - 0.0012 * delta)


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
	var umb: Dictionary = UMBRELLA_COLORS[rng.randi_range(0, UMBRELLA_COLORS.size() - 1)]
	var acc_name: String = String(habit["acc_name"])
	var habit_text: String = String(habit["text"])
	if String(habit["id"]) == "umbrella":
		acc_name = "%s трость-зонт" % String(umb["name"])
		habit_text = "Всегда ходит под %s зонтом, даже в солнце." % String(umb["prep"])

	var age: int = rng.randi_range(28, 72)
	var profession: String = PROFESSIONS[rng.randi_range(0, PROFESSIONS.size() - 1)]

	current_target = {
		"name": fname + " " + lname,
		"age": age,
		"profession": profession,
		"bounty": bounty,
		"coat_color": coat["color"],
		"coat_name": coat["name"],
		"hat_type": hat["type"],
		"hat_color": hat["color"],
		"hat_name": hat["name"],
		"accessory": habit["accessory"],
		"acc_name": acc_name,
		"habit_id": habit["id"],
		"habit_text": habit_text,
		"umbrella_color": umb["color"],
		"umbrella_color_name": umb["name"],
		"umbrella_color_prep": umb["prep"],
		"skin_color": skin_tones[rng.randi_range(0, skin_tones.size() - 1)],
		"hair_color": hair_tones[rng.randi_range(0, hair_tones.size() - 1)],
	}


func get_tracker_interval() -> float:
	var elapsed: float = clampf(ROUND_DURATION - time_left, 0.0, ROUND_DURATION)
	var minutes_passed: int = int(floorf(elapsed / 60.0))
	var interval: float = 30.0 - float(minutes_passed) * 5.0
	if has_trait("sclerosis"):
		interval += 5.0
	return maxf(interval, 10.0)


func add_panic(delta_panic: float, is_external: bool = false) -> void:
	var mult: float = 1.7 if has_trait("hypochondriac") else 1.0
	var next_panic: float = panic + delta_panic * mult
	if is_external and delta_panic > 0.0:
		var cap: float = maxf(panic, EXTERNAL_PANIC_CAP)
		panic = clampf(next_panic, 0.0, cap)
	else:
		panic = clampf(next_panic, 0.0, 1.0)
