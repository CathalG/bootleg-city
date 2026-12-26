extends RefCounted
class_name CityGrid
## Owns the grid of Blocks and generates the starting city.

var width: int
var height: int
var blocks: Dictionary = {}   ## "x,y" -> Block

const SLOTS_PER_BLOCK := 8   ## the ring around the centre; the centre is reserved for an illegal racket (later)
const RESIDENCE_SHARE_MIN := 0.15
const RESIDENCE_SHARE_MAX := 0.55   ## each block rolls its own share, so some blocks are mostly housing


func _init(w: int, h: int) -> void:
	width = w
	height = h


## Street line numbers (0..max(width, height)) that are tram avenues: the
## city's edges and two cross avenues. The view widens them; nothing is ever
## built over them.
func avenue_lines() -> Array:
	var count := maxi(width, height)
	return [0, count, int(round(count * 0.3)), int(round(count * 0.7))]


static func key(x: int, y: int) -> String:
	return "%d,%d" % [x, y]


func get_block(x: int, y: int) -> Block:
	return blocks.get(key(x, y))


func get_adjacent_blocks(x: int, y: int) -> Array:
	var result: Array = []
	for offset in [[0, -1], [0, 1], [-1, 0], [1, 0]]:
		var b := get_block(x + offset[0], y + offset[1])
		if b:
			result.append(b)
	return result


## Water runs along the -v edge of the map (behind row 0): that row is the
## waterfront. The elevated motorway runs along the street line between rows
## motorway_line - 1 and motorway_line. Both are fixed by the map, not rolled.
var motorway_line := -1

const STATION_SLOT := 4              ## the near corner
const STATION_NAMES := ["1st Precinct Station", "2nd Precinct Station", "3rd Precinct Station", "4th Precinct Station"]
const PARK_COUNT := 3
const CHURCH_COUNT := 3
const CHURCH_NAMES := ["St. Brendan's Church", "Holy Trinity Church", "St. Columba's Church",
		"Our Lady of Sorrows", "St. Kevin's Church", "St. Stanislaus Church"]


func generate(rng: RandomNumberGenerator) -> void:
	blocks.clear()
	motorway_line = height / 2
	for y in range(height):
		for x in range(width):
			var block := Block.new()
			block.block_id = key(x, y)
			block.grid_x = x
			block.grid_y = y
			blocks[block.block_id] = block
	_plan_zones(rng)
	_plan_shapes(rng)
	for block: Block in blocks.values():
		match block.shape:
			Block.Shape.STREET:
				_fill_street_block(block, rng)
			Block.Shape.LANDMARK, Block.Shape.DOUBLE:
				_fill_big(block, rng)
	_place_stations(rng.seed)


## Neighbourhoods as connected patches: the waterfront is docks (all of row 0
## and a stretch of row 1), one office quarter round the middle, a nightlife
## strip or two, and tenements everywhere else.
func _plan_zones(rng: RandomNumberGenerator) -> void:
	for b: Block in blocks.values():
		b.zone = "tenement"
	for x in range(width):
		get_block(x, 0).zone = "docks"
	var run := rng.randi_range(3, 5)
	var x0 := rng.randi_range(1, width - 1 - run)
	for x in range(x0, x0 + run):
		get_block(x, 1).zone = "docks"
	_grow_zone("offices", Vector2i(width / 2 + rng.randi_range(-1, 0), height / 2 + rng.randi_range(0, 1)),
			int(width * height * 0.14), rng)
	_grow_zone("nightlife", Vector2i(rng.randi_range(1, 3), rng.randi_range(2, 4)), int(width * height * 0.09), rng)
	_grow_zone("nightlife", Vector2i(rng.randi_range(width - 4, width - 2), rng.randi_range(height - 4, height - 2)),
			int(width * height * 0.05), rng)


func _grow_zone(zone: String, seed_at: Vector2i, count: int, rng: RandomNumberGenerator) -> void:
	var start := get_block(clampi(seed_at.x, 0, width - 1), clampi(seed_at.y, 0, height - 1))
	if start == null or start.zone != "tenement":
		return
	start.zone = zone
	var have: Array[Block] = [start]
	var guard := 0
	while have.size() < count and guard < 400:
		guard += 1
		var from: Block = have[rng.randi() % have.size()]
		var options: Array = get_adjacent_blocks(from.grid_x, from.grid_y).filter(func(n): return n.zone == "tenement")
		if options.is_empty():
			continue
		var pick: Block = options[rng.randi() % options.size()]
		pick.zone = zone
		have.append(pick)


## Big buildings and parks. Never on a gang's starting block, never touching
## another special block (so they read as separate places).
func _plan_shapes(rng: RandomNumberGenerator) -> void:
	var reserved := {}
	for p in get_starting_positions(4):
		reserved[Vector2i(p[0], p[1])] = true
	var taken := {}
	var is_free := func(c: Vector2i) -> bool:
		if c.x < 0 or c.y < 0 or c.x >= width or c.y >= height or reserved.has(c):
			return false
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				if taken.has(c + Vector2i(dx, dy)):
					return false
		return true
	# The pier warehouse: two waterfront blocks side by side along the quay.
	for attempt in 40:
		var x := rng.randi_range(2, width - 4)
		var back := Vector2i(x, 0)
		var front := Vector2i(x + 1, 0)
		if avenue_lines().has(x + 1) or x + 1 == motorway_line:
			continue                      ## the street it builds over must be a side street
		if is_free.call(back) and is_free.call(front):
			var a := get_block(front.x, front.y)
			var n := get_block(back.x, back.y)
			a.shape = Block.Shape.DOUBLE
			n.shape = Block.Shape.ANNEX
			a.partner_id = n.block_id
			n.partner_id = a.block_id
			taken[back] = true
			taken[front] = true
			break
	# A works on the second row of the docks.
	var docks: Array = blocks.values().filter(func(b): return b.zone == "docks" and b.grid_y == 1)
	_shuffle(docks, rng)
	for b: Block in docks:
		var c := Vector2i(b.grid_x, b.grid_y)
		if is_free.call(c):
			b.shape = Block.Shape.LANDMARK
			b.set_meta("landmark", Business.EconType.FACTORY)
			taken[c] = true
			break
	# Parks: one in the office quarter, the rest among the tenements.
	var parks := 0
	for want in ["offices", "tenement", "tenement", "tenement", "nightlife"]:
		if parks >= PARK_COUNT:
			break
		var pool: Array = blocks.values().filter(func(b): return b.zone == want and b.grid_y >= 2)
		_shuffle(pool, rng)
		for b: Block in pool:
			var c := Vector2i(b.grid_x, b.grid_y)
			if b.shape == Block.Shape.STREET and is_free.call(c):
				b.shape = Block.Shape.PARK
				taken[c] = true
				parks += 1
				break
	# Churches, in the tenements where the parishes are.
	var churches := 0
	var pool: Array = blocks.values().filter(func(b): return b.zone == "tenement" and b.grid_y >= 2)
	_shuffle(pool, rng)
	for b: Block in pool:
		if churches >= CHURCH_COUNT:
			break
		var c := Vector2i(b.grid_x, b.grid_y)
		if b.shape == Block.Shape.STREET and is_free.call(c):
			b.shape = Block.Shape.LANDMARK
			b.set_meta("landmark", Business.EconType.CHURCH)
			taken[c] = true
			churches += 1


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


func _fill_street_block(block: Block, rng: RandomNumberGenerator) -> void:
	var homes: Array = BusinessDefs.ZONE_MIX.get(block.zone, {}).get("homes", [RESIDENCE_SHARE_MIN, RESIDENCE_SHARE_MAX])
	var residence_share := rng.randf_range(homes[0], homes[1])
	for i in range(SLOTS_PER_BLOCK):
		var biz := Business.new()
		biz.business_id = "%s_s%d" % [block.block_id, i]
		biz.status = Business.Status.NEUTRAL
		biz.resistance = rng.randf_range(0.1, 0.6)
		if rng.randf() < residence_share:
			biz.econ_type = Business.EconType.RESIDENCE
		else:
			biz.econ_type = BusinessDefs.roll_type(rng, block.zone)
		biz.gross_income = BusinessDefs.roll_income(biz.econ_type, rng)
		biz.base_protection_revenue = int(round(biz.gross_income * BusinessDefs.PROTECTION_RATE))
		biz.display_name = BusinessDefs.display_name(biz.econ_type)
		block.businesses.append(biz)


## A landmark or the double block's one building (always slot 0).
func _fill_big(block: Block, rng: RandomNumberGenerator) -> void:
	var biz := Business.new()
	biz.business_id = "%s_s0" % block.block_id
	biz.status = Business.Status.NEUTRAL
	if block.shape == Block.Shape.DOUBLE:
		biz.econ_type = Business.EconType.DOCK_SHED
	else:
		biz.econ_type = block.get_meta("landmark", Business.EconType.CHURCH)
	biz.resistance = rng.randf_range(0.6, 0.9) if biz.econ_type == Business.EconType.CHURCH else rng.randf_range(0.35, 0.7)
	biz.gross_income = BusinessDefs.roll_income(biz.econ_type, rng)
	biz.base_protection_revenue = int(round(biz.gross_income * BusinessDefs.PROTECTION_RATE))
	biz.display_name = BusinessDefs.display_name(biz.econ_type)
	if biz.econ_type == Business.EconType.CHURCH:
		var used := {}
		for b: Block in blocks.values():
			for o in b.businesses:
				used[o.display_name] = true
		for church_name in CHURCH_NAMES:
			if not used.has(church_name):
				biz.display_name = church_name
				break
	block.businesses.append(biz)


## One police station in each quarter of the map, on a block's near corner,
## where nothing stands in front of it.
## Rolled on its own dice, so the rest of the city stays as it was. Never on a
## gang's starting block, the waterfront, or in the motorway's shadow.
func _place_stations(city_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([city_seed, "police"])
	var starts := get_starting_positions(4)
	for q in STATION_NAMES.size():
		var pool: Array = blocks.values().filter(func(b: Block):
			return b.shape == Block.Shape.STREET and b.grid_y > 0 and b.grid_y != motorway_line - 1 \
					and int(b.grid_x >= width / 2) + 2 * int(b.grid_y >= height / 2) == q \
					and not starts.has([b.grid_x, b.grid_y]))
		## rather a shop's lot than somebody's home
		var shops := pool.filter(func(b: Block): return not b.businesses[STATION_SLOT].is_residence())
		if not shops.is_empty():
			pool = shops
		if pool.is_empty():
			continue
		var block: Block = pool[rng.randi() % pool.size()]
		var biz := Business.new()
		biz.business_id = block.businesses[STATION_SLOT].business_id
		biz.econ_type = Business.EconType.POLICE_STATION
		biz.display_name = STATION_NAMES[q]
		biz.base_protection_revenue = 0
		block.businesses[STATION_SLOT] = biz


func place_starting_office(x: int, y: int, gang_id: String) -> void:
	## Each gang starts with ONE basic office as its front, on a single block.
	var block := get_block(x, y)
	if not block:
		return
	var office := Business.new()
	office.business_id = "%s_office_%s" % [block.block_id, gang_id]
	office.display_name = "Office"
	office.econ_type = Business.EconType.OFFICE
	office.status = Business.Status.FRONT
	office.owner_gang_id = gang_id
	office.resistance = 1.0
	office.garrison_strength = 10
	office.gross_income = BusinessDefs.TABLE[Business.EconType.OFFICE]["income"]
	office.base_protection_revenue = int(round(office.gross_income * BusinessDefs.PROTECTION_RATE))
	# The office takes over one of the block's 8 slots (never a residence if avoidable).
	var slot := 0
	for i in range(block.businesses.size()):
		if not block.businesses[i].is_residence():
			slot = i
			break
	block.businesses[slot] = office


func tick_respawns(current_turn: int) -> void:
	for block in blocks.values():
		for b in block.businesses:
			if b.status == Business.Status.DESTROYED and b.turns_until_respawn(current_turn) <= 0:
				b.status = Business.Status.NEUTRAL
				b.owner_gang_id = ""
				b.resisting_against_gang_id = ""
				b.backed_by_gang_id = ""
				b.resistance = randf_range(0.03, 0.2) if b.soft_respawn else randf_range(0.1, 0.6)
				b.soft_respawn = false
				b.garrison_strength = 0
				b.racket_id = ""
				b.damaged_until = -1


## Returns well-spread starting coordinates for `count` gangs, roughly one
## per corner/region (per design: "spread apart, one per corner/region").
func get_starting_positions(count: int) -> Array:
	var positions: Array = []
	var margin_x: int = maxi(1, int(width / 5.0))
	var margin_y: int = maxi(1, int(height / 5.0))
	var corners = [
		[margin_x, margin_y],
		[width - 1 - margin_x, margin_y],
		[margin_x, height - 1 - margin_y],
		[width - 1 - margin_x, height - 1 - margin_y],
	]
	for i in range(count):
		positions.append(corners[i % corners.size()])
	return positions
