extends RefCounted
class_name TerritorySystem
## Extortion/claim attempts and front-business siege combat. Softening
## (intimidate..kidnap) lives in softening_system.gd and feeds in by
## lowering Business.resistance / destroying it before a claim is attempted.

const EXTORT_BASE_SUCCESS := 0.55

## Hostility = chance a fresh extortion attempt on a block is met with
## resistance at all. Deliberately low by default (about 2-3 resisted
## attempts per few turns at ~10 attempts a turn). First-guess values.
const HOSTILITY_BASE := 0.04
const HOSTILITY_PER_RIVAL_ON_BLOCK := 0.02       ## per rival-controlled business on the same block
const HOSTILITY_PER_RIVAL_ADJACENT := 0.005      ## per rival-controlled business on a neighbouring block
const HOSTILITY_REPUTATION_WEIGHT := 0.10        ## x gang.reputation (0-1)
const HOSTILITY_COMMON_MAX := 0.20               ## most that rivals and reputation can add up to
const HOSTILITY_PER_HOLDOUT_ON_BLOCK := 0.10     ## defiance spreads: per business already refusing on the block
const HOSTILITY_PER_HOLDOUT_ADJACENT := 0.03     ## per one refusing on a neighbouring block
const HOSTILITY_HOLDOUTS_MAX := 0.30
const BASE_REACH := 1                            ## blocks from a racket or the headquarters where your name still carries
const HOSTILITY_PER_BLOCK_AWAY := 0.04           ## per block beyond that
const HOSTILITY_DISTANCE_MAX := 0.16
const HOSTILITY_MAX := 0.50
const HOSTILITY_FEAR_WEIGHT := 0.08       ## x block.fear[gang] (0-1)
const HOSTILITY_GOODWILL_WEIGHT := 0.10   ## x block.goodwill[gang] (0-1)


## A block is fully controlled when every slot in it (residences included)
## is controlled (paying or a front) by the gang. A police station doesn't count.
static func is_fully_controlled(block: Block, gang_id: String) -> bool:
	var counted := 0
	for b in block.businesses:
		if b.is_police():
			continue                     ## nobody's to hold
		if not b.is_controlled_by(gang_id):
			return false
		counted += 1
	return counted > 0


## Expansion rule: a gang may only extort in a block where it already has presence,
## or one next to a block it fully controls.
static func can_operate_in(block: Block, gang: GangData, grid: CityGrid) -> bool:
	if gang == null:
		return false
	if block.has_any_presence_of(gang.gang_id):
		return true
	for adj in grid.get_adjacent_blocks(block.grid_x, block.grid_y):
		if is_fully_controlled(adj, gang.gang_id):
			return true
	return false


static func _rival_controlled_count(block: Block, gang_id: String) -> int:
	var n := 0
	for b in block.businesses:
		if (b.status == Business.Status.PAYING or b.status == Business.Status.FRONT) and b.owner_gang_id != "" and b.owner_gang_id != gang_id:
			n += 1
	return n


static func holdouts_on(block: Block) -> int:
	var n := 0
	for b in block.businesses:
		if b.status == Business.Status.RESISTING:
			n += 1
	return n


## Owners take heart from a neighbour who refuses, whichever gang he refused.
static func holdout_hostility(block: Block, grid: CityGrid) -> float:
	var h := holdouts_on(block) * HOSTILITY_PER_HOLDOUT_ON_BLOCK
	for adj in grid.get_adjacent_blocks(block.grid_x, block.grid_y):
		h += holdouts_on(adj) * HOSTILITY_PER_HOLDOUT_ADJACENT
	return minf(h, HOSTILITY_HOLDOUTS_MAX)


## Blocks, walking the streets, to the gang's nearest racket or headquarters
## (-1 if it has neither).
static func blocks_from_base(block: Block, gang_id: String, grid: CityGrid) -> int:
	var best := -1
	for other: Block in grid.blocks.values():
		var d := absi(other.grid_x - block.grid_x) + absi(other.grid_y - block.grid_y)
		if best >= 0 and d >= best:
			continue
		for b in other.businesses:
			if b.is_controlled_by(gang_id) and (b.racket_id != "" or b.econ_type == Business.EconType.OFFICE):
				best = d
				break
	return best


## The further from a gang's nearest base, the less its name frightens anyone.
static func distance_hostility(block: Block, gang_id: String, grid: CityGrid) -> float:
	var d := blocks_from_base(block, gang_id, grid)
	if d < 0:
		return HOSTILITY_DISTANCE_MAX
	return minf(maxi(0, d - BASE_REACH) * HOSTILITY_PER_BLOCK_AWAY, HOSTILITY_DISTANCE_MAX)


static func hostility_for(block: Block, gang: GangData, grid: CityGrid) -> float:
	var h := HOSTILITY_BASE
	h += _rival_controlled_count(block, gang.gang_id) * HOSTILITY_PER_RIVAL_ON_BLOCK
	for adj in grid.get_adjacent_blocks(block.grid_x, block.grid_y):
		h += _rival_controlled_count(adj, gang.gang_id) * HOSTILITY_PER_RIVAL_ADJACENT
	h += gang.reputation * HOSTILITY_REPUTATION_WEIGHT
	h = minf(h, HOSTILITY_COMMON_MAX)
	## Rivals are spared: they have no way to soften a holdout, so it would only stall them.
	if gang.is_player:
		h += holdout_hostility(block, grid) + distance_hostility(block, gang.gang_id, grid)
	## Local feeling (ActionSystem): fear from loud violence, goodwill from donations.
	h -= block.fear.get(gang.gang_id, 0.0) * HOSTILITY_FEAR_WEIGHT
	h -= block.goodwill.get(gang.gang_id, 0.0) * HOSTILITY_GOODWILL_WEIGHT
	return clampf(h, 0.0, HOSTILITY_MAX)



## Extort/claim a NEUTRAL or rival-PAYING business - a resistance check,
## no combat. Succeeding on a rival-paid business "annoys" them but does
## NOT fight their garrison (paying businesses are diplomatic friction only).
## bonus (about -0.2..0.2, from the crew's captain): lowers the chance a fresh
## target turns hostile and raises the chance a holdout folds.
static func attempt_extort(business: Business, acting_gang: GangData, owner_block: Block, rng: RandomNumberGenerator, bonus: float = 0.0) -> Dictionary:
	if business.status == Business.Status.FRONT:
		push_warning("attempt_extort called on a FRONT business - use attempt_siege instead")
		return {"success": false, "reason": "is_front"}

	# Men posted by the current owner (Defend / Patrol / dirty cops) may see them off.
	if business.status == Business.Status.PAYING and business.owner_gang_id != acting_gang.gang_id:
		if rng.randf() < ActionSystem.guard_for(owner_block, business.owner_gang_id):
			return {"success": false, "reason": "guarded"}

	# Fresh target (not already holding out): the only thing that can stop it is
	# block hostility. A hostile response turns the business into a holdout,
	# which then needs softening (its stubbornness is business.resistance).
	if business.status != Business.Status.RESISTING:
		## Softened owners (low resistance) are less likely to turn hostile; a strong crew helps too.
		if rng.randf() < _hostile_chance(business, acting_gang, owner_block, bonus):
			business.status = Business.Status.RESISTING
			business.resisting_against_gang_id = acting_gang.gang_id
			return {"success": false, "reason": "hostile"}
		var previous := business.owner_gang_id
		business.status = Business.Status.PAYING
		business.owner_gang_id = acting_gang.gang_id
		business.resisting_against_gang_id = ""
		business.backed_by_gang_id = ""
		return {"success": true, "annoyed_gang_id": previous}

	var success := rng.randf() <= _fold_chance(business, acting_gang, owner_block, bonus)

	if success:
		var previous_owner := business.owner_gang_id
		business.status = Business.Status.PAYING
		business.owner_gang_id = acting_gang.gang_id
		business.resisting_against_gang_id = ""
		business.backed_by_gang_id = ""
		return {"success": true, "annoyed_gang_id": previous_owner}
	else:
		business.status = Business.Status.RESISTING
		business.resisting_against_gang_id = acting_gang.gang_id
		return {"success": false, "reason": "resisted"}


## Chance that a business not yet holding out turns hostile when extorted.
static func _hostile_chance(business: Business, gang: GangData, block: Block, bonus: float) -> float:
	return hostility_for(block, gang, GameState.grid) * (0.5 + business.resistance * 1.5) * (1.0 - bonus)


## Chance that a holdout gives in when extorted again.
static func _fold_chance(business: Business, gang: GangData, block: Block, bonus: float) -> float:
	var resistance_modifier := business.resistance
	if business.backed_by_gang_id != "":
		resistance_modifier += 0.25   ## propped up by a rival = harder to flip
	var home_bonus := 0.1 if block.has_any_presence_of(gang.gang_id) else 0.0
	return clampf(EXTORT_BASE_SUCCESS - resistance_modifier + home_bonus + bonus * 0.5, 0.05, 0.95)


## Chance that attempt_extort succeeds, for the order dialogue.
static func extort_chance(business: Business, gang: GangData, block: Block, bonus: float) -> float:
	var clear := 1.0
	if business.status == Business.Status.PAYING and business.owner_gang_id != gang.gang_id:
		clear = 1.0 - ActionSystem.guard_for(block, business.owner_gang_id)
	if business.status == Business.Status.RESISTING:
		return clear * _fold_chance(business, gang, block, bonus)
	return clear * (1.0 - clampf(_hostile_chance(business, gang, block, bonus), 0.0, 1.0))


## What a siege has to beat, before the dice.
static func siege_defense(business: Business, grid: CityGrid, block: Block) -> float:
	var defense := business.garrison_strength
	defense += _adjacent_defense_buff(grid, block, business.owner_gang_id)
	defense += int(ActionSystem.guard_for(block, business.owner_gang_id) * ActionCatalog.GUARD_SIEGE_STRENGTH)
	return defense * (1.1 if block.has_any_presence_of(business.owner_gang_id) else 1.0)


## Chance that attempt_siege succeeds: both sides roll 0.8 to 1.2 of their strength.
static func siege_chance(committed: int, defense: float) -> float:
	const STEPS := 24
	var wins := 0
	for i in STEPS:
		for j in STEPS:
			if committed * lerpf(0.8, 1.2, (i + 0.5) / STEPS) > defense * lerpf(0.8, 1.2, (j + 0.5) / STEPS):
				wins += 1
	return float(wins) / (STEPS * STEPS)


## Take a rival's FRONT business by force: committed strength vs. garrison +
## adjacent-block defense buff from the rival's other nearby fronts.
static func attempt_siege(business: Business, acting_gang: GangData, committed_strength: int, grid: CityGrid, block: Block, rng: RandomNumberGenerator) -> Dictionary:
	if business.status != Business.Status.FRONT:
		push_warning("attempt_siege called on a non-FRONT business - use attempt_extort instead")
		return {"success": false, "reason": "not_a_front"}

	var attack_roll: float = committed_strength * rng.randf_range(0.8, 1.2)
	var defense_roll: float = siege_defense(business, grid, block) * rng.randf_range(0.8, 1.2)

	if attack_roll > defense_roll:
		var defeated_gang_id := business.owner_gang_id
		business.status = Business.Status.DESTROYED
		business.owner_gang_id = ""
		business.garrison_strength = 0
		return {"success": true, "defeated_gang_id": defeated_gang_id, "respawn_delay": 3}
	else:
		return {"success": false, "reason": "repelled"}


static func _adjacent_defense_buff(grid: CityGrid, block: Block, gang_id: String) -> int:
	var buff := 0.0
	for adj in grid.get_adjacent_blocks(block.grid_x, block.grid_y):
		buff += adj.aggregate_garrison_for(gang_id) * 0.25
	return int(buff)


## Clean purchase: establish a front on a business you already control
## (PAYING) or a NEUTRAL one - no resistance roll.
static func establish_front(business: Business, acting_gang: GangData, cost: int, garrison: int) -> Dictionary:
	if acting_gang.cash < cost:
		return {"success": false, "reason": "insufficient_funds"}
	acting_gang.cash -= cost
	business.status = Business.Status.FRONT
	business.owner_gang_id = acting_gang.gang_id
	business.garrison_strength = garrison
	return {"success": true}
