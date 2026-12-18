extends RefCounted
class_name CityGrid
## Owns the grid of Blocks and generates the starting city.

var width: int
var height: int
var blocks: Dictionary = {}   ## "x,y" -> Block

const SLOTS_PER_BLOCK := 8   ## the ring around the centre; the centre is reserved for an illegal racket (later)
const RESIDENCE_SHARE_MIN := 0.15
const RESIDENCE_SHARE_MAX := 0.55   ## each block rolls its own share, so some blocks are mostly housing


func _init(w: int, h: int) -> void:
	width = w
	height = h


static func key(x: int, y: int) -> String:
	return "%d,%d" % [x, y]


func get_block(x: int, y: int) -> Block:
	return blocks.get(key(x, y))


func get_adjacent_blocks(x: int, y: int) -> Array:
	var result: Array = []
	for offset in [[0, -1], [0, 1], [-1, 0], [1, 0]]:
		var b := get_block(x + offset[0], y + offset[1])
		if b:
			result.append(b)
	return result


func generate(rng: RandomNumberGenerator) -> void:
	blocks.clear()
	for y in range(height):
		for x in range(width):
			var block := Block.new()
			block.block_id = key(x, y)
			block.grid_x = x
			block.grid_y = y

			var residence_share := rng.randf_range(RESIDENCE_SHARE_MIN, RESIDENCE_SHARE_MAX)
			for i in range(SLOTS_PER_BLOCK):
				var biz := Business.new()
				biz.business_id = "%s_s%d" % [block.block_id, i]
				biz.status = Business.Status.NEUTRAL
				biz.resistance = rng.randf_range(0.1, 0.6)
				if rng.randf() < residence_share:
					biz.econ_type = Business.EconType.RESIDENCE
				else:
					biz.econ_type = BusinessDefs.roll_type(rng)
				biz.gross_income = BusinessDefs.roll_income(biz.econ_type, rng)
				biz.base_protection_revenue = int(round(biz.gross_income * BusinessDefs.PROTECTION_RATE))
				biz.display_name = BusinessDefs.display_name(biz.econ_type)
				block.businesses.append(biz)

			blocks[block.block_id] = block


func place_starting_office(x: int, y: int, gang_id: String) -> void:
	## Each gang starts with ONE basic office as its front, on a single block.
	var block := get_block(x, y)
	if not block:
		return
	var office := Business.new()
	office.business_id = "%s_office_%s" % [block.block_id, gang_id]
	office.display_name = "Office"
	office.econ_type = Business.EconType.OFFICE
	office.status = Business.Status.FRONT
	office.owner_gang_id = gang_id
	office.resistance = 1.0
	office.garrison_strength = 10
	office.gross_income = BusinessDefs.TABLE[Business.EconType.OFFICE]["income"]
	office.base_protection_revenue = int(round(office.gross_income * BusinessDefs.PROTECTION_RATE))
	# The office takes over one of the block's 8 slots (never a residence if avoidable).
	var slot := 0
	for i in range(block.businesses.size()):
		if not block.businesses[i].is_residence():
			slot = i
			break
	block.businesses[slot] = office


func tick_respawns(current_turn: int) -> void:
	for block in blocks.values():
		for b in block.businesses:
			if b.status == Business.Status.DESTROYED and b.turns_until_respawn(current_turn) <= 0:
				b.status = Business.Status.NEUTRAL
				b.owner_gang_id = ""
				b.resisting_against_gang_id = ""
				b.backed_by_gang_id = ""
				b.resistance = randf_range(0.03, 0.2) if b.soft_respawn else randf_range(0.1, 0.6)
				b.soft_respawn = false
				b.garrison_strength = 0
				b.racket_id = ""
				b.damaged_until = -1


## Returns well-spread starting coordinates for `count` gangs, roughly one
## per corner/region (per design: "spread apart, one per corner/region").
func get_starting_positions(count: int) -> Array:
	var positions: Array = []
	var margin_x: int = maxi(1, int(width / 5.0))
	var margin_y: int = maxi(1, int(height / 5.0))
	var corners = [
		[margin_x, margin_y],
		[width - 1 - margin_x, margin_y],
		[margin_x, height - 1 - margin_y],
		[width - 1 - margin_x, height - 1 - margin_y],
	]
	for i in range(count):
		positions.append(corners[i % corners.size()])
	return positions
