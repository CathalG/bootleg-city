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
		if b.status == Business.Status.FRONT:
			legal += b.base_protection_revenue
		else:
			illegal += b.base_protection_revenue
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
