extends RefCounted
class_name CityCitizens
## Real citizens on the streets. A share of the Population (every Person has a
## home and most have a job) is given a day: off to work in the morning, home
## in the evening, out to the bars, restaurants and nightclubs at night, a
## shopping trip or a coffee in between. Each trip is walked on the pavements,
## round block corners and over the crossings, where people bunch up at the
## kerb and cross together on the lights (or in a gap in the traffic), so the
## streets move the way the cars do. They keep to the footpaths except on a
## crossing. Long trips go by tram (wait at the stop on the avenue, step on
## when one comes by) or, for the better off and nights out, by taxi (hail one
## at the kerb outside). Indoors, people are unseen: they vanish at the door.
## Visitors at night spots and cafes often stand about outside the door.
## The police (PoliceForce) are all here: at home, in the station, or walking
## their beat round the blocks, stopping at corners to look the street over.
##
## The player's gangsters (set_crew) are citizens too, with a gangster's day:
## the office, calls round the neighbourhood, a night out. They never leave the
## map or ride out of sight, so whereabouts() can always say where they are.
##
## IsoCityView owns one of these: it calls step() each frame, add_obstacles()
## so cars stop for people on a crossing, collects visible walkers for its
## depth-sorted gap layers and calls draw_walker() for each.

const SHARE := 0.2                   ## share of the city that has a visible day
const NIGHT_SHARE := 0.5             ## a bigger share can be seen on a night out (the rest of their day stays unseen)
const MAX_ACTIVE := 900              ## most people on the streets at once (the rest just arrive)
const SPEED := 0.32                  ## lots per second (an easy walk)
const STRIDE := 0.24                 ## lots walked per full walk cycle (two steps)
const CROSS_HURRY := 1.25            ## people walk a little faster over a road
const RIDE_OVER := 13.0              ## trips longer than this (lots) go by tram
const RIDE_SPEED := 1.6              ## lots per second, tram ride (unseen)
const TAXI_SPEED := 1.4
const INSIDE := 0.26                 ## how far in from the footpath centre people walk before they're gone
const FADE := 0.2                    ## seconds to fade in or out at the door
const CATCH := 1.3                   ## a tram or taxi this near (lots) picks them up
const GIVE_UP := 20.0                ## seconds at a stop before they're taken to be on one we didn't see
const CELL_H := 27.4                 ## sprite cell height in world px at zoom 1 (an adult is ~24 px, as tall as a sedan's roof)
const SHEETS := "res://assets/art/sprites/citizens/"
## Where on the clock each part of IsoCityView.CYCLE_DAY begins, and how long it lasts.
const PART_START := [6.0, 10.0, 17.0, 20.0]
const PART_HOURS := [4.0, 7.0, 3.0, 10.0]
const WATCH_SHARE := 0.4             ## how often an officer stops at a corner
const DAY_BEGINS := 4.0              ## a citizen's day runs 4am to 4am, so a night out is one day
const NIGHT_SPOTS := ["BAR", "NIGHTCLUB", "RESTAURANT", "POOL_HALL"]
const DAY_SPOTS := ["CAFE", "DELI", "RESTAURANT"]
const SHOPS := ["CONVENIENCE_STORE", "DELI", "BARBERSHOP", "SALON"]
## Share of visitors who stand about outside rather than go straight in.
const OUTSIDE := {"BAR": 0.55, "NIGHTCLUB": 0.65, "POOL_HALL": 0.45, "RESTAURANT": 0.25, "CAFE": 0.35, "DELI": 0.15,
		"CONVENIENCE_STORE": 0.1, "BARBERSHOP": 0.3, "SALON": 0.1}
const EVENING_SHIFT := ["BAR", "NIGHTCLUB", "RESTAURANT", "POOL_HALL"]
const EARLY_SHIFT := ["CAFE", "DELI", "CONVENIENCE_STORE"]

var view                             ## IsoCityView
var pop: Population
var grid: CityGrid
var walkers: Array[Dictionary] = []  ## people out on the streets right now
var hour := 13.0                     ## the city clock, 0-24
var day := 0
var _clock := 13.0                   ## hour on a 4am-to-4am day (4..28)
var _free_clock := 12.0              ## the clock with the day cycle off: loops through the working day
var _frame := 0
var test_clock := -1.0               ## tests: run the clock from this hour at 20 s an hour, ignoring the cycle
var step_ms := 0.0                   ## time the last step() took
var _time := 0.0

var _looks := []                     ## [{walk_dl, walk_ul, idle}] per sprite sheet
var _gang_first := 0                 ## the gangster sheets in _looks start here (add_gang_looks)
var _looks_by_kind := {}             ## "businessman" etc -> {skin tone -> [look index]}
var _people: Array[Dictionary] = []  ## the citizens with a day: {pid, home, look, at, busy}
var _trips: Array = []               ## today's trips, by start time: [clock, citizen index, to place, linger hours]
var _next_trip := 0
var _cops: Array[int] = []            ## the officers, as indexes into _people
var _cop_next := 0
var _active := 0
var _crew_ids: Array = []            ## the player's gangsters (person ids): always somewhere on the map
var _crew_at := {}                   ## person id -> index in _people, for them

## Places: a door ({"door": key}) or away off the map by tram ({"away": stop node}).
var _doors := {}                     ## business_id -> {pos, a, b, side corners, block, type, name}
var _venues := {}                    ## EconType name -> [business_id]
var _stops: Array[int] = []          ## corner nodes on an avenue: tram stops

## The pavement graph: four corners round every junction, joined along each
## block side and across each street.
var _n := 0                          ## junctions per side minus one
var _node_pos := PackedVector2Array()
var _node_ok := PackedByteArray()
var _edges := []                     ## node -> [[other, length, crossing or null]]
var _dist_cache := {}                ## target node -> [PackedFloat32Array dist, PackedInt32Array next]
var _uid := 0
var _late: Array[Dictionary] = []    ## walkers started while step() runs through the list
var _stepping := false
var _warm := 0                       ## routes worked out ahead of time, up to this corner
var _crossing_go := {}               ## crossing key -> time the last person set off


func setup(v, p: Population) -> void:
	view = v
	pop = p
	grid = v.grid
	walkers.clear()
	_people.clear()
	_crew_at.clear()
	_trips.clear()
	_dist_cache.clear()
	_warm = 0
	_active = 0
	_load_looks()
	_build_graph()
	_build_doors()
	_pick_people()
	_plan_day()
	_place_police()


# ---------------------------------------------------------------- sprites

func _load_looks() -> void:
	if not _looks.is_empty():
		return
	var files: Array[String] = []
	var dir := DirAccess.open(SHEETS)
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".png"):
				files.append(f)
	files.sort()
	for f in files:
		var look := load_sheet(SHEETS + f)
		if look.is_empty():
			continue
		# "<kind>-<n>-<skin>.png"
		var parts := f.get_basename().rsplit("-", true, 2)
		var kind: String = parts[0] if parts.size() == 3 else f.get_basename()
		var skin: String = parts[2] if parts.size() == 3 else "any"
		if not _looks_by_kind.has(kind):
			_looks_by_kind[kind] = {}
		if not _looks_by_kind[kind].has(skin):
			_looks_by_kind[kind][skin] = []
		_looks_by_kind[kind][skin].append(_looks.size())
		_looks.append(look)


## The gangsters' own sheets, for the player's men.
func add_gang_looks(looks: Array) -> void:
	_gang_first = _looks.size()
	_looks.append_array(looks)


## One walk sheet (6 x 3 cells, see assets/art/tools/slice_walk_sheet.py) cut
## into atlas sprites: {walk_dl: 6, walk_ul: 6, idle: 4 (down-left, up-left, down, left)}.
func load_sheet(path: String) -> Dictionary:
	if not ResourceLoader.exists(path):
		return {}
	var tex := load(path) as Texture2D
	if tex == null:
		return {}
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var ch := img.get_height() / 3
	var cw := ch * 112 / 128                 ## cells are 112 x 128 (slice_walk_sheet.py); 6 or 8 across
	var look := {"walk_dl": [], "walk_ul": [], "idle": []}
	for col in img.get_width() / cw:
		# a sheet can use fewer walk frames: empty cells are skipped
		for row in 2:
			var cell := img.get_region(Rect2i(col * cw, row * ch, cw, ch))
			if not cell.get_used_rect().has_area():
				continue
			look["walk_dl" if row == 0 else "walk_ul"].append(view._sprite_from(cell))
	for col in 4:
		look["idle"].append(view._sprite_from(img.get_region(Rect2i(col * cw, ch * 2, cw, ch))))
	return look


## Which sheet a person wears: by age, sex and work, skin tone from their roots.
func _look_for(p: Person) -> int:
	if _looks.is_empty():
		return -1
	var kind := "businessman"
	if p.age < 16:
		kind = "newsboy"
	elif p.gender == "F":
		kind = "older-woman" if p.age >= 55 else ("woman-evening" if p.age < 30 and p.id % 3 == 0 else "woman-day")
	elif "police" in p.occupation.to_lower():
		kind = "police"
	elif _manual(p):
		kind = "workman"
	if not _looks_by_kind.has(kind):
		kind = _looks_by_kind.keys()[0]
	var tones: Dictionary = _looks_by_kind[kind]
	var skin := _skin_of(p)
	var pool: Array = tones.get(skin, tones.get("any", tones.values()[0]))
	return pool[p.id % pool.size()]


func _manual(p: Person) -> bool:
	var job := p.occupation.to_lower()
	for w in ["labour", "docker", "porter", "driver", "mechanic", "hand", "worker", "cook", "butcher", "baker",
			"carter", "builder", "carpenter", "mason", "plumber", "steel", "yard", "out of work", "delivery", "janitor"]:
		if w in job:
			return true
	return p.id % 4 == 0 and not p.is_business_owner


func _skin_of(p: Person) -> String:
	match p.ethnicity:
		"black":
			return ["brown", "dark"][p.id % 2]
		"chinese":
			return "olive"
		"italian", "russian", "jewish":
			return ["light", "olive"][p.id % 2]
	if "black" in p.ethnicity:
		return ["brown", "dark"][p.id % 2]
	return "light"


# ---------------------------------------------------------------- clock

## The city clock follows the day cycle: each part of the day (morning,
## midday, dusk, night) runs its stretch of hours while its mood fades in and holds.
func _step_clock(delta: float) -> void:
	var h: float
	if test_clock >= 0.0:
		test_clock += delta / 20.0
		h = test_clock
	elif view.held_hour >= 0.0:
		## The week being watched jumps from hour to hour: everyone is put where
		## the new hour has them, rather than making all the trips in between.
		if view.time_flies or absf(fposmod(hour, 24.0) - view.held_hour) < 0.5:
			return
		hour = view.held_hour
		_clock = hour if hour >= DAY_BEGINS else hour + 24.0
		day += 1
		_plan_day()
		return
	elif view.cycle_on:
		var part: int = view._cycle_part
		var prog: float = 0.5 * view._mood_t if view._mood_t < 1.0 else 0.5 + 0.5 * minf(1.0, view._cycle_hold / view.CYCLE_HOLD)
		h = PART_START[part] + PART_HOURS[part] * prog
		_free_clock = 12.0
	else:
		# Cycle off (a clear day): the clock loops through the working day.
		_free_clock += delta / 17.0
		if _free_clock >= 17.0:
			_free_clock = 9.0
		h = _free_clock
	var c := h if h >= DAY_BEGINS else h + 24.0
	if c < _clock - 3.0:
		day += 1
		_clock = c
		_plan_day()
	_clock = c
	hour = fposmod(h, 24.0)


## "7:45 am"
func clock_text() -> String:
	var hh := int(hour)
	var mm := int((hour - hh) * 60.0) / 15 * 15
	return "%d:%02d %s" % [12 if hh % 12 == 0 else hh % 12, mm, "am" if hh < 12 else "pm"]


# ---------------------------------------------------------------- the pavement graph

func _node(jx: int, jy: int, sx: int, sy: int) -> int:
	return ((jy * (_n + 1) + jx) * 4) + (1 if sx > 0 else 0) + (2 if sy > 0 else 0)


func _corner_block(jx: int, jy: int, sx: int, sy: int) -> Vector2i:
	return Vector2i(jx if sx > 0 else jx - 1, jy if sy > 0 else jy - 1)


func _has_block(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < grid.width and c.y < grid.height


## Middle of the footpath on corner (sx, sy) of junction (jx, jy).
func _corner_at(jx: int, jy: int, sx: int, sy: int) -> Vector2:
	var fu: float = view._foot(jx)
	var fv: float = view._foot(jy)
	var u: float = view._bs(jx) - fu * 0.5 if sx > 0 else view._ls[jx] + fu * 0.5
	var v: float = view._bs(jy) - fv * 0.5 if sy > 0 else view._ls[jy] + fv * 0.5
	return Vector2(u, v)


func _build_graph() -> void:
	_n = maxi(grid.width, grid.height)
	var total := (_n + 1) * (_n + 1) * 4
	_node_pos.resize(total)
	_node_ok.resize(total)
	_edges.resize(total)
	_stops.clear()
	for jy in range(_n + 1):
		for jx in range(_n + 1):
			for sy in [-1, 1]:
				for sx in [-1, 1]:
					var k := _node(jx, jy, sx, sy)
					_node_pos[k] = _corner_at(jx, jy, sx, sy)
					_node_ok[k] = 1 if _has_block(_corner_block(jx, jy, sx, sy)) else 0
					_edges[k] = []
					if _node_ok[k] == 1 and (view.is_avenue(jx) or view.is_avenue(jy)):
						_stops.append(k)
	for jy in range(_n + 1):
		for jx in range(_n + 1):
			for sy in [-1, 1]:
				for sx in [-1, 1]:
					var a := _node(jx, jy, sx, sy)
					if _node_ok[a] == 0:
						continue
					# along the block side to the next junction
					if sx > 0 and jx < _n:
						_link(a, _node(jx + 1, jy, -1, sy), null)
					if sy > 0 and jy < _n:
						_link(a, _node(jx, jy + 1, sx, -1), null)
					# over the street (to the corner on the other side)
					var bx := _corner_block(jx, jy, sx, sy).x
					var by := _corner_block(jx, jy, sx, sy).y
					if sx < 0:
						var open: bool = view.street_open(1, jx, by)
						_link(a, _node(jx, jy, 1, sy), [Vector2i(jx, jy), 1, open] if open else null)
					if sy < 0:
						var open: bool = view.street_open(0, jy, bx)
						_link(a, _node(jx, jy, sx, 1), [Vector2i(jx, jy), 0, open] if open else null)


func _link(a: int, b: int, crossing) -> void:
	if _node_ok[a] == 0 or _node_ok[b] == 0:
		return
	var l := _node_pos[a].distance_to(_node_pos[b])
	_edges[a].append([b, l, crossing])
	_edges[b].append([a, l, crossing])


## Shortest walk to target from every corner (cached per target): crossings
## cost a little extra, so people keep to one side of the street when they can.
func _towards(target: int) -> Array:
	if _dist_cache.has(target):
		return _dist_cache[target]
	var count := _node_pos.size()
	var dist := PackedFloat32Array()
	dist.resize(count)
	dist.fill(INF)
	var nxt := PackedInt32Array()
	nxt.resize(count)
	nxt.fill(-1)
	dist[target] = 0.0
	var heap: Array = [[0.0, target]]
	while not heap.is_empty():
		var top: Array = _heap_pop(heap)
		var d: float = top[0]
		var k: int = top[1]
		if d > dist[k]:
			continue
		for e in _edges[k]:
			var o: int = e[0]
			var nd: float = d + e[1] + (0.5 if e[2] != null else 0.0)
			if nd < dist[o]:
				dist[o] = nd
				nxt[o] = k
				_heap_push(heap, [nd, o])
	var r := [dist, nxt]
	_dist_cache[target] = r
	return r


static func _heap_push(h: Array, item: Array) -> void:
	h.append(item)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) / 2
		if h[p][0] <= h[i][0]:
			break
		var t = h[p]
		h[p] = h[i]
		h[i] = t
		i = p


static func _heap_pop(h: Array) -> Array:
	var top: Array = h[0]
	var last: Array = h.pop_back()
	if not h.is_empty():
		h[0] = last
		var i := 0
		var n := h.size()
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < n and h[l][0] < h[m][0]:
				m = l
			if r < n and h[r][0] < h[m][0]:
				m = r
			if m == i:
				break
			var t = h[m]
			h[m] = h[i]
			h[i] = t
			i = m
	return top


# ---------------------------------------------------------------- doors and venues

## Every business's front door: on the footpath of a street its lot faces,
## between the two corners of that side of the block.
func _build_doors() -> void:
	_doors.clear()
	_venues.clear()
	for block: Block in grid.blocks.values():
		var gx := block.grid_x
		var gy := block.grid_y
		var o: Vector2 = view._origin(block)
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			if i >= view.RING.size():
				continue
			var c: Vector2i = view.lot_cell(block, i)
			# The near sides first: shopfronts face the camera, so the door
			# (and the crowd outside it) is in view. The view mirrors each
			# building to face the same street (IsoCityView.lot_side).
			var side: String = view.lot_side(block, i)
			var pos: Vector2
			var a: int
			var bb: int
			match side:
				"mv":
					pos = Vector2(o.x + c.x + 0.5, o.y - view._foot(gy) * 0.5)
					a = _node(gx, gy, 1, 1)
					bb = _node(gx + 1, gy, -1, 1)
				"pv":
					pos = Vector2(o.x + c.x + 0.5, o.y + 3.0 + view._foot(gy + 1) * 0.5)
					a = _node(gx, gy + 1, 1, -1)
					bb = _node(gx + 1, gy + 1, -1, -1)
				"mu":
					pos = Vector2(o.x - view._foot(gx) * 0.5, o.y + c.y + 0.5)
					a = _node(gx, gy, 1, 1)
					bb = _node(gx, gy + 1, 1, -1)
				_:
					pos = Vector2(o.x + 3.0 + view._foot(gx + 1) * 0.5, o.y + c.y + 0.5)
					a = _node(gx + 1, gy, -1, 1)
					bb = _node(gx + 1, gy + 1, -1, -1)
			var kind: String = Business.EconType.keys()[b.econ_type]
			_doors[b.business_id] = {"pos": pos, "a": a, "b": bb, "block": block, "slot": i, "type": kind,
					"name": b.display_name, "along": Vector2(1, 0) if side in ["mv", "pv"] else Vector2(0, 1),
					"out": {"mv": Vector2(0, -1), "pv": Vector2(0, 1), "mu": Vector2(-1, 0), "pu": Vector2(1, 0)}[side],
					"biz": b}
			if not _venues.has(kind):
				_venues[kind] = []
			_venues[kind].append(b.business_id)


# ---------------------------------------------------------------- who goes where

func _pick_people() -> void:
	_cops.clear()
	if pop == null:
		return
	for id: int in pop.police.officers:
		var p: Person = pop.people[id]
		if _doors.has(p.home_business_id) and _doors.has(p.job_business_id):
			_cops.append(_people.size())
			_people.append({"pid": id, "home": p.home_business_id, "look": _look_for(p), "at": {"door": p.home_business_id},
					"busy": false, "doing": "", "day": false, "lap": _lap_of(pop.police.officers[id]["beat"])})
	for p: Person in pop.people:
		if pop.police.is_officer(p.id):
			continue
		if _crew_ids.has(p.id):
			_add_crewman(p)
			continue
		if p.deceased or p.home_business_id == "" or not _doors.has(p.home_business_id) or p.age < 7:
			continue
		var r := _hash01(p.id, 7)
		if r >= NIGHT_SHARE or (r >= SHARE and (not p.is_adult() or p.age >= 62)):
			continue
		_people.append({"pid": p.id, "home": p.home_business_id, "look": _look_for(p), "at": {"door": p.home_business_id},
				"busy": false, "doing": "", "day": r < SHARE})


# ---------------------------------------------------------------- the player's gangsters

const CREW_DIGS := 10.0              ## a gangster living further than this (lots) from the office sleeps there
const CREW_ROUND := 4.5              ## how far from the office his calls and nights out take him


## Who works for the player. New men walk over from wherever they are.
func set_crew(ids: Array) -> void:
	if ids == _crew_ids:
		return
	var was := _crew_ids
	_crew_ids = ids.duplicate()
	if pop == null or grid == null:
		return                           ## setup() picks them up
	for id: int in was:
		if ids.has(id):
			continue
		var i: int = _crew_at[id]
		_crew_at.erase(id)
		_people[i]["crew"] = false
		_people[i]["look"] = _look_for(pop.people[id])
		_replan(i)
	for id: int in ids:
		if was.has(id):
			continue
		var i := _people.find_custom(func(c): return c["pid"] == id)
		if i < 0:
			i = _people.size()
			_add_crewman(pop.people[id])
		else:
			_people[i]["crew"] = true
			_people[i]["look"] = _crew_look(id)
			_crew_at[id] = i
		_replan(i)
	_trips.sort_custom(func(x, y): return x[0] < y[0])


func _add_crewman(p: Person) -> void:
	var home := p.home_business_id if _doors.has(p.home_business_id) else _crew_base()
	_crew_at[p.id] = _people.size()
	_people.append({"pid": p.id, "home": home, "look": _crew_look(p.id), "at": {"door": home},
			"busy": false, "doing": "", "day": _hash01(p.id, 7) < SHARE, "crew": true})


## The gangster sheets come after the citizens' own. OrderMap dresses him the same.
func _crew_look(id: int) -> int:
	return _gang_first + posmod(id, _looks.size() - _gang_first) if _looks.size() > _gang_first else -1


## The office: where the player's gangsters are when they've nowhere to be.
func _crew_base() -> String:
	var hq := Goals.headquarters()
	if not hq.is_empty() and _doors.has(hq[0].businesses[hq[1]].business_id):
		return hq[0].businesses[hq[1]].business_id
	return _doors.keys()[0]


## Somebody joined or left the crew: a new rest of the day, starting with the
## walk from where he is to where it has him.
func _replan(i: int) -> void:
	_trips = _trips.slice(_next_trip).filter(func(t): return t[1] != i)
	_next_trip = 0
	var c: Dictionary = _people[i]
	var old: Dictionary = c["at"]
	_plan_for(i, RandomNumberGenerator.new())
	c.erase("queued")
	if old.has("door") and c["at"] != old:
		var to: Dictionary = c["at"]
		c["at"] = old
		_start_trip(i, to, 0.0, c["doing"])


## A gangster's day: in to the office, a call or two on the neighbourhood's
## businesses (yours first), a night out for most, then home.
func _crew_plan(c: Dictionary, rng: RandomNumberGenerator) -> Array:
	var base := {"door": _crew_base()}
	var at: Vector2 = _doors[base["door"]]["pos"]
	var digs := {"door": c["home"]}
	if _doors[c["home"]]["pos"].distance_to(at) > CREW_DIGS:
		digs = base
	var plan := [[rng.randf_range(7.5, 9.0), base, 0.0, "reporting in"]]
	for t: float in [rng.randf_range(9.8, 10.6), rng.randf_range(13.3, 14.8)]:
		var spot := _crew_call(at, rng)
		if spot != "":
			plan.append([t, {"door": spot}, 0.0, "paying a call"])
			plan.append([t + rng.randf_range(1.4, 2.2), base, 0.0, "back to the office"])
	if rng.randf() < 0.7:
		var spot := _venue_near(at, NIGHT_SPOTS, rng, CREW_ROUND)
		if spot != "":
			plan.append([rng.randf_range(19.0, 21.0), {"door": spot}, 0.0, "out for the night"])
	plan.append([rng.randf_range(24.0, 26.0), digs, 0.0, "heading home"])
	return plan


## Somewhere to call: one of the player's own places near the office, or
## failing that a cafe or shop.
func _crew_call(at: Vector2, rng: RandomNumberGenerator) -> String:
	var ours: Array = _doors.keys().filter(func(id): return _doors[id]["biz"].is_controlled_by(GameState.player_gang_id) \
			and _doors[id]["pos"].distance_to(at) < CREW_ROUND and id != _crew_base())
	if not ours.is_empty() and rng.randf() < 0.7:
		return ours[rng.randi() % ours.size()]
	return _venue_near(at, DAY_SPOTS + SHOPS, rng, CREW_ROUND)


## Where one of the player's gangsters is: {"at": his point on the street, in
## lots}, or {"door": business id} when he's indoors. {} for anybody else.
func whereabouts(person_id: int) -> Dictionary:
	if not _crew_at.has(person_id):
		return {}
	var c: Dictionary = _people[_crew_at[person_id]]
	if c["busy"]:
		return {"at": c["walker"]["pos"]}
	return {"door": c["at"]["door"] if c["at"].has("door") else _crew_base()}


func _hash01(a: int, b: int) -> float:
	var h := hash([a, b, pop.seed_value if pop != null else 0])
	return float(h & 0xffffff) / float(0x1000000)


## Today's trips for everyone, by when they set off. Each person is placed
## where their day has them at the current hour.
func _plan_day() -> void:
	_trips.clear()
	var rng := RandomNumberGenerator.new()
	for i in _people.size():
		if not _people[i].has("lap"):        ## the police keep their own hours (_step_police)
			_plan_for(i, rng)
	_trips.sort_custom(func(x, y): return x[0] < y[0])
	_next_trip = 0


## One person's day: puts them where it has them now, and adds the rest to _trips.
func _plan_for(i: int, rng: RandomNumberGenerator) -> void:
	var c: Dictionary = _people[i]
	var p: Person = pop.people[c["pid"]]
	if p.deceased:
		return
	var crew: bool = c.get("crew", false)
	rng.seed = hash([c["pid"], day, 31])
	var home := {"door": c["home"]}
	var plan := []                       ## [clock, to, linger hours, doing]
	var job: String = p.job_business_id
	var work = null
	if crew:
		plan = _crew_plan(c, rng)
	elif not c["day"]:
		pass                             ## only their nights out are seen
	elif job != "" and _doors.has(job):
		work = {"door": job}
	elif p.is_working() or p.occupation == "School":
		work = {"away": _nearest_stop(_doors[c["home"]]["pos"])}
	if work != null:
		var kind: String = _doors[job]["type"] if job != "" and _doors.has(job) else ""
		var go := rng.randf_range(6.6, 8.6)
		var back := rng.randf_range(17.0, 18.8)
		if p.occupation == "School":
			go = rng.randf_range(7.6, 8.4)
			back = rng.randf_range(15.0, 15.8)
		elif kind in EVENING_SHIFT:
			go = rng.randf_range(16.0, 18.0)
			back = rng.randf_range(24.6, 26.5)
		elif kind in EARLY_SHIFT:
			go = rng.randf_range(5.0, 6.6)
			back = rng.randf_range(15.0, 17.0)
		plan.append([go, work, 0.0, "going to work" if p.occupation != "School" else "off to school"])
		# a lunchtime bite near work for some
		if work.has("door") and back - go > 7.0 and rng.randf() < 0.12:
			var lunch := _venue_near(_doors[job]["pos"], DAY_SPOTS, rng, 6.0)
			if lunch != "":
				var t := rng.randf_range(12.0, 13.2)
				plan.append([t, {"door": lunch}, rng.randf_range(0.4, 0.8), "out for lunch"])
				plan.append([t + 0.9, work, 0.0, "back to work"])
		plan.append([back, home, 0.0, "heading home"])
	elif p.is_adult() and c["day"]:
		# home in the day: shopping, a coffee, the pool hall
		if rng.randf() < 0.55:
			var kinds: Array = SHOPS if p.occupation == "Homemaker" else DAY_SPOTS + ["POOL_HALL", "BAR"]
			var spot := _venue_near(_doors[c["home"]]["pos"], kinds, rng, 9.0)
			if spot != "":
				var t := rng.randf_range(9.5, 15.5)
				var stay := rng.randf_range(0.3, 1.5)
				plan.append([t, {"door": spot}, stay, "out on errands" if p.occupation == "Homemaker" else "out for the afternoon"])
				plan.append([t + stay + 0.05, home, 0.0, "heading home"])
	# a night out
	var free_evening: bool = not crew and (work == null or plan[plan.size() - 1][0] < 20.0)
	var p_job: String = p.job_business_id
	if not c["day"] and _doors.has(p_job) and _doors[p_job]["type"] in EVENING_SHIFT:
		free_evening = false             ## working the bar themselves
	if p.is_adult() and p.age < 62 and free_evening:
		var keen := 0.32 if p.gender == "M" else 0.2
		if p.age > 45:
			keen *= 0.5
		if rng.randf() < keen:
			var spot := _venue_near(_doors[c["home"]]["pos"], NIGHT_SPOTS, rng, 16.0)
			if spot != "":
				var kind: String = _doors[spot]["type"]
				var t := rng.randf_range(18.6, 20.5) if kind == "RESTAURANT" else rng.randf_range(19.8, 23.5)
				var stay := rng.randf_range(1.0, 2.5) if kind == "RESTAURANT" else rng.randf_range(1.2, 3.5)
				plan.append([t, {"door": spot}, stay, "out for the night"])
				plan.append([t + stay, home, 0.0, "heading home"])
	plan.sort_custom(func(x, y): return x[0] < y[0])
	# where are they now?
	c["at"] = plan[-1][1] if crew else home      ## a gangster may sleep at the office
	c["doing"] = ""
	c["until"] = 0.0
	for step in plan:
		if step[0] <= _clock:
			c["at"] = step[1]
			c["doing"] = step[3]
		else:
			_trips.append([step[0], i, step[1], step[2], step[3]])
	if crew and c["busy"]:
		c["at"] = c["walker"]["to"]      ## still on his way: the day goes on from there


## A venue of one of these kinds near a point, nearer ones likelier
## (nightclubs draw from further off).
func _venue_near(at: Vector2, kinds: Array, rng: RandomNumberGenerator, reach: float) -> String:
	var options: Array[String] = []
	var weights: Array[float] = []
	var total := 0.0
	for k in kinds:
		for id: String in _venues.get(k, []):
			var d: float = at.distance_to(_doors[id]["pos"])
			var r := reach * (2.0 if k == "NIGHTCLUB" else 1.0)
			if d > r:
				continue
			var b: Business = _doors[id]["biz"]
			if b.status == Business.Status.DESTROYED:
				continue
			var w := ((1.0 - d / r) + 0.15) * _draw(id)
			if k == "NIGHTCLUB":
				w *= 2.0
			options.append(id)
			weights.append(w)
			total += w
	if options.is_empty():
		return ""
	var pick := rng.randf() * total
	for i in options.size():
		pick -= weights[i]
		if pick <= 0.0:
			return options[i]
	return options[-1]


## How much a place pulls a crowd: a few are the places to be, most are quiet.
func _draw(id: String) -> float:
	var h := _hash01(hash(id), 3)
	return 0.15 + h * h * h * 4.0


func _nearest_stop(at: Vector2) -> int:
	var best := -1
	var bd := INF
	for k in _stops:
		var d := at.distance_squared_to(_node_pos[k])
		if d < bd:
			bd = d
			best = k
	return best


# ---------------------------------------------------------------- trips

## Send citizen i from where they are to place `to`. When the streets are
## full, they just get there.
func _start_trip(i: int, to: Dictionary, linger: float, doing: String) -> void:
	var c: Dictionary = _people[i]
	if c["busy"]:
		# Still out on the last trip (a long walk, a wait for a tram): this one
		# starts when they get there, so nobody vanishes mid-street.
		c["queued"] = [to, linger, doing]
		return
	var from: Dictionary = c["at"]
	c["at"] = to
	c["doing"] = doing
	if (_active >= MAX_ACTIVE and not c.has("lap") and not c.get("crew", false)) or c["look"] < 0 or from == to:
		return
	var w := _walker_for(i, from, to, linger)
	if w.is_empty():
		return
	w["doing"] = doing
	if _stepping:
		_late.append(w)
	else:
		walkers.append(w)
	c["busy"] = true
	c["walker"] = w
	_active += 1


## A walker's route: [points], [crossing per leg], plus a tram ride in the
## middle for a long trip (legs before "ride_at" are walked to the stop).
func _walker_for(i: int, from: Dictionary, to: Dictionary, linger: float) -> Dictionary:
	var w := _walker_route(i, from, to, linger)
	if w.is_empty():
		return w
	if from.has("door"):
		_door_step(w, from["door"], true)
	_door_in_at_end(w)
	return w


## Out through the door at the start (first=true) or in through it at the end:
## a short straight walk between the footpath and a step inside the building,
## fading in or out over FADE seconds at the inside end. While on it they are
## sorted as if at the door, so the building doesn't hide them at once.
func _door_step(w: Dictionary, door: String, first: bool) -> void:
	var d: Dictionary = _doors.get(door, {})
	if d.is_empty():
		return
	var inside: Vector2 = d["pos"] - d["out"] * INSIDE
	var pts: PackedVector2Array = w["pts"]
	if first:
		pts.insert(0, inside)
		w["cross"].insert(0, null)
		w["pos"] = inside
		w["door_from"] = d["pos"]
	else:
		pts.append(inside)
		w["cross"].append(null)
		w["door_to"] = d["pos"]
	w["pts"] = pts


func _door_in_at_end(w: Dictionary) -> void:
	if w["then"] == "enter" and w["to"].has("door") and not w.has("after"):
		_door_step(w, w["to"]["door"], false)


func _walker_route(i: int, from: Dictionary, to: Dictionary, linger: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([i, _next_trip, day])
	var start := _place_ends(from)
	var finish := _place_ends(to)
	if start.is_empty() or finish.is_empty():
		return {}
	_uid += 1
	var w := {"uid": _uid, "ci": i, "pid": _people[i]["pid"], "look": _people[i]["look"], "seg": 0, "s": 0.0,
			"jit": Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)), "phase": rng.randf() * 6.0,
			"speed": SPEED * rng.randf_range(0.85, 1.15), "state": "walk", "t": 0.0, "linger": linger,
			"head": Vector2(0, 1), "pos": start["pos"], "ped": true, "to": to, "gone": false}
	var straight: float = start["pos"].distance_to(finish["pos"])
	var rides: bool = not _people[i].get("crew", false)      ## the player's men stay in sight
	if from.has("away"):
		# stepping off the tram at their stop
		_route_into(w, finish, start["pos"], [start["node"]])
	elif to.has("away"):
		_route_into(w, finish, start["pos"], start["nodes"])
		w["then"] = "board"
	elif to.has("beat"):
		_route_into(w, finish, start["pos"], start["nodes"])
		w["then"] = "patrol"
		w["node"] = to["beat"]
	elif rides and straight > RIDE_OVER * 0.7 and from.has("door") and _wants_taxi(i, to, rng):
		# hail a cab at the kerb outside
		var d: Dictionary = _doors[from["door"]]
		w["pts"] = PackedVector2Array([start["pos"]])
		w["cross"] = [null]
		w["kerb"] = start["pos"] + d["out"] * 0.07
		w["then"] = "hail"
		w["after"] = [-1, finish, to]
		w["ride"] = straight / TAXI_SPEED
		return w
	elif rides and straight > RIDE_OVER and not _stops.is_empty():
		var stop_a := _nearest_stop(start["pos"])
		var stop_b := _nearest_stop(finish["pos"])
		if stop_a != stop_b and _node_pos[stop_a].distance_to(_node_pos[stop_b]) > RIDE_OVER * 0.5:
			_route_into(w, {"pos": _node_pos[stop_a], "nodes": [stop_a]}, start["pos"], start["nodes"])
			w["then"] = "board"
			w["after"] = [stop_b, finish]
			w["ride"] = _node_pos[stop_a].distance_to(_node_pos[stop_b]) / RIDE_SPEED
			return w
		_route_into(w, finish, start["pos"], start["nodes"])
	else:
		_route_into(w, finish, start["pos"], start["nodes"])
	if not w.has("then"):
		w["then"] = "enter"
		if to.has("door"):
			var kind: String = _doors[to["door"]]["type"]
			if linger > 0.0 and rng.randf() < OUTSIDE.get(kind, 0.0):
				w["then"] = "loiter"
	return w


## Taxis: business owners and clerks often, others on a night out sometimes.
func _wants_taxi(i: int, to: Dictionary, rng: RandomNumberGenerator) -> bool:
	var p: Person = pop.people[_people[i]["pid"]]
	var odds := 0.1
	if p.is_business_owner or p.occupation in ["Clerk", "Bookkeeper", "Salesman", "Manager", "Proprietor", "Proprietress"]:
		odds = 0.45
	if to.has("door") and _doors.has(to["door"]) and _doors[to["door"]]["type"] in NIGHT_SPOTS and hour >= 18.0:
		odds += 0.25
	return rng.randf() < odds


## A place's door point (or a corner of a beat) and the corners it can be reached from.
func _place_ends(place: Dictionary) -> Dictionary:
	if place.has("door"):
		var d = _doors.get(place["door"])
		if d == null:
			return {}
		return {"pos": d["pos"], "nodes": [d["a"], d["b"]]}
	if place.has("beat"):
		return {"pos": _node_pos[place["beat"]], "nodes": [place["beat"]]}
	var k: int = place["away"]
	if k < 0:
		return {}
	return {"pos": _node_pos[k], "nodes": [k], "node": k}


## Fill in the walker's points: from `from` (reachable via from_nodes) to the
## best of finish's corners, then on to finish.
func _route_into(w: Dictionary, finish: Dictionary, from: Vector2, from_nodes: Array) -> void:
	var best := INF
	var pick_a := -1
	var pick_b := -1
	var pick_tbl := []
	for b: int in finish["nodes"]:
		var tbl := _towards(b)
		var dist: PackedFloat32Array = tbl[0]
		for a: int in from_nodes:
			var cost := from.distance_to(_node_pos[a]) + dist[a] + _node_pos[b].distance_to(finish["pos"])
			if cost < best:
				best = cost
				pick_a = a
				pick_b = b
				pick_tbl = tbl
	var pts := PackedVector2Array([from])
	var cross := [null]
	if pick_a >= 0:
		# Walking straight along one block side to a door on the same side: no corner needed.
		var direct: bool = finish["nodes"].size() == 2 and from_nodes.size() == 2 and finish["nodes"][0] == from_nodes[0] and finish["nodes"][1] == from_nodes[1]
		if not direct:
			var k := pick_a
			pts.append(_node_pos[k])
			var guard := 0
			while k != pick_b and guard < 2000:
				guard += 1
				var nk: int = pick_tbl[1][k]
				if nk < 0:
					break
				cross.append(_crossing(k, nk))
				pts.append(_node_pos[nk])
				k = nk
			cross.append(null)
	pts.append(finish["pos"])
	w["pts"] = pts
	w["cross"] = cross
	w["seg"] = 0
	w["s"] = 0.0


func _crossing(a: int, b: int):
	for e in _edges[a]:
		if e[0] == b:
			return e[2]
	return null


# ---------------------------------------------------------------- moving

func step(delta: float) -> void:
	if grid == null or view.grid != grid:
		return
	var started := Time.get_ticks_usec()
	_time += delta
	_frame += 1
	_step_clock(delta)
	# work out a few more walking routes each frame, so a rush hour never stalls on them
	if _warm < _node_pos.size():
		for k in 3:
			if _warm < _node_pos.size():
				if _node_ok[_warm] == 1:
					_towards(_warm)
				_warm += 1
	while _next_trip < _trips.size() and _trips[_next_trip][0] <= _clock:
		var t: Array = _trips[_next_trip]
		_next_trip += 1
		_start_trip(t[1], t[2], t[3], t[4])
	_step_police()
	var seen: Rect2 = view._seen_last
	var keep: Array[Dictionary] = []
	_stepping = true
	for w in walkers:
		if w["gone"]:
			continue
		# Off screen, a walker only moves every third frame (in bigger steps).
		w["acc"] = w.get("acc", 0.0) + delta
		var at: Vector2 = w["pos"]
		var visible := seen.has_point(view.world(at.x, at.y))
		w["seen"] = visible
		if not visible and (_frame + int(w["ci"])) % 3 != 0:
			keep.append(w)
			continue
		var dt: float = w["acc"]
		w["acc"] = 0.0
		if _move(w, dt):
			keep.append(w)
		else:
			_free_slot(w)
			_active -= 1
			var c: Dictionary = _people[w["ci"]]
			c["busy"] = false
			c.erase("walker")
			if c.has("queued"):
				var q: Array = c["queued"]
				c.erase("queued")
				_start_trip(w["ci"], q[0], q[1], q[2])
	_stepping = false
	walkers = keep
	for w in _late:
		walkers.append(w)
	_late.clear()
	step_ms = (Time.get_ticks_usec() - started) / 1000.0


## Move one walker on; false once they are indoors (or off on a tram).
func _move(w: Dictionary, dt: float) -> bool:
	match w["state"]:
		"walk":
			return _walk(w, dt)
		"wait":                              ## at the kerb
			var leg: int = w["seg"]
			var cr = w["cross"][leg]
			if _may_cross(cr, w["pts"][leg], w["pts"][leg + 1]):
				_crossing_go[_cross_key(cr, w["pts"][leg])] = _time
				# set off from where they stand, so the group crosses as a group
				var pts: PackedVector2Array = w["pts"]
				pts[leg] = w["pos"]
				w["pts"] = pts
				w["state"] = "walk"
				w["cleared"] = true
				_free_slot(w)
			return true
		"watch":                             ## an officer standing at a corner of his beat
			w["t"] -= dt
			if w["t"] <= 0.0:
				_walk_beat(w)
			return true
		"loiter":                            ## outside the door, chatting (and now and then pacing)
			w["t"] -= dt
			if w["t"] <= 0.0:
				return false
			_mill(w, dt)
			return true
		"board", "hail":                     ## at the tram stop, or hailing a cab at the kerb
			w["t"] += dt
			# Nobody vanishes from a stop in view without a tram or cab: off screen
			# they may give up waiting (taken to have caught one we didn't draw).
			var limit := GIVE_UP if not w.get("seen", false) else GIVE_UP * 6.0
			if w["t"] < limit:
				if (_frame + int(w["ci"])) % 4 != 0:
					return true
				var v := _ride_here(w)
				if v.is_empty():
					return true
				# it pulls up: walk to its door and fade as they step aboard
				v["hold"] = maxf(v.get("hold", 0.0), 1.0)
				w["ride_v"] = v
				w["state"] = "boarding"
				w["t"] = 0.0
				w.erase("face")
				_free_slot(w)
				return true
			return _board(w)                 ## gave up off screen: taken to have caught one
		"boarding":
			var v: Dictionary = w["ride_v"]
			v["hold"] = maxf(v.get("hold", 0.0), 0.4)      ## keep it waiting while they get on
			var target: Vector2 = view._car_units(v)
			var to_door: Vector2 = w["pos"] - target
			var door := target + to_door.normalized() * (0.16 if v.get("tram", false) else 0.11)
			var step: Vector2 = door - w["pos"]
			var go: float = SPEED * 1.15 * dt
			w["t"] += dt
			w["alpha"] = clampf(step.length() / (SPEED * 1.15 * FADE), 0.0, 1.0)
			if step.length() <= go or w["t"] > 4.0:
				w.erase("ride_v")
				return _board(w)
			w["head"] = step.normalized()
			w["pos"] += w["head"] * go
			w["dist"] = w.get("dist", 0.0) + go
			return true
		"ride":
			w["t"] -= dt
			if w["t"] > 0.0:
				return true
			var after: Array = w["after"]
			w.erase("after")
			w.erase("face")
			var stop: int = after[0]
			var off_at: Vector2                 ## where they step down, out in the road
			if stop < 0:                     ## out of the cab at the kerb, across to the door
				var fin: Dictionary = after[1]
				var dd: Dictionary = _doors.get(after[2].get("door", ""), {})
				var out: Vector2 = dd["out"] if not dd.is_empty() else Vector2.ZERO
				var kerb: Vector2 = fin["pos"] + out * 0.07
				off_at = kerb + out * 0.22
				w["pts"] = PackedVector2Array([off_at, kerb, fin["pos"]])
				w["cross"] = [null, null, null]
				w["seg"] = 0
				w["s"] = 0.0
			else:
				off_at = _node_pos[stop] + _towards_avenue(stop) * 0.3
				_route_into(w, after[1], off_at, [stop])
			w["pos"] = off_at
			w["then"] = "enter"
			var to: Dictionary = w["to"]
			if to.has("door") and w["linger"] > 0.0 and _hash01(w["pid"], day) < OUTSIDE.get(_doors[to["door"]]["type"], 0.0):
				w["then"] = "loiter"
			w["door_from"] = off_at              ## fades in on the first step, like out of a door
			_door_in_at_end(w)
			w["state"] = "walk"
			return true
	return true


func _walk(w: Dictionary, dt: float) -> bool:
	var pts: PackedVector2Array = w["pts"]
	var left := dt
	while left > 0.0:
		var leg: int = w["seg"]
		if leg >= pts.size() - 1:
			return _arrive(w)
		var a := pts[leg]
		var b := pts[leg + 1]
		var cr = w["cross"][leg]
		if w["s"] == 0.0 and cr != null and w["state"] == "walk" and not w.get("cleared", false):
			if not _may_cross(cr, a, b):
				w["state"] = "wait"
				w["pos"] = a + _kerb_spot(w, a, b - a)
				return true
			_crossing_go[_cross_key(cr, a)] = _time
		var length := a.distance_to(b)
		var sp: float = w["speed"] * (CROSS_HURRY if cr != null else 1.0)
		w["s"] += sp * left
		w["dist"] = w.get("dist", 0.0) + sp * left
		w["cleared"] = cr != null
		if w["s"] >= length:
			left = (w["s"] - length) / sp
			w["s"] = 0.0
			w["seg"] = leg + 1
			w["cleared"] = false
		else:
			left = 0.0
		var dir := (b - a) / maxf(length, 0.001)
		if length > 0.001:
			w["head"] = dir
		var lane: float = 0.03 + w["jit"].x * 0.05      ## keep to the right, each at their own spot
		var seg: int = w["seg"]
		var t := clampf(w["s"] / maxf(length, 0.001), 0.0, 1.0)
		var inside_from: bool = seg == 0 and w.has("door_from")
		var inside_to: bool = w.has("door_to") and seg >= pts.size() - 2
		w["alpha"] = 1.0
		w.erase("sort_at")
		if inside_from or inside_to:
			lane = 0.0                       ## straight through the door
			w["sort_at"] = w["door_from"] if inside_from else w["door_to"]
			var fade_len: float = sp * FADE
			w["alpha"] = clampf(w["s"] / fade_len, 0.0, 1.0) if inside_from else clampf((length - w["s"]) / fade_len, 0.0, 1.0)
			if seg >= pts.size() - 1:
				w["alpha"] = 0.0
		w["pos"] = a.lerp(b, t) + Vector2(-dir.y, dir.x) * lane
	return true


## Groups stand where there's room: each newcomer tries a handful of spots in
## the group's area and takes the one furthest from everybody else, so a crowd
## is loose and uneven, never a stack.
var _spots := {}                     ## area key -> {walker id: position}
var _rng := RandomNumberGenerator.new()


## A spot in an area: centre + a * [a0, a1] + b * [b0, b1] (b biased to b0).
func _take_spot(w: Dictionary, key, centre: Vector2, a: Vector2, a0: float, a1: float, b: Vector2, b0: float, b1: float, room: float) -> Vector2:
	_free_slot(w)
	if not _spots.has(key):
		_spots[key] = {}
	var taken: Dictionary = _spots[key]
	var best := centre
	var best_gap := -1.0
	for k in 10:
		var r := _rng.randf()
		var p := centre + a * lerpf(a0, a1, _rng.randf()) + b * lerpf(b0, b1, r * r)
		var gap := INF
		for q: Vector2 in taken.values():
			gap = minf(gap, p.distance_to(q))
		if gap > best_gap:
			best_gap = gap
			best = p
		if gap >= room * 1.3:
			break
	taken[w["uid"]] = best
	w["slot_key"] = key
	return best


func _free_slot(w: Dictionary) -> void:
	if not w.has("slot_key"):
		return
	var taken: Dictionary = _spots.get(w["slot_key"], {})
	taken.erase(w["uid"])
	w.erase("slot_key")


## Where someone waits at a kerb or a tram stop: near the edge, beside and
## behind the others already there.
func _kerb_spot(w: Dictionary, at: Vector2, ahead: Vector2) -> Vector2:
	var dir := ahead.normalized()
	var key := Vector2i(roundi(at.x * 20.0), roundi(at.y * 20.0))
	return _take_spot(w, key, at, Vector2(-dir.y, dir.x), -0.13, 0.13, -dir, 0.0, 0.26, 0.08) - at


func _arrive(w: Dictionary) -> bool:
	match w["then"]:
		"patrol":
			if _rng.randf() < WATCH_SHARE:
				w["state"] = "watch"
				w["t"] = _rng.randf_range(3.0, 8.0)
				w["face"] = [0, 0, 1, 3][_rng.randi() % 4]
				w["fflip"] = _rng.randf() < 0.5
			else:
				_walk_beat(w)
			return true
		"loiter":
			var d: Dictionary = _doors.get(w["to"]["door"], {})
			if d.is_empty():
				return false
			w["state"] = "loiter"
			w["t"] = w["linger"] * _seconds_per_hour() * randf_range(0.7, 1.0)
			# how fidgety: some barely move, some wander up and down
			w["restless"] = absf(w["jit"].y)
			w["next_move"] = randf_range(2.0, 9.0) / (0.25 + w["restless"])
			_loiter_spot(w, d, true)
			return true
		"board":
			w["state"] = "board"
			w["t"] = randf_range(-6.0, 0.0)  ## counts up to GIVE_UP
			w["pos"] = w["pos"] + _kerb_spot(w, w["pos"], w["head"])
			w["face"] = 2
			return true
		"hail":
			var out: Vector2 = w["kerb"] - w["pos"]
			w["state"] = "hail"
			w["t"] = randf_range(-6.0, 0.0)
			w["pos"] = w["kerb"]
			# face the road
			w["face"] = 0 if (out.x > 0.0 or out.y > 0.0) else 1
			w["fflip"] = out.x > 0.0 or out.y < 0.0
			return true
	return false


## Aboard: ride on unseen, or off the map for good.
func _board(w: Dictionary) -> bool:
	_free_slot(w)
	w["alpha"] = 1.0
	if w.has("after"):
		w["state"] = "ride"
		w["t"] = w["ride"]
		return true
	return false


## Is a tram (at a stop) or a taxi (hailing) passing close enough to get on? ({} if not)
func _ride_here(w: Dictionary) -> Dictionary:
	var want_tram: bool = w["state"] == "board"
	var at: Vector2 = w["pos"]
	var near: Dictionary = view._near
	var cell := Vector2i(floori(at.x), floori(at.y))
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			for e in near.get(cell + Vector2i(dx, dy), []):
				var v: Dictionary = e[1]
				if v.get("ped", false):
					continue
				if want_tram != v.get("tram", false):
					continue
				if not want_tram and v.get("kind", "") != "taxi":
					continue
				if (e[0] as Vector2).distance_to(at) < (CATCH if want_tram else CATCH * 0.6):
					return v
	return {}


## From a tram stop corner towards the avenue the trams run on.
func _towards_avenue(stop: int) -> Vector2:
	var j := stop / 4
	var jx := j % (_n + 1)
	var jy := j / (_n + 1)
	var at := _node_pos[stop]
	if view.is_avenue(jx):
		return Vector2(signf(view._street_mid(jx) - at.x), 0.0)
	return Vector2(0.0, signf(view._street_mid(jy) - at.y))


## A spot in the crowd outside a door: along the frontage either side of it,
## across the width of the footpath. jump=true puts them there at once.
func _loiter_spot(w: Dictionary, d: Dictionary, jump: bool) -> void:
	var spot := _take_spot(w, w["to"]["door"], d["pos"], d["along"], -0.6, 0.6, d["out"], -0.06, 0.1, 0.11)
	if jump:
		w["pos"] = spot
		w.erase("moving")
		_face_crowd(w, d)
	else:
		w["moving"] = spot


## Stand facing the door (where the crowd is), or now and then out at the street.
func _face_crowd(w: Dictionary, d: Dictionary) -> void:
	var look: Vector2 = d["pos"] + d["along"] * _rng.randf_range(-0.25, 0.25) - w["pos"]
	if _rng.randf() < 0.2 or look.length() < 0.06:
		look = d["out"]
	var sc: Vector2 = view.world(look.x, look.y)
	if absf(sc.x) > absf(sc.y) * 1.6:
		w["face"] = 3                    ## side on
	else:
		w["face"] = 0 if sc.y > 0.0 else 1
	w["fflip"] = sc.x > 0.0


## Pacing: every so often a restless one strolls to another spot in the group
## (or just turns), slowly, then stands again. The still ones mostly stay put.
func _mill(w: Dictionary, dt: float) -> void:
	var d: Dictionary = _doors.get(w["to"]["door"], {})
	if d.is_empty():
		return
	if w.has("moving"):
		var to: Vector2 = w["moving"]
		var step: Vector2 = to - w["pos"]
		var go := 0.14 * dt
		if step.length() <= go:
			w["pos"] = to
			w.erase("moving")
			_face_crowd(w, d)
		else:
			w["head"] = step.normalized()
			w["pos"] += w["head"] * go
			w["dist"] = w.get("dist", 0.0) + go * 0.8
		return
	w["next_move"] -= dt
	if w["next_move"] > 0.0:
		return
	var restless: float = w["restless"]
	w["next_move"] = _rng.randf_range(3.0, 10.0) / (0.2 + restless)
	if _rng.randf() < 0.35 + restless * 0.5:
		_loiter_spot(w, d, false)
	else:
		_face_crowd(w, d)


# ---------------------------------------------------------------- the police

## The corners an officer walks, in order: right round each block of his beat
## in turn. Where a building spans two blocks, the side it shares is skipped.
func _lap_of(beat: Array) -> Array[int]:
	var lap: Array[int] = []
	for id: String in beat:
		var block: Block = grid.blocks[id]
		var x := block.grid_x
		var y := block.grid_y
		var ring := [_node(x, y, 1, 1), _node(x + 1, y, -1, 1), _node(x + 1, y + 1, -1, -1), _node(x, y + 1, 1, -1)]
		var partner: Block = grid.blocks.get(block.partner_id)
		if partner != null:
			ring = [ring[1], ring[2]] if partner.grid_x < x else [ring[0], ring[3]]
		else:
			ring.append(ring[0])
		for k: int in ring:
			if lap.is_empty() or lap[-1] != k:
				lap.append(k)
	if lap.size() > 1 and lap[-1] == lap[0]:
		lap.pop_back()
	return lap


## Everyone where the clock says they should be, the patrols part way round.
func _place_police() -> void:
	for i in _cops:
		var c: Dictionary = _people[i]
		var duty := pop.police.duty(c["pid"], hour)
		if duty == "home":
			continue
		c["at"] = {"door": pop.people[c["pid"]].job_business_id}
		if duty != "beat" or c["look"] < 0 or c["lap"].size() < 2:
			continue
		var at: int = _rng.randi() % c["lap"].size()
		var from := {"beat": c["lap"][at]}
		var to := {"beat": c["lap"][(at + 1) % c["lap"].size()]}
		var w := _walker_route(i, from, to, 0.0)
		if w.is_empty() or w["cross"].size() < 2:
			continue                         ## no walk between those two corners: he sets out from the station instead
		w["lap_at"] = (at + 1) % c["lap"].size()
		w["seg"] = 1                         ## leg 0 only joins the corner to itself
		if w["cross"][1] == null:
			w["s"] = _rng.randf() * 0.9 * w["pts"][1].distance_to(w["pts"][2])
		w["doing"] = "walking the beat"
		walkers.append(w)
		c["at"] = to
		c["doing"] = w["doing"]
		c["busy"] = true
		_active += 1


## Send officers where their shift wants them: to the station for roll call,
## out on the beat, home after. A few are looked at each frame.
func _step_police() -> void:
	for n in mini(3, _cops.size()):
		_cop_next = (_cop_next + 1) % _cops.size()
		var i := _cops[_cop_next]
		var c: Dictionary = _people[i]
		var p: Person = pop.people[c["pid"]]
		if c["busy"] or p.deceased:
			continue
		var station := {"door": p.job_business_id}
		var home := {"door": c["home"]}
		var duty := pop.police.duty(p.id, hour)
		if duty == "home":
			if c["at"] != home:
				_start_trip(i, home, 0.0, "off duty, heading home")
		elif c["at"] != station:
			_start_trip(i, station, 0.0, "going on duty")
		elif duty == "beat" and c["lap"].size() > 1:
			_start_trip(i, {"beat": c["lap"][0]}, 0.0, "walking the beat")


## From the corner he's at: on to the next one, or in to the station when the
## shift is over.
func _walk_beat(w: Dictionary) -> void:
	var c: Dictionary = _people[w["ci"]]
	var here: int = w["node"]
	w.erase("door_from")                     ## that was the way out of the station
	w["state"] = "walk"
	w["cleared"] = false
	if pop.police.duty(w["pid"], hour) != "beat":
		c["at"] = {"door": pop.people[w["pid"]].job_business_id}
		c["doing"] = "going off duty"
		w["doing"] = c["doing"]
		w["to"] = c["at"]
		w["then"] = "enter"
		_route_into(w, _place_ends(c["at"]), w["pos"], [here])
		_door_in_at_end(w)
		return
	var lap: Array = c["lap"]
	w["lap_at"] = (w.get("lap_at", 0) + 1) % lap.size()
	w["node"] = lap[w["lap_at"]]
	var next: PackedInt32Array = _towards(w["node"])[1]
	var pts := PackedVector2Array([_node_pos[here]])
	var cross := []
	while here != w["node"] and next[here] >= 0:
		cross.append(_crossing(here, next[here]))
		here = next[here]
		pts.append(_node_pos[here])
	w["pts"] = pts
	w["cross"] = cross
	w["seg"] = 0
	w["s"] = 0.0


## What an officer is doing right now, for the pane.
func police_status(id: int) -> String:
	for i in _cops:
		if _people[i]["pid"] == id:
			var c: Dictionary = _people[i]
			if c["busy"]:
				return c["doing"]
			return "off duty, at home" if c["at"] == {"door": c["home"]} else "in the station"
	return ""


## Real seconds one hour of the clock takes just now.
func _seconds_per_hour() -> float:
	if not view.cycle_on:
		return 17.0
	var part: int = view._cycle_part
	return (view.CYCLE_EASE + view.CYCLE_HOLD) / PART_HOURS[part]


func _cross_key(cr: Array, from: Vector2) -> Vector3i:
	return Vector3i(cr[0].x * 64 + cr[0].y, cr[1], int(from.x * 8.0) * 4096 + int(from.y * 8.0))


## May someone step off the kerb here? At lights: when the traffic they cross
## has red and the traffic beside them has green, all together. Elsewhere: when
## there's a gap in the traffic, and anyone at the kerb follows whoever went first.
func _may_cross(cr: Array, from: Vector2, to: Vector2) -> bool:
	var j: Vector2i = cr[0]
	var axis: int = cr[1]
	var light: int = view._signal(j, axis)
	if light >= 0:
		return light == 2 and view._signal(j, 1 - axis) == 0
	var close := _traffic_near(from, to)
	if close < 0.35:
		return false
	if _time - _crossing_go.get(_cross_key(cr, from), -99.0) < 1.2:
		return true                       ## the group goes together
	return close > 1.0


## The nearest vehicle to a crossing, in lots (INF when none is near).
func _traffic_near(a: Vector2, b: Vector2) -> float:
	var best := INF
	var near: Dictionary = view._near
	var mid := (a + b) * 0.5
	var cell := Vector2i(floori(mid.x), floori(mid.y))
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			for e in near.get(cell + Vector2i(dx, dy), []):
				if e[1].get("ped", false):
					continue
				best = minf(best, _seg_dist(e[0], a, b))
	return best


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## People out on a crossing go in the cars' obstacle grid, so cars wait for them.
func add_obstacles(near: Dictionary) -> void:
	for w in walkers:
		if w["state"] != "walk" or w["gone"]:
			continue
		var leg: int = w["seg"]
		if leg >= w["cross"].size() or w["cross"][leg] == null:
			continue
		var p: Vector2 = w["pos"]
		var cell := Vector2i(floori(p.x), floori(p.y))
		if not near.has(cell):
			near[cell] = []
		near[cell].append([p, w])


# ---------------------------------------------------------------- drawing

func draw_walker(w: Dictionary) -> void:
	var look: Dictionary = _looks[w["look"]]
	var frame: Texture2D
	var flip := false
	if w["state"] == "walk" or w["state"] == "boarding" or w.has("moving"):
		var head: Vector2 = w["head"]
		var towards_viewer := head.x > 0.0 or head.y > 0.0
		var frames: Array = look["walk_dl" if towards_viewer else "walk_ul"]
		flip = head.x > 0.0 or head.y < 0.0
		# a whole cycle (two steps) per STRIDE walked, so feet don't slide
		frame = frames[int((w.get("dist", 0.0) / STRIDE + w["phase"]) * frames.size()) % frames.size()]
	else:
		var face: int = w.get("face", -1)
		if face < 0:                       ## waiting at a kerb: facing the way they'll go
			var ahead: Vector2 = w["pts"][w["seg"] + 1] - w["pts"][w["seg"]] if w["seg"] + 1 < w["pts"].size() else w["head"]
			face = 0 if (ahead.x > 0.0 or ahead.y > 0.0) else 1
			flip = ahead.x > 0.0 or ahead.y < 0.0
		else:
			flip = w.get("fflip", false)
		frame = look["idle"][face]
	var h := CELL_H
	var wd := frame.get_width() * h / frame.get_height()
	var at: Vector2 = w["pos"]
	var p: Vector2 = view.world(at.x, at.y)
	# at night people catch the light of the shopfronts and lamps a little, so crowds still read
	var tint: Color = view._amb(Color.WHITE).lerp(Color(1.0, 0.92, 0.8), 0.3 * float(view.mood["lights"]))
	tint.a = w.get("alpha", 1.0)
	if tint.a <= 0.01:
		return
	view._blit(frame, Rect2(Vector2(p.x - wd * 0.5, p.y - h * 0.97), Vector2(wd, h)), flip, tint)


## The citizen under a screen point (for the hover label), or {}.
func walker_at(world_pt: Vector2, radius: float) -> Dictionary:
	var best := {}
	var bd := radius
	for w in walkers:
		if w["gone"] or w["state"] == "ride" or not w.get("seen", false):
			continue
		var at: Vector2 = w["pos"]
		var p: Vector2 = view.world(at.x, at.y) - Vector2(0, CELL_H * 0.45)
		var d := p.distance_to(world_pt)
		if d < bd:
			bd = d
			best = w
	return best


## "Mary Doyle, 34, waitress: going to work at Rosie's (waiting to cross)"
func describe(w: Dictionary) -> String:
	var p: Person = pop.people[w["pid"]]
	var text := "%s, %d, %s" % [p.full_name(), p.age, p.occupation.to_lower()]
	var to: Dictionary = w["to"]
	var doing: String = w.get("doing", "")
	if doing != "":
		var where := ""
		if to.has("door") and to["door"] != _people[w["ci"]]["home"]:
			where = " to " + str(_doors[to["door"]]["name"]) if w["state"] != "loiter" else " at " + str(_doors[to["door"]]["name"])
		elif to.has("away"):
			where = " (tram)"
		elif to.has("beat"):
			where = ", %s" % _doors[p.job_business_id]["name"]
		text += "\n" + doing.capitalize().substr(0, 1) + doing.substr(1) + where
	match w["state"]:
		"wait":
			text += ", waiting to cross"
		"board":
			text += ", waiting for the tram"
		"hail":
			text += ", hailing a taxi"
	return text


func stats() -> Dictionary:
	var states := {}
	for w in walkers:
		states[w["state"]] = states.get(w["state"], 0) + 1
	return {"citizens": _people.size(), "on_streets": walkers.size(), "trips_today": _trips.size(),
			"hour": clock_text(), "states": states}
