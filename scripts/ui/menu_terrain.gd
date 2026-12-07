class_name MenuTerrain
extends WorldGen
## Улица следует рельефу и пересекает озёра по мостам. Нижняя галерея связывает все участки.

const DISTRICT := 52
const SHAFT := 20
const GALLERY := 10
const STREET_ROOMS := [RoomType.LAB, RoomType.DINING, RoomType.HOME]
const WORKSHOPS := [RoomType.FORGE, RoomType.GENERATOR, RoomType.KILN, RoomType.HEARTH]
const SIDE_ROOMS := [RoomType.GRANARY, RoomType.FARM, RoomType.LAB, RoomType.STORAGE]
const LOWER_ROOMS := [RoomType.STORAGE, RoomType.GRANARY, RoomType.FARM, RoomType.PUMP]
const MATERIALS := ["wood", "stone", "brick"]
const LAKE_RADII := [5, 9, 12]
const LAKE_DEPTHS := [2, 3, 5]


func _init() -> void:
	super(58)
	_lake_segment = DISTRICT


static func district_at(x: float) -> int:
	return floori(x / DISTRICT)


func height_of(district: int) -> int:
	match district:
		-1:
			return 2
		0:
			return 0
		1:
			return -2
	return _style(district, 70, 5) - 2


func side_floor(district: int) -> int:
	return mini(GALLERY - 4, height_of(district) + 3 + _style(district, 78, 4))


func deep_floor(district: int) -> int:
	return GALLERY if _style(district, 79, 3) == 1 else GALLERY + 4 + _style(district, 80, 2)


func loft_floor(district: int) -> int:
	return height_of(district) - (7 if _style(district, 81, 3) == 0 else 1)


func relief(x: float) -> float:
	var district := district_at(x)
	var blend := minf(1.0, fposmod(x, DISTRICT) / 8.0)
	return lerpf(height_of(district - 1), height_of(district), blend)


func _base_surface(x: int) -> int:
	return roundi(relief(x))


func _lake_of_segment(k: int) -> Dictionary:
	if not _lakes.has(k):
		var lake := {}
		var size := posmod(k, LAKE_RADII.size()) if k in [0, 1, 2] else _style(k, 84, LAKE_RADII.size())
		if k in [0, 1, 2] or _style(k, 83, 5) < 2:
			lake = {"id": k, "cx": k * DISTRICT + 37, "w": LAKE_RADII[size],
				"depth": LAKE_DEPTHS[size], "level": height_of(k)}
		_lakes[k] = lake
	return _lakes[k]


func trim_lakes(first: int, last: int) -> void:
	for k: int in _lakes.keys():
		if k < first or k > last:
			_lakes.erase(k)


func feature_at(x: int) -> int:
	var local := posmod(x, DISTRICT)
	if local >= 8 and local <= 21:
		return FEATURE_NONE
	if _lake_of_segment(district_at(x)).is_empty() and ((local >= 24 and local < 33) or (local >= 36 and local < 45)):
		return FEATURE_NONE
	return super.feature_at(x)


func _layout(district: int) -> Array[Array]:
	var yard := height_of(district) - 1
	var side := side_floor(district)
	var cellar := deep_floor(district)
	var loft := loft_floor(district)
	var lift := _style(district, 77, 3) == 0
	var right := SHAFT + (2 if lift else 1)
	var mat: String = MATERIALS[_style(district, 71, MATERIALS.size())]
	var street: int = STREET_ROOMS[_style(district, 72, STREET_ROOMS.size())]
	var stores: int = SIDE_ROOMS[_style(district, 73, SIDE_ROOMS.size())]
	var workshop: int = WORKSHOPS[_style(district, 74, WORKSHOPS.size())]
	var lower: int = LOWER_ROOMS[_style(district, 75, LOWER_ROOMS.size())]
	var lake := _lake_of_segment(district)
	var layout: Array[Array] = [
		_room(8, 6, yard, RoomType.HOME, "wood"),
		_room(14, 6, yard, street, mat),
		[Rect2i(SHAFT, loft, right - SHAFT, cellar - loft + 1), Project.Kind.LIFT if lift else Project.Kind.TUNNEL, RoomType.NONE, "iron" if lift else "wood"],
		_room(11, 9, side, stores, mat),
		_passage(0, 8, GALLERY),
		_room(8, 12, GALLERY, workshop, "brick"),
		_room(right, 9, GALLERY, lower, "stone"),
	]
	if loft < yard:
		layout.append(_room(11, 9, yard - 3, RoomType.HOME, "wood"))
		layout.append(_room(14, 6, loft, RoomType.LAB, mat))
	if _style(district, 76, 3) != 0:
		layout.append(_room(right, 6, side, RoomType.FARM, "brick"))
	if cellar > GALLERY:
		layout.append(_room(11, 9, cellar, lower, mat))
	if lake.is_empty():
		layout.append(_room(24, 9, yard, RoomType.DINING, "wood"))
		if _style(district, 82, 3) != 0:
			layout.append(_room(36, 9, yard, RoomType.HOME, mat))
		layout.append(_room(right + 9, 9, GALLERY, RoomType.LAB, mat))
		layout.append(_passage(right + 18, DISTRICT - right - 18, GALLERY))
	else:
		var span := lake_water_span(lake) - Vector2i.ONE * district * DISTRICT
		layout.append([Rect2i(span.x, yard, span.y - span.x + 1, 1), Project.Kind.BRIDGE, RoomType.NONE, "wood"])
		layout.append(_passage(right + 9, DISTRICT - right - 9, GALLERY, Project.Kind.MINE))
	return layout


static func _room(x: int, width: int, floor_y: int, purpose: int, material: String) -> Array:
	return [Rect2i(x, floor_y - 2, width, 3), Project.Kind.ROOM, purpose, material]


static func _passage(x: int, width: int, floor_y: int, kind := Project.Kind.TUNNEL) -> Array:
	return [Rect2i(x, floor_y - 2, width, 3), kind, RoomType.NONE, "wood"]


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
	if area.end.y <= -11 or area.position.y > GALLERY + 5:
		return chunk
	for district in range(district_at(area.position.x), district_at(area.end.x - 1) + 1):
		for site in _layout(district):
			if site[1] == Project.Kind.BRIDGE:
				continue
			var rect: Rect2i = site[0]
			rect.position.x += district * DISTRICT
			var cut := area.intersection(rect)
			for y in range(cut.position.y, cut.end.y):
				for x in range(cut.position.x, cut.end.x):
					chunk.flags[ChunkData.idx(x - area.position.x, y - area.position.y)] |= ChunkData.F_DUG
	return chunk
