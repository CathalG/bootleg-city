extends Node
## Drives the turn loop:
##   player acts (via UI calling systems directly during the turn)
##   -> end_turn() resolves AI gangs -> income -> heat/consequences
##   -> respawns tick -> turn advances

## AI pacing (first-guess, tune freely while we find the right feel).
const AI_GRACE_TURNS := 10          ## AI gangs sit still for this many turns
const AI_START_ACTIONS := 2         ## actions per turn once they wake up
const AI_RAMP_EVERY_TURNS := 5      ## +1 action per turn every this many turns after that
signal turn_started(turn_number: int)
signal turn_ended(turn_number: int)

## Orders the player has queued this turn. They resolve together when the
## turn ends, so nothing about outcomes is known while planning.
var pending_orders: Array = []   ## {type, block_id, action?}
## What happened when the last turn resolved, in order. Each entry:
## {gang_id, text, block_id, ok}. block_id may be "" (no map location).
## The player's orders add what Dialogue and the watch phase need: {action,
## outcome, slot, option, person_id (the man sent), victim_id (the owner at the
## time), job (the tag of an order given through an event), rival_id (the gang that held the place)}, and for extortion targets: [{block_id, slot, person_id, outcome}]. Rivals' moves carry {action, outcome, slot, rival_id} for Newspaper.
## Key events are in here too, with action "event" (EventSystem.week_entries).
var last_results: Array = []


## Forget the last game's plan and results (a new game is starting).
func reset() -> void:
	pending_orders.clear()
	last_results.clear()


func queue_order(order: Dictionary) -> bool:
	## Costs order["cost"] actions (default 1), taken from the crew named by
	## order["crew_id"], or the active crew when that is blank. Returns false
	## when that crew has too few left. The boss's money moves cost no actions
	## and take no crew; each can only be planned once a week per target.
	var player := GameState.get_player()
	if is_money_order(order):
		if money_order_planned(order) or (order.get("option", "") == "grease" and grease_left() <= 0):
			return false
		order["cost"] = 0
		order["crew_id"] = ""
		order.erase("gangster_id")
		pending_orders.append(order)
		return true
	var cost: int = order.get("cost", 1)
	if player.has_crews():
		var crew: Crew = CrewSystem.find_crew(player, order.get("crew_id", ""))
		if crew == null:
			crew = player.active_crew()
		if not CrewSystem.spend(crew, cost):
			return false
		order["crew_id"] = crew.crew_id
		## Send the best-suited member who isn't busy yet; the Orders and
		## Personnel lenses can swap him (order["gangster_id"]).
		if CrewSystem.member(crew, order.get("gangster_id", -1)) == null:
			order["gangster_id"] = CrewSystem.best_for(crew, order_key(order), CrewSystem.order_load(pending_orders, crew.crew_id))
	else:
		if player.actions_left < cost:
			return false
		player.actions_left -= cost
	pending_orders.append(order)
	return true


func cancel_order(index: int) -> void:
	if index < 0 or index >= pending_orders.size():
		return
	var o: Dictionary = pending_orders[index]
	pending_orders.remove_at(index)
	var player := GameState.get_player()
	if player.has_crews():
		CrewSystem.refund(CrewSystem.find_crew(player, o.get("crew_id", "")), o.get("cost", 1))
	else:
		player.actions_left += o.get("cost", 1)


## One of the boss's money moves (buy, racket, upgrade, donate, bribe)?
static func is_money_order(order: Dictionary) -> bool:
	return order.get("type", "") == "act" and ActionCatalog.is_money(order.get("action", ""))


## Is the same money move already planned on this target? (It costs no
## actions, so without this an upgrade could be stacked at its first price.)
func money_order_planned(order: Dictionary) -> bool:
	for o in pending_orders:
		if o.get("type", "") == "act" and o.get("action", "") == order.get("action", "") \
				and o.get("block_id", "") == order.get("block_id", "") and o.get("slot", -1) == order.get("slot", -1):
			return true
	return false


## How many more precincts can be greased this week (ActionCatalog.GREASE_PER_WEEK).
func grease_left() -> int:
	return ActionCatalog.GREASE_PER_WEEK - pending_orders.filter(func(o): return o.get("option", "") == "grease").size()


## CrewDefs.CAPTAIN_STATS key for an order.
static func order_key(order: Dictionary) -> String:
	return order.get("action", "") if order.get("type", "") == "act" else str(order.get("type", ""))


## The crew an order was given to (null for gangs without crews, and for the
## boss's money moves).
static func order_crew(gang: GangData, order: Dictionary) -> Crew:
	if not gang.has_crews() or is_money_order(order):
		return null
	var c := CrewSystem.find_crew(gang, order.get("crew_id", ""))
	return c if c != null else gang.active_crew()


## Every business an extort order on this block will go after: anything that
## is not already paying the gang (untouched, paying a rival, or holding out).
static func extort_targets(block: Block, gang_id: String) -> Array:
	var targets: Array = []
	if not TerritorySystem.can_operate_in(block, GameState.get_gang(gang_id), GameState.grid):
		return targets
	for b in block.businesses:
		if b.owner_gang_id == gang_id or b.is_police() or GameState.get_gang(gang_id).has_truce_with(b.owner_gang_id):
			continue
		if b.status == Business.Status.NEUTRAL or b.status == Business.Status.PAYING or b.status == Business.Status.RESISTING:
			targets.append(b)
	return targets


## Can this one business be extorted? reachable: CrewSystem.reachable_blocks()
## for the crew doing it (block_id -> true); empty means the usual rule.
static func extort_valid(block: Block, slot: int, gang_id: String, reachable: Dictionary = {}) -> bool:
	if block == null or slot < 0 or slot >= block.businesses.size():
		return false
	if reachable.is_empty():
		if not TerritorySystem.can_operate_in(block, GameState.get_gang(gang_id), GameState.grid):
			return false
	elif not reachable.has(block.block_id):
		return false
	var b: Business = block.businesses[slot]
	if b.is_police() or (b.owner_gang_id == gang_id and b.status != Business.Status.RESISTING):
		return false
	return b.status == Business.Status.NEUTRAL or b.status == Business.Status.PAYING or b.status == Business.Status.RESISTING


## Actions an extort order on n businesses costs.
static func extort_cost(n: int) -> int:
	return int(ceil(n / float(CrewDefs.EXTORT_PER_ACTION)))


## Everything that shifts an extort order's odds: the captain, extra people, and
## going after closing.
static func extort_order_bonus(crew: Crew, order: Dictionary) -> float:
	return (CrewSystem.extort_bonus(crew) if crew != null else 0.0) + CrewSystem.mob_bonus(order) \
			+ (ActionCatalog.EXTORT_NIGHT_BONUS if order.get("mode", "loud") == "quiet" else 0.0)


## Can this single slot be targeted by a soften ("soften") or siege ("siege") order?
static func target_valid(block: Block, slot: int, gang_id: String, kind: String) -> bool:
	if slot < 0 or slot >= block.businesses.size():
		return false
	var b: Business = block.businesses[slot]
	if b.owner_gang_id == gang_id or b.is_police():
		return false
	if kind == "siege":
		return b.status == Business.Status.FRONT
	return b.status == Business.Status.NEUTRAL or b.status == Business.Status.PAYING or b.status == Business.Status.RESISTING


func end_turn() -> void:
	turn_ended.emit(GameState.current_turn)
	last_results.clear()

	_resolve_player_orders()
	_resolve_ai_gangs()
	_resolve_income_and_upkeep()
	for g in GameState.gangs.values():
		if not g.is_eliminated:
			ActionSystem.weekly_for_gang(g)   ## racket heat
	_resolve_heat_consequences()
	_warn_of_neglect()
	ActionSystem.weekly_world()
	GameState.grid.tick_respawns(GameState.current_turn)

	for g in GameState.gangs.values():
		if g.has_crews():
			CrewSystem.new_week(g, GameState.rng)
		else:
			g.actions_left = g.max_actions()
		g.reputation = maxf(0.0, g.reputation - 0.01)

	GameState.current_turn += 1
	GameState.events.new_week(last_results)
	last_results.append_array(GameState.events.week_entries())
	turn_started.emit(GameState.current_turn)


func _log_result(gang: GangData, text: String, block_id: String, ok: bool) -> void:
	var subject := "You" if gang.is_player else gang.display_name
	last_results.append({"gang_id": gang.gang_id, "text": "%s: %s" % [subject, text], "block_id": block_id, "ok": ok})


static func _biz_name(biz: Business) -> String:
	return BusinessDefs.display_name(biz.econ_type).to_lower()


func _do_extort_block(gang: GangData, block: Block) -> void:
	var targets := extort_targets(block, gang.gang_id)
	if targets.is_empty():
		_log_result(gang, "nothing left to extort at %s." % block.block_id, block.block_id, false)
		return
	var won := 0
	var hostile := 0
	var refused := 0
	var guarded := {}          ## gangs whose men saw this one off
	var lost := -1                 ## a business that paid the player until now
	for biz in targets:
		var holder: String = biz.owner_gang_id
		var result := TerritorySystem.attempt_extort(biz, gang, block, GameState.rng)
		if result["success"]:
			won += 1
			if result.get("annoyed_gang_id", "") == GameState.player_gang_id:
				lost = block.businesses.find(biz)
		elif result.get("reason", "") == "hostile":
			hostile += 1
		else:
			refused += 1
			if result.get("reason", "") == "guarded":
				guarded[holder] = true
	for gang_id in guarded:
		RacketGoals.saw_off_rival(block, gang_id)
	var text := "extorted %d of %d businesses at %s" % [won, targets.size(), block.block_id]
	if hostile > 0:
		text += " (%d turned hostile)" % hostile
	if refused > 0:
		text += " (%d holdouts refused)" % refused
	_log_result(gang, text + ".", block.block_id, won > 0)
	_tell_paper(gang, {"action": "squeeze", "outcome": "done" if won > 0 else "failed", "slot": lost if lost >= 0 else block.businesses.find(targets[0]),
		"rival_id": GameState.player_gang_id if lost >= 0 else ""})


## Per-business extortion (the player's drag-select order): each target is
## leaned on by the crew; its captain, the people sent and the hour shift the odds.
func _do_extort_list(gang: GangData, crew: Crew, order: Dictionary) -> void:
	var targets: Array = order["targets"]
	var bonus := extort_order_bonus(crew, order)
	var reachable := CrewSystem.reachable_blocks(gang, crew) if crew != null else {}
	var won := 0
	var hostile := 0
	var refused := 0
	var gone := 0
	var where := {}
	var told: Array = []       ## how each one went, for last_results
	for t in targets:
		var block: Block = GameState.grid.blocks.get(t.get("block_id", ""))
		var slot: int = t.get("slot", -1)
		if not extort_valid(block, slot, gang.gang_id, reachable):
			gone += 1
			continue
		where[block.block_id] = true
		var payee := block.businesses[slot].owner_gang_id
		var result := TerritorySystem.attempt_extort(block.businesses[slot], gang, block, GameState.rng, bonus)
		var owner := GameState.population.owner_of(block.businesses[slot].business_id)
		told.append({"block_id": block.block_id, "slot": slot, "person_id": owner.id if owner != null else -1,
			"rival_id": payee if payee != gang.gang_id else "", "outcome": "paid" if result["success"] else str(result["reason"])})
		if result["success"]:
			won += 1
			if order.get("mode", "loud") == "loud":
				ActionSystem.seen_paying(block, gang)
		elif result.get("reason", "") == "hostile":
			hostile += 1
		else:
			refused += 1
	var who := crew.display_name() if crew != null else "Your men"
	var blocks: Array = where.keys()
	var place: String = (blocks[0] if blocks.size() == 1 else "%d blocks" % blocks.size()) if not blocks.is_empty() else "nowhere"
	var text := "%s extorted %d of %d businesses (%s)" % [who, won, targets.size(), place]
	if hostile > 0:
		text += ", %d turned hostile" % hostile
	if refused > 0:
		text += ", %d holdouts refused" % refused
	if gone > 0:
		text += ", %d no longer worth the trip" % gone
	_log_result(gang, text + ".", blocks[0] if not blocks.is_empty() else "", won > 0)
	## The order as a whole goes the way most of its shops went.
	var went := "called_off"
	for outcome in ["guarded", "resisted", "hostile", "paid"]:
		var n := told.filter(func(t): return t["outcome"] == outcome).size()
		if n > 0 and (went == "called_off" or n >= told.filter(func(t): return t["outcome"] == went).size()):
			went = outcome
	last_results.back().merge({"action": "extort", "outcome": went, "targets": told})


func _do_siege(gang: GangData, block: Block, biz: Business, committed: int) -> void:
	var holder := biz.owner_gang_id
	var result := TerritorySystem.attempt_siege(biz, gang, committed, GameState.grid, block, GameState.rng)
	if result["success"]:
		_log_result(gang, "took down a front at %s (%d strength committed)." % [block.block_id, committed], block.block_id, true)
		_tell_paper(gang, {"action": "siege", "outcome": "took", "slot": block.businesses.find(biz), "rival_id": holder})
		_collapse_if_no_fronts(result["defeated_gang_id"], gang.gang_id)
	else:
		RacketGoals.saw_off_rival(block, holder)
		_log_result(gang, "assault on the front at %s was repelled." % block.block_id, block.block_id, false)
		_tell_paper(gang, {"action": "siege", "outcome": "failed", "slot": block.businesses.find(biz), "rival_id": holder})


## A rival's move gets the same labels as the player's orders, for the newspaper.
func _tell_paper(gang: GangData, about: Dictionary) -> void:
	if not gang.is_player:
		last_results.back().merge(about)


## by: the gang that took the last front, or "" when it was the police.
func _collapse_if_no_fronts(gang_id: String, by := "") -> void:
	## A gang with no front left has no organisation to collect for: every
	## business paying it goes back to neutral, and the gang is finished. For
	## the player that ends the game.
	var gang: GangData = GameState.get_gang(gang_id)
	if gang == null or gang.is_eliminated:
		return
	for block in GameState.grid.blocks.values():
		for b in block.businesses:
			if b.status == Business.Status.FRONT and b.owner_gang_id == gang_id:
				return
	var freed := 0
	for block in GameState.grid.blocks.values():
		for b in block.businesses:
			if b.owner_gang_id == gang_id and b.status == Business.Status.PAYING:
				b.status = Business.Status.NEUTRAL
				b.owner_gang_id = ""
				freed += 1
			if b.backed_by_gang_id == gang_id:
				b.backed_by_gang_id = ""
	gang.is_eliminated = true
	if gang.is_player:
		gang.downfall = "raided" if by == "" else "rivals"
		gang.downfall_by = by
	var subject := "You" if gang.is_player else gang.display_name
	last_results.append({"gang_id": gang_id, "text": "%s: lost the last front. %d businesses stopped paying and are up for grabs." % [subject, freed], "block_id": "", "ok": false})
	_tell_paper(gang, {"action": "collapse", "outcome": "done"})


func _resolve_player_orders() -> void:
	var player := GameState.get_player()
	for o in pending_orders:
		var block: Block = GameState.grid.blocks.get(o.get("block_id", ""))
		match o["type"]:
			"extort":
				if o.has("targets"):
					_do_extort_list(player, order_crew(player, o), o)
					var who := CrewSystem.find_gangster(player, o.get("gangster_id", -1))
					if who != null and not last_results.is_empty():
						var last: Dictionary = last_results[last_results.size() - 1]
						who.log_job(GameState.current_turn, str(last["text"]), last["ok"])
					last_results.back()["person_id"] = _sent(player, o)
				else:
					_do_extort_block(player, block)
			"siege":
				var slot: int = o.get("slot", -1)
				if not target_valid(block, slot, player.gang_id, "siege"):
					_log_result(player, "the front you targeted at %s is gone." % block.block_id, block.block_id, false)
				else:
					var crew := order_crew(player, o)
					var committed := int(player.total_strength * 0.5)
					if crew != null:
						committed = int(round(CrewSystem.strength(crew) * CrewSystem.action_modifier(crew, "siege")))
					_do_siege(player, block, block.businesses[slot], committed)
			"soften":
				var slot: int = o.get("slot", -1)
				if not target_valid(block, slot, player.gang_id, "soften"):
					_log_result(player, "the %s you targeted at %s is no longer a valid target." % [o.get("label", "business"), block.block_id], block.block_id, false)
				else:
					var biz: Business = block.businesses[slot]
					var biz_label := _biz_name(biz)
					var res := SofteningSystem.apply_action(biz, o["action"], player, GameState.current_turn, GameState.rng)
					_log_result(player, "%s the %s at %s: %s." % [ActionDefs.action_name(o["action"]), biz_label, block.block_id, res.get("outcome", "?")], block.block_id, res.get("outcome", "") != "invalid")
			"act":
				var slot: int = o.get("slot", -1)
				var biz: Business = block.businesses[slot] if block != null and slot >= 0 and slot < block.businesses.size() else null
				var owner: Person = GameState.population.owner_of(biz.business_id) if biz != null else null
				var holder := biz.owner_gang_id if biz != null else ""
				var held_out := biz != null and biz.status == Business.Status.RESISTING
				var res := ActionSystem.resolve(o, player, GameState.rng)
				_log_result(player, res["text"], res["block_id"], res["ok"])
				var outcome: String = res["outcome"]
				if outcome == "done" and held_out and biz.status == Business.Status.PAYING and biz.owner_gang_id == player.gang_id:
					outcome = "gave_in"
				last_results.back().merge({"action": res.get("action", o.get("action", "")), "outcome": outcome, "slot": slot, "option": o.get("option", ""), "mode": o.get("mode", "loud"), "job": o.get("job", ""),
					"rival_id": holder if holder != player.gang_id else "",
					"person_id": _sent(player, o), "victim_id": owner.id if owner != null else -1})
				var who := CrewSystem.find_gangster(player, o.get("gangster_id", -1))
				if who != null:
					who.log_job(GameState.current_turn, str(res["text"]), res["ok"])
				for g in GameState.gangs.values():
					if not g.is_player and not g.is_eliminated:
						_collapse_if_no_fronts(g.gang_id)
			"bribe":
				var res := HeatSystem.attempt_bribe(player)
				if res["success"]:
					_log_result(player, "paid off the police (heat down).", "", true)
				else:
					_log_result(player, "could not afford the bribe.", "", false)
		if order_crew(player, o) != null and last_results.back().get("outcome", "") != "called_off":
			RacketCare.visit(player, o)
	pending_orders.clear()


## Rackets nobody has looked in on are about to earn less, or have hit the
## bottom: say so. Labelled for Dialogue and the week's note.
func _warn_of_neglect() -> void:
	var player := GameState.get_player()
	for n in RacketCare.week_end(player):
		var b: Business = n["block"].businesses[n["slot"]]
		var what := RacketDefs.racket_name(b.racket_id).to_lower()
		var text := "nobody has shown his face at the %s behind %s. Its takings start to slip next week." if n["stage"] == "slipping" \
				else "the %s behind %s has all but dried up. Send a crew round."
		_log_result(player, text % [what, b.display_name], n["block"].block_id, false)
		last_results.back().merge({"action": "neglect", "outcome": n["stage"], "slot": n["slot"]})


## Person id of the man who carried an order out: the one named on it, or his
## captain when he has left the crew (-1: nobody, the boss's own money).
static func _sent(player: GangData, order: Dictionary) -> int:
	if CrewSystem.find_gangster(player, order.get("gangster_id", -1)) != null:
		return order["gangster_id"]
	var crew := order_crew(player, order)
	return crew.captain.person_id if crew != null and crew.captain != null else -1


func _ai_action_budget(gang: GangData) -> int:
	if GameState.current_turn < AI_GRACE_TURNS:
		return 0
	var ramp := int((GameState.current_turn - AI_GRACE_TURNS) / float(AI_RAMP_EVERY_TURNS))
	return mini(gang.max_actions(), AI_START_ACTIONS + ramp)


func _resolve_ai_gangs() -> void:
	for gang_id in GameState.gangs.keys():
		var gang: GangData = GameState.gangs[gang_id]
		if gang.is_player or gang.is_eliminated:
			continue

		var budget := _ai_action_budget(gang)
		var used := 0
		while gang.actions_left > 0 and used < budget:
			used += 1
			var decision := GangAIHeuristic.decide_action(gang, GameState.grid, GameState.rng)
			var kind: String = decision.get("action", "pass")
			if kind == "pass":
				break
			gang.spend_action()
			match kind:
				"extort":
					_do_extort_block(gang, decision["block"])
				"siege":
					_do_siege(gang, decision["block"], decision["business"], decision["committed_strength"])


func income_breakdown(gang_id: String) -> Dictionary:
	## What a gang would collect next turn with its current holdings.
	var gang: GangData = GameState.get_gang(gang_id)
	var legal := 0
	var illegal := 0
	for block in GameState.grid.blocks.values():
		var split: Dictionary = block.revenue_split_for(gang_id)
		legal += split["legal"]
		illegal += split["illegal"]
	var upkeep: int = (gang.upkeep_cost() + ActionSystem.weekly_costs(gang)) if gang else 0
	return {"legal": legal, "illegal": illegal, "upkeep": upkeep, "net": legal + illegal - upkeep}


func _resolve_income_and_upkeep() -> void:
	for gang_id in GameState.gangs.keys():
		var gang: GangData = GameState.gangs[gang_id]
		if gang.is_eliminated:
			continue

		var flow := income_breakdown(gang_id)
		gang.cash += flow["net"]


func _resolve_heat_consequences() -> void:
	for gang_id in GameState.gangs.keys():
		var gang: GangData = GameState.gangs[gang_id]
		if gang.is_eliminated:
			continue

		var heat_log := HeatSystem.resolve_turn(gang, GameState.rng)
		if gang.has_crews():
			## Crews lose people, not abstract muscle (HeatSystem skips them).
			var arrested := CrewSystem.heat_arrests(gang, GameState.rng)
			heat_log["attrition_lost"] = arrested.size()
			heat_log["arrested_ids"] = gang.in_custody.slice(gang.in_custody.size() - arrested.size())
			heat_log["arrested"] = arrested

		if heat_log["raided"]:
			heat_log["raided_lot"] = _apply_raid_business_loss(gang)
			_collapse_if_no_fronts(gang.gang_id)

		if heat_log["attrition_lost"] > 0 or heat_log["raided"] or heat_log["indicted"]:
			EventBus.heat_event.emit(gang_id, heat_log)


## Returns where: [block_id, slot], [] if there was nothing to raid.
func _apply_raid_business_loss(gang: GangData) -> Array:
	## Mid heat threshold: pick one of the gang's own businesses and raid it
	## (destroyed, same respawn-cooldown cycle as any other destruction).
	## The last front goes only when there is nothing else left to close: losing
	## it finishes the gang, and one unlucky raid shouldn't.
	var owned: Array = []
	var fronts: Array = []
	for block in GameState.grid.blocks.values():
		for biz in block.businesses:
			if biz.is_controlled_by(gang.gang_id):
				owned.append(biz)
				if biz.is_front():
					fronts.append(biz)
	if fronts.size() == 1 and owned.size() > 1:
		owned.erase(fronts[0])
	if owned.is_empty():
		return []
	var target: Business = owned[GameState.rng.randi_range(0, owned.size() - 1)]
	target.status = Business.Status.DESTROYED
	target.destroyed_on_turn = GameState.current_turn
	target.respawn_delay_turns = 3
	target.owner_gang_id = ""
	EventBus.turn_log.emit("%s's business was raided and shut down." % gang.display_name)
	for block: Block in GameState.grid.blocks.values():
		if block.businesses.has(target):
			return [block.block_id, block.businesses.find(target)]
	return []
