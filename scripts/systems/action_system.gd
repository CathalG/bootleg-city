extends RefCounted
class_name ActionSystem
## Checks and resolves the orders in ActionCatalog (order type "act").
## An order is a Dictionary:
##   {type: "act", action: id, block_id, slot (business orders), mode: "quiet"|"loud",
##    option (donation kind / bribe tier / racket id / "take"|"destroy"),
##    path: Array of block ids (patrol), cost: cash set aside when queued, crew_id}
## Everything resolves at End of Week (TurnManager), like every other order.


## The crew carrying out the order being resolved, and its captain's
## modifier for that order (CrewSystem.action_modifier, ~0.8-1.2).
static var _crew: Crew = null
static var _mod := 1.0
static var _mob := 0.0     ## the part of _mod that comes from sending extra people
static var _extra := 0     ## how many extra people


# ---------------------------------------------------------------- targeting

static func _grid() -> CityGrid:
	return GameState.grid


static func _turn() -> int:
	return GameState.current_turn


## Why `gang` can't aim `action` at this business ("" when it can).
## Distance never matters here: only extortion is held to the blocks a crew can
## reach (TurnManager.extort_valid).
## buying: an order to buy or take over this lot is already queued (so a
## racket can go in the same week).
static func business_problem(action: String, block: Block, slot: int, gang: GangData, buying := false) -> String:
	if block == null or slot < 0 or slot >= block.businesses.size():
		return "Pick a building."
	var b: Business = block.businesses[slot]
	if b.is_police():
		return "That's a police station."
	var mine := b.owner_gang_id == gang.gang_id and b.owner_gang_id != ""
	match action:
		"intimidate", "assault", "trash", "torch", "kill":
			if b.status == Business.Status.DESTROYED:
				return "Nothing left there."
			if b.is_front():
				return "A gang's front: Attack it instead." if not mine else "That's your own front."
			if mine:
				return "That business already pays you."
		"raid":
			if b.status == Business.Status.DESTROYED:
				return "Nothing worth robbing."
			if b.is_front():
				return "A gang's front: Attack it instead." if not mine else "That's your own front."
		"attack":
			if not b.is_front() or mine:
				return "Attack hits a rival gang's front."
		"takeover":
			if b.status == Business.Status.DESTROYED:
				return "Nothing left to take: buy the lot and rebuild."
			if mine and b.is_front():
				return "Already your front."
		"scout":
			if mine:
				return "You already know your own business."
			if b.status == Business.Status.DESTROYED:
				return "Nothing to watch."
			if b.is_scouted_by(gang.gang_id, _turn() + 1):
				return "Your report on it is still fresh."
		"open_business":
			if mine and b.is_front():
				return "Already your front."
			if b.econ_type == Business.EconType.OFFICE:
				return "That's a gang's office."
			if b.is_front():
				return "A rival front: Attack it first."
			if b.status == Business.Status.PAYING and not mine:
				return "It pays a rival: take it first."
			if b.status == Business.Status.RESISTING:
				return "The owner won't sell while holding out."
		"fortify":
			if not mine:
				return "Fortify one of your own businesses (a front or one that pays you)."
			if b.status == Business.Status.DESTROYED:
				return "Nothing left to fortify."
		"upgrade":
			if not (mine and b.is_front()):
				return "Upgrade one of your fronts (buy the business first)."
			if b.racket_id != "":
				return RacketGoals.problem(b)
			if b.is_residence():
				return "A home has no trade to improve."
			if b.upgrades.size() >= ActionCatalog.UPGRADE_MAX:
				return "Already fully fitted out."
		"open_racket":
			if not (mine and b.is_front()) and not buying:
				return "Rackets hide inside one of your fronts (your office counts): buy or take over a building first, then open the racket in it."
			if b.racket_id != "":
				return "Already runs a %s." % RacketDefs.racket_name(b.racket_id).to_lower()
			if RacketDefs.fitting(b.econ_type).is_empty():
				return "No racket fits a %s." % BusinessDefs.display_name(b.econ_type).to_lower()
		_:
			return "Not a business order."
	return ""


## Why a block order can't be aimed here ("" when it can).
static func block_problem(action: String, block: Block) -> String:
	if block == null:
		return "Pick a block."
	match action:
		"donate", "bribe", "patrol":
			return ""
	return "Not a block order."


## Can `block` extend a patrol path?
static func path_problem(path: Array, block: Block) -> String:
	var why := block_problem("patrol", block)
	if why != "":
		return why
	if path.has(block.block_id):
		return "Already on the route."
	if path.size() >= ActionCatalog.PATROL_MAX:
		return "A patrol covers at most %d blocks." % ActionCatalog.PATROL_MAX
	if not path.is_empty():
		var last: Block = _grid().blocks.get(path[path.size() - 1])
		if absi(last.grid_x - block.grid_x) + absi(last.grid_y - block.grid_y) != 1:
			return "The next block must touch the last one."
	return ""


# ---------------------------------------------------------------- prices and options

## Price of the next upgrade on a front: a couple of weeks' takings, more
## for each upgrade it already has. With a racket in the back, the racket is
## what gets upgraded: its opening price, then twice that.
static func upgrade_price(b: Business) -> int:
	if b.racket_id != "":
		return int(RacketDefs.get_def(b.racket_id).get("cost", 0)) * b.racket_level
	return maxi(ActionCatalog.UPGRADE_MIN_PRICE, b.gross_income * 2) * (b.upgrades.size() + 1)


static func open_business_price(block: Block, b: Business, gang: GangData) -> int:
	var price: int
	if b.status == Business.Status.DESTROYED:
		price = ActionCatalog.REBUILD_COST
	else:
		price = b.gross_income * ActionCatalog.OPEN_BUSINESS_PRICE_WEEKS
		if b.status == Business.Status.PAYING and b.owner_gang_id == gang.gang_id:
			price = int(price * 0.6)   ## he already pays you; he sells cheap
	if not TerritorySystem.can_operate_in(block, gang, _grid()):
		price = int(price * ActionCatalog.OPEN_OUTSIDE_MARKUP)
	return price


## Sub-choices for an order, shown in a pop-up after the target click:
## Array of {id, label, cost, disabled, tip}. Empty: no choice needed.
static func options_for(action: String, block: Block, slot: int, gang: GangData) -> Array:
	var out: Array = []
	match action:
		"donate":
			for id in ActionCatalog.DONATIONS:
				var d: Dictionary = ActionCatalog.DONATIONS[id]
				out.append({"id": id, "label": "%s  (%s)" % [d["name"], HudStyle.money(d["cost"])], "cost": d["cost"], "disabled": false, "tip": d["tip"]})
		"bribe":
			var tier: int = gang.bribe_tiers.get(block.block_id, 0)
			for id in ActionCatalog.BRIBES:
				var d: Dictionary = ActionCatalog.BRIBES[id]
				if id == "stop" and tier == 0:
					continue
				var price := ""
				if d["cost"] > 0:
					price = HudStyle.money(d["cost"])
				if d["weekly"] > 0:
					price += ("" if price == "" else " + ") + "%s/wk" % HudStyle.money(d["weekly"])
				var disabled: bool = d.get("locked", false) or (d["tier"] > 0 and d["tier"] == tier)
				if d.get("locked", false) and gang.popularity >= 0.6:
					disabled = true   ## not built yet either way
				out.append({"id": id, "label": d["name"] + ("  (%s)" % price if price != "" else ""), "cost": d["cost"], "disabled": disabled,
					"tip": d["tip"] + ("  (already paying)" if d["tier"] > 0 and d["tier"] == tier else "")})
		"attack":
			out.append({"id": "take", "label": "Take it over", "cost": 0, "disabled": false, "tip": "Win and it becomes your front, racket and all."})
			out.append({"id": "destroy", "label": "Destroy it", "cost": 0, "disabled": false, "tip": "Win and burn it to the ground."})
		"open_racket":
			var b: Business = block.businesses[slot]
			for id in RacketDefs.fitting(b.econ_type):
				var r := RacketDefs.get_def(id)
				var why := RacketDefs.opening_problem(id, gang.gang_id, _grid())
				out.append({"id": id, "label": "%s  (%s, ~%s/wk)" % [r["name"], HudStyle.money(r["cost"]), HudStyle.money(RacketDefs.opening_income(id, gang.gang_id, _grid()))] + (", needs a %s" % BusinessDefs.display_name(r["needs"]).to_lower() if why != "" else ""), "cost": r["cost"], "disabled": why != "",
					"tip": "%s\n%s. +%.1f heat a week.%s" % [r["blurb"], r["category"], r["heat"], "\n" + why if why != "" else ""]})
	return out


## Cash an order sets aside when queued (so you can't spend it twice).
static func order_cost(order: Dictionary, gang: GangData) -> int:  ## cash, not actions (order["cost"] is the crew action cost)
	if order.get("type", "") == "bribe":
		return ActionDefs.BRIBE_COST
	if order.get("type", "") != "act":
		return 0
	var opt: String = order.get("option", "")
	match order.get("action", ""):
		"donate":
			return ActionCatalog.DONATIONS.get(opt, {}).get("cost", 0)
		"bribe":
			return ActionCatalog.BRIBES.get(opt, {}).get("cost", 0)
		"open_racket":
			return RacketDefs.get_def(opt).get("cost", 0)
		"open_business", "upgrade":
			return order.get("price", 0)
	return 0


static func pending_cash(orders: Array, gang: GangData) -> int:
	var total := 0
	for o in orders:
		total += order_cost(o, gang)
	return total


## Police heat an order will add when it resolves (below zero for a bribe or a
## kind headline), after the same dampeners HeatSystem.add_heat applies.
static func order_heat(order: Dictionary, gang: GangData) -> float:
	var action: String = order.get("action", "")
	if order.get("type", "") != "act":
		return 0.0
	var mode: String = order.get("mode", "loud")
	match action:
		"donate":
			return ActionCatalog.DONATIONS.get(order.get("option", ""), {}).get("heat", 0.0) + (-2.0 if mode == "quiet" else 0.0)
		"bribe":
			return ActionCatalog.BRIBES.get(order.get("option", ""), {}).get("heat", 0.0)
	var block: Block = _grid().blocks.get(order.get("block_id", ""))
	var slot: int = order.get("slot", -1)
	if action == "takeover" and block != null and slot >= 0:
		action = takeover_kind(block.businesses[slot])
	var heat := ActionCatalog.heat_for(action, mode) * gang.heat_slow
	if action == "patrol" and mode == "quiet":
		return 0.0
	if block == null:
		return heat
	if slot >= 0 and slot < block.businesses.size() and block.businesses[slot].is_controlled_by(gang.gang_id):
		heat *= ActionDefs.HOME_TERRITORY_HEAT_DAMPENER
	if gang.payroll_block_ids.has(block.block_id):
		heat *= ActionDefs.PAYROLL_BLOCK_HEAT_DAMPENER * extra_dampener(gang, block)
	return heat


## Heat the whole plan adds, never taking the meter below zero.
static func pending_heat(orders: Array, gang: GangData) -> float:
	var total := 0.0
	for o in orders:
		total += order_heat(o, gang)
	return maxf(total, -gang.heat)


# ---------------------------------------------------------------- weekly

## Extra weekly police money beyond the flat payroll in GangData.upkeep_cost.
static func weekly_costs(gang: GangData) -> int:
	var extra := 0
	for bid in gang.bribe_tiers:
		var tier: int = gang.bribe_tiers[bid]
		for id in ActionCatalog.BRIBES:
			var d: Dictionary = ActionCatalog.BRIBES[id]
			if d["tier"] == tier and tier > 0:
				extra += maxi(0, d["weekly"] - 40)   ## 40 already in upkeep_cost via payroll_block_ids
	return extra


## Heat multiplier from bribed cops on this block (on top of HeatSystem's payroll halving).
static func extra_dampener(gang: GangData, block: Block) -> float:
	if block == null:
		return 1.0
	if gang.bribe_tiers.get(block.block_id, 0) >= 2:
		return ActionCatalog.BRIBE_DAMPENER[2] / ActionCatalog.BRIBE_DAMPENER[1]
	return 1.0


## Guard strength (0-1) a gang has on a block right now.
static func guard_for(block: Block, gang_id: String) -> float:
	if block == null or gang_id == "":
		return 0.0
	var g := 0.0
	var entry: Dictionary = block.guards.get(gang_id, {})
	if not entry.is_empty() and entry.get("until", -1) >= _turn():
		g = entry.get("guard", 0.0)
	var gang: GangData = GameState.get_gang(gang_id)
	if gang != null and gang.bribe_tiers.get(block.block_id, 0) >= 2:
		g = maxf(g, ActionCatalog.DIRTY_COP_GUARD)
	return g


## Heat a gang's rackets will add this week, dampened as HeatSystem.add_heat does.
static func weekly_heat(gang: GangData) -> float:
	var total := 0.0
	for block: Block in _grid().blocks.values():
		for b in block.businesses:
			if b.racket_id != "" and b.is_controlled_by(gang.gang_id):
				var h: float = RacketDefs.get_def(b.racket_id).get("heat", 0.0) * ActionDefs.HOME_TERRITORY_HEAT_DAMPENER * gang.heat_slow
				if gang.payroll_block_ids.has(block.block_id):
					h *= ActionDefs.PAYROLL_BLOCK_HEAT_DAMPENER * extra_dampener(gang, block)
				total += h
	return total


## Rackets add heat every week they run, and get closer to an upgrade.
static func weekly_for_gang(gang: GangData) -> void:
	for block: Block in _grid().blocks.values():
		for b in block.businesses:
			if b.racket_id != "" and b.is_controlled_by(gang.gang_id):
				HeatSystem.add_heat(gang, RacketDefs.get_def(b.racket_id).get("heat", 0.0), b, block)
				RacketGoals.week_done(b, block, _grid())


## Once a week for the whole city: fear and goodwill fade, guards stand down.
static func weekly_world() -> void:
	for block: Block in _grid().blocks.values():
		for d in [block.fear, block.goodwill]:
			for k in d.keys():
				d[k] = d[k] * ActionCatalog.LOCAL_DECAY
				if d[k] < 0.01:
					d.erase(k)
		for k in block.guards.keys():
			if block.guards[k].get("until", -1) < _turn():
				block.guards.erase(k)


# ---------------------------------------------------------------- resolve

## outcome: how it went, in one word (a LineDefs.OUTCOMES key), for the people
## who speak about it.
static func _r(ok: bool, text: String, block_id: String, outcome := "") -> Dictionary:
	return {"ok": ok, "text": text, "block_id": block_id, "outcome": outcome if outcome != "" else ("done" if ok else "failed")}


static func _label(b: Business) -> String:
	if b.is_residence():
		var pop = GameState.get("population")
		if pop != null:
			return str(pop.home_kind_by_business.get(b.business_id, "residence")).to_lower()
	return BusinessDefs.display_name(b.econ_type).to_lower()


static func _owner(b: Business) -> Person:
	var pop = GameState.get("population")
	if pop == null:
		return null
	return pop.owner_of(b.business_id)


static func _soften(b: Business, amount: float) -> void:
	if b.status == Business.Status.DESTROYED or b.is_front():
		return
	b.resistance = maxf(0.0, b.resistance - amount)
	give_in_if_broken(b)


## A holdout whose resistance is down to nothing gives in: it starts paying
## the gang it was holding out against, with no need to extort it again.
## Returns true if it did.
static func give_in_if_broken(b: Business) -> bool:
	if b.status != Business.Status.RESISTING or b.resistance > 0.001 or b.resisting_against_gang_id == "":
		return false
	b.status = Business.Status.PAYING
	b.owner_gang_id = b.resisting_against_gang_id
	b.resisting_against_gang_id = ""
	b.backed_by_gang_id = ""
	return true


## Text for a result line: resistance left, or that the holdout gave in.
static func _resist_note(b: Business, gang: GangData) -> String:
	if b.status == Business.Status.PAYING and b.owner_gang_id == gang.gang_id and b.resistance <= 0.001:
		return "They've given in and started paying"
	return "Resistance now %d%%" % int(round(b.resistance * 100))


## Violence costs heat and popularity, adds fear (reputation), and when loud
## spreads softening and fear to the rest of the block and the blocks around.
static func _violence(gang: GangData, action: String, mode: String, block: Block, target: Business) -> void:
	var m: Dictionary = ActionCatalog.MODES[mode]
	var heat := ActionCatalog.heat_for(action, mode) * extra_dampener(gang, block)
	HeatSystem.add_heat(gang, heat, target, block)
	gang.reputation = minf(1.0, gang.reputation + heat * 0.003)
	gang.popularity = maxf(0.0, gang.popularity - heat * 0.002 * m["spread"])
	var soften: float = ActionCatalog.get_def(action).get("soften", 0.0) * m["soften"]
	if m["spread"] <= 0.0 or soften <= 0.0:
		return
	var g := gang.gang_id
	for b in block.businesses:
		if b != target and b.owner_gang_id != g:
			_soften(b, soften * ActionCatalog.SPREAD_BLOCK)
	block.fear[g] = minf(1.0, block.fear.get(g, 0.0) + soften * 0.5)
	for adj: Block in _grid().get_adjacent_blocks(block.grid_x, block.grid_y):
		for b in adj.businesses:
			if b.owner_gang_id != g:
				_soften(b, soften * ActionCatalog.SPREAD_ADJACENT)
		adj.fear[g] = minf(1.0, adj.fear.get(g, 0.0) + soften * 0.2)


static func _soften_amount(action: String, mode: String, b: Business, gang: GangData) -> float:
	var s: float = ActionCatalog.get_def(action).get("soften", 0.0) * ActionCatalog.MODES[mode]["soften"]
	if b.is_scouted_by(gang.gang_id, _turn()):
		s *= ActionCatalog.SCOUT_SOFTEN_BONUS
	return s * _mod


## Men lost on a job: hired thugs go first; without crews, abstract muscle.
static func _lose_men(gang: GangData, n: int) -> String:
	if n <= 0:
		return ""
	if _crew != null:
		var lost := mini(n, _crew.thugs)
		_crew.thugs -= lost
		if lost > 0:
			return "%d thug%s lost" % [lost, "" if lost == 1 else "s"]
		return "your men got away hurt"
	gang.total_strength = maxi(0, gang.total_strength - n)
	return "%d muscle lost" % n


## Who carries the order out, and how much better or worse than plain men they are.
static func _brief(order: Dictionary, gang: GangData) -> void:
	var action: String = order.get("action", "")
	_crew = TurnManager.order_crew(gang, order) if gang.has_crews() else null
	_mod = CrewSystem.action_modifier(_crew, action) if _crew != null else 1.0
	_extra = 0
	_mob = 0.0
	if _crew != null:
		_extra = CrewSystem.extra_people(order)
		_mob = CrewSystem.mob_bonus(order)
		_mod += CrewSystem.assignee_bonus(_crew, action, order.get("gangster_id", -1)) + _mob


## Chance an order comes off, 0 to 1, for the order dialogue. -1 when nothing is
## left to chance.
static func odds(order: Dictionary, gang: GangData) -> float:
	if order.has("targets"):
		var bonus := TurnManager.extort_order_bonus(TurnManager.order_crew(gang, order), order)
		var total := 0.0
		for t in order["targets"]:
			var on: Block = _grid().blocks[t["block_id"]]
			total += TerritorySystem.extort_chance(on.businesses[t["slot"]], gang, on, bonus)
		return total / maxi(1, order["targets"].size())
	if not order.has("slot"):
		return -1.0
	_brief(order, gang)
	var block: Block = _grid().blocks[order["block_id"]]
	var b: Business = block.businesses[order["slot"]]
	var mode: String = order.get("mode", "loud")
	match order.get("action", ""):
		"torch": return clampf(_torch_chance(gang, b), 0.0, 1.0)
		"kill": return _kill_chance(gang, mode, b)
		"raid": return _raid_chance(gang, b)
		"attack":
			return TerritorySystem.siege_chance(_attack_commit(gang, mode, b), TerritorySystem.siege_defense(b, _grid(), block))
		"takeover":
			if takeover_kind(b) == "attack":
				return TerritorySystem.siege_chance(_attack_commit(gang, mode, b), TerritorySystem.siege_defense(b, _grid(), block))
			var guarded := b.status == Business.Status.PAYING and b.owner_gang_id != gang.gang_id
			return takeover_chance(b, gang, _mod) * (1.0 - (guard_for(block, b.owner_gang_id) if guarded else 0.0))
	return -1.0


## What an order will do, in a few words, when it isn't a matter of odds ("" when it is).
static func effect_line(order: Dictionary, gang: GangData) -> String:
	_brief(order, gang)
	var mode: String = order.get("mode", "loud")
	var action: String = order.get("action", "")
	match action:
		"intimidate", "assault", "trash":
			var b: Business = _grid().blocks[order["block_id"]].businesses[order["slot"]]
			return "Resistance %d%% down to %d%%" % [int(round(b.resistance * 100)), int(round(maxf(0.0, b.resistance - _soften_amount(action, mode, b, gang)) * 100))]
		"scout": return "Report good for %d weeks" % _scout_weeks()
		"fortify": return "Sees off %d%% of trouble" % int(round(_fortify_guard(mode) * 100))
		"patrol": return "Sees off %d%% of trouble" % int(round(_patrol_guard() * 100))
	return ""


## By day, neighbours see a shop pay up and lose a little nerve.
static func seen_paying(block: Block, gang: GangData) -> void:
	for b in block.businesses:
		if b.owner_gang_id != gang.gang_id:
			_soften(b, ActionCatalog.EXTORT_DAY_SOFTEN)


static func resolve(order: Dictionary, gang: GangData, rng: RandomNumberGenerator) -> Dictionary:
	var action: String = order.get("action", "")
	var mode: String = order.get("mode", "loud")
	if not ActionCatalog.MODES.has(mode) or not ActionCatalog.uses_mode(action):
		mode = "loud"
	var bid: String = order.get("block_id", "")
	var block: Block = _grid().blocks.get(bid)
	var target: String = ActionCatalog.get_def(action).get("target", "")
	_brief(order, gang)

	if target == "business":
		var slot: int = order.get("slot", -1)
		var why := business_problem(action, block, slot, gang)
		if action == "scout" and why == "Your report on it is still fresh.":
			why = ""
		if why != "":
			return _r(false, "%s at %s called off: %s" % [ActionCatalog.action_name(action), bid, why.to_lower()], bid, "called_off")
		var b: Business = block.businesses[slot]
		match action:
			"intimidate": return _intimidate(gang, mode, block, b)
			"assault": return _assault(gang, mode, block, b)
			"trash": return _trash(gang, mode, block, b)
			"torch": return _torch(gang, mode, block, b, rng)
			"kill": return _kill(gang, mode, block, b, rng)
			"raid": return _raid(gang, mode, block, b, rng)
			"attack": return _attack(gang, mode, block, b, order.get("option", "take"), rng)
			"takeover": return _takeover(gang, mode, block, b, rng)
			"scout": return _scout(gang, mode, block, b)
			"open_business": return _open_business(gang, block, b, order.get("price", 0))
			"open_racket": return _open_racket(gang, block, b, order.get("option", ""))
			"fortify": return _fortify(gang, mode, block, b)
			"upgrade": return _upgrade(gang, block, b, order.get("price", 0))
	elif action == "patrol":
		return _patrol(gang, mode, order.get("path", []))
	else:
		var why := block_problem(action, block)
		if why != "":
			return _r(false, "%s at %s called off: %s" % [ActionCatalog.action_name(action), bid, why.to_lower()], bid, "called_off")
		match action:
			"donate": return _donate(gang, mode, block, order.get("option", ""))
			"bribe": return _bribe(gang, block, order.get("option", ""))
	return _r(false, "didn't understand an order (%s)." % action, bid)


static func _intimidate(gang: GangData, mode: String, block: Block, b: Business) -> Dictionary:
	_soften(b, _soften_amount("intimidate", mode, b, gang))
	_violence(gang, "intimidate", mode, block, b)
	var who := _owner(b)
	var name := who.full_name() if who != null else "the owner"
	return _r(true, "leaned on %s at the %s on %s%s. %s." % [name, _label(b), block.block_id,
		", where the whole street could see" if mode == "loud" else " with a quiet word at closing", _resist_note(b, gang)], block.block_id)


static func _assault(gang: GangData, mode: String, block: Block, b: Business) -> Dictionary:
	_soften(b, _soften_amount("assault", mode, b, gang))
	_violence(gang, "assault", mode, block, b)
	var who := _owner(b)
	var name := who.full_name() if who != null else "the owner"
	return _r(true, "beat up %s at the %s on %s%s. %s." % [name, _label(b), block.block_id,
		" in broad daylight" if mode == "loud" else " after closing", _resist_note(b, gang)], block.block_id)


static func _trash(gang: GangData, mode: String, block: Block, b: Business) -> Dictionary:
	_soften(b, _soften_amount("trash", mode, b, gang))
	b.damaged_until = _turn() + ActionCatalog.TRASH_WEEKS
	_violence(gang, "trash", mode, block, b)
	return _r(true, "trashed the %s at %s: takings halved for %d weeks. %s." % [_label(b), block.block_id, ActionCatalog.TRASH_WEEKS, _resist_note(b, gang)], block.block_id)


static func _torch_chance(gang: GangData, b: Business) -> float:
	return (0.85 + (0.1 if b.is_scouted_by(gang.gang_id, _turn()) else 0.0)) * _mod


static func _torch(gang: GangData, mode: String, block: Block, b: Business, rng: RandomNumberGenerator) -> Dictionary:
	var chance := _torch_chance(gang, b)
	_violence(gang, "torch", mode, block, b)
	if rng.randf() > chance:
		_soften(b, _soften_amount("torch", mode, b, gang) * 0.5)
		b.damaged_until = _turn() + ActionCatalog.TRASH_WEEKS
		return _r(false, "the fire at the %s on %s was put out in time. Badly damaged, still standing." % [_label(b), block.block_id], block.block_id)
	var label := _label(b)
	b.status = Business.Status.DESTROYED
	b.destroyed_on_turn = _turn()
	b.respawn_delay_turns = ActionCatalog.TORCH_RESPAWN
	b.soft_respawn = true
	b.owner_gang_id = ""
	b.resisting_against_gang_id = ""
	b.backed_by_gang_id = ""
	b.racket_id = ""
	return _r(true, "torched the %s at %s. A new tenant, already scared, moves in after %d weeks." % [label, block.block_id, ActionCatalog.TORCH_RESPAWN], block.block_id)


static func _kill_chance(gang: GangData, mode: String, b: Business) -> float:
	var who := _owner(b)
	var tough := who.toughness() if who != null else 0.5
	var chance := 0.65 - tough * 0.25 + (0.2 if b.is_scouted_by(gang.gang_id, _turn()) else 0.0)
	if mode == "quiet":
		chance += 0.05   ## caught alone on the way home
	return clampf(chance * _mod, 0.1, 0.95)


static func _kill(gang: GangData, mode: String, block: Block, b: Business, rng: RandomNumberGenerator) -> Dictionary:
	var who := _owner(b)
	var chance := _kill_chance(gang, mode, b)
	_violence(gang, "kill", mode, block, b)
	var name := who.full_name() if who != null else "the owner"
	if rng.randf() > chance:
		b.resistance = minf(1.0, b.resistance + 0.1)
		HeatSystem.add_heat(gang, 4.0, b, block)
		return _r(false, "the hit on %s (%s, %s) failed. Scared but angry, and talking to the cops." % [name, _label(b), block.block_id], block.block_id, "failed")
	var heir := _succeed(b, who)
	b.resistance = rng.randf_range(0.03, 0.15)
	return _r(true, "killed %s, owner of the %s at %s. %s takes over, terrified." % [name, _label(b), block.block_id, heir], block.block_id)


## The owner is dead: mark them and hand the business to a grown relative or
## the longest-serving staff member. Returns the heir's name.
static func _succeed(b: Business, who: Person) -> String:
	var pop = GameState.get("population")
	if pop == null or who == null:
		return "A new owner"
	who.deceased = true
	who.owned_business_ids.erase(b.business_id)
	who.is_business_owner = not who.owned_business_ids.is_empty()
	var heir_id := -1
	var rel: Dictionary = pop.relatives_of(who.id)
	var candidates: Array = []
	if rel.get("spouse", -1) >= 0:
		candidates.append(rel["spouse"])
	candidates.append_array(rel.get("children", []))
	candidates.append_array(rel.get("siblings", []))
	candidates.append_array(pop.staff_of(b.business_id))
	for c in candidates:
		var p: Person = pop.get_person(c)
		if p != null and p.is_adult() and not p.deceased:
			heir_id = c
			break
	if heir_id < 0:
		pop.owner_by_business.erase(b.business_id)
		return "A stranger"
	var heir: Person = pop.get_person(heir_id)
	pop.owner_by_business[b.business_id] = heir_id
	heir.is_business_owner = true
	if not heir.owned_business_ids.has(b.business_id):
		heir.owned_business_ids.append(b.business_id)
	return heir.full_name()


static func _raid_chance(gang: GangData, b: Business) -> float:
	if b.owner_gang_id == gang.gang_id:
		return 0.95
	return clampf((0.75 + (0.15 if b.is_scouted_by(gang.gang_id, _turn()) else 0.0) - b.resistance * 0.3) * _mod, 0.1, 0.95)


static func _raid(gang: GangData, mode: String, block: Block, b: Business, rng: RandomNumberGenerator) -> Dictionary:
	var own := b.owner_gang_id == gang.gang_id
	var chance := _raid_chance(gang, b)
	_violence(gang, "raid", mode, block, b)
	if rng.randf() > chance:
		return _botched_raid(gang, mode, block, b, rng)
	var take := b.gross_income * rng.randf_range(0.8, 1.6) * (0.6 if mode == "quiet" else 1.0)
	if RacketDefs.runs_racket_with_synergy(gang.gang_id, _grid(), "raids"):
		take *= 1.2
	gang.cash += int(round(take))
	if own:
		if rng.randf() < 0.35:
			b.status = Business.Status.RESISTING
			b.resisting_against_gang_id = gang.gang_id
			return _r(false, "robbed your own %s at %s for %s. They've stopped paying: you'll have to win them back." % [_label(b), block.block_id, HudStyle.money(int(take))], block.block_id, "own_lost")
		b.resistance = maxf(0.0, b.resistance - 0.1)
		return _r(true, "robbed your own %s at %s for %s. They got the message and keep paying." % [_label(b), block.block_id, HudStyle.money(int(take))], block.block_id, "own_kept")
	_soften(b, _soften_amount("raid", mode, b, gang))
	return _r(true, "raided the %s at %s for %s." % [_label(b), block.block_id, HudStyle.money(int(take))], block.block_id)


## What stopped a raid that failed, as relative weights by outcome. It decides
## only how the raid went wrong, never how likely that is.
static func raid_trouble(gang: GangData, mode: String, block: Block, b: Business) -> Dictionary:
	var hold := hold_on(block, gang)
	var who := _owner(b)
	var police := ActionCatalog.RAID_POLICE * (1.0 - hold) * (1.0 if mode == "loud" else ActionCatalog.RAID_POLICE_NIGHT)
	if gang.payroll_block_ids.has(block.block_id):
		police = 0.0       ## the beat cops are paid to be elsewhere
	var rival := b.owner_gang_id != "" and b.owner_gang_id != gang.gang_id
	return {
		"failed": ActionCatalog.RAID_SHOTGUN * (0.5 + (who.toughness() if who != null else 0.5)),
		"police": police,
		"rivals": ActionCatalog.RAID_RIVALS * (1.0 + guard_for(block, b.owner_gang_id)) if rival else 0.0,
		"neighbours": ActionCatalog.RAID_NEIGHBOURS * (1.0 - hold),
		"empty": ActionCatalog.RAID_EMPTY,
	}


## How far a block is yours, 0 to 1: the share of it you hold (half is as good
## as all of it), plus how much the people there fear or like you.
static func hold_on(block: Block, gang: GangData) -> float:
	var g := gang.gang_id
	var held := block.businesses.filter(func(b): return b.is_controlled_by(g)).size()
	return clampf(2.0 * held / maxi(1, block.businesses.size()) + maxf(block.fear.get(g, 0.0), block.goodwill.get(g, 0.0)), 0.0, 1.0)


static func _botched_raid(gang: GangData, mode: String, block: Block, b: Business, rng: RandomNumberGenerator) -> Dictionary:
	var trouble := raid_trouble(gang, mode, block, b)
	var outcome: String = trouble.keys()[rng.rand_weighted(PackedFloat32Array(trouble.values()))]
	var what := ""
	match outcome:
		"failed":
			what = "the owner had a shotgun (%s)" % _lose_men(gang, 1)
		"police":
			HeatSystem.add_heat(gang, ActionCatalog.RAID_POLICE_HEAT, b, block)
			var caught := _crew == null or _crew.thugs > 0
			what = "the police turned up (%s, and more heat)" % (_lose_men(gang, 1) if caught else "nobody was caught")
		"rivals":
			var rival: GangData = GameState.get_gang(b.owner_gang_id)
			what = "%s had men inside (%s)" % [rival.display_name if rival != null else "a rival", _lose_men(gang, 1)]
		"neighbours":
			b.resistance = minf(1.0, b.resistance + ActionCatalog.RAID_NEIGHBOURS_NERVE)
			what = "the neighbours came running and your men had to leave. The owner is bolder for it"
		"empty":
			what = "there was nothing in the till. The takings had already gone to the bank"
	return _r(false, "the raid on the %s at %s went wrong: %s." % [_label(b), block.block_id, what], block.block_id, outcome)


static func _attack_commit(gang: GangData, mode: String, b: Business) -> int:
	var base: float = CrewSystem.strength(_crew) if _crew != null else gang.total_strength * ActionCatalog.ATTACK_COMMIT
	var commit := int(base * _mod * (1.2 if b.is_scouted_by(gang.gang_id, _turn()) else 1.0))
	return int(commit * 1.1) if mode == "quiet" else commit   ## fewer of them awake at night


static func _attack(gang: GangData, mode: String, block: Block, b: Business, option: String, rng: RandomNumberGenerator) -> Dictionary:
	var commit := _attack_commit(gang, mode, b)
	var rival_id := b.owner_gang_id
	var rival: GangData = GameState.get_gang(rival_id)
	var was_office := b.econ_type == Business.EconType.OFFICE
	var racket := b.racket_id
	_violence(gang, "attack", mode, block, b)
	var res := TerritorySystem.attempt_siege(b, gang, commit, _grid(), block, rng)
	var rival_name := rival.display_name if rival != null else "the rivals"
	if not res.get("success", false):
		return _r(false, "the attack on %s's %s at %s was beaten back (%s)." % [rival_name, _label(b), block.block_id, _lose_men(gang, maxi(1, int(commit * 0.2)))], block.block_id)
	_lose_men(gang, int(commit * 0.1))
	var text := ""
	if option == "take":
		b.status = Business.Status.FRONT
		b.owner_gang_id = gang.gang_id
		b.garrison_strength = maxi(2, int(commit / 3.0))
		b.racket_id = racket
		RacketGoals.start(b, true)
		b.racket_seen_on = _turn()
		b.racket_growth = 0.0
		b.destroyed_on_turn = -1
		text = "took %s's %s at %s%s." % [rival_name, _label(b), block.block_id, (" with its %s" % RacketDefs.racket_name(racket).to_lower()) if racket != "" else ""]
	else:
		b.racket_id = ""
		b.respawn_delay_turns = 3
		b.destroyed_on_turn = _turn()
		text = "destroyed %s's %s at %s." % [rival_name, _label(b), block.block_id]
	if was_office and rival != null:
		eliminate(rival_id)
		text += " Their headquarters is gone: %s is finished." % rival_name
	return _r(true, text, block.block_id, "took" if option == "take" else "destroyed")


## What a takeover of this building comes down to, as the action whose heat and
## fear it causes: a fight with a rival's men, a word with an owner who is
## already broken, or throwing him out.
static func takeover_kind(b: Business) -> String:
	if b.is_front():
		return "attack"
	return "intimidate" if b.resistance <= ActionCatalog.TAKEOVER_SIGNS_AT else "takeover"


## Chance (0-1) of taking a building that isn't a rival's front.
## crew_mod: the crew's modifier for the job, 1.0 for an average one.
static func takeover_chance(b: Business, gang: GangData, crew_mod := 1.0) -> float:
	if takeover_kind(b) == "intimidate":
		return ActionCatalog.TAKEOVER_SIGN_CHANCE
	var chance := ActionCatalog.TAKEOVER_BASE - b.resistance * ActionCatalog.TAKEOVER_RESISTANCE
	if b.is_scouted_by(gang.gang_id, _turn()):
		chance += ActionCatalog.TAKEOVER_SCOUTED
	if b.status == Business.Status.PAYING and b.owner_gang_id == gang.gang_id:
		chance += ActionCatalog.TAKEOVER_PAYS_YOU
	return clampf(chance * crew_mod, 0.1, 0.95)


static func _takeover(gang: GangData, mode: String, block: Block, b: Business, rng: RandomNumberGenerator) -> Dictionary:
	var kind := takeover_kind(b)
	if kind == "attack":
		var res := _attack(gang, mode, block, b, "take", rng)
		res["action"] = "attack"       ## told, printed and remembered as the gunfight it was
		return res
	var chance := takeover_chance(b, gang, _mod)
	var label := _label(b)
	var who := _owner(b)
	var name := who.full_name() if who != null else "the owner"
	## A rival's men on the door see you off before the owner has a say.
	var guarded := b.status == Business.Status.PAYING and b.owner_gang_id != gang.gang_id \
			and rng.randf() < guard_for(block, b.owner_gang_id)
	_violence(gang, kind, mode, block, b)
	if guarded or rng.randf() > chance:
		_soften(b, _soften_amount("takeover", mode, b, gang) * 0.5)
		if b.status == Business.Status.NEUTRAL:
			b.status = Business.Status.RESISTING
			b.resisting_against_gang_id = gang.gang_id
		return _r(false, "couldn't take the %s at %s: %s (%s)." % [label, block.block_id,
			"a rival's men were on the door" if guarded else "%s fought back" % name, _lose_men(gang, 1)], block.block_id)
	b.status = Business.Status.FRONT
	b.owner_gang_id = gang.gang_id
	b.garrison_strength = ActionCatalog.OPEN_GARRISON
	b.resistance = 0.0
	b.resisting_against_gang_id = ""
	b.backed_by_gang_id = ""
	if kind == "intimidate":
		return _r(true, "scared %s into signing over the %s at %s. It's your front now." % [name, label, block.block_id], block.block_id, "signed")
	return _r(true, "threw %s out of the %s at %s. It's your front now." % [name, label, block.block_id], block.block_id, "took")


## A gang lost its headquarters: everything it held is free for the taking.
static func eliminate(gang_id: String) -> void:
	var gang: GangData = GameState.get_gang(gang_id)
	if gang == null:
		return
	for block: Block in _grid().blocks.values():
		for b in block.businesses:
			if b.owner_gang_id == gang_id and (b.status == Business.Status.PAYING or b.status == Business.Status.FRONT):
				b.status = Business.Status.NEUTRAL
				b.owner_gang_id = ""
				b.garrison_strength = 0
				b.racket_id = ""
			if b.backed_by_gang_id == gang_id:
				b.backed_by_gang_id = ""
			if b.resisting_against_gang_id == gang_id:
				b.resisting_against_gang_id = ""
	gang.is_eliminated = true


static func _scout_weeks() -> int:
	return ActionCatalog.SCOUT_WEEKS + mini(_extra, ActionCatalog.SCOUT_EXTRA_WEEKS_MAX)


static func _fortify_guard(mode: String) -> float:
	return minf(ActionCatalog.FORTIFY_GUARD * (1.15 if mode == "quiet" else 1.0) * (1.0 + _mob), ActionCatalog.GUARD_MAX)


static func _patrol_guard() -> float:
	return ActionCatalog.PATROL_GUARD * (1.0 + _mob)


static func _scout(gang: GangData, mode: String, block: Block, b: Business) -> Dictionary:
	b.scouted_until[gang.gang_id] = _turn() + _scout_weeks()
	HeatSystem.add_heat(gang, ActionCatalog.heat_for("scout", mode), b, block)
	return _r(true, "scouted the %s at %s. %s" % [_label(b), block.block_id, scout_report(b, gang)], block.block_id)


## What a scouting report says about a business (also shown on its card).
static func scout_report(b: Business, gang: GangData) -> String:
	var parts: Array[String] = []
	var who := _owner(b)
	if who != null:
		var pop = GameState.get("population")
		var rel: Dictionary = pop.relatives_of(who.id)
		var family: int = (1 if rel.get("spouse", -1) >= 0 else 0) + rel.get("children", []).size()
		parts.append("Owner %s, %d, lives on block %s%s; at the shop by day, home after dark." % [who.full_name(), who.age, who.home_block_id,
			(", %d family at home" % family) if family > 0 else ""])
	parts.append("Takes %s a week." % HudStyle.money(b.gross_income))
	if b.is_front():
		parts.append("Front with %d men inside." % b.garrison_strength)
	if b.racket_id != "":
		parts.append("Hides a %s." % RacketDefs.racket_name(b.racket_id).to_lower())
	if b.backed_by_gang_id != "" and b.backed_by_gang_id != gang.gang_id:
		var g: GangData = GameState.get_gang(b.backed_by_gang_id)
		parts.append("Quietly backed by %s." % (g.display_name if g else "a rival"))
	return " ".join(parts)


static func _donate(gang: GangData, mode: String, block: Block, kind: String) -> Dictionary:
	var d: Dictionary = ActionCatalog.DONATIONS.get(kind, {})
	if d.is_empty():
		return _r(false, "no donation chosen.", block.block_id)
	if gang.cash < d["cost"]:
		return _r(false, "couldn't afford the %s donation." % d["name"].to_lower(), block.block_id, "broke")
	gang.cash -= d["cost"]
	var m: Dictionary = ActionCatalog.MODES[mode]
	var g := gang.gang_id
	block.goodwill[g] = minf(1.0, block.goodwill.get(g, 0.0) + d["goodwill"])
	for b in block.businesses:
		if b.owner_gang_id != g:
			_soften(b, d["goodwill"] * 0.15)
	if d["adjacent"] > 0.0:
		for adj: Block in _grid().get_adjacent_blocks(block.grid_x, block.grid_y):
			adj.goodwill[g] = minf(1.0, adj.goodwill.get(g, 0.0) + d["adjacent"])
	gang.popularity = minf(1.0, gang.popularity + d["popularity"] * m["popularity"])
	var heat: float = d["heat"] + (-2.0 if mode == "quiet" else 0.0)
	if heat < 0.0:
		gang.heat = maxf(0.0, gang.heat + heat)
	return _r(true, "%s to the %s near %s%s." % ["gave" if mode == "loud" else "quietly gave", d["name"].to_lower(), block.block_id,
		" (popularity up)" if mode == "loud" else " (goodwill, no fanfare)"], block.block_id)


static func _bribe(gang: GangData, block: Block, tier_id: String) -> Dictionary:
	var d: Dictionary = ActionCatalog.BRIBES.get(tier_id, {})
	if d.is_empty() or d.get("locked", false):
		return _r(false, "the bribe didn't go through.", block.block_id)
	var bid := block.block_id
	match tier_id:
		"grease":
			if gang.cash < d["cost"]:
				return _r(false, "couldn't afford to grease the precinct.", bid, "broke")
			gang.cash -= d["cost"]
			gang.heat = maxf(0.0, gang.heat + d["heat"])
			return _r(true, "greased the precinct (heat down %d)." % int(-d["heat"]), bid)
		"stop":
			gang.bribe_tiers.erase(bid)
			HeatSystem.set_payroll(gang, bid, false)
			return _r(true, "took the cops on %s off the payroll." % bid, bid)
	gang.bribe_tiers[bid] = d["tier"]
	HeatSystem.set_payroll(gang, bid, true)
	return _r(true, "%s on %s: %s a week." % [d["name"].to_lower(), bid, HudStyle.money(d["weekly"])], bid)


## Fortify (replaced Defend, 2026-12-19): men on the door of one of your
## businesses this week, which guards its whole block, and a front keeps a
## little extra garrison for good.
static func _fortify(gang: GangData, mode: String, block: Block, b: Business) -> Dictionary:
	var g := gang.gang_id
	var strength := _fortify_guard(mode)
	block.guards[g] = {"guard": maxf(strength, block.guards.get(g, {}).get("guard", 0.0)), "until": _turn()}
	if mode == "loud":
		block.fear[g] = minf(1.0, block.fear.get(g, 0.0) + 0.05)
	var extra := ""
	if b.is_front():
		var before := b.garrison_strength
		b.garrison_strength = mini(ActionCatalog.FORTIFY_MAX_GARRISON, b.garrison_strength + ActionCatalog.FORTIFY_GARRISON)
		if b.garrison_strength > before:
			extra = ", garrison now %d" % b.garrison_strength
	return _r(true, "fortified the %s at %s%s%s." % [_label(b), block.block_id, extra, " (out of sight, ready for an ambush)" if mode == "quiet" else " (a show of force)"], block.block_id)


static func _upgrade(gang: GangData, block: Block, b: Business, cost: int) -> Dictionary:
	if cost <= 0:
		cost = upgrade_price(b)
	if gang.cash < cost:
		return _r(false, "couldn't afford to upgrade the %s at %s." % [_label(b), block.block_id], block.block_id, "broke")
	gang.cash -= cost
	if b.racket_id != "":
		b.racket_level += 1
		RacketGoals.start(b, true)
		if b.upgrades.size() < ActionCatalog.UPGRADE_MAX:
			_fit_out(b)      ## the shop in front is done up with it
		return _r(true, "upgraded the %s behind the %s at %s to level %d for %s: it now takes about %s a week." % [RacketDefs.racket_name(b.racket_id).to_lower(),
			_label(b), block.block_id, b.racket_level, HudStyle.money(cost), HudStyle.money(RacketDefs.weekly_income(b, block, _grid()))], block.block_id)
	_fit_out(b)
	return _r(true, "upgraded the %s at %s for %s: it now takes %s a week." % [_label(b), block.block_id, HudStyle.money(cost), HudStyle.money(b.gross_income)], block.block_id)


static func _fit_out(b: Business) -> void:
	b.upgrades.append("level %d" % (b.upgrades.size() + 1))
	b.gross_income = int(round(b.gross_income * ActionCatalog.UPGRADE_GAIN))
	b.base_protection_revenue = int(round(b.base_protection_revenue * ActionCatalog.UPGRADE_GAIN))


static func _patrol(gang: GangData, mode: String, path: Array) -> Dictionary:
	if path.is_empty():
		return _r(false, "patrol had no route.", "")
	var g := gang.gang_id
	var walked := 0
	for bid in path:
		var block: Block = _grid().blocks.get(bid)
		if block == null:
			continue
		walked += 1
		var cur: Dictionary = block.guards.get(g, {})
		var guard := _patrol_guard()
		if cur.get("until", -1) >= _turn():
			guard = maxf(guard, cur.get("guard", 0.0))
		block.guards[g] = {"guard": guard, "until": _turn()}
		if mode == "loud":
			for b in block.businesses:
				if b.owner_gang_id != g:
					_soften(b, ActionCatalog.get_def("patrol")["soften"])
			block.fear[g] = minf(1.0, block.fear.get(g, 0.0) + 0.04)
	if mode == "loud":
		HeatSystem.add_heat(gang, ActionCatalog.heat_for("patrol", mode), null, _grid().blocks.get(path[0]))
	return _r(true, "patrolled %d blocks from %s to %s%s." % [walked, path[0], path[path.size() - 1], "" if mode == "quiet" else ", shops along the way took note"], path[0])


static func _open_business(gang: GangData, block: Block, b: Business, cost: int) -> Dictionary:
	if cost <= 0:
		cost = open_business_price(block, b, gang)
	if gang.cash < cost:
		return _r(false, "couldn't afford to buy the %s at %s." % [_label(b), block.block_id], block.block_id, "broke")
	var rebuilt := b.status == Business.Status.DESTROYED
	if rebuilt:
		b.destroyed_on_turn = -1
		b.soft_respawn = false
		b.racket_id = ""         ## whatever ran here went with the old building
	TerritorySystem.establish_front(b, gang, cost, ActionCatalog.OPEN_GARRISON)
	b.resistance = 0.0
	b.resisting_against_gang_id = ""
	b.backed_by_gang_id = ""
	return _r(true, "%s the %s at %s for %s. It's your front now." % ["rebuilt" if rebuilt else "bought", _label(b), block.block_id, HudStyle.money(cost)], block.block_id)


static func _open_racket(gang: GangData, block: Block, b: Business, racket: String) -> Dictionary:
	var r := RacketDefs.get_def(racket)
	if r.is_empty() or not r["fronts"].has(b.econ_type):
		return _r(false, "that racket doesn't fit the %s at %s." % [_label(b), block.block_id], block.block_id)
	if RacketDefs.opening_problem(racket, gang.gang_id, _grid()) != "":
		return _r(false, "couldn't set up the %s at %s without a %s." % [r["name"].to_lower(), block.block_id, BusinessDefs.display_name(r["needs"]).to_lower()], block.block_id)
	if gang.cash < r["cost"]:
		return _r(false, "couldn't afford to set up the %s." % r["name"].to_lower(), block.block_id, "broke")
	gang.cash -= r["cost"]
	b.racket_id = racket
	RacketGoals.start(b)
	b.racket_seen_on = _turn()
	b.racket_growth = 0.0
	return _r(true, "opened %s behind the %s at %s (about %s a week)." % [_racket_words(racket), _label(b), block.block_id, HudStyle.money(RacketDefs.weekly_income(b, block, _grid()))], block.block_id)


## "a speakeasy", "an import ring", "card games": the racket as it reads mid-sentence.
static func _racket_words(id: String) -> String:
	var n := RacketDefs.racket_name(id).to_lower()
	if id in ["card_games", "dice_games", "grifters", "teamsters", "rum_running", "insider_trading"]:
		return n
	return ("an " if n.left(1) in ["a", "e", "i", "o", "u"] else "a ") + n
