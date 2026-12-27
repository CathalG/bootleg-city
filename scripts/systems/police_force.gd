extends RefCounted
class_name PoliceForce
## The city's police: every officer is a citizen (a Person with a home and a
## family) posted to one of the stations, working one of three shifts and, for
## patrolmen, walking a beat of a few neighbouring blocks. At any hour each one
## is somewhere on the map: at home, in the station, or out on the beat.
## Pure game logic: CityCitizens walks them, and orders can ask who is near.

const PER_STATION := 24                 ## officers at each station, over all three shifts
const SERGEANTS := 3                    ## one on the desk each shift
const SHIFT_HOURS := 8.0
const SHIFTS := [
	{"name": "day", "start": 8.0, "hours": "8 in the morning to 4"},
	{"name": "evening", "start": 16.0, "hours": "4 in the afternoon to midnight"},
	{"name": "night", "start": 0.0, "hours": "midnight to 8"},
]
const ROLL_CALL := 1.0                  ## hours before a shift that an officer sets off for the station
const RAGGED := 0.4                     ## up to this many hours late out and late back, so they don't move as one

var stations: Array[String] = []        ## business ids
var officers := {}                      ## person id -> {station, shift (index of SHIFTS), beat: Array of block ids ([] on the desk)}
var precinct_by_block := {}             ## block id -> the station that covers it

var _pop: Population


func build(grid: CityGrid, pop: Population) -> void:
	_pop = pop
	var at := {}                        ## station -> its block
	for block: Block in grid.blocks.values():
		for b in block.businesses:
			if b.is_police():
				stations.append(b.business_id)
				at[b.business_id] = block
	if stations.is_empty():
		return
	for block: Block in grid.blocks.values():
		precinct_by_block[block.block_id] = _nearest(block, stations, at)
	var posted := {}
	for s in stations:
		posted[s] = []
	var force := _raise_force()
	var room := ceili(force.size() / float(stations.size()))
	for id in force:
		var home: Block = grid.blocks[pop.people[id].home_block_id]
		posted[_nearest(home, stations.filter(func(s): return posted[s].size() < room), at)].append(id)
	for s in stations:
		_post(s, posted[s], grid)


static func _nearest(block: Block, among: Array, at: Dictionary) -> String:
	var best := ""
	var bd := INF
	for s in among:
		var d := absi(at[s].grid_x - block.grid_x) + absi(at[s].grid_y - block.grid_y)
		if d < bd:
			bd = d
			best = s
	return best


## Everyone who said "Policeman" when asked for a job off the map, topped up
## to full strength from other working men (more readily from the communities
## that joined the force). Its own dice: nobody else's life changes.
func _raise_force() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_pop.seed_value, "police"])
	var force: Array = []
	var others: Array = []
	for p in _pop.people:
		if p.job_business_id != "" or p.gender != "M":
			continue
		if p.occupation == "Policeman":
			if p.age < 20:
				p.occupation = "Laborer"
			elif p.age > 62:
				p.occupation = "Retired"
			else:
				force.append(p.id)
		elif p.is_working() and p.age >= 21 and p.age <= 50:
			others.append(p.id)
	var tries := 0
	while force.size() < PER_STATION * stations.size() and not others.is_empty() and tries < 20000:
		tries += 1
		var k := rng.randi() % others.size()
		var p := _pop.people[others[k]]
		if rng.randf() * 8.0 > float(PopulationDefs.OUTSIDE_JOB_BIAS.get(p.ethnicity, {}).get("Policeman", 1.0)):
			continue
		p.occupation = "Policeman"
		force.append(p.id)
		others[k] = others[-1]
		others.pop_back()
	return force


## Ranks by age, then shifts, then each shift's patrolmen share out the precinct.
func _post(station: String, ids: Array, grid: CityGrid) -> void:
	ids.sort_custom(func(a, b): return _pop.people[a].age > _pop.people[b].age or (_pop.people[a].age == _pop.people[b].age and a < b))
	for i in ids.size():
		var p := _pop.people[ids[i]]
		p.job_business_id = station
		p.occupation = "Police captain" if i == 0 else ("Police sergeant" if i <= SERGEANTS else "Policeman")
		officers[p.id] = {"station": station, "shift": 0 if i == 0 else (i - 1) % SHIFTS.size(), "beat": []}
	_pop.staff_by_business[station] = ids
	## The precinct's blocks in a snake, row by row, so a run of them is a walk.
	var blocks: Array = []
	for y in grid.height:
		for k in grid.width:
			var block := grid.get_block(k if y % 2 == 0 else grid.width - 1 - k, y)
			if precinct_by_block[block.block_id] == station:
				blocks.append(block.block_id)
	for shift in SHIFTS.size():
		var men := ids.slice(1 + SERGEANTS).filter(func(id): return officers[id]["shift"] == shift)
		for k in men.size():
			officers[men[k]]["beat"] = blocks.slice(k * blocks.size() / men.size(), (k + 1) * blocks.size() / men.size())


# ------------------------------------------------------------------ queries

func is_officer(id: int) -> bool:
	return officers.has(id)


## Where an officer is meant to be at this hour: "home", "station" or "beat".
func duty(id: int, hour: float) -> String:
	var o: Dictionary = officers[id]
	var since := fposmod(hour - SHIFTS[o["shift"]]["start"] - RAGGED * float(id % 7) / 6.0, 24.0)
	if since < SHIFT_HOURS:
		return "station" if o["beat"].is_empty() else "beat"
	return "station" if since >= 24.0 - ROLL_CALL else "home"


func captain_of(station: String) -> Person:
	for id in _pop.staff_of(station):
		if _pop.people[id].occupation == "Police captain":
			return _pop.people[id]
	return null


## The officers whose beat takes in this block, on duty at this hour.
func on_beat(block_id: String, hour: float) -> Array:
	return officers.keys().filter(func(id): return officers[id]["beat"].has(block_id) and duty(id, hour) == "beat")


func blocks_covered(station: String) -> int:
	return precinct_by_block.values().count(station)
