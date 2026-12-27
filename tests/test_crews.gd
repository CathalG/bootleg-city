extends Node
## Headless check of crews, captains, recruiting, thugs, gear and the
## per-business extort order. Runs as a scene so the autoloads exist:
##   godot --headless --path . res://tests/test_crews.tscn
## Fails (exit 1) if any rule is broken.

var failures: Array[String] = []


func _ready() -> void:
	var gs = GameState
	var tm = TurnManager
	gs.reset_new_game(1925)
	var me: GangData = gs.get_player()

	# One crew: a captain and one gangster.
	_expect(me.crews.size() == 1, "starts with one crew")
	var crew: Crew = me.crews[0]
	_expect(crew.captain != null and crew.members.size() == 1, "crew is a captain and one gangster")
	print("Starting crew: %s (captain %s, %d) + %s" % [crew.display_name(), crew.captain.full_name(), crew.captain.person().age, crew.members[0].full_name()])
	var brothers: bool = gs.population.relatives_of(crew.captain.person_id)["siblings"].has(crew.members[0].person_id)
	print("  brothers: %s, ethnicity %s" % [brothers, crew.captain.person().ethnicity])
	_expect(me.max_actions() == 2, "two actions a week to start (got %d)" % me.max_actions())
	_expect(me.actions_remaining() == 2, "both actions available")
	print("  strength %.1f, wages $%d/wk, upkeep $%d" % [CrewSystem.strength(crew), CrewSystem.wages(me), me.upkeep_cost()])
	_expect(me.upkeep_cost() == CrewSystem.wages(me), "upkeep is wages")

	# Recruit pool.
	print("Recruit pool: %d (cap %d, influence %d)" % [me.recruit_pool.size(), CrewSystem.pool_capacity(me), CrewSystem.influence(me)])
	_expect(me.recruit_pool.size() > 0, "recruit pool has people")
	for r in me.recruit_pool:
		var p: Person = gs.population.get_person(r["person_id"])
		print("  %s, %d, %s, best %s q%.1f, $%d/wk" % [p.full_name(), p.age, p.ethnicity, r["role"], r["quality"], r["wage"]])
		_expect(not crew.has_person(p.id), "crew members are not in the pool")
	var cash0 := me.cash
	_expect(CrewSystem.hire(me, 0, crew) == "", "hire works")
	_expect(me.cash == cash0 - CrewDefs.HIRE_COST, "hire costs the fee")
	_expect(crew.members.size() == 2 and me.max_actions() == 3, "hired gangster adds an action")
	_expect(me.actions_remaining() == 3, "new hire can act this week")

	# Joining the outfit puts a man in a gangster's hat; a woman keeps her face.
	var changed := 0
	var women := 0
	for p: Person in gs.population.people:
		if p.gender == "F" and p.age >= 16:
			women += 1
			if Portraits.of(p, true) != Portraits.of(p) or Portraits.sheet_for(p, true) != Portraits.sheet_for(p):
				changed += 1
	_expect(women > 0 and changed == 0, "women keep their portrait when hired (%d of %d changed)" % [changed, women])

	# Vehicles and thugs.
	me.cash = 5000
	_expect(CrewSystem.buy_vehicle(me, crew, "jalopy") == "", "buy a jalopy")
	_expect(me.max_actions() == 4, "vehicle adds an action (got %d)" % me.max_actions())
	var before_reach := CrewSystem.reachable_blocks(me, null).size()
	var with_car := CrewSystem.reachable_blocks(me, crew).size()
	print("Reachable blocks: %d on foot, %d with a jalopy" % [before_reach, with_car])
	_expect(with_car > before_reach, "a vehicle reaches further")
	_expect(CrewSystem.hire_thugs(me, crew, 2) == "", "hire thugs")
	_expect(me.max_actions() == 6 and crew.thugs == 2, "thugs add actions this week")
	_expect(CrewSystem.buy_weapon(me, crew, "tommy") == "", "buy a tommy gun")
	print("  modifiers: extort %.2f, raid %.2f, assault %.2f" % [CrewSystem.action_modifier(crew, "extort"), CrewSystem.action_modifier(crew, "raid"), CrewSystem.action_modifier(crew, "assault")])

	# Per-business extort order: drag-select a few businesses.
	var reach := CrewSystem.reachable_blocks(me, crew)
	var targets: Array = []
	for block: Block in gs.grid.blocks.values():
		for i in block.businesses.size():
			if targets.size() < 5 and tm.extort_valid(block, i, me.gang_id, reach):
				targets.append({"block_id": block.block_id, "slot": i})
	_expect(targets.size() == 5, "found 5 extort targets")
	var cost: int = tm.extort_cost(targets.size())
	_expect(cost == 3, "5 businesses cost 3 actions")
	var left := me.actions_remaining()
	_expect(tm.queue_order({"type": "extort", "targets": targets, "block_id": targets[0]["block_id"], "cost": cost}), "queue extort")
	_expect(me.actions_remaining() == left - 3, "extort spent 3 actions")
	tm.cancel_order(0)
	_expect(me.actions_remaining() == left, "cancel refunds")
	tm.queue_order({"type": "extort", "targets": targets, "block_id": targets[0]["block_id"], "cost": cost})
	_expect(not tm.queue_order({"type": "bribe", "block_id": "", "cost": 4}), "can't overspend")

	# Promote to a second crew.
	_expect(CrewSystem.promote(me, crew.members[0].person_id) == "", "promote a gangster")
	_expect(me.crews.size() == 2, "promotion makes a new crew")

	tm.end_turn()
	for r in tm.last_results:
		if r["gang_id"] == me.gang_id:
			print("Result: ", r["text"])
	var paying := 0
	for t in targets:
		if gs.grid.blocks[t["block_id"]].businesses[t["slot"]].is_controlled_by(me.gang_id):
			paying += 1
	_expect(paying > 0, "some businesses paying after the week (%d)" % paying)
	_expect(crew.thugs == 0, "thugs go home at the end of the week")
	_expect(me.actions_remaining() == me.max_actions(), "actions refilled")

	# Heat: people get arrested, not abstract muscle.
	me.heat = 80.0
	var heads := CrewSystem.headcount(me)
	var arrested := 0
	for w in 6:
		me.heat = 80.0
		tm.end_turn()
	print("Headcount after hot weeks: %d -> %d, in custody %d" % [heads, CrewSystem.headcount(me), me.in_custody.size()])
	_expect(me.in_custody.size() > 0, "high heat gets people arrested")
	_expect(me.crews.size() >= 1 and me.crews[0].captain != null, "captains are kept")

	# Who goes: the best fit first, then whoever is free
	var team: Crew = me.crews[0]
	if team.people().size() >= 2:
		var first := CrewSystem.best_for(team, "assault")
		var best_fit := -1.0
		for g in team.people():
			best_fit = maxf(best_fit, CrewSystem.fit_for(g, "assault"))
		_expect(CrewSystem.fit_for(CrewSystem.member(team, first), "assault") == best_fit, "the best fit is sent first")
		var second := CrewSystem.best_for(team, "assault", {first: 1})
		_expect(second != first and second >= 0, "a busy man is skipped while someone is free")
		var bonus := CrewSystem.assignee_bonus(team, "assault", first)
		_expect(absf(bonus) <= CrewDefs.ASSIGNEE_SWING_MAX, "the gangster's say stays within bounds")
		var g0 := CrewSystem.member(team, first)
		g0.log_job(GameState.current_turn, "test job", true)
		_expect(g0.history.size() > 0 and g0.history[-1]["text"] == "test job", "jobs go on his record")

	if failures.is_empty():
		print("\nALL CHECKS PASSED")
		get_tree().quit(0)
	else:
		for f in failures:
			printerr("FAIL: ", f)
		get_tree().quit(1)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)
