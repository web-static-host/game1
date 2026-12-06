class_name MenuTerrain
extends WorldGen
## Районы фоновой колонии. Рельеф, выработки и комнаты восстанавливаются по номеру района.

const DISTRICT := 48
const SHAFT := 20
const UPPER := 2
const LOWER := 7
const STREET := [RoomType.HOME, RoomType.DINING, RoomType.LAB]
const WORKSHOPS := [RoomType.HEARTH, RoomType.FORGE, RoomType.GENERATOR, RoomType.KILN]
const UPPER_ROOMS := [RoomType.FARM, RoomType.STORAGE, RoomType.LAB, RoomType.GRANARY]
const DEEP_ROOMS := [RoomType.STORAGE, RoomType.PUMP, RoomType.GRANARY, RoomType.FARM]
const MATERIALS := ["wood", "stone", "brick", "stone"]


func _init() -> void:
	super(58)
	planet = planet.duplicate()
	planet["lakes"] = false


static func district_at(x: float) -> int:
	return floori(x / DISTRICT)


func ground(district: int) -> int:
	return roundi(sin(district * 0.83) * 2.0 + sin(district * 1.77) * 0.55)


func surface_y(x: int) -> int:
	var district := district_at(x)
	return roundi(lerpf(ground(district - 1), ground(district),
		smoothstep(0.0, 7.0, float(posmod(x, DISTRICT)))))


func land_y(x: int) -> int:
	return surface_y(x)


func feature_at(x: int) -> int:
	var local := posmod(x, DISTRICT)
	if (local >= 8 and local <= 17) or (local >= 19 and local <= 21) or (local >= 24 and local <= 31):
		return FEATURE_NONE
	return super.feature_at(x)


func buildings(district: int) -> Array[Project]:
	var base := Vector2i(district * DISTRICT, ground(district))
	var variant := _style(district, 71, UPPER_ROOMS.size())
	var streets := _style(district, 72, STREET.size())
	var workshop := _style(district, 73, WORKSHOPS.size())
	var deep := _style(district, 74, DEEP_ROOMS.size())
	var mat: String = MATERIALS[variant]
	var out: Array[Project] = [
		_building(base, 8, -3, 9, 3, Project.Kind.ROOM, STREET[streets], "wood"),
		_building(base, 25, -3, 6, 3, Project.Kind.ROOM, STREET[(streets + 1) % STREET.size()], mat),
		_building(base, SHAFT, 0, 1, LOWER + 3, Project.Kind.TUNNEL, RoomType.NONE, "wood"),
		_building(base, SHAFT - 9, UPPER, 9, 3, Project.Kind.ROOM, UPPER_ROOMS[variant], mat),
		_building(base, SHAFT + 1, UPPER, 9, 3, Project.Kind.ROOM, WORKSHOPS[workshop], "brick"),
		_building(base, SHAFT - 6, LOWER, 6, 3, Project.Kind.ROOM, DEEP_ROOMS[deep], mat),
		_building(base, SHAFT + 1, LOWER, 12, 3, Project.Kind.MINE, RoomType.NONE, "stone"),
	]
	if variant % 2 == 0:
		out.append(_building(base, 10, -6, 6, 3, Project.Kind.ROOM, RoomType.HOME, "wood"))
	return out


func _style(district: int, salt: int, choices: int) -> int:
	return 0 if district == 0 else int(hash01(district, salt, world_seed) * choices)


static func _building(base: Vector2i, x: int, y: int, width: int, height: int,
		kind: Project.Kind, purpose: int, material: String) -> Project:
	var p := Project.new()
	p.kind = kind
	p.phase = Project.Phase.DONE
	p.rect = Rect2i(base + Vector2i(x, y), Vector2i(width, height))
	p.purpose = purpose
	p.material = material
	p.lit = kind == Project.Kind.ROOM
	if purpose == RoomType.STORAGE:
		p.held = {"wood": 46, "iron": 40, "stone": 51}
	elif purpose == RoomType.GRANARY:
		p.held = {"food": 45, "fish": 32, "berries": 29}
	return p


func generate_chunk(cx: int, cy: int) -> ChunkData:
	var chunk := super.generate_chunk(cx, cy)
	for i in chunk.flags.size():
		chunk.flags[i] |= ChunkData.F_REVEALED
	var area := Rect2i(Vector2i(cx, cy) * SIZE, Vector2i.ONE * SIZE)
	for district in range(district_at(area.position.x), district_at(area.end.x - 1) + 1):
		for p in buildings(district):
			var cut := area.intersection(p.rect)
			for y in range(cut.position.y, cut.end.y):
				for x in range(cut.position.x, cut.end.x):
					chunk.flags[ChunkData.idx(x - area.position.x, y - area.position.y)] |= ChunkData.F_DUG
	return chunk
