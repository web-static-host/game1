class_name MenuTerrain
extends WorldGen
## Улица следует рельефу. Под ней галереи соседних участков соединены переходами и лестницами.

const DISTRICT := 52
const JOINT := 3
const OPENING_DISTRICT := 0
const OPENING_ENTRANCE := 19
const OPENING_LOWER_STAIRS := 25
const OPENING_DINING_FLOOR := 3
const OPENING_GALLERY_FLOOR := 8
const STREET_ROOMS := [RoomType.LAB, RoomType.DINING, RoomType.HOME, RoomType.GRANARY, RoomType.FARM]
const WORKSHOPS := [RoomType.FORGE, RoomType.GENERATOR, RoomType.KILN, RoomType.HEARTH, RoomType.VENT, RoomType.DEGAS]
const SIDE_ROOMS := [RoomType.GRANARY, RoomType.FARM, RoomType.LAB, RoomType.STORAGE, RoomType.PUMP, RoomType.DINING]
const LOWER_ROOMS := [RoomType.STORAGE, RoomType.GRANARY, RoomType.FARM, RoomType.PUMP, RoomType.FORGE, RoomType.REFINERY]
const MATERIALS := ["wood", "stone", "brick", "iron"]
const LAKE_RADII := [5, 9, 12]
const LAKE_DEPTHS := [2, 3, 5]

var _layouts := {}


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


func stairs_x(district: int) -> int:
	if district == OPENING_DISTRICT:
		return OPENING_ENTRANCE
	var options := 6 if _lake_of_segment(district).is_empty() else 3
	return 18 + _style(district, 85, options)


func has_lift(district: int) -> bool:
	return district != OPENING_DISTRICT and _style(district, 77, 5) < 2


func route_shaft(district: int, from_y: int, to_y: int, use_lift: bool) -> int:
	var stairs := district * DISTRICT + stairs_x(district)
	if use_lift and has_lift(district) and mini(from_y, to_y) >= _lift_top(district) and maxi(from_y, to_y) <= _lift_bottom(district):
		return stairs + 1
	return stairs


func gallery_floor(district: int) -> int:
	if district == OPENING_DISTRICT:
		return OPENING_GALLERY_FLOOR
	return 10 + _style(district, 86, 4)


func side_floor(district: int) -> int:
	if district == OPENING_DISTRICT:
		return OPENING_DINING_FLOOR
	return mini(gallery_floor(district) - 4, height_of(district) + 3 + _style(district, 78, 4))


func deep_floor(district: int) -> int:
	var gallery := gallery_floor(district)
	return gallery if _style(district, 79, 4) == 1 else gallery + 4 + _style(district, 80, 3)


func loft_floor(district: int) -> int:
	return height_of(district) - 1 - 3 * (2 if district == 0 else _style(district, 81, 4))


func _lift_top(district: int) -> int:
	return height_of(district) - 1 if _style(district, 87, 2) == 1 else loft_floor(district)


func _lift_bottom(district: int) -> int:
	return gallery_floor(district) if _style(district, 88, 2) == 1 else deep_floor(district)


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
			lake = {"id": k, "cx": k * DISTRICT + 37 + _style(k, 89, 3), "w": LAKE_RADII[size],
				"depth": LAKE_DEPTHS[size], "level": height_of(k)}
		_lakes[k] = lake
	return _lakes[k]


func trim_layouts(first: int, last: int) -> void:
	for k: int in _lakes.keys():
		if k < first or k > last:
			_lakes.erase(k)
	for k: int in _layouts.keys():
		if k < first or k > last:
			_layouts.erase(k)


func feature_at(x: int) -> int:
	var feature := super.feature_at(x)
	if feature == FEATURE_NONE:
		return feature
	var district := district_at(x)
	var local := posmod(x, DISTRICT)
	var ground := height_of(district)
	for site in _layout(district):
		var r: Rect2i = site[0]
		if r.position.y < ground and local >= r.position.x - 1 and local < r.end.x + 1:
			return FEATURE_NONE
	return feature


func _layout(district: int) -> Array[Array]:
	if not _layouts.has(district):
		_layouts[district] = _make_layout(district)
	return _layouts[district]


func _make_layout(district: int) -> Array[Array]:
	if district == OPENING_DISTRICT:
		return _opening_layout()
	var yard := height_of(district) - 1
	var side := side_floor(district)
	var gallery := gallery_floor(district)
	var cellar := deep_floor(district)
	var loft := loft_floor(district)
	var stairs := stairs_x(district)
	var lift := has_lift(district)
	var right := stairs + (3 if lift else 1)
	var mat: String = MATERIALS[_style(district, 71, MATERIALS.size())]
	var street: int = STREET_ROOMS[_style(district, 72, STREET_ROOMS.size())]
	var stores: int = SIDE_ROOMS[_style(district, 73, SIDE_ROOMS.size())]
	var workshop: int = WORKSHOPS[_style(district, 74, WORKSHOPS.size())]
	var lower: int = LOWER_ROOMS[_style(district, 75, LOWER_ROOMS.size())]
	var lake := _lake_of_segment(district)
	var public_width := 3 * ((stairs - 14) / 3)
	var side_width := 6 + 3 * _style(district, 90, 2)
	var work_width := 6 + 3 * _style(district, 91, 2)
	var store_width := 6 + 3 * _style(district, 92, 2)
	var layout: Array[Array] = [
		_room(8, 6, yard, RoomType.HOME, "wood"),
		_room(stairs - public_width, public_width, yard, street, mat),
		_shaft(stairs, loft, cellar, Project.Kind.TUNNEL, "wood" if lift else mat),
		_room(stairs - side_width, side_width, side, stores, mat),
		_room(stairs - work_width, work_width, gallery, workshop, "brick"),
		_room(right, store_width, gallery, lower, "stone"),
	]
	if lift:
		layout.append(_shaft(stairs + 1, _lift_top(district), _lift_bottom(district), Project.Kind.LIFT, "iron"))
	var previous_gallery := gallery_floor(district - 1)
	if previous_gallery == gallery:
		layout.append(_passage(0, stairs - work_width, gallery, Project.Kind.TUNNEL, mat))
	else:
		layout.append(_passage(0, JOINT, previous_gallery, Project.Kind.TUNNEL, mat))
		layout.append(_shaft(JOINT, mini(previous_gallery, gallery) - 2, maxi(previous_gallery, gallery), Project.Kind.TUNNEL, mat))
		layout.append(_passage(JOINT + 1, stairs - work_width - JOINT - 1, gallery, Project.Kind.TUNNEL, mat))
	for floor_y in range(yard - 3, loft - 1, -3):
		var width := 6 + 3 * _style(district, 93 + floor_y - yard, 2)
		var use := RoomType.HOME if floor_y != loft else street
		layout.append(_room(stairs - width, width, floor_y, use, mat))
	if _style(district, 76, 3) != 0:
		layout.append(_room(right, 6 + 3 * _style(district, 94, 2), side, RoomType.FARM, "brick"))
	if cellar > gallery:
		var width := 6 + 3 * _style(district, 95, 2)
		layout.append(_room(stairs - width, width, cellar, lower, mat))
		if not lift or _lift_bottom(district) == cellar:
			layout.append(_passage(right, width, cellar, Project.Kind.MINE, mat))
	var x := right + store_width
	if lake.is_empty():
		layout.append(_room(maxi(24, right), 9, yard, RoomType.DINING, "wood"))
		if _style(district, 82, 3) != 0:
			layout.append(_room(38, 6 + 3 * _style(district, 96, 2), yard, RoomType.HOME, mat))
		var width := 6 + 3 * _style(district, 97, 2)
		layout.append(_room(x, width, gallery, stores, mat))
		x += width
	else:
		var span := lake_water_span(lake) - Vector2i.ONE * district * DISTRICT
		layout.append([Rect2i(span.x - 1, yard, span.y - span.x + 3, 1), Project.Kind.BRIDGE, RoomType.NONE, "wood"])
	var kind := Project.Kind.MINE if not lake.is_empty() or _style(district, 98, 3) == 0 else Project.Kind.TUNNEL
	layout.append(_passage(x, DISTRICT - x, gallery, kind, mat))
	return layout


func _opening_layout() -> Array[Array]:
	var street := height_of(OPENING_DISTRICT) - 1
	var dining := OPENING_DINING_FLOOR
	var gallery := OPENING_GALLERY_FLOOR
	var west_gallery := gallery_floor(OPENING_DISTRICT - 1)
	var lake := lake_water_span(_lake_of_segment(OPENING_DISTRICT))
	# Обе лестницы соединяет короткий ход возле столовой. Галерея продолжается за мостом.
	return [
		_room(8, 6, street, RoomType.HOME, "wood"),
		_room(18, 6, street, RoomType.HOME, "brick"),
		_room(21, 3, street - 3, RoomType.HOME, "wood"),
		_room(7, 3, dining, RoomType.STORAGE, "stone"),
		_room(10, 9, dining, RoomType.DINING, "wood"),
		_passage(OPENING_ENTRANCE + 1, OPENING_LOWER_STAIRS - OPENING_ENTRANCE - 1,
			dining, Project.Kind.TUNNEL, "wood"),
		_passage(0, JOINT, west_gallery, Project.Kind.TUNNEL, "stone"),
		_shaft(JOINT, gallery - 2, west_gallery, Project.Kind.TUNNEL, "stone"),
		_passage(JOINT + 1, 10 - JOINT - 1, gallery, Project.Kind.TUNNEL, "wood"),
		_room(10, 6, gallery, RoomType.FORGE, "brick"),
		_passage(16, 6, gallery, Project.Kind.TUNNEL, "stone"),
		_room(22, 3, gallery, RoomType.HEARTH, "brick"),
		_room(OPENING_LOWER_STAIRS + 1, 9, gallery, RoomType.FARM, "stone"),
		_room(35, 6, gallery, RoomType.GRANARY, "wood"),
		_passage(41, 3, gallery, Project.Kind.TUNNEL, "stone"),
		_room(44, 6, gallery, RoomType.STORAGE, "brick"),
		[Rect2i(50, gallery - 1, DISTRICT - 50, 2), Project.Kind.TUNNEL, RoomType.NONE, "wood"],
		_shaft(OPENING_ENTRANCE, street, dining, Project.Kind.TUNNEL, "wood"),
		_shaft(OPENING_LOWER_STAIRS, dining - 2, gallery, Project.Kind.TUNNEL, "wood"),
		[Rect2i(lake.x - 1, street, lake.y - lake.x + 3, 1), Project.Kind.BRIDGE, RoomType.NONE, "wood"],
	]


static func _room(x: int, width: int, floor_y: int, purpose: int, material: String) -> Array:
	return [Rect2i(x, floor_y - 2, width, 3), Project.Kind.ROOM, purpose, material]


static func _passage(x: int, width: int, floor_y: int, kind: Project.Kind, material: String) -> Array:
	return [Rect2i(x, floor_y - 2, width, 3), kind, RoomType.NONE, material]


static func _shaft(x: int, top: int, bottom: int, kind: Project.Kind, material: String) -> Array:
	return [Rect2i(x, top, 2 if kind == Project.Kind.LIFT else 1, bottom - top + 1), kind, RoomType.NONE, material]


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
	if area.end.y <= -14 or area.position.y > 19:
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
