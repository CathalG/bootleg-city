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
var last_results: Array = []


func queue_order(order: Dictionary) -> bool:
	## Costs 1 action. Returns false when the player has none left.
	if not GameState.get_player().spend_action():
		return false
	pending_orders.append(order)
	return true


func cancel_order(index: int) -> void:
	if index < 0 or index >= pending_orders.size():
		return
	pending_orders.remove_at(index)
	GameState.get_player().actions_left += 1


## Every business an extort order on this block will go after: anything that
## is not already paying the gang (untouched, paying a rival, or holding out).
static func extort_targets(block: Block, gang_id: String) -> Array:
	var targets: Array = []
	if not TerritorySystem.can_operate_in(block, GameState.get_gang(gang_id), GameState.grid):
		return targets
	for b in block.businesses:
		if b.owner_gang_id == gang_id:
			continue
		if b.status == Business.Status.NEUTRAL or b.status == Business.Status.PAYING or b.status == Business.Status.RESISTING:
			targets.append(b)
	return targets


## Can this single slot be targeted by a soften ("soften") or siege ("siege") order?
static func target_valid(block: Block, slot: int, gang_id: String, kind: String) -> bool:
	if slot < 0 or slot >= block.businesses.size():
		return false
	var b: Business = block.businesses[slot]
	if b.owner_gang_id == gang_id:
		return false
	if kind == "siege":
		return b.status == Business.Status.FRONT
	if not TerritorySystem.can_operate_in(block, GameState.get_gang(gang_id), GameState.grid):
		return false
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
	ActionSystem.weekly_world()
	GameState.grid.tick_respawns(GameState.current_turn)

	for g in GameState.gangs.values():
		g.actions_left = g.max_actions()
		g.reputation = maxf(0.0, g.reputation - 0.01)

	GameState.current_turn += 1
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
	for biz in targets:
		var result := TerritorySystem.attempt_extort(biz, gang, block, GameState.rng)
		if result["success"]:
			won += 1
		elif result.get("reason", "") == "hostile":
			hostile += 1
		else:
			refused += 1
	var text := "extorted %d of %d businesses at %s" % [won, targets.size(), block.block_id]
	if hostile > 0:
		text += " (%d turned hostile)" % hostile
	if refused > 0:
		text += " (%d holdouts refused)" % refused
	_log_result(gang, text + ".", block.block_id, won > 0)


func _do_siege(gang: GangData, block: Block, biz: Business, committed: int) -> void:
	var result := TerritorySystem.attempt_siege(biz, gang, committed, GameState.grid, block, GameState.rng)
	if result["success"]:
		_log_result(gang, "took down a front at %s (%d strength committed)." % [block.block_id, committed], block.block_id, true)
		_collapse_if_no_fronts(result["defeated_gang_id"])
	else:
		_log_result(gang, "assault on the front at %s was repelled." % block.block_id, block.block_id, false)


func _collapse_if_no_fronts(gang_id: String) -> void:
	## A gang with no front left has no organisation to collect for: every
	## business paying it goes back to neutral. AI gangs in that state are
	## wiped out (they take no further turns).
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
	if not gang.is_player:
		gang.is_eliminated = true
	var subject := "You" if gang.is_player else gang.display_name
	last_results.append({"gang_id": gang_id, "text": "%s: lost the last front. %d businesses stopped paying and are up for grabs." % [subject, freed], "block_id": "", "ok": false})


func _resolve_player_orders() -> void:
	var player := GameState.get_player()
	for o in pending_orders:
		var block: Block = GameState.grid.blocks.get(o.get("block_id", ""))
		match o["type"]:
			"extort":
				_do_extort_block(player, block)
			"siege":
				var slot: int = o.get("slot", -1)
				if not target_valid(block, slot, player.gang_id, "siege"):
					_log_result(player, "the front you targeted at %s is gone." % block.block_id, block.block_id, false)
				else:
					_do_siege(player, block, block.businesses[slot], int(player.total_strength * 0.5))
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
				var res := ActionSystem.resolve(o, player, GameState.rng)
				_log_result(player, res["text"], res["block_id"], res["ok"])
				for g in GameState.gangs.values():
					if not g.is_player and not g.is_eliminated:
						_collapse_if_no_fronts(g.gang_id)
			"bribe":
				var res := HeatSystem.attempt_bribe(player)
				if res["success"]:
					_log_result(player, "paid off the police (heat down).", "", true)
				else:
					_log_result(player, "could not afford the bribe.", "", false)
	pending_orders.clear()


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

		if heat_log["raided"]:
			_apply_raid_business_loss(gang)
			_collapse_if_no_fronts(gang.gang_id)

		if heat_log["attrition_lost"] > 0 or heat_log["raided"] or heat_log["indicted"]:
			EventBus.heat_event.emit(gang_id, heat_log)


func _apply_raid_business_loss(gang: GangData) -> void:
	## Mid heat threshold: pick one of the gang's own businesses and raid it
	## (destroyed, same respawn-cooldown cycle as any other destruction).
	var owned: Array = []
	for block in GameState.grid.blocks.values():
		for biz in block.businesses:
			if biz.is_controlled_by(gang.gang_id):
				owned.append(biz)
	if owned.is_empty():
		return
	var target: Business = owned[GameState.rng.randi_range(0, owned.size() - 1)]
	target.status = Business.Status.DESTROYED
	target.destroyed_on_turn = GameState.current_turn
	target.respawn_delay_turns = 3
	target.owner_gang_id = ""
	EventBus.turn_log.emit("%s's business was raided and shut down." % gang.display_name)
