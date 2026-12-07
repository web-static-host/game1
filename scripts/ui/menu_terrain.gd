class_name MenuTerrain
extends WorldGen
## Сплошная улица, два общих подземных этажа и сквозные лестницы фонового поселения.

const DISTRICT := 32
const SHAFT := 9
const STREET_FLOOR := -1
const UPPER_FLOOR := 4
const LOWER_FLOOR := 9
const STREET_ROOMS := [RoomType.DINING, RoomType.LAB, RoomType.HOME]
const WORKSHOPS := [RoomType.HEARTH, RoomType.FORGE, RoomType.GENERATOR, RoomType.KILN]
const UPPER_ROOMS := [RoomType.FARM, RoomType.LAB, RoomType.GRANARY, RoomType.STORAGE]
const LOWER_ROOMS := [RoomType.STORAGE, RoomType.GRANARY, RoomType.FARM, RoomType.PUMP]
const MATERIALS := ["wood", "stone", "brick"]


func _init() -> void:
	super(58)
	planet = planet.duplicate()
	planet["lakes"] = false


static func district_at(x: float) -> int:
	return floori(x / DISTRICT)


func surface_y(_x: int) -> int:
	return 0


func land_y(_x: int) -> int:
	return 0


func feature_at(x: int) -> int:
	var local := posmod(x, DISTRICT)
	if local in [0, 7, 8, 20, 21, 22, 23, 30, 31]:
		return super.feature_at(x)
	return FEATURE_NONE


func _layout(district: int) -> Array[Array]:
	var mat: String = MATERIALS[_style(district, 71, MATERIALS.size())]
	var upper: int = UPPER_ROOMS[_style(district, 72, UPPER_ROOMS.size())]
	var workshop: int = WORKSHOPS[_style(district, 73, WORKSHOPS.size())]
	var street: int = STREET_ROOMS[_style(district, 74, STREET_ROOMS.size())]
	var lower: int = LOWER_ROOMS[_style(district, 75, LOWER_ROOMS.size())]
	var mine := _style(district, 76, 3) == 0
	var layout: Array[Array] = [
		[Rect2i(1, -3, 6, 3), Project.Kind.ROOM, RoomType.HOME, "wood"],
		[Rect2i(11, -3, 9, 3), Project.Kind.ROOM, street, mat],
		[Rect2i(24, -3, 6, 3), Project.Kind.ROOM, RoomType.HOME, "brick"],
		[Rect2i(SHAFT, 0, 1, LOWER_FLOOR + 1), Project.Kind.TUNNEL, RoomType.NONE, "wood"],
		[Rect2i(0, UPPER_FLOOR - 2, 9, 3), Project.Kind.ROOM, upper, mat],
		[Rect2i(10, UPPER_FLOOR - 2, 9, 3), Project.Kind.ROOM, workshop, "brick"],
		[Rect2i(19, UPPER_FLOOR - 2, 9, 3), Project.Kind.ROOM, RoomType.STORAGE, "stone"],
		[Rect2i(28, UPPER_FLOOR - 2, 4, 3), Project.Kind.TUNNEL, RoomType.NONE, "wood"],
		[Rect2i(0, LOWER_FLOOR - 2, 9, 3), Project.Kind.ROOM, lower, "stone"],
		[Rect2i(10, LOWER_FLOOR - 2, 9, 3), Project.Kind.ROOM, RoomType.STORAGE, mat],
		[Rect2i(19, LOWER_FLOOR - 2, 9, 3), Project.Kind.MINE if mine else Project.Kind.ROOM, RoomType.NONE if mine else RoomType.GRANARY, "stone"],
		[Rect2i(28, LOWER_FLOOR - 2, 4, 3), Project.Kind.TUNNEL, RoomType.NONE, "wood"],
	]
	if _style(district, 77, 3) != 1:
		layout.append([Rect2i(1, -6, 6, 3), Project.Kind.ROOM, RoomType.HOME, "wood"])
	return layout


func _style(district: int, salt: int, choices: int) -> int:
	return 0 if district == 0 else int(hash01(district, salt, world_seed) * choices)


func buildings(district: int) -> Array[Project]:
	var out: Array[Project] = []
	for site in _layout(district):
		var p := Project.new()
		p.rect = site[0]
		p.rect.position.x += district * DISTRICT
		p.kind = site[1]
		p.purpose = site[2]
		p.material = site[3]
		p.phase = Project.Phase.DONE
		p.lit = p.kind == Project.Kind.ROOM
		if p.purpose == RoomType.STORAGE:
			p.held = {"wood": 46, "iron": 40, "stone": 51}
		elif p.purpose == RoomType.GRANARY:
			p.held = {"food": 45, "fish": 32, "berries": 29}
		out.append(p)
	return out


func generate_chunk(cx: int, cy: int) -> ChunkData:
	var chunk := super.generate_chunk(cx, cy)
	for i in chunk.flags.size():
		chunk.flags[i] |= ChunkData.F_REVEALED
	var area := Rect2i(Vector2i(cx, cy) * SIZE, Vector2i.ONE * SIZE)
	if area.end.y <= 0 or area.position.y > LOWER_FLOOR:
		return chunk
	for district in range(district_at(area.position.x), district_at(area.end.x - 1) + 1):
		for site in _layout(district):
			var rect: Rect2i = site[0]
			rect.position.x += district * DISTRICT
			var cut := area.intersection(rect)
			for y in range(cut.position.y, cut.end.y):
				for x in range(cut.position.x, cut.end.x):
					chunk.flags[ChunkData.idx(x - area.position.x, y - area.position.y)] |= ChunkData.F_DUG
	return chunk
