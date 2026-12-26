extends Resource
class_name Business
## The atomic unit of control. A Block (block.gd) is a visual container of
## several of these — the block itself holds NO ownership state.

enum Status {
	NEUTRAL,
	PAYING,      ## Extorted - pays protection revenue to owner_gang_id
	FRONT,       ## Active front/HQ - garrisons strength, buffs adjacent blocks,
	             ## must be fought (not just softened) to flip
	RESISTING,   ## Mid takeover-attempt, holding out
	DESTROYED,   ## Torched/wrecked - empty, ticking toward respawn
}

enum EconType {
	OFFICE,      ## Starter front every gang begins with
	BAR,
	POOL_HALL,
	DELI,
	CAFE,
	CONVENIENCE_STORE,
	RESTAURANT,
	NIGHTCLUB,
	CAR_WASH,
	BARBERSHOP,
	SALON,
	NAIL_TATTOO,
	GYM,
	AUTO_BODY,
	CONTRACTOR,
	WASTE_HAULING,
	REAL_ESTATE_AGENCY,
	WHOLESALE_SUPPLIER,
	VENDING_SUPPLIER,
	HOLDING_COMPANY,
	PROPERTY_INVESTMENTS,
	FINANCIAL_SERVICES,
	RESIDENCE,   ## no revenue, cannot be extorted (future: safehouses, recruits)
	# Big buildings (appended, so saved numbers above keep their meaning)
	CHURCH,      ## a landmark: one building fills its whole block
	WAREHOUSE,   ## docks: a single-lot brick store
	FACTORY,     ## docks: a landmark works filling its whole block
	DOCK_SHED,   ## docks: the pier warehouse that spans two blocks
	POLICE_STATION,   ## a precinct's station: no trade, and no gang can hold it
}

@export var business_id: String = ""
@export var display_name: String = ""
@export var econ_type: EconType = EconType.OFFICE

@export var status: Status = Status.NEUTRAL
@export var owner_gang_id: String = ""
@export var resisting_against_gang_id: String = ""
@export var backed_by_gang_id: String = ""     ## rival quietly propping up this holdout

@export var gross_income: int = 0                ## what the business earns per turn
@export var base_protection_revenue: int = 50   ## what it pays its owner: gross_income x BusinessDefs.PROTECTION_RATE
@export var resistance: float = 0.3             ## 0 pushover - 1 very stubborn

## Front-only fields
@export var garrison_strength: int = 0
@export var upgrades: Array[String] = []

## Destruction/respawn
@export var destroyed_on_turn: int = -1
@export var respawn_delay_turns: int = 0
@export var soft_respawn: bool = false          ## torched: the new tenant arrives already scared

## Actions overhaul (ActionSystem)
@export var racket_id: String = ""              ## RacketDefs id hidden in this front ("" none)
@export var racket_level: int = 1               ## 1 to RacketGoals.MAX_LEVEL
## Progress to the next level (RacketGoals); starts again at each level
@export var racket_earned: int = 0              ## what it has taken in
@export var racket_weeks: int = 0               ## weeks open for business
@export var racket_defended: int = 0            ## rival moves on its block beaten back
@export var racket_seen_on: int = -1             ## last week (turn) a crew was at that racket, see RacketCare
@export var racket_growth: float = 0.0           ## good weeks behind that racket: how far its territory has spread
@export var damaged_until: int = -1             ## trashed: takings halved through this turn
@export var scouted_until: Dictionary = {}      ## gang_id -> last turn their scouting report is fresh
@export var manager_id: String = ""             ## gangster assigned to run this front (crews system fills it)


func is_scouted_by(gang_id: String, turn: int) -> bool:
	return scouted_until.get(gang_id, -1) >= turn


func is_residence() -> bool:
	return econ_type == EconType.RESIDENCE


func is_police() -> bool:
	return econ_type == EconType.POLICE_STATION


func is_front() -> bool:
	return status == Status.FRONT


func is_controlled_by(gang_id: String) -> bool:
	return (status == Status.PAYING or status == Status.FRONT) and owner_gang_id == gang_id


func turns_until_respawn(current_turn: int) -> int:
	if status != Status.DESTROYED:
		return 0
	return max(0, (destroyed_on_turn + respawn_delay_turns) - current_turn)
