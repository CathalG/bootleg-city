extends Node
## Headless check of the citizen generator. Runs as a scene so the autoloads exist:
##   godot --headless --path . res://tests/test_population.tscn
## Add `-- --csv=/some/path.csv` to also export everyone to a spreadsheet.
## Prints a summary of one city and fails (exit 1) if any rule is broken.

const SEED := 1925

var failures: Array[String] = []


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var pop := _make(SEED)
	var ms := Time.get_ticks_msec() - t0
	_check_rules(pop)

	# Same seed, same people.
	var again := _make(SEED)
	_expect(_fingerprint(pop) == _fingerprint(again), "same seed gives the same population")
	_expect(_fingerprint(pop) != _fingerprint(_make(SEED + 1)), "a different seed gives a different population")

	_report(pop, ms)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--csv="):
			print("Wrote %s: %s" % [arg.substr(6), error_string(pop.export_csv(arg.substr(6)))])
	if failures.is_empty():
		print("\nALL CHECKS PASSED")
		get_tree().quit(0)
	else:
		for f in failures:
			printerr("FAIL: ", f)
		get_tree().quit(1)


func _make(s: int) -> Population:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var grid := CityGrid.new(10, 10)
	grid.generate(rng)
	grid.place_starting_office(2, 2, "player")
	var pop := Population.new()
	pop.generate(grid, hash(s))
	return pop


func _fingerprint(pop: Population) -> int:
	var parts: Array = []
	for p in pop.people:
		parts.append("%s|%s|%d|%s|%s" % [p.first_name, p.last_name, p.age, p.home_business_id, p.occupation])
	return hash("\n".join(parts))


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _check_rules(pop: Population) -> void:
	var n := pop.people.size()
	_expect(n >= 9800 and n <= 10200, "population near 10,000 (got %d)" % n)
	var jobs_seen := {}
	for p in pop.people:
		_expect(p.first_name != "" and p.last_name != "", "person %d has a name" % p.id)
		_expect(p.home_business_id != "" and pop.residents_of(p.home_business_id).has(p.id), "person %d is listed at their home" % p.id)
		if p.spouse_id >= 0:
			_expect(pop.people[p.spouse_id].spouse_id == p.id, "marriage of %d is mutual" % p.id)
			_expect(pop.people[p.spouse_id].gender != p.gender, "spouses of %d differ in gender" % p.id)
		for parent_id in p.parent_ids:
			var gap: int = pop.people[parent_id].age - p.age
			_expect(gap >= 16, "parent of %d is at least 16 years older (gap %d)" % [p.id, gap])
			_expect(pop.people[parent_id].child_ids.has(p.id), "parent link of %d is mutual" % p.id)
		_expect(p.occupation != "", "person %d has an occupation or status" % p.id)
		if p.age < 14:
			_expect(not p.is_working(), "child %d is not working" % p.id)
		if p.job_business_id != "":
			_expect(not jobs_seen.has(p.id), "person %d holds one job" % p.id)
			jobs_seen[p.id] = true
	var high := 0
	for p in pop.people:
		for a in PopulationDefs.ATTRIBUTES:
			_expect(p.attr(a) >= 1 and p.attr(a) <= 10, "attribute %s of %d is 1-10" % [a, p.id])
			if p.attr(a) >= 9:
				high += 1
	_expect(high > 0 and high < pop.people.size() * 0.3, "9+ attributes exist but are rare (%d)" % high)
	for business_id in pop.owner_by_business:
		var b: Business = pop._business_by_id[business_id]
		if not b.is_residence():
			_expect(b.resistance >= 0.1 and b.resistance <= 0.6, "resistance of %s stays in 0.1-0.6" % business_id)
	var owned := 0
	for business_id in pop.owner_by_business:
		var o := pop.owner_of(business_id)
		_expect(o.is_business_owner and o.owned_business_ids.has(business_id), "owner of %s owns it" % business_id)
		if not pop.home_kind_by_business.has(business_id):
			_expect(o.job_business_id == business_id, "owner of %s works there" % business_id)
		owned += 1
	_expect(owned > 400, "most businesses and homes have an owner (got %d)" % owned)
	var groups: Dictionary = pop.stats()["by_group"]
	for g in PopulationDefs.GROUPS:
		_expect(groups.get(g, 0) > 0, "group %s is present" % g)
	_expect(groups["irish"] == groups.values().max(), "the Irish are the largest group")
	_expect(pop.district_by_block.size() == 100, "every block belongs to a neighbourhood")


func _report(pop: Population, ms: int) -> void:
	var st: Dictionary = pop.stats()
	print("Generated %d people in %d households in %d ms (seed %d)" % [st["people"], st["households"], ms, SEED])
	print("\nBy group:")
	for g in st["by_group"]:
		print("  %-20s %5d  (%4.1f%%)  neighbourhood %s: %d blocks" % [PopulationDefs.label(g), st["by_group"][g],
			100.0 * st["by_group"][g] / st["people"], PopulationDefs.district_name(g), st["district_blocks"].get(g, 0)])
	print("\nBy age: ", st["by_age"])
	print("Working: %d, of whom %d work at a business on the map" % [st["working"], st["in_city_jobs"]])
	var occ: Array = st["occupations"].keys()
	occ.sort_custom(func(a, b): return st["occupations"][a] > st["occupations"][b])
	print("\nTop occupations:")
	for i in range(mini(25, occ.size())):
		print("  %-22s %d" % [occ[i], st["occupations"][occ[i]]])

	print("\nAttributes (adults 18-60): average, and how many score 8+")
	for a in PopulationDefs.ATTRIBUTES:
		var total := 0
		var n := 0
		var top := 0
		for p in pop.people:
			if p.age >= 18 and p.age <= 60:
				total += p.attr(a)
				n += 1
				if p.attr(a) >= 8:
					top += 1
		print("  %-11s avg %.1f   8+: %d" % [a, float(total) / n, top])
	print("\nBest recruits in the city:")
	var adults: Array = []
	for p in pop.people:
		if p.age >= 18 and p.age <= 55:
			adults.append(p.id)
	for role in PopulationDefs.ROLES:
		var names: Array = []
		for id in pop.best_for_role(adults, role, 3):
			names.append("%s (%s, %s, %.1f)" % [pop.people[id].full_name(), PopulationDefs.label(pop.people[id].ethnicity), pop.people[id].occupation, pop.people[id].role_score(role)])
		print("  %-10s %s" % [role, "; ".join(names)])

	print("\nNeighbourhood map:")
	var letters := {"irish": "I", "italian": "T", "jewish": "J", "german": "G", "polish": "P", "russian": "R", "black": "B", "chinese": "C", "american": "A"}
	for y in range(10):
		var row := "  "
		for x in range(10):
			row += letters.get(pop.district_by_block.get(CityGrid.key(x, y), ""), "?") + " "
		print(row)
	print("  I Irish  T Italian  J Jewish  G German  P Polish  R Russian  B Black  C Chinese  A Yankee (Uptown)")

	print("\nA few citizens:")
	for id in [0, 1, 2, 3, 500, 2500, 5000, 7500, 9000]:
		if id >= pop.people.size():
			continue
		var p := pop.people[id]
		var rel := pop.relatives_of(id)
		print("  %s  traits %s  born %d%s  home %s  family: spouse %d, %d parents, %d children, %d siblings" % [
			p.summary(), p.traits, p.birth_year, " abroad" if p.born_abroad else "", p.home_business_id,
			rel["spouse"], rel["parents"].size(), rel["children"].size(), rel["siblings"].size()])

	print("\nSample building cards:")
	var shown_home := false
	var shown_biz := 0
	for business_id in pop.home_kind_by_business:
		if not shown_home:
			print("--- %s\n%s" % [business_id, pop.describe_business(business_id)])
			shown_home = true
	for business_id in pop.owner_by_business:
		if shown_biz < 2 and not pop.home_kind_by_business.has(business_id):
			print("--- %s\n%s" % [business_id, pop.describe_business(business_id)])
			shown_biz += 1
