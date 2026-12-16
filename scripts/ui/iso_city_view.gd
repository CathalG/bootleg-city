extends Control
class_name IsoCityView
## The city drawn in isometric. Reads the same CityGrid / Block / Business data
## as the old flat BlockView grid and never changes it: main.gd asks it what is
## under the mouse (pick) and tells it what to highlight.
##
## Layout: each block is 3x3 lots (8 businesses round the edge, the centre
## reserved for a racket), ringed by a pavement and a street on every side,
## streets meeting at junctions. Positions are in "units" (one lot wide):
## block bx starts at ROAD + bx * PITCH; streets fill the gaps, including a
## street round the outside of the city.
##
## Controls handled here: mouse wheel zooms, middle-drag or WASD/arrow keys pan,
## Home refits the whole city. Left/right click and drag stay with main.gd.

const UNIT_W := 128.0              ## width of one lot diamond at zoom 1
const UNIT_H := 64.0
const ROAD := 2.0                  ## street width, in lots
const PITCH := 3.0 + ROAD          ## one block plus the street on its north-west side
const WALK := 0.16                 ## pavement round each block, in lots
const RING := [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1),
	Vector2i(2, 2), Vector2i(1, 2), Vector2i(0, 2), Vector2i(0, 1),
]
const ART := "res://assets/art/sprites/sheet-01/"
## Stand-in art by business category until each business type has its own building.
const CATEGORY_ART := {
	"office": "tenement-fire-escapes",
	"hospitality": "speakeasy-corner",
	"service": "tenement-fire-escapes",
	"construction": "warehouse-yard",
	"finance": "bank",
	"residence": "brownstone-row",
}
const BASE_DROP := 0.07
const BUILDING_SCALE := 0.86       ## buildings a little narrower than their lot, so pavement and street show            ## sprites' painted pavement sits slightly below the lot's bottom corner

const ASPHALT := Color(0.17, 0.18, 0.19)
const KERB := Color(0.55, 0.53, 0.49)
const YARD := Color(0.27, 0.25, 0.22)
const ROAD_PAINT := Color(0.92, 0.85, 0.55, 0.55)
const JUNCTION := Color(0.17, 0.18, 0.19)
const ZEBRA := Color(0.88, 0.86, 0.80, 0.35)

signal view_moved   ## zoom or pan changed: what is under the mouse may have changed

var grid: CityGrid

# --- state main.gd sets before queue_redraw()
var selected_ids := {}             ## block_id -> true
var focus_block_id := ""           ## highlighted from a list entry
var focus_slot := -1
var hot_block_id := ""             ## block under the mouse
var hot_slot := -1
var target_mode := false
var valid_slots := {}              ## block_id -> Array[int] (target mode only)
var marked_slots := {}             ## block_id -> Array[int] with queued orders
var marked_blocks := {}            ## block_id -> true (block-level order queued)

# --- camera
var zoom := 0.5
var pan := Vector2.ZERO            ## screen position of world origin
var _panning := false
var _add_mode := false
var _last_mouse := Vector2.ZERO            ## Ctrl/Shift held: show a "+" by the cursor
var _fitted := false

# --- building card (click a building to inspect it)
var inspect_block: Block = null
var inspect_slot := -1
var _card: PanelContainer
var _card_text: RichTextLabel

var _tex := {}                     ## art name -> Texture2D
var _img := {}                     ## art name -> Image (hit testing)
var _sil := {}                     ## art name -> white silhouette Texture2D
var _font: Font


static func gang_color(gang_id: String) -> Color:
	match gang_id:
		"player": return Color(0.25, 0.75, 1.0)
		"ai_0": return Color(1.0, 0.25, 0.3)
		"ai_1": return Color(0.3, 1.0, 0.45)
		"ai_2": return Color(0.9, 0.35, 1.0)
	return Color(0.6, 0.6, 0.6)


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK
	_font = get_theme_default_font()
	for art_name in CATEGORY_ART.values():
		if _tex.has(art_name):
			continue
		var tex: Texture2D = load(ART + art_name + ".png")
		if tex == null:
			push_warning("Missing art: " + art_name)
			continue
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var sil := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				sil.set_pixel(x, y, Color(1, 1, 1, img.get_pixel(x, y).a))
		_tex[art_name] = tex
		_img[art_name] = img
		_sil[art_name] = ImageTexture.create_from_image(sil)
	resized.connect(_on_resized)
	_build_card()


func _build_card() -> void:
	_card = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.09, 0.94)
	style.border_color = Color(0.85, 0.7, 0.4)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 6
	_card.add_theme_stylebox_override("panel", style)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_text = RichTextLabel.new()
	_card_text.bbcode_enabled = true
	_card_text.fit_content = true
	_card_text.scroll_active = false
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.custom_minimum_size = Vector2(300, 0)
	_card_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_card_text)
	_card.visible = false
	add_child(_card)


## Show the card above a building. `bbcode` comes from main.gd, which knows the game state.
func inspect(block: Block, slot: int, bbcode: String) -> void:
	inspect_block = block
	inspect_slot = slot
	_card_text.text = bbcode
	_card.visible = true
	_card.reset_size()
	_place_card()
	queue_redraw()


func close_card() -> void:
	inspect_block = null
	inspect_slot = -1
	_card.visible = false
	queue_redraw()


func _place_card() -> void:
	if inspect_block == null:
		return
	var lot := _lot_units(inspect_block, inspect_slot)
	var b: Business = inspect_block.businesses[inspect_slot]
	var art := _art_for(b)
	var top := world(lot.x + 0.5, lot.y + 0.5)
	if b.status != Business.Status.DESTROYED and _tex.has(art):
		top = _sprite_rect(art, lot).position + Vector2(UNIT_W * 0.5, 0)
	var anchor := to_screen(top)
	var cs := _card.get_combined_minimum_size()
	var pos := anchor + Vector2(-cs.x * 0.5, -cs.y - 22)
	if pos.y < 6:
		pos.y = anchor.y + 40 + (_sprite_rect(art, lot).size.y * zoom if _tex.has(art) else 0.0)
	pos.x = clampf(pos.x, 6, maxf(6, size.x - cs.x - 6))
	pos.y = clampf(pos.y, 6, maxf(6, size.y - cs.y - 6))
	_card.position = pos
	_card.size = cs

# ---------------------------------------------------------------- geometry

static func world(u: float, v: float) -> Vector2:
	return Vector2((u - v) * UNIT_W * 0.5, (u + v) * UNIT_H * 0.5)


func to_screen(p: Vector2) -> Vector2:
	return p * zoom + pan


func to_world(s: Vector2) -> Vector2:
	return (s - pan) / zoom


## Unit coordinates (u, v) under a screen position.
func units_at(s: Vector2) -> Vector2:
	var p := to_world(s)
	var a := p.x / (UNIT_W * 0.5)
	var b := p.y / (UNIT_H * 0.5)
	return Vector2((a + b) * 0.5, (b - a) * 0.5)


func _span() -> float:
	return maxi(grid.width, grid.height) * PITCH + ROAD


func _origin(block: Block) -> Vector2:
	return Vector2(ROAD + block.grid_x * PITCH, ROAD + block.grid_y * PITCH)


func _lot_units(block: Block, slot: int) -> Vector2:
	var c: Vector2i = RING[slot]
	return _origin(block) + Vector2(c.x, c.y)


func _diamond(u: float, v: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([world(u, v), world(u + w, v), world(u + w, v + h), world(u, v + h)])


func _art_for(b: Business) -> String:
	return CATEGORY_ART.get(BusinessDefs.TABLE.get(b.econ_type, {}).get("category", "service"), "tenement-fire-escapes")


## Mirror some buildings so a street of the same stand-in art looks less repetitive.
func _flipped(block: Block, slot: int) -> bool:
	return ((block.grid_x * 7 + block.grid_y * 13 + slot * 5) % 3) == 0


func _sprite_rect(art_name: String, lot: Vector2) -> Rect2:
	var tex: Texture2D = _tex[art_name]
	var w := UNIT_W * BUILDING_SCALE
	var h := tex.get_height() * w / tex.get_width()
	var centre := world(lot.x + 0.5, lot.y + 0.5)
	var base := centre.y + UNIT_H * (0.5 + BASE_DROP) * BUILDING_SCALE
	return Rect2(Vector2(centre.x - w * 0.5, base - h), Vector2(w, h))


# ---------------------------------------------------------------- picking

## What is under a screen position: {"block": Block or null, "slot": int}.
## Buildings are hit by their painted pixels, front-most first, so clicking a
## tall building's roof picks that building and not the lot behind it.
func pick(s: Vector2) -> Dictionary:
	if grid == null:
		return {"block": null, "slot": -1}
	var p := to_world(s)
	var best_depth := -1.0
	var hit := {"block": null, "slot": -1}
	for block: Block in grid.blocks.values():
		for i in range(mini(RING.size(), block.businesses.size())):
			var b: Business = block.businesses[i]
			if b.status == Business.Status.DESTROYED:
				continue
			var art := _art_for(b)
			if not _tex.has(art):
				continue
			var lot := _lot_units(block, i)
			var r := _sprite_rect(art, lot)
			if not r.has_point(p) or lot.x + lot.y <= best_depth:
				continue
			var img: Image = _img[art]
			var fx := (p.x - r.position.x) / r.size.x
			if _flipped(block, i):
				fx = 1.0 - fx
			var px := clampi(int(fx * img.get_width()), 0, img.get_width() - 1)
			var py := clampi(int((p.y - r.position.y) / r.size.y * img.get_height()), 0, img.get_height() - 1)
			if img.get_pixel(px, py).a > 0.5:
				best_depth = lot.x + lot.y
				hit = {"block": block, "slot": i}
	if hit["block"] != null:
		return hit
	# Ground: which lot or street is under the mouse.
	var uv := units_at(s)
	if uv.x < 0.0 or uv.y < 0.0 or uv.x > _span() or uv.y > _span():
		return hit
	# Each half of a street belongs to the block beside it.
	var bx := clampi(int(floor((uv.x - ROAD * 0.5) / PITCH)), 0, grid.width - 1)
	var by := clampi(int(floor((uv.y - ROAD * 0.5) / PITCH)), 0, grid.height - 1)
	var block := grid.get_block(bx, by)
	if block == null:
		return hit
	var local := uv - _origin(block)
	if local.x < 0.0 or local.y < 0.0 or local.x >= 3.0 or local.y >= 3.0:
		return {"block": block, "slot": -1}   ## street or pavement
	var slot := RING.find(Vector2i(int(local.x), int(local.y)))
	return {"block": block, "slot": slot}


## Blocks in the grid rectangle between two screen points (for drag-select).
func blocks_between(a: Vector2, b: Vector2) -> Array[Block]:
	var out: Array[Block] = []
	var pa := pick(a)
	var pb := pick(b)
	var ba: Block = pa["block"]
	var bb: Block = pb["block"]
	if ba == null and bb == null:
		return out
	if ba == null:
		ba = bb
	if bb == null:
		bb = ba
	for y in range(mini(ba.grid_y, bb.grid_y), maxi(ba.grid_y, bb.grid_y) + 1):
		for x in range(mini(ba.grid_x, bb.grid_x), maxi(ba.grid_x, bb.grid_x) + 1):
			var blk := grid.get_block(x, y)
			if blk != null:
				out.append(blk)
	return out


# ---------------------------------------------------------------- camera

func fit_city() -> void:
	if grid == null or size.x < 10.0:
		return
	var n := _span()
	var map_w := n * UNIT_W
	var map_h := n * UNIT_H
	zoom = clampf(minf((size.x - 20.0) / map_w, (size.y - 20.0) / map_h), 0.15, 2.0)
	pan = Vector2(size.x * 0.5, (size.y - map_h * zoom) * 0.5)
	_fitted = true
	queue_redraw()
	view_moved.emit()


func _on_resized() -> void:
	if not _fitted:
		fit_city()
	queue_redraw()


func _zoom_at(s: Vector2, factor: float) -> void:
	var before := to_world(s)
	zoom = clampf(zoom * factor, 0.15, 2.0)
	pan = s - before * zoom
	queue_redraw()
	view_moved.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_at(event.position, 1.12)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_at(event.position, 1.0 / 1.12)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = event.pressed
			accept_event()
	elif event is InputEventMouseMotion and _panning:
		pan += event.relative
		queue_redraw()
		view_moved.emit()
		accept_event()


func _process(delta: float) -> void:
	var add := not target_mode and (Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_META))
	if add != _add_mode or (add and get_local_mouse_position() != _last_mouse):
		_add_mode = add
		_last_mouse = get_local_mouse_position()
		queue_redraw()
	var d := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		d.x += 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		d.x -= 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		d.y += 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		d.y -= 1
	if Input.is_key_pressed(KEY_HOME):
		fit_city()
	if d != Vector2.ZERO:
		pan += d * 900.0 * delta
		queue_redraw()
		view_moved.emit()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.13, 0.13))
	if grid == null:
		return
	draw_set_transform(pan, 0.0, Vector2(zoom, zoom))
	_draw_ground()
	_draw_territory_wash()
	_draw_block_highlights()
	_draw_buildings()
	_draw_territory_edges()
	draw_set_transform(Vector2.ZERO)
	_draw_markers()
	if _card != null and _card.visible:
		_place_card()
	if _add_mode and Rect2(Vector2.ZERO, size).has_point(_last_mouse):
		var c := _last_mouse + Vector2(18, 18)
		draw_circle(c, 9.0, Color(0, 0, 0, 0.8))
		draw_circle(c, 7.5, Color(0.3, 0.85, 0.4))
		draw_line(c + Vector2(-4.5, 0), c + Vector2(4.5, 0), Color.WHITE, 2.0)
		draw_line(c + Vector2(0, -4.5), c + Vector2(0, 4.5), Color.WHITE, 2.0)


func _draw_ground() -> void:
	var n := _span()
	var count := maxi(grid.width, grid.height)
	var px := 1.0 / zoom
	draw_colored_polygon(_diamond(0, 0, n, n), ASPHALT)
	# Dashed centre lines along every street, between junctions.
	for k in range(count + 1):
		var c := k * PITCH + ROAD * 0.5
		for seg in range(count):
			var t := seg * PITCH + ROAD + 0.15
			while t < (seg + 1) * PITCH - 0.15:
				draw_line(world(c, t), world(c, t + 0.35), ROAD_PAINT, 2.0 * px)
				draw_line(world(t, c), world(t + 0.35, c), ROAD_PAINT, 2.0 * px)
				t += 0.7
	# Junctions: a slightly worn square with a zebra crossing on each arm.
	for ju in range(count + 1):
		for jv in range(count + 1):
			draw_colored_polygon(_diamond(ju * PITCH, jv * PITCH, ROAD, ROAD), JUNCTION)
			_draw_crossings(ju * PITCH, jv * PITCH, px)
	# Pavement ringing each block, then the racket yard in its centre.
	for block: Block in grid.blocks.values():
		var o := _origin(block)
		draw_colored_polygon(_diamond(o.x - WALK - 0.04, o.y - WALK - 0.04, 3 + (WALK + 0.04) * 2, 3 + (WALK + 0.04) * 2), KERB.darkened(0.35))
		draw_colored_polygon(_diamond(o.x - WALK, o.y - WALK, 3 + WALK * 2, 3 + WALK * 2), KERB)
		draw_colored_polygon(_diamond(o.x + 1, o.y + 1, 1, 1), YARD)   ## racket site


## Zebra stripes just outside the junction whose corner is (ju, jv), on every
## arm that leads to more street. Stripes run with the traffic, across the road.
func _draw_crossings(ju: float, jv: float, px: float) -> void:
	var n := _span()
	var w := 4.0 * px
	for side in [-1, 1]:
		var a: float = ju + (ROAD + 0.06 if side > 0 else -0.36)      ## arm along u
		if a > 0.0 and a + 0.3 < n:
			var s := 0.14
			while s < ROAD - 0.1:
				draw_line(world(a, jv + s), world(a + 0.3, jv + s), ZEBRA, w)
				s += 0.15
		var b: float = jv + (ROAD + 0.06 if side > 0 else -0.36)      ## arm along v
		if b > 0.0 and b + 0.3 < n:
			var t := 0.14
			while t < ROAD - 0.1:
				draw_line(world(ju + t, b), world(ju + t, b + 0.3), ZEBRA, w)
				t += 0.15


func _block_poly(block: Block, grow: float) -> PackedVector2Array:
	var u0 := _origin(block).x - grow
	var v0 := _origin(block).y - grow
	return _diamond(u0, v0, 3 + grow * 2.0, 3 + grow * 2.0)


## Owned ground gets a faint wash of the gang's colour, reaching to the middle
## of the street so neighbouring blocks of one gang read as a single territory.
func _draw_territory_wash() -> void:
	for block: Block in grid.blocks.values():
		var owner_id := block.territory_owner_id()
		if owner_id == "":
			continue
		var c := gang_color(owner_id)
		draw_colored_polygon(_block_poly(block, ROAD * 0.5), Color(c.r, c.g, c.b, 0.16))


func _draw_block_highlights() -> void:
	var px := 1.0 / zoom
	for block: Block in grid.blocks.values():
		var poly := _block_poly(block, WALK + 0.08)
		poly.append(poly[0])
		if block.block_id == focus_block_id:
			draw_colored_polygon(_block_poly(block, WALK + 0.08), Color(1, 1, 0.3, 0.18))
			draw_polyline(poly, Color(1, 1, 0.3), 3.0 * px)
		elif selected_ids.has(block.block_id):
			draw_colored_polygon(_block_poly(block, WALK + 0.08), Color(1, 1, 1, 0.12))
			draw_polyline(poly, Color.WHITE, 2.5 * px)
		elif block.block_id == hot_block_id:
			draw_polyline(poly, Color(1, 1, 1, 0.45), 1.5 * px)
		if marked_blocks.has(block.block_id):
			var top := world(_origin(block).x, _origin(block).y)
			draw_colored_polygon(PackedVector2Array([top, top + Vector2(0, -34), top + Vector2(22, -27), top + Vector2(0, -20)]), Color(1, 0.9, 0.2))
			draw_line(top, top + Vector2(0, -34), Color(0.1, 0.1, 0.1), 2.0)


func _draw_buildings() -> void:
	var lots := []
	for block: Block in grid.blocks.values():
		for i in range(mini(RING.size(), block.businesses.size())):
			var lot := _lot_units(block, i)
			lots.append([lot.x + lot.y, block, i])
	lots.sort_custom(func(a, b): return a[0] < b[0])
	for e in lots:
		_draw_building(e[1], e[2])


func _draw_building(block: Block, i: int) -> void:
	var b: Business = block.businesses[i]
	var lot := _lot_units(block, i)
	if b.status == Business.Status.DESTROYED:
		_draw_rubble(lot)
		return
	var art := _art_for(b)
	if not _tex.has(art):
		draw_colored_polygon(_diamond(lot.x + 0.1, lot.y + 0.1, 0.8, 0.8), Color(0.5, 0.4, 0.35))
		return
	var r := _sprite_rect(art, lot)
	var flip := _flipped(block, i)

	var outline := Color(0, 0, 0, 0)
	var tint := Color.WHITE
	var here := block.block_id
	var valid: bool = valid_slots.get(here, []).has(i)
	if target_mode:
		if not valid:
			tint = Color(0.35, 0.35, 0.42)
		if here == hot_block_id and i == hot_slot:
			outline = Color(1, 1, 0.3) if valid else Color(1, 0.3, 0.3)
		elif valid:
			outline = Color(1, 1, 1, 0.55)
	elif here == hot_block_id and i == hot_slot:
		outline = Color.WHITE
	elif here == focus_block_id and focus_slot < 0:
		outline = Color(1, 1, 0.3, 0.85)       ## whole block picked from a list
	elif selected_ids.has(here):
		outline = Color(1, 1, 1, 0.85)         ## every building in a selected block
	elif here == hot_block_id:
		outline = Color(1, 1, 1, 0.3)          ## block under the mouse
	if here == focus_block_id and i == focus_slot:
		outline = Color(1, 1, 0.3)
	if inspect_block == block and i == inspect_slot and not target_mode:
		outline = Color(0.95, 0.75, 0.35)
	if outline.a > 0.0:
		var o := 2.5 / zoom
		for off in [Vector2(-o, 0), Vector2(o, 0), Vector2(0, -o), Vector2(0, o), Vector2(-o, -o), Vector2(o, o), Vector2(-o, o), Vector2(o, -o)]:
			_blit(_sil[art], Rect2(r.position + off, r.size), flip, outline)
	_blit(_tex[art], r, flip, tint)


func _blit(tex: Texture2D, r: Rect2, flip: bool, modulate_color: Color) -> void:
	if not flip:
		draw_texture_rect(tex, r, false, modulate_color)
		return
	# Mirror about the sprite's own centre line. (A negative-width rect does not
	# mirror in place: Godot draws it one sprite-width off to the side.)
	var base := Transform2D(0.0, Vector2(zoom, zoom), 0.0, pan)
	var mirror := Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(2.0 * r.get_center().x, 0))
	draw_set_transform_matrix(base * mirror)
	draw_texture_rect(tex, r, false, modulate_color)
	draw_set_transform_matrix(base)


func _draw_rubble(lot: Vector2) -> void:
	draw_colored_polygon(_diamond(lot.x + 0.08, lot.y + 0.08, 0.84, 0.84), Color(0.16, 0.13, 0.12))
	var c := world(lot.x + 0.5, lot.y + 0.5)
	for k in 6:
		var off := Vector2(((k * 37) % 50) - 25, ((k * 23) % 24) - 12)
		draw_rect(Rect2(c + off, Vector2(10 + (k % 3) * 4, 5)), Color(0.33, 0.24, 0.20))
	draw_circle(c + Vector2(4, -6), 7.0, Color(0.9, 0.35, 0.1, 0.55))


## The neon border: a glowing line on each side of a block where its owner's
## territory ends, drawn over the buildings so it is never hidden.
func _draw_territory_edges() -> void:
	var px := 1.0 / zoom
	for block: Block in grid.blocks.values():
		var owner_id := block.territory_owner_id()
		if owner_id == "":
			continue
		var c := gang_color(owner_id)
		var inset := 0.12
		var o := _origin(block)
		var u0 := o.x - ROAD * 0.5 + inset
		var v0 := o.y - ROAD * 0.5 + inset
		var u1 := o.x + 3.0 + ROAD * 0.5 - inset
		var v1 := o.y + 3.0 + ROAD * 0.5 - inset
		var sides := []
		if _neighbour_owner(block, 0, -1) != owner_id:
			sides.append([world(u0, v0), world(u1, v0)])
		if _neighbour_owner(block, 0, 1) != owner_id:
			sides.append([world(u0, v1), world(u1, v1)])
		if _neighbour_owner(block, -1, 0) != owner_id:
			sides.append([world(u0, v0), world(u0, v1)])
		if _neighbour_owner(block, 1, 0) != owner_id:
			sides.append([world(u1, v0), world(u1, v1)])
		for s in sides:
			draw_line(s[0], s[1], Color(c.r, c.g, c.b, 0.12), 14.0 * px)
			draw_line(s[0], s[1], Color(c.r, c.g, c.b, 0.30), 7.0 * px)
			draw_line(s[0], s[1], c.lightened(0.45), 2.5 * px)


func _neighbour_owner(block: Block, dx: int, dy: int) -> String:
	var other := grid.get_block(block.grid_x + dx, block.grid_y + dy)
	return other.territory_owner_id() if other != null else ""


## Status pins above each building, drawn at a fixed screen size.
func _draw_markers() -> void:
	var r_px := clampf(5.0 * zoom / 0.5, 3.0, 7.0)
	for block: Block in grid.blocks.values():
		var marks: Array = marked_slots.get(block.block_id, [])
		for i in range(mini(RING.size(), block.businesses.size())):
			var b: Business = block.businesses[i]
			var lot := _lot_units(block, i)
			var anchor := world(lot.x + 0.5, lot.y + 0.5)
			var art := _art_for(b)
			if b.status != Business.Status.DESTROYED and _tex.has(art):
				anchor = _sprite_rect(art, lot).position + Vector2(UNIT_W * 0.5, 0)
			var s := to_screen(anchor) + Vector2(0, -r_px - 2)
			match b.status:
				Business.Status.PAYING:
					draw_circle(s, r_px + 1.5, Color(0, 0, 0, 0.75))
					draw_circle(s, r_px, gang_color(b.owner_gang_id))
				Business.Status.FRONT:
					var d := r_px + 3.0
					var dia := PackedVector2Array([s + Vector2(0, -d), s + Vector2(d, 0), s + Vector2(0, d), s + Vector2(-d, 0)])
					draw_colored_polygon(dia, Color.WHITE)
					dia = PackedVector2Array([s + Vector2(0, -d + 2), s + Vector2(d - 2, 0), s + Vector2(0, d - 2), s + Vector2(-d + 2, 0)])
					draw_colored_polygon(dia, gang_color(b.owner_gang_id))
				Business.Status.RESISTING:
					draw_circle(s, r_px + 1.5, Color(0, 0, 0, 0.75))
					draw_circle(s, r_px, Color(1.0, 0.55, 0.1))
					draw_string(_font, s + Vector2(-r_px * 0.3, r_px * 0.6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r_px * 1.7), Color.BLACK)
				Business.Status.DESTROYED:
					var x := r_px * 0.8
					draw_line(s + Vector2(-x, -x), s + Vector2(x, x), Color(0.9, 0.15, 0.15), 3.0)
					draw_line(s + Vector2(-x, x), s + Vector2(x, -x), Color(0.9, 0.15, 0.15), 3.0)
			if marks.has(i):
				var m := s + Vector2(r_px + 6, -r_px)
				draw_circle(m, 5.0, Color(0, 0, 0, 0.8))
				draw_circle(m, 3.5, Color(1.0, 0.9, 0.2))
