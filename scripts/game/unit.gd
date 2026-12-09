class_name Unit
extends RefCounted
## Гаврик колонии. Позиция — клетка, где стоят ноги (рост ~2 клетки).

enum Sex { MALE, FEMALE }
enum State { IDLE, MOVE, WORK, FALL, SWIM }
## SLEEP — из старых сохранений (сна больше нет); WARM — греется (или остывает) в тёплом месте.
enum Task { NONE, DIG, BUILD, HARVEST, SLEEP, EAT, FARM, EQUIP, FISH, SUPPORT, HAUL, REPAIR, CRAFT, RESEARCH, GOTO, STROLL, WARM }
## Роль гаврика без места работы: свободный, строитель или подсобный рабочий
## (остальные значения — из старых сохранений).
enum Prof { ANY, DIGGER, BUILDER, GATHERER, FARMER, SCIENTIST, HAULER, MINER }

const MALE_NAMES := ["Иван", "Пётр", "Алексей", "Дмитрий", "Сергей", "Николай", "Михаил", "Андрей", "Егор", "Павел",
	"Тимофей", "Глеб", "Лев", "Матвей", "Фёдор", "Роман", "Кирилл", "Олег", "Степан", "Юрий"]
const FEMALE_NAMES := ["Анна", "Мария", "Елена", "Ольга", "Наталья", "Татьяна", "Ирина", "Светлана", "Дарья", "Вера",
	"Алиса", "Ева", "Мила", "Варвара", "Полина", "Софья", "Нина", "Зоя", "Лидия", "Яна"]
const SKILL_NAMES := {"dig": "Копка", "build": "Стройка", "gather": "Сбор", "farm": "Ферма", "science": "Наука"}
const TASK_NAMES := ["отдыхает", "копает", "строит", "собирает ресурсы", "спит", "ест", "работает на ферме", "обустраивает комнату", "рыбачит", "ставит укрепление", "носит материалы", "ремонтирует", "работает в мастерской", "исследует", "идёт на разведку", "без дела", "греется"]
const PROF_NAMES := ["Свободный", "Копатель", "Строитель", "Сборщик", "Фермер", "Учёный", "Подсобный рабочий", "Шахтёр"]
## Сколько секунд длится детство: полгода игры.
const CHILD_TIME := 3600.0
## Обычная жизнь — 10 лет игры (год — 2 часа), у каждого своя (долголетие, случай).
const LIFESPAN := 10.0 * 7200.0
## Сколько лет живут (для прогонов «что если»: LIFE_YEARS=10). В игре — LIFESPAN.
static var life_years := 10.0
## С какой доли жизни гаврик — пожилой: работает и ходит медленнее, детей нет.
const ELDER_AT := 0.8


## Рост ребёнка 0..1 (для размера фигуры).
func growth() -> float:
	return clampf(age / CHILD_TIME, 0.0, 1.0) if child else 1.0

var id := 0
var name := ""
var sex := Sex.MALE
var pos := Vector2.ZERO
## Опыт навыков в секундах работы.
var skills := {"dig": 0.0, "build": 0.0, "gather": 0.0, "farm": 0.0, "science": 0.0}
## Внешность (устарело — теперь внешность из генома).
var look := 0.0
## Гены (см. Genetics), характеристики и особые умения из них.
var genome := {}
var stats := {}
var abil := {}
## Родители (имена — на случай, если их уже нет).
var mother_id := 0
var father_id := 0
var mother_name := ""
var father_name := ""
## Место работы: id комнаты или пристани (0 — разнорабочий).
var workplace := 0
## Новая работа «когда доделает текущее дело»: место (id) или роль (next_prof ≥ 0).
var next_workplace := 0
## Знак в родословной: «планета:id» при рождении, не меняется и в полёте (id меняется).
var uid := ""
var next_prof := -1
## Потребности 0..100.
var energy := 100.0
var satiety := 100.0
## Здоровье 0..100: травмы от обвалов, восстанавливается отдыхом.
var health := 100.0
var profession := Prof.ANY
## Своя работа по призванию (1), не по душе (-1) или обычно (0). Не сохраняется: пересчитывается.
var calling := 0
## Возраст в секундах игры; дети не работают.
var child := false
var age := 0.0
## Сколько проживёт (секунд игры).
var lifespan := 0.0
## Поколение: основатели — 1, их дети — 2…
var generation := 1
var partner_id := 0
## Пара — на всю жизнь: общий знак пары у обоих (переживает полёты). Разлучённые (пара на другой
## планете) новую пару не ищут и детей не заводят; свободны, только когда пара умерла.
var pair_token := ""
## Как зовут пару и где она, если не здесь ("" — здесь или нет пары).
var partner_name := ""
var partner_planet := ""
## Срок беременности в секундах (-1 — не беременна).
var pregnancy := -1.0
## Кровать: id жилой комнаты и номер кровати (0 — нет).
var bed_room := 0
var bed_index := 0
## Таймер текущего действия (еда).
var work_t := 0.0
## Переноска: что и сколько несёт (или собирается взять), этап: 0 — к складу, 1 — к цели.
var carry_key := ""
var carry_amount := 0
var haul_stage := 0
## Работает на склад: id склада, для которого добывает ресурсы (0 — нет).
var gather_room := 0
## С какой высоты начал падать (для травмы при падении).
var fall_from := 0.0
## Уже предупреждали, что гаврик истощён от голода.
var starving_warned := false
var temperature_notice := 0
## Откуда берёт груз: с кучи на земле (клетка haul_src) или со склада;
## куда несёт: на склад (to_store) или на стройку project_id.
var haul_src := Vector2i.ZERO
var from_drop := false
var to_store := false
## Лифт: в каком едет или ждёт (0 — нет), едет ли уже, где сел и где выйдет (индексы пути).
var lift_id := 0
var riding := false
var lift_board := 0
var lift_exit := 0
## Сколько уже ждёт кабину, сек; до какого времени игры лифтом не пользуется (не дождался).
var lift_wait := 0.0
var no_lift_until := 0.0
## Грузовой лифт: к какому его концу несёт груз (0 — начало, 1 — конец).
var cargo_end := -1

var state := State.IDLE
var task := Task.NONE
var target := Vector2i.ZERO
var project_id := 0
## Стройка, где копал или строил в последний раз: туда возвращается первым делом.
var last_project := 0
var last_work_t := -1.0e9
## Ждёт рядом следующей работы своей выработки.
var waiting_own := false
## Состояние своей выработки, при котором в прошлый раз работы не нашлось (не сохраняется):
## пока оно то же, ждущий не обходит колонию заново.
var wait_sig := 0
## Облучён ураном: живёт на 30% меньше (около 7 лет вместо 10), дети — всегда с мутацией.
var irradiated := false
## Строитель идёт сменить помощника (его id); помощника идёт сменять гаврик takeover_by.
var takeover := 0
var takeover_by := 0
## Сколько накопилось с прошлой проверки стихий (вода, газ, жара, холод).
var env_t := 0.0
var path: Array[Vector2i] = []
var path_i := 0
## Клетка пути path_i проверена (можно стоять) при этом состоянии мира (Colony._node_key):
## пока мир не менялся, каждый кадр не перепроверяем.
var node_ok_i := -1
var node_ok_key := -1
var retry := 0.0
## Следующая проверка пути к очагу во время работы или ходьбы.
var warm_retry_at := 0.0
## Сколько раз подряд не нашёл себе дела — ищет реже (до 5 с).
var idle_fails := 0
## Почему не может работать: «не может дойти до шахты» и т. п. (пусто — всё в порядке). Не сохраняется.
var stuck_note := ""
## Греется от жары (перегрелся), а не от холода — для значка над головой. Не сохраняется.
var too_hot := false
## Свободный носильщик время от времени проверяет, не освободилось ли место на стройке.
var recheck_t := 0.0
## Когда взялся за текущее дело (секунда игры; не сохраняется).
var task_t := 0.0
var facing := 1
var anim := 0.0


## Меняется при каждой смене генома любого гаврика (врождённые умения устарели).
static var genome_rev := 0


func set_genome(g: Dictionary) -> void:
	genome_rev += 1
	genome = g
	stats = Genetics.stats(g)
	abil = Genetics.abilities(g)
	sex = Sex.FEMALE if g.get("female", false) else Sex.MALE


func is_elder() -> bool:
	return not child and lifespan > 0.0 and age >= lifespan * ELDER_AT


## Множитель от возраста: пожилые работают и ходят медленнее.
func age_factor() -> float:
	return 0.75 if is_elder() else 1.0


## Возраст словами: «2 г. 3 мес.».
func age_text() -> String:
	var months := int(age / (CHILD_TIME / 6.0))
	if months < 12:
		return "%d мес." % months
	return "%d г. %d мес." % [months / 12, months % 12]


## Бирюзовый супер-гаврик неуязвим: умирает только от старости.
func invulnerable() -> bool:
	return not genome.is_empty() and Genetics.is_super(genome)


## Характеристика (1.0 = 100%).
func stat(key: String) -> float:
	return stats.get(key, 1.0)


## Умение: множитель (work, dig, build, repair, deep_mining) или флаг (остальные).
func ability(key: String) -> Variant:
	if abil.has(key):
		return abil[key]
	return 1.0 if key in ["work", "dig", "build", "repair", "deep_mining"] else false


func cell() -> Vector2i:
	return Vector2i(roundi(pos.x), roundi(pos.y))


func level(skill: String) -> int:
	return 1 + int(sqrt(skills.get(skill, 0.0) / 120.0))


## Множитель скорости работы от навыка.
func speed(skill: String) -> float:
	return 1.0 + 0.15 * (level(skill) - 1)


static func skill_for(t: int) -> String:
	match t:
		Task.DIG:
			return "dig"
		Task.BUILD:
			return "build"
		Task.HARVEST:
			return "gather"
		Task.FARM:
			return "farm"
		Task.EQUIP:
			return "build"
		Task.FISH:
			return "gather"
		Task.SUPPORT:
			return "build"
		Task.REPAIR:
			return "build"
		Task.CRAFT:
			return "build"
		Task.RESEARCH:
			return "science"
	return ""


## Настроение 0..100 из сытости и наличия кровати.
func mood() -> float:
	var m := 50.0 + (satiety - 50.0) * 0.4 + (10.0 if bed_room != 0 else -10.0) \
		+ Colony.CALLING_MOOD * calling
	return clampf(m, 0.0, 100.0)


## Множитель скорости работы от потребностей.
func need_factor() -> float:
	var f := 1.0
	if satiety < 15.0:
		f *= 0.5
	elif satiety < 30.0:
		f *= 0.75
	if mood() < 30.0:
		f *= 0.85
	if health < 50.0:
		f *= 0.7
	return f


## Голодный и больной ходит медленнее.
func move_factor() -> float:
	var f := 1.0
	if satiety < 15.0:
		f *= 0.7
	elif satiety < 30.0:
		f *= 0.85
	if health < 50.0:
		f *= 0.8
	return f


func status_text() -> String:
	var parts: PackedStringArray = []
	for k in ["dig", "build", "gather", "farm"]:
		parts.append("%s %d" % [SKILL_NAMES[k], level(k)])
	var who := "муж." if sex == Sex.MALE else "жен."
	if child:
		who = "%s, вырастет через %s, ест вдвое больше" % [
			"малыш" if age < CHILD_TIME * 0.5 else "подросток", Fmt.duration(CHILD_TIME - age)]
	var lines: PackedStringArray = ["%s (%s) — %s" % [name, who, TASK_NAMES[task]]]
	var needs := "Сытость %d%% · настроение %d%%" % [roundi(satiety), roundi(mood())]
	if health < 99.5:
		needs += " · здоровье %d%%" % roundi(health)
	lines.append(needs)
	if not child:
		lines.append(" · ".join(parts))
	var extra: PackedStringArray = []
	extra.append("кровать есть" if bed_room != 0 else "нет кровати")
	if pregnancy >= 0.0:
		extra.append("ждёт ребёнка")
	lines.append(", ".join(extra))
	return "\n".join(lines)


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "sex": sex, "pos": [pos.x, pos.y], "skills": skills, "look": look,
		"energy": energy, "satiety": satiety, "profession": profession, "child": child, "age": age,
		"partner_id": partner_id, "pair_token": pair_token, "partner_name": partner_name, "partner_planet": partner_planet,
		"pregnancy": pregnancy, "bed_room": bed_room, "bed_index": bed_index, "irradiated": irradiated,
		"health": health, "temperature_notice": temperature_notice,
		"genome": Genetics.to_save(genome) if not genome.is_empty() else {},
		"mother_id": mother_id, "father_id": father_id, "mother_name": mother_name, "father_name": father_name,
		"workplace": workplace, "lifespan": lifespan, "generation": generation,
		"next_workplace": next_workplace, "next_prof": next_prof, "uid": uid,
	}


static func from_dict(d: Dictionary) -> Unit:
	var u := Unit.new()
	u.id = int(d["id"])
	u.name = str(d["name"])
	u.sex = int(d["sex"])
	var p: Array = d["pos"]
	u.pos = Vector2(float(p[0]), float(p[1]))
	var s: Dictionary = d.get("skills", {})
	for k in u.skills:
		u.skills[k] = float(s.get(k, 0.0))
	u.look = float(d.get("look", 0.0))
	u.energy = float(d.get("energy", 100.0))
	u.satiety = float(d.get("satiety", 100.0))
	u.profession = int(d.get("profession", Prof.ANY))
	# Старые профессии: копатель стал строителем, остальные — свободными.
	if u.profession == Prof.DIGGER:
		u.profession = Prof.BUILDER
	elif u.profession not in [Prof.BUILDER, Prof.HAULER, Prof.MINER]:
		u.profession = Prof.ANY
	u.child = bool(d.get("child", false))
	u.age = float(d.get("age", 0.0))
	u.partner_id = int(d.get("partner_id", 0))
	u.pair_token = str(d.get("pair_token", ""))
	u.partner_name = str(d.get("partner_name", ""))
	u.partner_planet = str(d.get("partner_planet", ""))
	u.pregnancy = float(d.get("pregnancy", -1.0))
	u.irradiated = bool(d.get("irradiated", false))
	u.bed_room = int(d.get("bed_room", 0))
	u.bed_index = int(d.get("bed_index", 0))
	u.health = float(d.get("health", 100.0))
	u.temperature_notice = int(d.get("temperature_notice", 0))
	var g: Dictionary = d.get("genome", {})
	if not g.is_empty():
		u.set_genome(Genetics.from_save(g))
	u.mother_id = int(d.get("mother_id", 0))
	u.father_id = int(d.get("father_id", 0))
	u.mother_name = str(d.get("mother_name", ""))
	u.father_name = str(d.get("father_name", ""))
	u.workplace = int(d.get("workplace", 0))
	u.next_workplace = int(d.get("next_workplace", 0))
	u.uid = str(d.get("uid", ""))
	u.next_prof = int(d.get("next_prof", -1))
	u.lifespan = float(d.get("lifespan", 0.0))
	u.generation = int(d.get("generation", 1))
	# Старое сохранение: взрослым — возраст молодого взрослого.
	if not u.child and u.age < CHILD_TIME:
		u.age = CHILD_TIME + 3600.0
	return u
