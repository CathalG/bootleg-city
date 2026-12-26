extends Node
## Headless check of the actions overhaul (ActionCatalog / ActionSystem / RacketDefs).
## Runs as a scene so the autoloads (GameState, TurnManager) exist:
##   godot --headless --path . res://tests/test_actions.tscn
## Builds a seeded city, queues each order the way the menu does and ends
## the week, then checks the outcome. Exit 1 if any check fails.

const SEED := 1925

var failures: Array[String] = []
var gs: Node
var tm: Node


func _ready() -> void:
	gs = get_node("/root/GameState")
	tm = get_node("/root/TurnManager")
	_run()
	if failures.is_empty():
		print("\nALL ACTION CHECKS PASSED")
		get_tree().quit(0)
	else:
		for f in failures:
			printerr("FAIL: ", f)
		get_tree().quit(1)


func _expect(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures.append(what)


func _me() -> GangData:
	return gs.get_player()


func _home() -> Block:
	for block: Block in gs.grid.blocks.values():
		if block.get_front_owner() == gs.player_gang_id:
			return block
	return null


## First lot on `block` that `action` can target.
func _slot_for(action: String, block: Block) -> int:
	for i in block.businesses.size():
		if ActionSystem.business_problem(action, block, i, _me()) == "":
			return i
	return -1


func _act(action: String, block: Block, slot := -1, mode := "loud", option := "", extra := {}) -> Dictionary:
	var o := {"type": "act", "action": action, "block_id": block.block_id, "mode": mode, "crew_id": ""}
	if slot >= 0:
		o["slot"] = slot
	if option != "":
		o["option"] = option
	o.merge(extra, true)
	return ActionSystem.resolve(o, _me(), gs.rng)


func _run() -> void:
	gs.reset_new_game(SEED)
	var me := _me()
	me.cash = 50000
	me.total_strength = 60
	var home := _home()
	_expect(home != null, "player starts with a home block")

	# Catalog sanity
	for id in ActionCatalog.ACTIONS:
		var def: Dictionary = ActionCatalog.ACTIONS[id]
		var cats := ActionCatalog.CATEGORIES.map(func(c): return c["id"])
		_expect(cats.has(def["category"]), "%s sits in a real category" % id)
	_expect(RacketDefs.TABLE.size() >= 12, "at least 12 rackets defined")
	for id in RacketDefs.TABLE:
		_expect(not RacketDefs.TABLE[id]["fronts"].is_empty(), "racket %s has fronts" % id)

	# Quiet vs loud: same assault, loud makes more heat and scares the block.
	var slot := _slot_for("assault", home)
	_expect(slot >= 0, "an assault target exists on the home block")
	var target: Business = home.businesses[slot]
	var neighbour: Business = null
	for b in home.businesses:
		if b != target and b.owner_gang_id != me.gang_id and not b.is_front():
			neighbour = b
			break
	target.resistance = 0.6
	if neighbour:
		neighbour.resistance = 0.6
	me.heat = 0.0
	var r := _act("assault", home, slot, "quiet")
	var quiet_heat := me.heat
	_expect(r["ok"], "quiet assault resolves: " + r["text"])
	_expect(neighbour == null or is_equal_approx(neighbour.resistance, 0.6), "quiet assault leaves the neighbours alone")
	target.resistance = 0.6
	me.heat = 0.0
	r = _act("assault", home, slot, "loud")
	_expect(me.heat > quiet_heat, "loud assault makes more heat than quiet (%.1f > %.1f)" % [me.heat, quiet_heat])
	_expect(neighbour == null or neighbour.resistance < 0.6, "loud assault softens the neighbours")
	_expect(home.fear.get(me.gang_id, 0.0) > 0.0, "loud assault leaves the block afraid")
	_expect(target.resistance < 0.6, "assault softens the target")

	# Intimidate: a little softening, less heat than assault
	target.resistance = 0.6
	me.heat = 0.0
	r = _act("intimidate", home, slot, "loud")
	_expect(r["ok"] and target.resistance < 0.6, "intimidate softens: " + r["text"])
	_expect(me.heat < ActionCatalog.heat_for("assault", "loud"), "intimidate makes less heat than assault")

	# Residences can be hit like businesses
	var res_block: Block = null
	var res_slot := -1
	for block: Block in gs.grid.blocks.values():
		if not TerritorySystem.can_operate_in(block, me, gs.grid):
			continue
		for i in block.businesses.size():
			if block.businesses[i].is_residence() and block.businesses[i].owner_gang_id == "":
				res_block = block
				res_slot = i
		if res_block:
			break
	if res_block:
		for act in ["intimidate", "assault", "trash", "torch", "kill", "raid", "scout"]:
			_expect(ActionSystem.business_problem(act, res_block, res_slot, me) == "", "%s can target a residence" % act)

	# The starting office can host a racket straight away
	var office_slot := -1
	for i in home.businesses.size():
		if home.businesses[i].econ_type == Business.EconType.OFFICE:
			office_slot = i
	_expect(ActionSystem.business_problem("open_racket", home, office_slot, me) == "", "the starting office can take a racket")

	# Trash halves takings
	r = _act("trash", home, slot)
	_expect(target.damaged_until >= gs.current_turn, "trash damages the business")

	# Kill: retry until it lands (it can fail by design)
	var killed := false
	for i in 10:
		r = _act("kill", home, slot)
		if r["ok"]:
			killed = true
			break
	_expect(killed, "a kill lands within 10 tries: " + r["text"])
	_expect(target.status != Business.Status.DESTROYED and target.resistance <= 0.15, "after a kill the business stays, with a scared new owner")

	# Scout then raid
	r = _act("scout", home, slot, "quiet")
	_expect(target.is_scouted_by(me.gang_id, gs.current_turn), "scout marks the business: " + r["text"])
	var cash0 := me.cash
	for i in 6:
		r = _act("raid", home, slot)
		if r["ok"]:
			break
	_expect(me.cash > cash0, "a raid brings in cash: " + r["text"])

	# Torch
	var torched := false
	for i in 6:
		r = _act("torch", home, slot)
		if target.status == Business.Status.DESTROYED:
			torched = true
			break
	_expect(torched and target.soft_respawn, "torch destroys the business and the next tenant is soft")

	# Open business on the burnt lot, then a racket in it if one fits, else on another front
	var price := ActionSystem.open_business_price(home, target, me)
	r = _act("open_business", home, slot, "loud", "", {"price": price})
	_expect(target.is_front() and target.owner_gang_id == me.gang_id, "open business makes a front: " + r["text"])
	var racket_block: Block = null
	var racket_slot := -1
	for block: Block in gs.grid.blocks.values():
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			if b.status == Business.Status.NEUTRAL and not RacketDefs.fitting(b.econ_type).is_empty() and b.econ_type != Business.EconType.RESIDENCE:
				racket_block = block
				racket_slot = i
				break
		if racket_block:
			break
	r = _act("open_business", racket_block, racket_slot, "loud", "", {"price": ActionSystem.open_business_price(racket_block, racket_block.businesses[racket_slot], me)})
	_expect(r["ok"], "buy a business outside your patch: " + r["text"])
	var rb: Business = racket_block.businesses[racket_slot]
	var rid: String = RacketDefs.fitting(rb.econ_type)[0]
	var illegal0: int = racket_block.revenue_split_for(me.gang_id)["illegal"]
	r = _act("open_racket", racket_block, racket_slot, "loud", rid)
	_expect(rb.racket_id == rid, "open racket installs %s: %s" % [rid, r["text"]])
	_expect(racket_block.revenue_split_for(me.gang_id)["illegal"] > illegal0, "the racket adds weekly illegal income")
	me.heat = 0.0
	ActionSystem.weekly_for_gang(me)
	_expect(me.heat > 0.0, "a running racket adds weekly heat")

	_check_booze(me)

	# Donations: popularity loud, goodwill either way; goodwill lowers hostility
	var h0 := TerritorySystem.hostility_for(racket_block, me, gs.grid)
	r = _act("donate", racket_block, -1, "loud", "church")
	_expect(me.popularity > 0.0, "a loud donation raises popularity")
	_expect(racket_block.goodwill.get(me.gang_id, 0.0) > 0.0, "a donation leaves goodwill")
	_expect(TerritorySystem.hostility_for(racket_block, me, gs.grid) <= h0, "goodwill does not raise hostility")

	# Bribes
	me.heat = 40.0
	r = _act("bribe", home, -1, "loud", "grease")
	_expect(me.heat < 40.0, "greasing the precinct cuts heat")
	r = _act("bribe", home, -1, "loud", "dirty_cops")
	_expect(me.bribe_tiers.get(home.block_id, 0) == 2 and me.payroll_block_ids.has(home.block_id), "dirty cops put the beat on the payroll")
	_expect(ActionSystem.weekly_costs(me) > 0, "dirty cops cost extra each week")
	_expect(ActionSystem.guard_for(home, me.gang_id) > 0.0, "dirty cops guard the block")
	var before := me.heat
	HeatSystem.add_heat(me, 10.0, null, home)
	_expect(me.heat - before < 5.0, "heat on a dirty-cop beat is cut by more than half")
	r = _act("bribe", home, -1, "loud", "stop")
	_expect(not me.bribe_tiers.has(home.block_id), "stop paying takes the beat off")

	# Fortify (replaced Defend), upgrade and patrol
	var office := -1
	for i in home.businesses.size():
		if home.businesses[i].is_front() and home.businesses[i].owner_gang_id == me.gang_id:
			if office < 0 or not home.businesses[i].is_residence():
				office = i                ## a trading front if there is one (a home can't be upgraded)
	_expect(office >= 0, "the player has a front to fortify")
	var garrison := home.businesses[office].garrison_strength
	r = _act("fortify", home, office, "quiet")
	_expect(ActionSystem.guard_for(home, me.gang_id) >= ActionCatalog.FORTIFY_GUARD, "fortify guards the block: " + r["text"])
	_expect(home.businesses[office].garrison_strength > garrison, "fortify adds garrison to a front")
	for i in home.businesses.size():
		if not home.businesses[i].is_controlled_by(me.gang_id):
			_expect(ActionSystem.business_problem("fortify", home, i, me) != "", "can't fortify someone else's business")
			break
	var takings := home.businesses[office].gross_income
	me.cash += 10000
	r = _act("upgrade", home, office, "loud", "", {"price": ActionSystem.upgrade_price(home.businesses[office])})
	_expect(r["ok"] and home.businesses[office].gross_income > takings, "upgrade raises takings: " + r["text"])
	_expect(ActionSystem.upgrade_price(home.businesses[office]) > 0 and home.businesses[office].upgrades.size() == 1, "upgrade is recorded")
	var path: Array = [home.block_id]
	for adj: Block in gs.grid.get_adjacent_blocks(home.grid_x, home.grid_y):
		if ActionSystem.path_problem(path, adj, me) == "":
			path.append(adj.block_id)
			break
	r = ActionSystem.resolve({"type": "act", "action": "patrol", "block_id": path[0], "path": path, "mode": "loud"}, me, gs.rng)
	_expect(r["ok"] and ActionSystem.guard_for(gs.grid.blocks[path[path.size() - 1]], me.gang_id) > 0.0, "patrol guards its route: " + r["text"])

	# Attack a rival's office (scouted, strong): taking it wipes the gang out
	var rival_block: Block = null
	var rival_slot := -1
	for block: Block in gs.grid.blocks.values():
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			if b.is_front() and b.owner_gang_id != me.gang_id and b.econ_type == Business.EconType.OFFICE:
				rival_block = block
				rival_slot = i
		if rival_block:
			break
	var rival_id: String = rival_block.businesses[rival_slot].owner_gang_id
	_act("scout", rival_block, rival_slot)
	me.total_strength = 200
	if me.has_crews():
		me.active_crew().thugs = 60   ## hired muscle for the big hit
	r = _act("attack", rival_block, rival_slot, "loud", "take")
	_expect(r["ok"], "attack on a rival office wins with big muscle: " + r["text"])
	_expect(gs.get_gang(rival_id).is_eliminated, "taking a rival's HQ eliminates that gang")
	_expect(rival_block.businesses[rival_slot].owner_gang_id == me.gang_id, "the office is now yours")

	# Whole week through TurnManager with an act order
	var b2 := _home()
	var s2 := _slot_for("assault", b2)
	if s2 >= 0:
		me.actions_left = me.max_actions()
		tm.queue_order({"type": "act", "action": "assault", "block_id": b2.block_id, "slot": s2, "mode": "loud", "crew_id": ""})
		tm.end_turn()
		var found := false
		for res in tm.last_results:
			if res["gang_id"] == me.gang_id and "beat up" in res["text"]:
				found = true
		_expect(found, "an act order resolves at End of Week")

	# Invalid targets are refused
	_expect(ActionSystem.business_problem("open_racket", home, 0, me) != "" or home.businesses[0].is_front(), "open racket needs one of your fronts")
	_expect(ActionSystem.business_problem("attack", home, _slot_for("assault", home) if _slot_for("assault", home) >= 0 else 0, me) != "", "attack refuses non-fronts")

	# A holdout beaten down to zero resistance starts paying, no new extort
	var hold_block := home
	var hold_slot := _slot_for("intimidate", hold_block)
	if hold_slot < 0:
		for blk: Block in gs.grid.blocks.values():
			hold_slot = _slot_for("intimidate", blk)
			if hold_slot >= 0:
				hold_block = blk
				break
	var hold: Business = hold_block.businesses[hold_slot]
	hold.status = Business.Status.RESISTING
	hold.owner_gang_id = ""
	hold.resisting_against_gang_id = me.gang_id
	hold.resistance = 0.05
	var hres := _act("intimidate", hold_block, hold_slot, "loud")
	_expect(hold.status == Business.Status.PAYING and hold.owner_gang_id == me.gang_id, "a holdout broken to zero resistance starts paying (%s)" % hres.get("text", ""))
	_expect(String(hres.get("text", "")).contains("started paying"), "the result says they gave in")

	# The boss's money moves: cash, no actions, no crew
	tm.pending_orders.clear()
	me.cash = 10000
	for c in me.crews:
		c.actions_left = 0
	me.actions_left = 0
	var gift := {"type": "act", "action": "donate", "block_id": home.block_id, "option": "church", "mode": "loud", "crew_id": ""}
	_expect(tm.queue_order(gift.duplicate()), "a donation is planned with no actions left")
	_expect(tm.pending_orders[0]["cost"] == 0 and not tm.pending_orders[0].has("gangster_id") and TurnManager.order_crew(me, tm.pending_orders[0]) == null, "it costs no actions and takes no crew")
	_expect(not tm.queue_order(gift.duplicate()), "the same money move can't be planned twice on one target")
	_expect(not tm.queue_order({"type": "act", "action": "assault", "block_id": home.block_id, "slot": 0, "mode": "loud", "crew_id": ""}), "crew work still needs actions")
	tm.cancel_order(0)
	_expect(tm.pending_orders.is_empty() and me.actions_remaining() == 0, "cancelling it gives back no actions")
	tm.queue_order(gift.duplicate())
	tm.end_turn()
	_expect(tm.last_results.any(func(r): return r["gang_id"] == me.gang_id and "church" in r["text"].to_lower()), "it resolves at the end of the week")

	# One precinct can be greased a week, wherever it is
	tm.pending_orders.clear()
	var ids: Array = gs.grid.blocks.keys()
	var grease := func(i: int) -> bool:
		return tm.queue_order({"type": "act", "action": "bribe", "block_id": ids[i], "option": "grease", "mode": "loud", "crew_id": ""})
	_expect(grease.call(0) and not grease.call(1), "only one precinct can be greased a week")
	_expect(tm.queue_order({"type": "act", "action": "bribe", "block_id": ids[1], "option": "look_away", "mode": "loud", "crew_id": ""}), "other bribes are not limited")
	tm.cancel_order(0)
	_expect(grease.call(2), "cancelling it frees the week's bribe")
	tm.pending_orders.clear()


## The first `n` untouched businesses of this kind anywhere: [[block, business]].
func _lots_of(type: int, n: int) -> Array:
	var out: Array = []
	for block: Block in gs.grid.blocks.values():
		for b: Business in block.businesses:
			if out.size() < n and b.econ_type == type and b.status == Business.Status.NEUTRAL and b.racket_id == "":
				out.append([block, b])
	return out


func _income(lot: Array) -> int:
	return RacketDefs.weekly_income(lot[1], lot[0], gs.grid)


## Sources supply the gang's own places, and sell the rest. Leaves the city as it found it.
func _check_booze(me: GangData) -> void:
	for id in RacketDefs.TABLE:
		var def: Dictionary = RacketDefs.TABLE[id]
		if def.has("makes"):
			_expect(def["income"] == def["makes"] * Booze.STREET_PRICE, "%s is listed at what its crates fetch" % id)
		if def.has("takes"):
			_expect(def["per_crate"] >= Booze.STREET_PRICE * 2, "%s always beats selling the crate" % id)
	var stores := _lots_of(Business.EconType.CONVENIENCE_STORE, 1)
	var bars := _lots_of(Business.EconType.BAR, 1)
	var clubs := _lots_of(Business.EconType.NIGHTCLUB, 1)
	var barbers := _lots_of(Business.EconType.BARBERSHOP, 1)
	var sheds := _lots_of(Business.EconType.WAREHOUSE, 1)
	var piers := _lots_of(Business.EconType.DOCK_SHED, 1)
	var works := _lots_of(Business.EconType.FACTORY, 1)
	for found in [stores, bars, clubs, barbers, sheds, piers, works]:
		_expect(not found.is_empty(), "the city has somewhere for each end of the trade")
		if found.is_empty():
			return
	var used: Array = []
	var before := {}
	for block: Block in gs.grid.blocks.values():
		for b: Business in block.businesses:
			if b.racket_id != "":
				before[b] = b.racket_id
				b.racket_id = ""
	var run := func(lot: Array, id: String) -> void:
		lot[1].status = Business.Status.FRONT
		lot[1].owner_gang_id = me.gang_id
		lot[1].racket_id = id
		used.append(lot[1])

	var bar: Array = bars[0]
	var still: Array = stores[0]
	run.call(bar, "speakeasy")
	_expect(_income(bar) == 260, "a speakeasy with no source still earns")
	_expect(RacketDefs.opening_income("moonshine_still", me.gang_id, gs.grid) == 200, "a still is priced with what it does for the speakeasy")
	run.call(still, "moonshine_still")
	_expect(_income(bar) == 260 + 150 and _income(still) == 50, "the still supplies the speakeasy first and sells the rest")
	bar[1].racket_id = ""
	_expect(_income(still) == 100, "a still on its own sells everything to strangers")
	bar[1].racket_id = "speakeasy"

	run.call(clubs[0], "casino")
	run.call(barbers[0], "card_games")
	var book := Booze.ledger(me.gang_id, gs.grid)
	_expect(book["wanted"] == 6 and book["poured"] == 4 and book["sold"] == 0, "a small still runs out")
	_expect(_income(clubs[0]) == 700 + 240 and _income(bar) == 260 + 75 and _income(barbers[0]) == 120, "the best payer is served first")
	still[1].damaged_until = gs.current_turn
	_expect(Booze.ledger(me.gang_id, gs.grid)["made"] == 2, "a trashed still makes half")
	still[1].damaged_until = -1

	_expect("brewery" in RacketDefs.fitting(Business.EconType.FACTORY) and "distillery" in RacketDefs.fitting(Business.EconType.FACTORY), "a factory can hide a brewery or a distillery")
	run.call(works[0], "distillery")
	book = Booze.ledger(me.gang_id, gs.grid)
	_expect(book["made"] == 18 and book["poured"] == 6 and book["sold"] == 12, "a distillery fills every place and sells the rest")
	var total := 0
	for b in used:
		total += Booze.income_at(b, gs.grid)
	_expect(total == book["worth"], "every dollar of booze lands at one business")

	_expect(RacketDefs.opening_problem("import_ring", me.gang_id, gs.grid) != "", "an import ring needs a warehouse")
	run.call(piers[0], "")
	var pier_slot: int = piers[0][0].businesses.find(piers[0][1])
	var ring := ActionSystem.options_for("open_racket", piers[0][0], pier_slot, me).filter(func(o): return o["id"] == "import_ring")
	_expect(ring.size() == 1 and ring[0]["disabled"] and "needs a warehouse" in ring[0]["label"], "the menu shows the import ring but won't open it yet")
	var cash0 := me.cash
	var r := _act("open_racket", piers[0][0], pier_slot, "loud", "import_ring")
	_expect(not r["ok"] and me.cash == cash0, "opening it anyway costs nothing: " + r["text"])
	run.call(sheds[0], "rum_running")
	r = _act("open_racket", piers[0][0], pier_slot, "loud", "import_ring")
	_expect(r["ok"] and Booze.output_of(piers[0][1]) == 20, "with a warehouse it lands whole cargoes: " + r["text"])
	sheds[0][1].status = Business.Status.NEUTRAL
	sheds[0][1].owner_gang_id = ""
	_expect(Booze.output_of(piers[0][1]) == 5, "lose the warehouse and the cargoes shrink")
	for b in used:
		_expect(b == sheds[0][1] or RacketDefs.pairing_note(b, home_of(b), gs.grid) != "", "%s explains its booze" % b.racket_id)

	for b in used:
		b.racket_id = ""
		b.status = Business.Status.NEUTRAL
		b.owner_gang_id = ""
	for b in before:
		b.racket_id = before[b]


func home_of(biz: Business) -> Block:
	for block: Block in gs.grid.blocks.values():
		if block.businesses.has(biz):
			return block
	return null
