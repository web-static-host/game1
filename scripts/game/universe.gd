class_name Universe
extends RefCounted
## Все миры игры: Земля и колонии на других планетах, плюс ракеты в полёте.
## Время идёт во всех мирах одновременно; переключается только то, что на экране.

## Ракета долетела: колония на планете (новая или та же).
signal arrived(planet: String, colony: Colony, new_world: bool)

## [{"planet": id, "world": WorldData, "colony": Colony}] — Земля всегда первая.
var worlds: Array = []
## Полёты: {"planet", "crew": [гаврики], "cargo": {ресурс: n}, "research": [...], "left": сек}.
var flights: Array = []
## Семя Земли — от него семена других планет.
var base_seed := 0
var findings := {}


func register_finding(key: String) -> bool:
	if key.is_empty() or findings.has(key):
		return false
	findings[key] = true
	return true


func add_world(planet: String, world: WorldData, colony: Colony) -> Dictionary:
	var e := {"planet": planet, "world": world, "colony": colony}
	worlds.append(e)
	# Колонии спрашивают, жива ли пара разлучённого гаврика на другой планете.
	Colony.pair_finder = partner_planet
	return e


## На какой планете живёт пара (знак token) гаврика me; "" — нигде (умерла).
func partner_planet(token: String, me: Unit) -> String:
	for e in worlds:
		for o: Unit in (e["colony"] as Colony).units:
			if o != me and o.pair_token == token:
				return str(e["planet"])
	return ""


func entry(planet: String) -> Dictionary:
	for e in worlds:
		if e["planet"] == planet:
			return e
	return {}


func reward_boost_world() -> Dictionary:
	for e in worlds:
		if (e["colony"] as Colony).reward_boost.kind != RewardBoost.Kind.NONE:
			return e
	return {}


## В старых сохранениях могло работать по одному бонусу на планету.
func restore_reward_boosts(preferred_planet: String) -> void:
	var active: RewardBoost
	for e in worlds:
		var colony: Colony = e["colony"]
		colony.tick_reward_boost(0.0)
		var boost := colony.reward_boost
		if boost.kind == RewardBoost.Kind.NONE:
			continue
		if active == null:
			active = boost
		elif e["planet"] == preferred_planet:
			active.finish()
			active = boost
		else:
			boost.finish()


## Семя мира планеты: своё, но всегда одно и то же для этой игры.
func seed_for(planet: String) -> int:
	return (base_seed * 1103515245 + planet.hash()) & 0x7FFFFFFF


func send(flight: Dictionary) -> void:
	flights.append(flight)


## Время идёт: ракеты летят и садятся.
func update(dt: float) -> void:
	for f in flights.duplicate():
		f["left"] = float(f["left"]) - dt
		if f["left"] <= 0.0:
			flights.erase(f)
			_arrive(f)


## Наука общая на все планеты: у всех колоний один и тот же объект (учёные любой планеты
## копят очки в одну технологию, изученное действует везде). Старые сохранения: изученное
## на всех планетах объединяется, накопленные очки — наибольшие.
func share_research() -> void:
	if worlds.is_empty():
		return
	var shared: Research = (worlds[0]["colony"] as Colony).research
	for e in worlds:
		var c: Colony = e["colony"]
		if c.research == shared:
			continue
		for t in c.research.done:
			shared.learn(t)
		for t in c.research.spent:
			if not shared.done.has(t):
				shared.spent[t] = maxf(float(shared.spent.get(t, 0.0)), float(c.research.spent[t]))
		if shared.current.is_empty() and not c.research.current.is_empty() and not shared.done.has(c.research.current):
			shared.current = c.research.current
		c.research = shared


func _arrive(f: Dictionary) -> void:
	var planet: String = f["planet"]
	var e := entry(planet)
	if e.is_empty():
		var world := WorldData.new(WorldGen.new(seed_for(planet), WorldGen.LATEST, planet))
		var colony := Colony.new(world)
		colony.start_planet(0, f)
		if not worlds.is_empty():
			colony.research = (worlds[0]["colony"] as Colony).research
		add_world(planet, world, colony)
		arrived.emit(planet, colony, true)
	else:
		(e["colony"] as Colony).receive_flight(f)
		arrived.emit(planet, e["colony"], false)


## Колонии на планетах, где не осталось ни одного гаврика (и туда никто не летит), убираем.
func prune_dead() -> Array[String]:
	var gone: Array[String] = []
	for e in worlds.duplicate():
		if e["planet"] == "earth" or not (e["colony"] as Colony).units.is_empty():
			continue
		var coming := false
		for f in flights:
			if f["planet"] == e["planet"]:
				coming = true
		if not coming:
			worlds.erase(e)
			gone.append(e["planet"])
	return gone


## Сохранение миров кроме Земли (она — в основной части сохранения) и полётов.
func to_dict(cameras: Dictionary) -> Dictionary:
	var ws := []
	for e in worlds:
		if e["planet"] == "earth":
			continue
		var d := SaveSystem.serialize(e["world"], e["colony"], cameras.get(e["planet"], Vector2i.ZERO))
		d["planet"] = e["planet"]
		ws.append(d)
	return {"worlds": ws, "flights": flights.duplicate(true), "findings": findings.keys()}


func load_dict(d: Dictionary) -> void:
	for wd in d.get("worlds", []):
		var planet := str(wd.get("planet", "mars"))
		var gen := int(wd.get("gen", WorldGen.LATEST))
		# Миры планет версии 8 получают свои породы (версия 9 отличается только ими): выкопанное
		# и построенное хранится в сохранении и остаётся, нетронутая порода — уже планетная.
		if gen == 8:
			gen = 9
		var world := WorldData.new(WorldGen.new(int(wd["seed"]), gen, planet))
		var colony := Colony.new(world)
		SaveSystem.apply(wd, world, colony)
		add_world(planet, world, colony)
	for key in d.get("findings", []):
		register_finding(str(key))
	# Старые сохранения уже знают эти породы и секреты.
	for e in worlds:
		var colony: Colony = e["colony"]
		for material in colony.discovered:
			register_finding(Colony.finding_id(int(material)))
		if colony.known_resources.has("ruby"):
			register_finding(Colony.finding_id(Mat.RUBY))
	for f in d.get("flights", []):
		# Стали больше нет: в грузе старых полётов она — железо.
		# Ракеты летят мгновенно: летевшие в старом сохранении садятся сразу.
		var fl: Dictionary = Colony.steel_to_iron(f)
		fl["left"] = 0.0
		flights.append(fl)
