extends Control
class_name BlockView
## One city block drawn as a 3x3 of small squares: 8 businesses/residences
## around the edge and the centre reserved for an illegal racket (not built yet).

const RING := [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1),
	Vector2i(2, 2), Vector2i(1, 2), Vector2i(0, 2), Vector2i(0, 1),
]
const NEUTRAL_GREY := Color(0.55, 0.55, 0.55)
const TERRITORY_LINE_WIDTH := 3.0
const PAD := 3.0
const GAP := 2.0

var block: Block
var grid: CityGrid
var selected := false
var hovered := false                 ## highlighted from a list entry
var hot := false                     ## mouse is over this block
var target_mode := false             ## an action is waiting for a business to be clicked
var valid_slots: Array[int] = []     ## slots that action may target (target mode only)
var hover_slot := -1                 ## slot under the mouse
var focus_slot := -1                 ## slot highlighted from a list entry
var marked_slots: Array[int] = []    ## slots with a queued order
var block_marked := false            ## a block-level order (extort) is queued


static func gang_color(gang_id: String) -> Color:
	match gang_id:
		"player": return Color(0.2, 0.6, 1.0)
		"ai_0": return Color(0.85, 0.2, 0.2)
		"ai_1": return Color(0.2, 0.75, 0.3)
		"ai_2": return Color(0.75, 0.3, 0.85)
	return Color(0.5, 0.5, 0.5)


static func business_color(b: Business) -> Color:
	match b.status:
		Business.Status.PAYING:
			return gang_color(b.owner_gang_id)
		Business.Status.FRONT:
			return gang_color(b.owner_gang_id).lightened(0.25)
		Business.Status.RESISTING:
			return Color(0.95, 0.55, 0.1)
		Business.Status.DESTROYED:
			return Color(0.06, 0.06, 0.06)
	if b.is_residence():
		return Color(0.22, 0.26, 0.34)
	return NEUTRAL_GREY


func slot_rect(i: int) -> Rect2:
	var cell := (size.x - PAD * 2.0 - GAP * 2.0) / 3.0
	var c: Vector2i = RING[i]
	return Rect2(Vector2(PAD + c.x * (cell + GAP), PAD + c.y * (cell + GAP)), Vector2(cell, cell))


## Which of the 8 slots is at this local position (-1 for none).
func slot_at(local_pos: Vector2) -> int:
	if block == null:
		return -1
	for i in range(mini(RING.size(), block.businesses.size())):
		if slot_rect(i).grow(GAP * 0.5).has_point(local_pos):
			return i
	return -1


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.09, 0.11), true)
	if block == null:
		return
	var cell := (size.x - PAD * 2.0 - GAP * 2.0) / 3.0

	for i in range(mini(RING.size(), block.businesses.size())):
		var b: Business = block.businesses[i]
		var c: Vector2i = RING[i]
		var r := Rect2(Vector2(PAD + c.x * (cell + GAP), PAD + c.y * (cell + GAP)), Vector2(cell, cell))
		draw_rect(r, business_color(b), true)
		if b.status == Business.Status.FRONT:
			draw_rect(r, Color.WHITE, false, 1.5)
		elif b.status == Business.Status.DESTROYED:
			draw_line(r.position, r.end, Color(0.8, 0.15, 0.15), 1.5)
			draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), Color(0.8, 0.15, 0.15), 1.5)

	# Centre: reserved for an illegal racket.
	var centre := Rect2(Vector2(PAD + cell + GAP, PAD + cell + GAP), Vector2(cell, cell))
	draw_rect(centre, Color(0.16, 0.12, 0.12), true)
	draw_rect(centre, Color(0.35, 0.25, 0.25), false, 1.0)

	_draw_territory_edges()
	_draw_slot_overlays()

	if hovered:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 0.3, 0.18), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 0.3), false, 3.0)
	elif selected:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.10), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE, false, 2.5)


func _neighbour_owner(dx: int, dy: int) -> String:
	if grid == null:
		return ""
	var other := grid.get_block(block.grid_x + dx, block.grid_y + dy)
	return other.territory_owner_id() if other != null else ""


## A coloured line along each side of this block where its owner's territory
## ends (the neighbour belongs to someone else, to nobody, or is off the map).
func _draw_territory_edges() -> void:
	var owner_id := block.territory_owner_id()
	if owner_id == "":
		return
	var color := gang_color(owner_id)
	var w := TERRITORY_LINE_WIDTH
	var inset := w * 0.5
	if _neighbour_owner(0, -1) != owner_id:
		draw_line(Vector2(0, inset), Vector2(size.x, inset), color, w)
	if _neighbour_owner(0, 1) != owner_id:
		draw_line(Vector2(0, size.y - inset), Vector2(size.x, size.y - inset), color, w)
	if _neighbour_owner(-1, 0) != owner_id:
		draw_line(Vector2(inset, 0), Vector2(inset, size.y), color, w)
	if _neighbour_owner(1, 0) != owner_id:
		draw_line(Vector2(size.x - inset, 0), Vector2(size.x - inset, size.y), color, w)


func _draw_slot_overlays() -> void:
	var count := mini(RING.size(), block.businesses.size())
	if target_mode:
		for i in range(count):
			var r := slot_rect(i)
			if valid_slots.has(i):
				draw_rect(r.grow(0.5), Color(1, 1, 1, 0.85), false, 1.0)
			else:
				draw_rect(r, Color(0, 0, 0, 0.6), true)
	for i in marked_slots:
		var centre := slot_rect(i).get_center()
		draw_circle(centre, 4.5, Color(0, 0, 0, 0.8))
		draw_circle(centre, 3.0, Color(1.0, 0.9, 0.2))
	if block_marked:
		draw_colored_polygon(PackedVector2Array([Vector2(size.x - 14, 0), Vector2(size.x, 0), Vector2(size.x, 14)]), Color(1.0, 0.9, 0.2))
	if focus_slot >= 0 and focus_slot < count:
		draw_rect(slot_rect(focus_slot).grow(1.0), Color(1.0, 1.0, 0.3), false, 2.5)
	if hover_slot >= 0 and hover_slot < count:
		var hr := slot_rect(hover_slot).grow(1.0)
		if target_mode:
			if valid_slots.has(hover_slot):
				draw_rect(hr, Color(1.0, 1.0, 0.3, 0.3), true)
				draw_rect(hr, Color(1.0, 1.0, 0.3), false, 2.5)
			else:
				draw_rect(hr, Color(1.0, 0.3, 0.3), false, 2.0)
		else:
			draw_rect(hr, Color(1, 1, 1, 0.9), false, 1.5)
	if hot and not selected and not hovered:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.06), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.35), false, 1.0)
