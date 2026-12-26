extends Node
## Headless check of the police: stations, officers, shifts, beats, and that
## every officer is somewhere on the map at every hour of a day on the streets.
##   godot --headless --path . res://tests/test_police.tscn

var failures: Array[String] = []
var finished := false


func _ready() -> void:
	for s in [1, 2, 3, 7, 1925]:
		_check_city(s)
	_check_rules()
	await _check_streets()
	_expect(finished, "the street check ran to the end")
	if failures.is_empty():
		print("ALL POLICE CHECKS PASSED")
	for f in failures:
		printerr("FAIL: ", f)
	get_tree().quit(0 if failures.is_empty() else 1)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _check_city(s: int) -> void:
	GameState.reset_new_game(s)
	var police := GameState.population.police
	for crew in GameState.get_player().crews:
		for g in crew.people():
			_expect(not police.is_officer(g.person_id), "seed %d starts no policeman in your crew" % s)
	_expect(police.stations.size() == 4, "seed %d has four stations" % s)
	_expect(police.officers.size() >= PoliceForce.PER_STATION * 4, "seed %d has a full force (%d)" % [s, police.officers.size()])
	_expect(police.precinct_by_block.size() == GameState.grid.blocks.size(), "every block is in a precinct")
	for p in GameState.population.people:
		_expect(("Police" in p.occupation) == police.is_officer(p.id), "%s is on the books" % p.full_name())
	for st in police.stations:
		_expect(police.captain_of(st) != null, "%s has a captain" % st)
		_expect(GameState.population.owner_of(st) == null, "nobody owns %s" % st)
	for hour in 24:
		var out := 0
		var desk := {}
		for id in police.officers:
			var duty := police.duty(id, hour + 0.5)
			out += int(duty == "beat")
			if duty == "station":
				desk[police.officers[id]["station"]] = true
		_expect(out >= 20 and out <= 40, "hour %d has %d on the beat" % [hour, out])
		_expect(desk.size() == 4, "hour %d has somebody in every station" % hour)
		for bid in GameState.grid.blocks:
			_expect(not police.on_beat(bid, hour + 0.5).is_empty(), "somebody walks block %s at %d" % [bid, hour])


func _check_rules() -> void:
	var me := GameState.get_player()
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			if not b.is_police():
				continue
			for a in ["intimidate", "torch", "raid", "attack", "open_business", "scout"]:
				_expect(ActionSystem.business_problem(a, block, i, me, {block.block_id: true}) != "", "%s can't be aimed at a station" % a)
			_expect(not TurnManager.extort_valid(block, i, me.gang_id, {block.block_id: true}), "a station can't be squeezed")
			_expect(Dialogue.role_of(Dialogue.speaker_for(b), b) == "police", "the captain speaks for the station")
			for o in block.businesses:
				if o != b:
					o.status = Business.Status.PAYING
					o.owner_gang_id = me.gang_id
			_expect(TerritorySystem.is_fully_controlled(block, me.gang_id), "a station doesn't stop you holding its block")
	for r in me.recruit_pool:
		_expect(not GameState.population.police.is_officer(r["person_id"]), "officers aren't looking for gang work")


## Runs a whole day on the pavements, faster than life.
func _check_streets() -> void:
	var main: Node = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	var cit: CityCitizens = main.city_view.citizens
	var police: PoliceForce = cit.pop.police
	_expect(cit._cops.size() == police.officers.size(), "every officer is in the city view")
	var strays: Array = main.city_view.outskirts._lots.filter(func(l): return l[1] == IsoCityView.ECON_ART["POLICE_STATION"])
	_expect(not main.city_view.outskirts._lots.is_empty() and strays.is_empty(), "no stations beyond the edge of the map (%d)" % strays.size())
	cit.test_clock = 8.0
	main.city_view.set_process(false)
	main.city_view._near.clear()             ## no traffic: the lights alone hold them up
	var late := 0
	var looked := 0
	var seen_out := {}
	var next_look := 9.5
	while cit.test_clock < 33.0:
		cit.step(0.1)
		cit.view._sig_clock += 0.1
		if cit.test_clock >= next_look:
			next_look += 1.0
			var walking := {}
			for w in cit.walkers:
				if cit._people[w["ci"]].has("lap"):
					_expect(not walking.has(w["pid"]), "officer %d is in one place" % w["pid"])
					walking[w["pid"]] = w
			for i in cit._cops:
				var c: Dictionary = cit._people[i]
				_expect(c["busy"] == walking.has(c["pid"]), "officer %d is on the street or indoors" % c["pid"])
				if not c["busy"]:
					_expect(c["at"].has("door"), "officer %d is behind a door" % c["pid"])
				looked += 1
				var out: bool = walking.has(c["pid"]) and walking[c["pid"]]["then"] == "patrol"
				if out:
					seen_out[c["pid"]] = true
				late += int((police.duty(c["pid"], cit.hour) == "beat") != out)
	print("officers seen on the beat over a day: %d of %d; out of step with their shift %d of %d looks" % [seen_out.size(), cit._cops.size(), late, looked])
	_expect(seen_out.size() >= 75, "nearly every patrolman walks his beat (%d)" % seen_out.size())
	_expect(late < looked * 0.15, "officers keep to their shifts")
	finished = true
