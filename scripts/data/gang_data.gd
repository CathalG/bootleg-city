extends Resource
class_name GangData

@export var gang_id: String = ""
@export var display_name: String = ""
@export var is_player: bool = false
@export var is_eliminated: bool = false   ## true only for player indictment (game over state)

@export var cash: int = 1500
@export var total_strength: int = 20       ## scalar strength pool for V1 (real unit system is a v2 feature)
@export var aggression: float = 0.5        ## AI tuning knob, balanced across all AI gangs for V1
@export var negotiation_skill: float = 0.5
@export var reputation: float = 0.0       ## 0-1 notoriety; violence raises it, it decays slowly. Feeds block hostility.
@export var personnel: int = 10            ## headcount that bounds actions per turn (placeholder: flat 10 until the personnel system exists)
var actions_left: int = 10
@export var capo_count: int = 2            ## abstract count for V1 - specialization/traits are v2

## Police / heat
@export var heat: float = 0.0
@export var payroll_block_ids: Array[String] = []   ## blocks with beat cops on payroll
@export var bribe_tiers: Dictionary = {}            ## block_id -> 1 look the other way, 2 dirty cops (ActionCatalog.BRIBES)

## Popularity (0-1): goodwill bought with donations; loud violence costs it.
## reputation above is the fear side. Influence = the two together.
@export var popularity: float = 0.0


func influence() -> float:
	return clampf((reputation + popularity) * 0.5, 0.0, 1.0)

## Succession tracking (AI gangs only - flavor-only for V1)
@export var boss_name: String = ""
@export var succession_count: int = 0       ## how many times this gang's boss has been deposed


func max_actions() -> int:
	## Actions available per turn. Every action costs 1 for now (extorting a
	## block, siege, softening, bribe). Later: derived from real personnel.
	return personnel


func spend_action() -> bool:
	if actions_left <= 0:
		return false
	actions_left -= 1
	return true


func upkeep_cost() -> int:
	## Recurring per-turn cost: garrisons + payroll cops. Flat per-unit rates
	## for V1 - tune freely, this is the first guess.
	const GARRISON_UPKEEP_PER_STRENGTH := 2
	const PAYROLL_COP_UPKEEP := 40
	return (total_strength * GARRISON_UPKEEP_PER_STRENGTH) + (payroll_block_ids.size() * PAYROLL_COP_UPKEEP)
