extends Resource
class_name Block
## A city grid tile. Purely a spatial container of Businesses - a block can
## be genuinely contested: some businesses paying gang A, one fronting gang
## B, one neutral, all at once. Revenue/heat are NOT stored here; they're
## derived from whatever the businesses currently are.

@export var block_id: String = ""
@export var grid_x: int = 0
@export var grid_y: int = 0

@export var businesses: Array[Business] = []

## What stands on the block. STREET: the usual ring of lots. LANDMARK: one big
## building fills it (a church, a works). DOUBLE: one building spans this block
## and its partner (an ANNEX beside it, which holds nothing; the street between
## them is built over). PARK: railed grass, no businesses.
enum Shape { STREET, LANDMARK, DOUBLE, ANNEX, PARK }
@export var shape: Shape = Shape.STREET
## The kind of neighbourhood it leans to (BusinessDefs.ZONE_MIX): tenement,
## offices, nightlife or docks. Separate from Population's ethnic districts.
@export var zone: String = "tenement"
@export var partner_id: String = ""   ## DOUBLE <-> ANNEX

## Local feeling toward each gang (ActionSystem). fear: loud violence nearby;
## goodwill: donations. Both 0-1, drift back each week, and ease hostility.
@export var fear: Dictionary = {}       ## gang_id -> float
@export var goodwill: Dictionary = {}   ## gang_id -> float
## Men posted here by Defend / Patrol: gang_id -> {"guard": 0-1, "until": turn}
@export var guards: Dictionary = {}


## One building on the whole block (or across two blocks).
func is_big() -> bool:
	return shape == Shape.LANDMARK or shape == Shape.DOUBLE


func get_front_owner() -> String:
	for b in businesses:
		if b.status == Business.Status.FRONT:
			return b.owner_gang_id
	return ""


func is_contested() -> bool:
	var seen_owners := {}
	var has_resisting := false
	for b in businesses:
		if b.status == Business.Status.RESISTING:
			has_resisting = true
		if b.status == Business.Status.PAYING or b.status == Business.Status.FRONT:
			seen_owners[b.owner_gang_id] = true
	return has_resisting or seen_owners.size() > 1


func aggregate_revenue_for(gang_id: String) -> int:
	var total := 0
	for b in businesses:
		if b.is_controlled_by(gang_id):
			total += b.base_protection_revenue
	return total


## Per-turn income split. Legal = what a gang's own fronts earn; illegal =
## protection collected from extorted (PAYING) businesses.
func revenue_split_for(gang_id: String) -> Dictionary:
	var legal := 0
	var illegal := 0
	for b in businesses:
		if not b.is_controlled_by(gang_id):
			continue
		var takings := b.base_protection_revenue
		if b.damaged_until >= GameState.current_turn:
			takings = int(takings * 0.5)
		if b.status == Business.Status.FRONT:
			legal += takings
		else:
			illegal += takings
		if b.racket_id != "":
			illegal += RacketDefs.weekly_income(b, self, GameState.grid)
	return {"legal": legal, "illegal": illegal}


## The gang with the most controlled businesses here ("" if nobody). A front
## breaks ties, so a gang's home block stays its own.
func territory_owner_id() -> String:
	var counts := {}
	for b in businesses:
		if b.status == Business.Status.PAYING or b.status == Business.Status.FRONT:
			counts[b.owner_gang_id] = counts.get(b.owner_gang_id, 0) + (1 if b.status == Business.Status.PAYING else 2)
	var best := ""
	var best_count := 0
	for gang_id in counts:
		if counts[gang_id] > best_count:
			best = gang_id
			best_count = counts[gang_id]
	return best


func aggregate_garrison_for(gang_id: String) -> int:
	var total := 0
	for b in businesses:
		if b.is_front() and b.owner_gang_id == gang_id:
			total += b.garrison_strength
	return total


func has_any_presence_of(gang_id: String) -> bool:
	for b in businesses:
		if (b.status == Business.Status.PAYING or b.status == Business.Status.FRONT) and b.owner_gang_id == gang_id:
			return true
	return false
