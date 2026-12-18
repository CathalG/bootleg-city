extends RefCounted
class_name HeatSystem
## Global per-gang heat meter. Local territory/payroll cops only change the
## RATE heat is added (dampeners), not a separate local meter - consequences
## are empire-wide per design.
##
## Thresholds (see action_defs.gd for the actual numbers):
##   LOW  -> hood attrition each turn, scaling with how far over the line
##   MID  -> raids: lose capos + businesses outright
##   HIGH -> player: game over. AI: boss deposed, replaced by right-hand
##           (flavor only for V1 - no stat change)


## Add heat to a gang for an action, applying local dampeners based on
## where the action happened (home territory leniency, payroll cops).
static func add_heat(gang: GangData, base_amount: float, business: Business = null, block: Block = null) -> void:
	var multiplier := 1.0

	if business != null and business.is_controlled_by(gang.gang_id):
		multiplier *= ActionDefs.HOME_TERRITORY_HEAT_DAMPENER

	if block != null and gang.payroll_block_ids.has(block.block_id):
		multiplier *= ActionDefs.PAYROLL_BLOCK_HEAT_DAMPENER
		multiplier *= ActionSystem.extra_dampener(gang, block)   ## dirty cops cool it further

	gang.heat = clamp(gang.heat + (base_amount * multiplier), 0.0, 150.0)


## One-off high-level bribe: instant flat heat reduction, costs cash.
static func attempt_bribe(gang: GangData) -> Dictionary:
	if gang.cash < ActionDefs.BRIBE_COST:
		return {"success": false, "reason": "insufficient_funds"}
	gang.cash -= ActionDefs.BRIBE_COST
	gang.heat = max(0.0, gang.heat - ActionDefs.BRIBE_HEAT_REDUCTION)
	return {"success": true, "heat_now": gang.heat}


## Put/remove beat cops on payroll for a specific block - ongoing upkeep
## cost (see GangData.upkeep_cost), passive heat dampening for actions there.
static func set_payroll(gang: GangData, block_id: String, enabled: bool) -> void:
	if enabled and not gang.payroll_block_ids.has(block_id):
		gang.payroll_block_ids.append(block_id)
	elif not enabled and gang.payroll_block_ids.has(block_id):
		gang.payroll_block_ids.erase(block_id)


## Called once per turn per gang. Applies attrition/raid/indictment
## consequences, then natural heat decay. Returns a log of what happened
## for UI/event display.
static func resolve_turn(gang: GangData, rng: RandomNumberGenerator) -> Dictionary:
	var log := {"attrition_lost": 0, "capos_lost": 0, "raided": false, "indicted": false}

	if gang.heat >= ActionDefs.HEAT_HIGH_THRESHOLD:
		if gang.is_player:
			gang.is_eliminated = true
			log["indicted"] = true
		else:
			gang.succession_count += 1
			log["indicted"] = true   ## flavor event for AI - boss deposed, no stat change for V1

	elif gang.heat >= ActionDefs.HEAT_MID_THRESHOLD:
		log["raided"] = true
		if gang.capo_count > 0:
			gang.capo_count -= 1
			log["capos_lost"] = 1
		# Business loss is resolved by TurnManager, which has grid access to
		# pick which of the gang's businesses gets raided.

	if gang.heat >= ActionDefs.HEAT_LOW_THRESHOLD and not gang.has_crews():   ## crews: CrewSystem.heat_arrests
		var excess := gang.heat - ActionDefs.HEAT_LOW_THRESHOLD
		var loss_fraction: float = excess * ActionDefs.ATTRITION_RATE_PER_EXCESS_HEAT
		var lost := int(ceil(gang.total_strength * loss_fraction))
		lost = min(lost, gang.total_strength)
		gang.total_strength -= lost
		log["attrition_lost"] = lost

	gang.heat = max(0.0, gang.heat - ActionDefs.HEAT_NATURAL_DECAY)

	return log
