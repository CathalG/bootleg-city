extends RefCounted
class_name GangAIHeuristic
## Simplified AI for V1: balanced weights across all AI gangs (no distinct
## archetypes yet), flat extort/siege only - no softening ladder nuance.
## Deliberately NOT a learning/behavioral system - see docs/DECISIONS.md.

const COMMIT_FRACTION := 0.5   ## fraction of total_strength an AI will commit to one siege

static func decide_action(gang: GangData, grid: CityGrid, rng: RandomNumberGenerator) -> Dictionary:
	if gang.is_eliminated:
		return {"action": "pass"}

	# Look for a neutral or weakly-resisting business to extort first -
	# cheap, low-risk expansion.
	var target = _find_extort_target(gang, grid, rng)
	if target != null:
		return {"action": "extort", "business": target.biz, "block": target.block}

	# Otherwise, if aggressive enough, look for a rival front to siege.
	if rng.randf() <= gang.aggression:
		var siege_target = _find_siege_target(gang, grid, rng)
		if siege_target != null:
			var committed := int(gang.total_strength * COMMIT_FRACTION)
			return {"action": "siege", "business": siege_target.biz, "block": siege_target.block, "committed_strength": committed}

	return {"action": "pass"}


## Chance an AI ignores the "stay near my turf" preference and hits any target.
const WANDER_CHANCE := 0.05


static func _near_presence(block: Block, gang: GangData, grid: CityGrid) -> bool:
	## True if the gang already has presence on this block or an adjacent one.
	if block.has_any_presence_of(gang.gang_id):
		return true
	for adj in grid.get_adjacent_blocks(block.grid_x, block.grid_y):
		if adj.has_any_presence_of(gang.gang_id):
			return true
	return false


static func _pick_preferring_adjacent(candidates: Array, gang: GangData, grid: CityGrid, rng: RandomNumberGenerator):
	if candidates.is_empty():
		return null
	var near: Array = []
	for c in candidates:
		if _near_presence(c["block"], gang, grid):
			near.append(c)
	var pool: Array = candidates
	if not near.is_empty() and rng.randf() > WANDER_CHANCE:
		pool = near
	return pool[rng.randi_range(0, pool.size() - 1)]


static func _find_extort_target(gang: GangData, grid: CityGrid, rng: RandomNumberGenerator):
	var candidates: Array = []
	for block in grid.blocks.values():
		if not TerritorySystem.can_operate_in(block, gang, grid):
			continue
		for biz in block.businesses:
			if biz.is_police():
				continue
			if biz.status == Business.Status.NEUTRAL:
				candidates.append({"biz": biz, "block": block})
			elif biz.status == Business.Status.PAYING and biz.owner_gang_id != gang.gang_id and not gang.has_truce_with(biz.owner_gang_id):
				candidates.append({"biz": biz, "block": block})
	return _pick_preferring_adjacent(candidates, gang, grid, rng)


static func _find_siege_target(gang: GangData, grid: CityGrid, rng: RandomNumberGenerator):
	var candidates: Array = []
	for block in grid.blocks.values():
		for biz in block.businesses:
			if biz.status == Business.Status.FRONT and biz.owner_gang_id != gang.gang_id and not gang.has_truce_with(biz.owner_gang_id):
				candidates.append({"biz": biz, "block": block})
	return _pick_preferring_adjacent(candidates, gang, grid, rng)
