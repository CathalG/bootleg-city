extends RefCounted
class_name Population
## Generates and owns every citizen of the city, deterministically from a
## seed. Pure game logic: reads the CityGrid, never touches the view.
##
## Steps, in order:
##   1. Neighbourhoods: each ethnic group claims a contiguous patch of blocks
##      (Irish Patch, Little Italy, Chinatown...), sized by its share.
##   2. Homes: every RESIDENCE slot becomes a tenement, rooming house or row
##      of houses with a capacity; capacities are scaled to the target size.
##   3. Households: homes fill with families, widows, siblings, old couples
##      and single boarders, mostly from the neighbourhood's own group.
##   4. Family ties across homes: some older people get grown children who
##      live elsewhere in the city.
##   5. Jobs: working people fill the owner and staff posts of the businesses
##      (closest home first, own community preferred); the rest get era jobs
##      off the map (docks, factories, domestic service). Policemen are posted
##      to the stations (PoliceForce).
##   6. Attributes (brains, fists, nerve...) from age, traits and job; a
##      business's resistance to extortion then comes from its owner.

var seed_value: int = 0
var people: Array[Person] = []
var households: Array[Dictionary] = []          ## {id, kind, member_ids, home_business_id, block_id}

var district_by_block: Dictionary = {}          ## block_id -> group key
var home_kind_by_business: Dictionary = {}      ## residence business_id -> "Tenement" etc.
var home_capacity_by_business: Dictionary = {}  ## residence business_id -> people it holds
var residents_by_business: Dictionary = {}      ## business_id -> Array[int]
var staff_by_business: Dictionary = {}          ## business_id -> Array[int] (owner not included)
var owner_by_business: Dictionary = {}          ## business_id -> int

var police: PoliceForce                         ## the stations, their officers and beats

var _grid: CityGrid
var _rng := RandomNumberGenerator.new()
var _business_by_id: Dictionary = {}
var _block_of_business: Dictionary = {}
var _outsider_weights: Dictionary = {}


func generate(grid: CityGrid, new_seed: int, target: int = PopulationDefs.DEFAULT_POPULATION) -> void:
	_clear()
	_grid = grid
	seed_value = new_seed
	_rng.seed = new_seed
	for g in PopulationDefs.GROUPS:
		_outsider_weights[g] = PopulationDefs.GROUPS[g]["share"] * PopulationDefs.OUTSIDER_WEIGHT_SCALE.get(g, 1.0)
	for block in _ordered_blocks():
		for b in block.businesses:
			_business_by_id[b.business_id] = b
			_block_of_business[b.business_id] = block.block_id
	_build_districts()
	_fill_homes(target)
	_link_grown_children()
	_assign_jobs()
	police = PoliceForce.new()
	police.build(grid, self)
	_roll_attributes()
	_apply_owner_resistance()


func _clear() -> void:
	people.clear()
	households.clear()
	district_by_block.clear()
	home_kind_by_business.clear()
	home_capacity_by_business.clear()
	residents_by_business.clear()
	staff_by_business.clear()
	owner_by_business.clear()
	_business_by_id.clear()
	_block_of_business.clear()
	_outsider_weights.clear()


# ------------------------------------------------------------------ queries

func get_person(id: int) -> Person:
	return people[id] if id >= 0 and id < people.size() else null


func residents_of(business_id: String) -> Array:
	return residents_by_business.get(business_id, [])


func owner_of(business_id: String) -> Person:
	return get_person(owner_by_business.get(business_id, -1))


func staff_of(business_id: String) -> Array:
	return staff_by_business.get(business_id, [])


func district_of(block_id: String) -> String:
	return district_by_block.get(block_id, "")


func people_living_in_block(block_id: String) -> Array:
	var block: Block = _grid.blocks.get(block_id)
	var out: Array = []
	if block:
		for b in block.businesses:
			out.append_array(residents_of(b.business_id))
	return out


## Parents, spouse, children and siblings (including those sharing a parent).
func relatives_of(id: int) -> Dictionary:
	var p := get_person(id)
	if not p:
		return {}
	var siblings: Array = p.sibling_ids.duplicate()
	for parent_id in p.parent_ids:
		for c in people[parent_id].child_ids:
			if c != id and not c in siblings:
				siblings.append(c)
	return {"spouse": p.spouse_id, "parents": p.parent_ids, "children": p.child_ids, "siblings": siblings}


## Counts for tuning and tests.
func stats() -> Dictionary:
	var by_group := {}
	var by_age := {"0-13": 0, "14-17": 0, "18-29": 0, "30-44": 0, "45-64": 0, "65+": 0}
	var occupations := {}
	var working := 0
	var in_city_jobs := 0
	for p in people:
		by_group[p.ethnicity] = by_group.get(p.ethnicity, 0) + 1
		var bucket := "65+"
		if p.age < 14: bucket = "0-13"
		elif p.age < 18: bucket = "14-17"
		elif p.age < 30: bucket = "18-29"
		elif p.age < 45: bucket = "30-44"
		elif p.age < 65: bucket = "45-64"
		by_age[bucket] += 1
		occupations[p.occupation] = occupations.get(p.occupation, 0) + 1
		if p.is_working():
			working += 1
		if p.job_business_id != "":
			in_city_jobs += 1
	var districts := {}
	for block_id in district_by_block:
		var g: String = district_by_block[block_id]
		districts[g] = districts.get(g, 0) + 1
	return {"people": people.size(), "households": households.size(), "by_group": by_group, "by_age": by_age,
		"working": working, "in_city_jobs": in_city_jobs, "occupations": occupations, "district_blocks": districts}


## Writes everyone to a CSV (for browsing and tuning in a spreadsheet).
func export_csv(path: String) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not f:
		return FileAccess.get_open_error()
	f.store_csv_line(PackedStringArray(["id", "name", "gender", "age", "born", "group", "born_abroad", "traits",
		"household", "home", "home_kind", "neighbourhood", "occupation", "workplace", "spouse", "parents", "children"] + PopulationDefs.ATTRIBUTES + ["best_role", "role_score", "toughness"]))
	for p in people:
		f.store_csv_line(PackedStringArray([str(p.id), p.full_name(), p.gender, str(p.age), str(p.birth_year),
			PopulationDefs.label(p.ethnicity), "yes" if p.born_abroad else "no", ", ".join(p.traits), str(p.household_id),
			p.home_business_id, home_kind_by_business.get(p.home_business_id, ""),
			PopulationDefs.district_name(district_of(p.home_block_id)), p.occupation,
			_workplace_label(p), get_person(p.spouse_id).full_name() if p.spouse_id >= 0 else "",
			" & ".join(p.parent_ids.map(func(i): return people[i].full_name())),
			" & ".join(p.child_ids.map(func(i): return people[i].full_name()))]
			+ PopulationDefs.ATTRIBUTES.map(func(a): return str(p.attr(a)))
			+ [p.best_role(), "%.1f" % p.role_score(p.best_role()), "%.2f" % p.toughness()]))
	return OK


func _workplace_label(p: Person) -> String:
	if p.job_business_id == "":
		return ""
	var b: Business = _business_by_id.get(p.job_business_id)
	return "%s (%s)" % [BusinessDefs.display_name(b.econ_type), p.job_business_id] if b else p.job_business_id


## BBCode lines for the building card: who owns, works at or lives in a lot.
func describe_business(business_id: String, max_names: int = 6) -> String:
	var owner := owner_of(business_id)
	var b: Business = _business_by_id.get(business_id)
	var t := ""
	var hood := district_of(_block_of_business.get(business_id, ""))
	if hood != "":
		t += "[color=#9aa]Neighbourhood: %s[/color]\n" % _hood_title(hood)
	if b and b.is_residence():
		var res := residents_of(business_id)
		t += "[b]%s[/b]: %d residents" % [home_kind_by_business.get(business_id, "Home"), res.size()]
		var mix := _group_mix(res)
		if mix != "":
			t += "  ·  %s" % mix
		t += "\n"
		if owner:
			t += "Landlord: %s\n" % _name_line(owner, false)
		var shown := 0
		var seen_households := {}
		for id in res:
			var hh_id := people[id].household_id
			if seen_households.has(hh_id):
				continue
			seen_households[hh_id] = true
			if shown >= max_names:
				t += "[color=#9aa]...and %d more households[/color]\n" % (_households_in(business_id) - shown)
				break
			t += "%s\n" % _household_line(households[hh_id])
			shown += 1
		t += _standouts_line(res)
		return t
	if owner:
		t += "Owner: %s\n" % _name_line(owner, true)
		t += "  %s\n" % _attr_line(owner)
		t += "  Would resist a shakedown: [b]%d%%[/b]\n" % int(round(extortion_resistance(owner.id) * 100.0))
	var staff := staff_of(business_id)
	if staff.size() > 0:
		t += "Staff (%d):\n" % staff.size()
		for i in range(mini(staff.size(), max_names)):
			t += "  %s\n" % _name_line(people[staff[i]], true)
		if staff.size() > max_names:
			t += "[color=#9aa]  ...and %d more[/color]\n" % (staff.size() - max_names)
	var everyone: Array = staff.duplicate()
	if owner:
		everyone.append(owner.id)
	t += _standouts_line(everyone)
	return t


## Short attribute line: the three strongest, e.g. "Fists 8 · Nerve 7 · Menace 6".
func _attr_line(p: Person) -> String:
	var names: Array = PopulationDefs.ATTRIBUTES.duplicate()
	names.sort_custom(func(a, b): return p.attr(a) > p.attr(b))
	var parts: Array = []
	for i in range(3):
		parts.append("%s %d" % [names[i].capitalize(), p.attr(names[i])])
	return " · ".join(parts)


## "Worth recruiting" line: adults here who'd score 7+ in some gangster role.
func _standouts_line(ids: Array) -> String:
	var picks: Array = []
	for id in ids:
		var p := people[id]
		if p.age < 16 or p.age > 60 or police.is_officer(id):
			continue
		var role := p.best_role()
		if p.role_score(role) >= 7.0:
			picks.append([p.role_score(role), "%s (%s %d)" % [p.full_name(), role, int(round(p.role_score(role)))]])
	if picks.is_empty():
		return ""
	picks.sort_custom(func(a, b): return a[0] > b[0])
	var names: Array = []
	for i in range(mini(3, picks.size())):
		names.append(picks[i][1])
	return "[color=#e8c060]Worth recruiting:[/color] %s\n" % ", ".join(names)


func _hood_title(group: String) -> String:
	var n := PopulationDefs.district_name(group)
	return n.substr(0, 1).to_upper() + n.substr(1)   # "the Irish Patch" -> "The Irish Patch"


## Block ids of a neighbourhood, e.g. blocks_in_district("chinese").
func blocks_in_district(group: String) -> Array:
	var out: Array = []
	for block_id in district_by_block:
		if district_by_block[block_id] == group:
			out.append(block_id)
	return out


func _name_line(p: Person, with_job: bool) -> String:
	var s := "%s (%d, %s)" % [p.full_name(), p.age, PopulationDefs.label(p.ethnicity)]
	if with_job and p.occupation != "":
		s += ", %s" % p.occupation.to_lower()
	return s


func _household_line(hh: Dictionary) -> String:
	var ids: Array = hh["member_ids"]
	var head := people[ids[0]]
	if ids.size() == 1:
		return "%s, %d, %s" % [head.full_name(), head.age, head.occupation.to_lower()]
	return "The %s family (%d): %s, %s" % [head.last_name, ids.size(), head.first_name, head.occupation.to_lower()]


func _households_in(business_id: String) -> int:
	var seen := {}
	for id in residents_of(business_id):
		seen[people[id].household_id] = true
	return seen.size()


func _group_mix(ids: Array) -> String:
	if ids.is_empty():
		return ""
	var counts := {}
	for id in ids:
		counts[people[id].ethnicity] = counts.get(people[id].ethnicity, 0) + 1
	var best := ""
	for g in counts:
		if best == "" or counts[g] > counts[best]:
			best = g
	var pct := int(round(100.0 * counts[best] / ids.size()))
	return "%d%% %s" % [pct, PopulationDefs.label(best)] if pct < 100 else "all %s" % PopulationDefs.label(best)


# ------------------------------------------------------------ neighbourhoods

func _ordered_blocks() -> Array:
	var out: Array = []
	for y in range(_grid.height):
		for x in range(_grid.width):
			var b := _grid.get_block(x, y)
			if b:
				out.append(b)
	return out


func _build_districts() -> void:
	var blocks := _ordered_blocks()
	if blocks.is_empty():
		return
	var groups: Array = PopulationDefs.group_keys()
	groups.sort_custom(func(a, b): return PopulationDefs.GROUPS[a]["share"] > PopulationDefs.GROUPS[b]["share"])
	var total_share := 0.0
	for g in groups:
		total_share += PopulationDefs.GROUPS[g]["share"]

	# Seed one block per group, spread apart.
	var quota := {}
	var frontier := {}
	var min_gap := maxi(2, int(sqrt(blocks.size() / float(groups.size()))))
	var seeds: Array = []
	for g in groups:
		quota[g] = maxi(2, int(round(blocks.size() * PopulationDefs.GROUPS[g]["share"] / total_share)))
		var chosen: Block = null
		for attempt in range(200):
			var gap := min_gap if attempt < 100 else 1
			var cand: Block = blocks[_rng.randi_range(0, blocks.size() - 1)]
			if district_by_block.has(cand.block_id):
				continue
			var ok := true
			for s in seeds:
				if absi(s.grid_x - cand.grid_x) + absi(s.grid_y - cand.grid_y) < gap:
					ok = false
					break
			if ok:
				chosen = cand
				break
		if not chosen:
			continue
		seeds.append(chosen)
		district_by_block[chosen.block_id] = g
		quota[g] -= 1
		frontier[g] = [chosen]

	# Grow each neighbourhood one block at a time, taking turns.
	var growing := true
	while growing:
		growing = false
		for g in groups:
			if quota.get(g, 0) <= 0 or not frontier.has(g):
				continue
			var options: Array = []
			for fb in frontier[g]:
				for nb in _grid.get_adjacent_blocks(fb.grid_x, fb.grid_y):
					if not district_by_block.has(nb.block_id) and not nb in options:
						options.append(nb)
			if options.is_empty():
				continue
			var nb: Block = options[_rng.randi_range(0, options.size() - 1)]
			district_by_block[nb.block_id] = g
			frontier[g].append(nb)
			quota[g] -= 1
			growing = true

	# Leftover blocks join the neighbourhood most of their neighbours belong to.
	var changed := true
	while changed:
		changed = false
		for b in blocks:
			if district_by_block.has(b.block_id):
				continue
			var counts := {}
			for nb in _grid.get_adjacent_blocks(b.grid_x, b.grid_y):
				if district_by_block.has(nb.block_id):
					var ng: String = district_by_block[nb.block_id]
					counts[ng] = counts.get(ng, 0) + 1
			# Prefer the neighbour furthest short of its quota, then the most common.
			var best := ""
			for ng in counts:
				if best == "" or quota.get(ng, 0) > quota.get(best, 0) \
						or (quota.get(ng, 0) == quota.get(best, 0) and counts[ng] > counts[best]):
					best = ng
			if best != "":
				district_by_block[b.block_id] = best
				quota[best] = quota.get(best, 0) - 1
				changed = true
	for b in blocks:
		if not district_by_block.has(b.block_id):
			district_by_block[b.block_id] = "american"


# --------------------------------------------------------------------- homes

func _fill_homes(target: int) -> void:
	var homes: Array = []
	var raw_total := 0.0
	var raw := {}
	var kind_weights := {}
	for k in PopulationDefs.HOME_KINDS:
		kind_weights[k] = PopulationDefs.HOME_KINDS[k]["weight"]
	for block in _ordered_blocks():
		for b in block.businesses:
			if not b.is_residence():
				continue
			var kind: String = PopulationDefs.pick_weighted(kind_weights, _rng)
			var spec: Dictionary = PopulationDefs.HOME_KINDS[kind]
			home_kind_by_business[b.business_id] = kind
			raw[b.business_id] = float(_rng.randi_range(spec["size_min"], spec["size_max"]))
			raw_total += raw[b.business_id]
			homes.append(b)
	if homes.is_empty():
		push_warning("Population: the city has no residences, nobody to place")
		return
	var scale := target / raw_total
	var remaining_total := target
	for i in range(homes.size()):
		var b: Business = homes[i]
		var cap := maxi(3, int(round(raw[b.business_id] * scale)))
		if i == homes.size() - 1:
			cap = maxi(cap, remaining_total)   # last home absorbs rounding
		home_capacity_by_business[b.business_id] = cap
		remaining_total -= cap
		_fill_home(b, cap)


func _fill_home(b: Business, capacity: int) -> void:
	var block_id: String = _block_of_business[b.business_id]
	var local: String = district_by_block.get(block_id, "american")
	var single_bias: float = PopulationDefs.HOME_KINDS[home_kind_by_business[b.business_id]]["single_bias"]
	residents_by_business[b.business_id] = []
	var placed := 0
	while placed < capacity:
		var group := local if _rng.randf() < PopulationDefs.DISTRICT_LOYALTY else String(PopulationDefs.pick_weighted(_outsider_weights, _rng))
		var room := capacity - placed
		var kind := _roll_household_kind(group, single_bias, room)
		var hh := {"id": households.size(), "kind": kind, "member_ids": [], "home_business_id": b.business_id, "block_id": block_id}
		households.append(hh)
		match kind:
			"family": _make_family(hh, group)
			"widowed": _make_widowed(hh, group)
			"siblings": _make_siblings(hh, group)
			"elderly": _make_elderly(hh, group)
			_: _make_single(hh, group)
		placed += hh["member_ids"].size()


func _roll_household_kind(group: String, single_bias: float, room: int) -> String:
	if room <= 1:
		return "single"
	var p_single := clampf(PopulationDefs.GROUPS[group]["bachelor_share"] + single_bias, 0.02, 0.95)
	if room < 4:
		p_single = maxf(p_single, 0.6)
	if _rng.randf() < p_single:
		return "single"
	if room < 4:
		return "elderly" if _rng.randf() < 0.5 else "siblings"
	return PopulationDefs.pick_weighted(PopulationDefs.HOUSEHOLD_KINDS, _rng)


# ---------------------------------------------------------------- households

func _make_family(hh: Dictionary, group: String) -> void:
	var surname := _pick_surname(group)
	var h_age := 21 + int(pow(_rng.randf(), 1.4) * 40.0)
	var husband := _new_person(hh, group, "M", h_age, surname)
	# A few marriages cross community lines.
	var wife_group := group
	if _rng.randf() < 0.05:
		wife_group = PopulationDefs.pick_weighted(_outsider_weights, _rng)
	var w_age := clampi(h_age - _rng.randi_range(-2, 8), 18, 70)
	var wife := _new_person(hh, wife_group, "F", w_age, surname, group)
	_marry(husband, wife)
	var kids: int = PopulationDefs.pick_weighted({0: 8, 1: 14, 2: 18, 3: 18, 4: 14, 5: 11, 6: 8, 7: 5, 8: 3}, _rng)
	var oldest_possible := mini(mini(w_age, h_age) - 18, 24)
	if oldest_possible >= 0:
		for i in range(kids):
			var c_age := _rng.randi_range(0, oldest_possible)
			var child := _new_person(hh, group, "M" if _rng.randf() < 0.51 else "F", c_age, surname)
			_parent(husband, child)
			_parent(wife, child)
	# Sometimes a widowed grandparent lives with them.
	if _rng.randf() < 0.14:
		var from_husband := _rng.randf() < 0.6
		var base: Person = husband if from_husband else wife
		var g_age := mini(base.age + _rng.randi_range(22, 36), 92)
		var g_surname := surname if from_husband else _pick_surname(wife_group)
		var gp := _new_person(hh, base.ethnicity, "F" if _rng.randf() < 0.7 else "M", g_age, g_surname)
		gp.widowed = true
		_parent(gp, base)


func _make_widowed(hh: Dictionary, group: String) -> void:
	var surname := _pick_surname(group)
	var gender := "F" if _rng.randf() < 0.75 else "M"
	var age := _rng.randi_range(28, 70)
	var parent := _new_person(hh, group, gender, age, surname)
	parent.widowed = true
	var oldest := mini(age - 18, 26)
	for i in range(_rng.randi_range(1, 5)):
		var child := _new_person(hh, group, "M" if _rng.randf() < 0.51 else "F", _rng.randi_range(0, oldest), surname)
		_parent(parent, child)


func _make_siblings(hh: Dictionary, group: String) -> void:
	var surname := _pick_surname(group)
	var base_age := _rng.randi_range(18, 34)
	var members: Array[Person] = []
	for i in range(_rng.randi_range(2, 3)):
		members.append(_new_person(hh, group, "M" if _rng.randf() < 0.55 else "F", base_age + _rng.randi_range(0, 8), surname))
	for a in members:
		for b in members:
			if a != b:
				a.sibling_ids.append(b.id)


func _make_elderly(hh: Dictionary, group: String) -> void:
	var surname := _pick_surname(group)
	var h_age := _rng.randi_range(55, 84)
	var husband := _new_person(hh, group, "M", h_age, surname)
	var wife := _new_person(hh, group, "F", clampi(h_age - _rng.randi_range(-2, 7), 50, 90), surname)
	_marry(husband, wife)


func _make_single(hh: Dictionary, group: String) -> void:
	var male_share := 0.95 if group == "chinese" else 0.7
	var age := 16 + int(pow(_rng.randf(), 1.6) * 44.0)
	_new_person(hh, group, "M" if _rng.randf() < male_share else "F", age, _pick_surname(group))


# ------------------------------------------------------------------- people

func _new_person(hh: Dictionary, group: String, gender: String, age: int, surname: String, surname_group: String = "") -> Person:
	var spec: Dictionary = PopulationDefs.GROUPS[group]
	var p := Person.new()
	p.id = people.size()
	p.gender = gender
	p.age = age
	p.birth_year = PopulationDefs.YEAR - age
	p.ethnicity = group
	p.born_abroad = _rolls_born_abroad(spec, age)
	var native: Array = spec["male"] if gender == "M" else spec["female"]
	var us: Array = spec["male_us"] if gender == "M" else spec["female_us"]
	p.first_name = PopulationDefs.pick(us if (not p.born_abroad and not us.is_empty() and _rng.randf() < 0.7) else native, _rng)
	p.last_name = _feminine_surname(surname, surname_group if surname_group != "" else group, gender, p.born_abroad)
	p.surname_first = spec.get("surname_first", false) and p.born_abroad and (surname_group == "" or surname_group == group)
	_roll_traits(p)
	p.household_id = hh["id"]
	p.home_business_id = hh["home_business_id"]
	p.home_block_id = hh["block_id"]
	hh["member_ids"].append(p.id)
	residents_by_business[p.home_business_id].append(p.id)
	people.append(p)
	return p


func _rolls_born_abroad(spec: Dictionary, age: int) -> bool:
	if spec.get("always_us_born", false):
		return false
	var chance := 0.04
	if age >= 30: chance = 0.85
	elif age >= 18: chance = 0.55
	elif age >= 10: chance = 0.25
	return _rng.randf() < chance


## Russian women born abroad keep the feminine form (Ivanova, not Ivanov).
func _feminine_surname(surname: String, group: String, gender: String, born_abroad: bool) -> String:
	if group == "russian" and gender == "F" and born_abroad and (surname.ends_with("ov") or surname.ends_with("ev") or surname.ends_with("in")):
		return surname + "a"
	return surname


func _pick_surname(group: String) -> String:
	return PopulationDefs.pick(PopulationDefs.GROUPS[group]["surnames"], _rng)


func _roll_traits(p: Person) -> void:
	if p.age < 13:
		return
	var count := 1 if p.age < 18 else _rng.randi_range(1, 2)
	var tries := 0
	while p.traits.size() < count and tries < 20:
		tries += 1
		var t: String = PopulationDefs.pick(PopulationDefs.TRAITS, _rng)
		if t in p.traits or _clashes(t, p.traits):
			continue
		p.traits.append(t)


func _clashes(t: String, existing: Array[String]) -> bool:
	for pair in PopulationDefs.TRAIT_CLASHES:
		if t in pair:
			for other in pair:
				if other != t and other in existing:
					return true
	return false


func _marry(a: Person, b: Person) -> void:
	a.spouse_id = b.id
	b.spouse_id = a.id


func _parent(parent: Person, child: Person) -> void:
	if not child.id in parent.child_ids:
		parent.child_ids.append(child.id)
	if not parent.id in child.parent_ids:
		child.parent_ids.append(parent.id)


## Older couples and widows get grown sons living elsewhere: same community
## and surname, 20-40 years younger, no parents in the city yet.
func _link_grown_children() -> void:
	var by_name := {}
	for p in people:
		if p.gender == "M" and p.age >= 18 and p.parent_ids.is_empty():
			var key := "%s|%s" % [p.ethnicity, p.last_name]
			if not by_name.has(key):
				by_name[key] = []
			by_name[key].append(p.id)
	for hh in households:
		if hh["kind"] != "elderly" and hh["kind"] != "widowed":
			continue
		var elder := people[hh["member_ids"][0]]
		if elder.age < 48 or _rng.randf() > 0.6:
			continue
		var spouse := get_person(elder.spouse_id)
		var candidates: Array = by_name.get("%s|%s" % [elder.ethnicity, elder.last_name], [])
		var wanted := _rng.randi_range(1, 3)
		for cid in candidates:
			if wanted <= 0:
				break
			var c := people[cid]
			var gap := elder.age - c.age
			if c.household_id == elder.household_id or not c.parent_ids.is_empty() or gap < 20 or gap > 40:
				continue
			_parent(elder, c)
			if spouse and spouse.age - c.age >= 18:
				_parent(spouse, c)
			wanted -= 1


# ---------------------------------------------------------------- attributes

func _roll_attributes() -> void:
	for p in people:
		for a in PopulationDefs.ATTRIBUTES:
			var v := _rng.randfn(PopulationDefs.ATTRIBUTE_MEAN, PopulationDefs.ATTRIBUTE_SPREAD)
			if a in PopulationDefs.PHYSICAL_ATTRIBUTES or a == "menace":
				if p.age < 16: v -= 2.0
				elif p.age < 26: v += 0.5
				elif p.age >= 65: v -= 2.0
				elif p.age >= 50: v -= 1.0
			if a == "business" and p.age >= 40:
				v += 0.5
			if p.age < 14 and (a == "brains" or a == "business"):
				v -= 1.5
			if p.gender == "F" and (a == "fists" or a == "menace"):
				v -= 1.0
			for t in p.traits:
				v += PopulationDefs.TRAIT_EFFECTS.get(t, {}).get(a, 0)
			v += PopulationDefs.JOB_EFFECTS.get(p.occupation, {}).get(a, 0)
			p.attributes[a] = clampi(int(round(v)), 1, 10)


## 0-1 chance-like score of a person holding out against a gang's squeeze:
## their nerve and business sense, backed by neighbours of their own
## community, weakened by family living close by (leverage).
func extortion_resistance(id: int) -> float:
	var p := get_person(id)
	if not p:
		return 0.3
	var r := (p.attr("nerve") + p.attr("business")) / 20.0
	var neighbours := residents_of(p.home_business_id)
	if not neighbours.is_empty():
		var same := 0
		for n in neighbours:
			if people[n].ethnicity == p.ethnicity:
				same += 1
		r += 0.15 * same / neighbours.size()
	if _has_family_nearby(p):
		r -= 0.1
	return clampf(r, 0.05, 0.95)


func _has_family_nearby(p: Person) -> bool:
	var block: Block = _grid.blocks.get(_block_of_business.get(p.job_business_id, p.home_block_id))
	if not block:
		return false
	var near := {}
	for d in range(2):
		for b in _ring(block, d):
			near[b.block_id] = true
	var rel := relatives_of(p.id)
	var ids: Array = rel["parents"] + rel["children"] + rel["siblings"]
	if rel["spouse"] >= 0:
		ids.append(rel["spouse"])
	for i in ids:
		if near.has(people[i].home_block_id):
			return true
	return false


## Business.resistance (0.1-0.6 at the start) now reflects who owns the place.
func _apply_owner_resistance() -> void:
	for business_id in owner_by_business:
		var b: Business = _business_by_id.get(business_id)
		if b and not b.is_residence():
			b.resistance = 0.1 + 0.5 * extortion_resistance(owner_by_business[business_id])


## The best candidates for a role among some people, best first.
func best_for_role(ids: Array, role: String, count: int = 3) -> Array:
	var sorted := ids.duplicate()
	sorted.sort_custom(func(a, b): return people[a].role_score(role) > people[b].role_score(role))
	return sorted.slice(0, count)


# ---------------------------------------------------------------------- jobs

func _assign_jobs() -> void:
	# 1. Who works. Everyone else gets a non-working status now.
	var pools := {}   ## block_id -> Array of unplaced worker ids
	for p in people:
		var status := _labour_status(p)
		if status != "":
			p.occupation = status
			continue
		if not pools.has(p.home_block_id):
			pools[p.home_block_id] = []
		pools[p.home_block_id].append(p.id)

	# 2. Businesses hire, nearest first.
	for block in _ordered_blocks():
		var local: String = district_by_block.get(block.block_id, "")
		for b in block.businesses:
			if b.econ_type == Business.EconType.OFFICE or not PopulationDefs.BUSINESS_STAFF.has(b.econ_type):
				continue
			var spec: Dictionary = PopulationDefs.BUSINESS_STAFF[b.econ_type]
			var owner_title: String = spec["owner"]
			var headcount := _rng.randi_range(spec["min"], spec["max"])
			var owner_id := -1
			if b.is_residence():
				var kind: String = home_kind_by_business.get(b.business_id, "")
				if kind == "Row houses":
					continue   # owner-occupied, no landlord or janitor
				if kind != "Tenement":
					headcount = 0
				owner_id = _nearby_landlord(block)
			if owner_id < 0:
				owner_id = _hire(pools, block, local if _rng.randf() < 0.75 else "", func(p: Person):
					return p.age >= 26 and p.age <= 72 and (p.gender == "F") == (owner_title in PopulationDefs.FEMALE_JOBS))
			if owner_id >= 0:
				var owner := people[owner_id]
				if owner.job_business_id == "":
					owner.occupation = owner_title
					owner.job_business_id = b.business_id
				owner.is_business_owner = true
				owner.owned_business_ids.append(b.business_id)
				owner_by_business[b.business_id] = owner_id
			var hires: Array = []
			for i in range(headcount):
				var title: String = PopulationDefs.pick(spec["staff"], _rng)
				var pid := _hire(pools, block, local if _rng.randf() < 0.6 else "", func(p: Person):
					return PopulationDefs.is_job_for(title, p.gender, p.age))
				if pid < 0:
					continue
				people[pid].occupation = title
				people[pid].job_business_id = b.business_id
				hires.append(pid)
			staff_by_business[b.business_id] = hires

	# 3. Everyone still unplaced works off the map.
	for block in _ordered_blocks():
		for pid in pools.get(block.block_id, []):
			var p := people[pid]
			p.occupation = _outside_job(p)


## "" means this person looks for paid work; otherwise their status.
func _labour_status(p: Person) -> String:
	if p.age < 6:
		return "Child"
	if p.age < 14:
		return "School"
	var works := 0.0
	if p.gender == "M":
		if p.age < 16: works = 0.3
		elif p.age < 65: works = 0.92
		else: works = 0.3
	else:
		if p.age < 16: works = 0.2
		elif p.age >= 65: works = 0.08
		elif p.is_married(): works = 0.12
		elif p.widowed: works = 0.45
		else: works = 0.7
	if _rng.randf() < works:
		return ""
	if p.age < 18 and (p.age < 16 or _rng.randf() < 0.5):
		return "School"
	if p.age >= 65:
		return "Retired"
	if p.gender == "M":
		return "Out of work"
	return "Homemaker"


## Takes the nearest unplaced worker that fits, preferring the given group
## (if any) within each distance ring. Returns -1 when nobody fits.
func _hire(pools: Dictionary, block: Block, prefer_group: String, fits: Callable) -> int:
	var max_ring := _grid.width + _grid.height
	for ring in range(max_ring + 1):
		var ring_blocks := _ring(block, ring)
		if ring_blocks.is_empty() and ring > 0:
			continue
		for pass_i in range(2 if prefer_group != "" else 1):
			var want_group := prefer_group if pass_i == 0 else ""
			# Start the scan at a random block of the ring so hiring spreads out.
			var start := _rng.randi_range(0, maxi(0, ring_blocks.size() - 1))
			for k in range(ring_blocks.size()):
				var pool: Array = pools.get(ring_blocks[(start + k) % ring_blocks.size()].block_id, [])
				for idx in range(pool.size()):
					var pid: int = pool[idx]
					var p := people[pid]
					if want_group != "" and p.ethnicity != want_group:
						continue
					if not fits.call(p):
						continue
					pool[idx] = pool[pool.size() - 1]
					pool.pop_back()
					return pid
	return -1


## Landlords often own several buildings: sometimes reuse one who already
## owns property within two blocks.
func _nearby_landlord(block: Block) -> int:
	if _rng.randf() > 0.4:
		return -1
	for dist in range(3):
		for nb in _ring(block, dist):
			for b in nb.businesses:
				if b.is_residence() and owner_by_business.has(b.business_id):
					return owner_by_business[b.business_id]
	return -1


func _ring(center: Block, dist: int) -> Array:
	var out: Array = []
	for dy in range(-dist, dist + 1):
		var rest := dist - absi(dy)
		for dx in ([0] if rest == 0 else [-rest, rest]):
			var b := _grid.get_block(center.grid_x + dx, center.grid_y + dy)
			if b:
				out.append(b)
	return out


func _outside_job(p: Person) -> String:
	if p.age < 16:
		return PopulationDefs.pick(["Newsboy", "Errand boy", "Bootblack"] if p.gender == "M" else ["Shop girl", "Factory hand", "Seamstress"], _rng)
	var base: Dictionary = PopulationDefs.OUTSIDE_JOBS_MALE if p.gender == "M" else PopulationDefs.OUTSIDE_JOBS_FEMALE
	var bias: Dictionary = PopulationDefs.OUTSIDE_JOB_BIAS.get(p.ethnicity, {})
	var weights := {}
	for job in base:
		# A bias multiplies a common job, or gives a job the base table leaves out (weight 0) its own weight.
		var w := float(base[job])
		if bias.has(job):
			w = w * float(bias[job]) if w > 0.0 else float(bias[job])
		weights[job] = w
	return PopulationDefs.pick_weighted(weights, _rng)
