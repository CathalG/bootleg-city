extends Resource
class_name GangData

@export var gang_id: String = ""
@export var display_name: String = ""
@export var is_player: bool = false
@export var is_eliminated: bool = false   ## out of the game; for the player, the game is over
var downfall := ""                         ## what finished the player: "indicted", "raided" (police closed his last front) or "rivals"
var downfall_by := ""                      ## the gang that did it, when it was rivals

@export var cash: int = 1500
@export var total_strength: int = 20       ## scalar strength pool for V1 (real unit system is a v2 feature)
@export var aggression: float = 0.5        ## AI tuning knob, balanced across all AI gangs for V1
@export var negotiation_skill: float = 0.5
@export var reputation: float = 0.0       ## 0-1 notoriety; violence raises it, it decays slowly. Feeds block hostility.
@export var personnel: int = 10            ## headcount that bounds actions per turn (placeholder: flat 10 until the personnel system exists)
var actions_left: int = 10
@export var capo_count: int = 2            ## abstract count for V1 - specialization/traits are v2

## Crews (CrewSystem). A gang with crews takes its actions, strength and
## wages from them; one without (the AI for now) uses the flat numbers above.
var crews: Array[Crew] = []
var active_crew_idx := 0                   ## crew new orders go to
var next_crew_number := 1
var recruit_pool: Array = []               ## {person_id, quality, wage, role, arrived}
var in_custody: Array[int] = []            ## person ids the police are holding
var thugs_hired_total := 0                 ## every thug ever hired (hook for snitch / standout events)

## Police / heat
@export var heat: float = 0.0
var heat_slow := 1.0                       ## heat gained is multiplied by this while a payoff lasts
var heat_slow_weeks := 0                   ## weeks the payoff still lasts
var payoffs_recent := 0.0                  ## payoffs the police still remember; each makes the next dearer
@export var payroll_block_ids: Array[String] = []   ## blocks with beat cops on payroll
@export var bribe_tiers: Dictionary = {}            ## block_id -> 1 look the other way, 2 dirty cops (ActionCatalog.BRIBES)

## Popularity (0-1): goodwill bought with donations; loud violence costs it.
## reputation above is the fear side. Influence = the two together.
@export var popularity: float = 0.0


func influence() -> float:
	return clampf((reputation + popularity) * 0.5, 0.0, 1.0)

@export var boss_name: String = ""          ## for the player: who you are

## A rival: the last turn he leaves the player alone (EventSystem). -1: no truce
@export var truce_until: int = -1

## Succession tracking (AI gangs only - flavor-only for V1)
@export var succession_count: int = 0       ## how many times this gang's boss has been deposed


## Is this gang keeping its hands off gang_id this week?
func has_truce_with(gang_id: String) -> bool:
	return gang_id == GameState.player_gang_id and truce_until >= GameState.current_turn


func has_crews() -> bool:
	return not crews.is_empty()


func active_crew() -> Crew:
	if crews.is_empty():
		return null
	active_crew_idx = clampi(active_crew_idx, 0, crews.size() - 1)
	return crews[active_crew_idx]


func max_actions() -> int:
	## Actions available per turn: the sum over crews when the gang has them,
	## else the flat personnel figure.
	if has_crews():
		var n := 0
		for c in crews:
			n += CrewSystem.max_actions(c)
		return n
	return personnel


## Actions still unspent this week (all crews together).
func actions_remaining() -> int:
	if has_crews():
		var n := 0
		for c in crews:
			n += c.actions_left
		return n
	return actions_left


func spend_action() -> bool:
	if has_crews():
		return CrewSystem.spend(active_crew())
	if actions_left <= 0:
		return false
	actions_left -= 1
	return true


func upkeep_cost() -> int:
	## Recurring per-turn cost: garrisons + payroll cops. Flat per-unit rates
	## for V1 - tune freely, this is the first guess.
	const GARRISON_UPKEEP_PER_STRENGTH := 2
	const PAYROLL_COP_UPKEEP := 40
	if has_crews():
		return CrewSystem.wages(self) + payroll_block_ids.size() * PAYROLL_COP_UPKEEP
	return (total_strength * GARRISON_UPKEEP_PER_STRENGTH) + (payroll_block_ids.size() * PAYROLL_COP_UPKEEP)
