extends RefCounted
class_name CityOutskirts
## The city beyond the map's edge: a few rows of ordinary blocks on every land
## side (IsoCityView.OUT_RINGS of them) and a far shore across the harbour,
## fading into darkness, so the map reads as one lit district of a much bigger
## city. Nothing out here can be picked or owned: these are not Blocks, only
## ground and sprites.
##
## The street grid carries on out here (IsoCityView.line_start / cell_start
## take indices below 0 and past the map's last line), so the streets meet the
## map's own, traffic drives out into the dark and back (IsoCityView._exits /
## _re_enter), and each block's buildings are drawn in the depth band of its
## diagonal like any block on the map. How dark a thing is comes from where it
## stands: IsoCityView.edge_light. The ground gets a black wash that deepens
## outwards (draw_dark), the buildings and traffic are dimmed one by one.
##
## The buildings are picked from the art of the nearest block on the map, so
## the docks carry on as warehouses and the tenements as tenements; the far
## shore is wharves and warehouses with a few tenements behind.

var view: IsoCityView
var _for: CityGrid = null
var _blocks: Array[Dictionary] = []   ## {cell, o, far, park, lots: [[lot, art, flip, lit, light]], trees: [[at, art, flip, width, light]]}
var _lots: Array = []                 ## every lot out here: [lot (u, v), art], for shadows
var _items: Array[Node2D] = []
var _lights_on := false

## Warehouses and yards: the waterfront rows and the far shore.
const INDUSTRIAL := ["sheet-05/wholesale-warehouse", "sheet-05/builders-yard", "sheet-05/waste-depot",
		"sheet-01/warehouse-yard", "sheet-05/vending-supplier"]
## Art the map itself may not load (the view loads these with its own).
const EXTRA_ART := ["sheet-01/warehouse-yard"]
const PARK_CHANCE := 0.08
const FAR_QUAY := -9.6                ## v of the far shore's quay edge (the water ends here)
const FAR_ROWS := 2
const QUAY_W := 0.32
const FRAME := 600.0                  ## lots of plain black beyond the outskirts, to the edge of any view


func _build() -> void:
	if _for == view.grid:
		return
	_for = view.grid
	_blocks.clear()
	_lots.clear()
	var grid := view.grid
	var count := maxi(grid.width, grid.height)
	var rings := IsoCityView.OUT_RINGS
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	for gy in range(0, count + rings):
		for gx in range(-rings, count + rings):
			if gx >= 0 and gx < count and gy < count:
				continue                      ## the map's own block
			var near := grid.get_block(clampi(gx, 0, grid.width - 1), clampi(gy, 0, grid.height - 1))
			var o := Vector2(view.cell_start(gx), view.cell_start(gy))
			var blk := {"cell": Vector2i(gx, gy), "o": o, "far": false, "park": false, "lots": [], "trees": []}
			if gy > 0 and rng.randf() < PARK_CHANCE:
				blk["park"] = true
				_plant(blk, rng)
			else:
				_fill(blk, _pool_near(near, gy == 0), rng)
			_blocks.append(blk)
	# the far shore: a quay and its street, then rows of warehouses
	var street := FAR_QUAY - QUAY_W - IsoCityView.SIDE_W
	var far_pool := INDUSTRIAL + INDUSTRIAL + IsoCityView.RESIDENCE_ART.slice(0, 6)
	for row in FAR_ROWS:
		var v0 := street - 3.0 - row * (3.0 + IsoCityView.SIDE_W)
		for gx in range(-rings, count + rings):
			var blk := {"cell": Vector2i(gx, -1 - row), "o": Vector2(view.cell_start(gx), v0), "far": true, "park": false,
					"lots": [], "trees": []}
			_fill(blk, _only_loaded(far_pool), rng)
			_blocks.append(blk)
	for blk: Dictionary in _blocks:
		for lot: Array in blk["lots"]:
			_lots.append([lot[0], lot[1]])


## The art a block out here is built from: what the nearest block on the map
## has (homes, shops, warehouses), never its one-off big buildings.
func _pool_near(near: Block, waterfront: bool) -> Array:
	var pool := []
	if near != null and not near.is_big():
		for b: Business in near.businesses:
			var art := view._art_for(b)
			if not IsoCityView.BIG_STANDINS.has(art):
				pool.append(art)
	if pool.size() < 4:
		pool.append_array(IsoCityView.RESIDENCE_ART)
	if waterfront or (near != null and near.zone == "docks"):
		pool.append_array(INDUSTRIAL)
		pool.append_array(INDUSTRIAL)
	return _only_loaded(pool)


func _only_loaded(pool: Array) -> Array:
	var out := pool.filter(func(a): return view._tex.has(a))
	if out.is_empty() and view._tex.has(IsoCityView.FALLBACK_ART):
		out.append(IsoCityView.FALLBACK_ART)
	return out


## Eight buildings round the block's yard, as on the map.
func _fill(blk: Dictionary, pool: Array, rng: RandomNumberGenerator) -> void:
	if pool.is_empty():
		return
	var o: Vector2 = blk["o"]
	for c: Vector2i in IsoCityView.RING:
		var lot := o + Vector2(c.x, c.y)
		var light := view.edge_light(lot + Vector2(0.5, 0.5))
		if light < 0.015:
			continue                          ## lost in the dark: not worth drawing
		var art: String = pool[rng.randi() % pool.size()]
		blk["lots"].append([lot, art, rng.randf() < 0.35, rng.randf() < 0.7, light])
	blk["lots"].sort_custom(func(a, b): return a[0].x + a[0].y < b[0].x + b[0].y)


## A small park: lawn and a few trees.
func _plant(blk: Dictionary, rng: RandomNumberGenerator) -> void:
	var arts := _only_loaded(IsoCityView.PARK_TREES)
	if arts.is_empty():
		return
	var o: Vector2 = blk["o"]
	for i in 7:
		var at := o + Vector2(rng.randf_range(0.4, 2.6), rng.randf_range(0.4, 2.6))
		var light := view.edge_light(at)
		if light < 0.015:
			continue
		blk["trees"].append([at, arts[rng.randi() % arts.size()], rng.randf() < 0.5, 0.42 * rng.randf_range(0.85, 1.15), light])
	blk["trees"].sort_custom(func(a, b): return a[0].x + a[0].y < b[0].x + b[0].y)


## Every building lot out here: [lot (u, v), art] (shadows).
func lots() -> Array:
	_build()
	return _lots


## The near corner of every block out here (lamps).
func corners() -> Array:
	_build()
	var out := []
	for blk: Dictionary in _blocks:
		if view.edge_light(blk["o"] + Vector2(1.5, 1.5)) > 0.05:
			out.append(blk["o"])
	return out


## Put each land block's buildings in its diagonal's depth band (bands[d + OUT_RINGS]).
func attach(bands: Array[Node2D]) -> void:
	_build()
	for item in _items:
		if is_instance_valid(item):
			item.queue_free()
	_items.clear()
	for blk: Dictionary in _blocks:
		if blk["far"]:
			continue                          ## the far shore is behind everything: its own layer
		var c: Vector2i = blk["cell"]
		var i := c.x + c.y + IsoCityView.OUT_RINGS
		if i < 0 or i >= bands.size():
			continue
		var item := Node2D.new()
		item.draw.connect(_draw_item.bind(item, blk))
		bands[i].add_child(item)
		item.use_parent_material = true
		_items.append(item)


## Night or day changed: the lit windows come or go. True if anything must redraw.
func set_lights(on: bool) -> bool:
	if on == _lights_on:
		return false
	_lights_on = on
	for item in _items:
		if is_instance_valid(item):
			item.queue_redraw()
	return true


func _draw_item(item: Node2D, blk: Dictionary) -> void:
	view._c = item
	_draw_block(blk)


## The far shore, back to front (into IsoCityView._far_layer, _c already set).
func draw_far() -> void:
	_build()
	var far := _blocks.filter(func(b): return b["far"])
	far.sort_custom(func(a, b): return a["cell"].x + a["cell"].y < b["cell"].x + b["cell"].y)
	for blk: Dictionary in far:
		_draw_block(blk)


func _draw_block(blk: Dictionary) -> void:
	view._in_band = true
	for t: Array in blk["trees"]:
		var tex: Texture2D = view._tex[t[1]]
		var w: float = IsoCityView.UNIT_W * t[3]
		var h := tex.get_height() * w / tex.get_width()
		var p := IsoCityView.world(t[0].x, t[0].y)
		var l: float = t[4]
		view._blit(tex, Rect2(Vector2(p.x - w * 0.5, p.y - h * 0.9), Vector2(w, h)), t[2],
				Color(IsoCityView.TREE_TINT.r * l, IsoCityView.TREE_TINT.g * l, IsoCityView.TREE_TINT.b * l, 1.0))
	var lights: bool = view.mood["lights"] > 0.01
	for lot: Array in blk["lots"]:
		var art: String = lot[1]
		var r := view._sprite_rect(art, lot[0], Vector2.ONE, lot[2])
		var l: float = lot[4]
		view._blit(view._tex[art], r, lot[2], IsoCityView.shade(l))
		if lights and lot[3] and view._lights.has(art):
			view._blit(view._lights[art], r, lot[2], Color(4.0 + l, l, l, 1.0))   ## lit windows, dimmer further out
	view._in_band = false


# ---------------------------------------------------------------- ground

## Streets, junctions, pavements and yards out here, and the far shore's quay:
## added to the view's ground batch (IsoCityView._draw_ground), so they share
## its draw calls. Drawn first, so the map's own ground lies over any overlap.
func draw_ground() -> void:
	_build()
	var count := maxi(view.grid.width, view.grid.height)
	var rings := IsoCityView.OUT_RINGS
	# streets: along v on u-lines, along u on v-lines, wherever they leave the map
	for k in range(-rings, count + rings + 1):
		for seg in range(0, count + rings):
			if k >= 0 and k <= count and seg < count:
				continue
			view._road_seg(true, k, view.cell_start(seg), view.line_start(seg + 1))
	for k in range(0, count + rings + 1):
		for seg in range(-rings, count + rings):
			if k <= count and seg >= 0 and seg < count:
				continue
			view._road_seg(false, k, view.cell_start(seg), view.line_start(seg + 1))
	# tram tracks carry on along the avenues that leave the map
	var gauge := IsoCityView.TRAM_TRACKS.y - IsoCityView.TRAM_TRACKS.x
	var tw := IsoCityView.TRACK_OFFSET * 2.0 / gauge
	var n := view._span()
	var reach := view.out_reach()
	view._pass = 10
	for k in range(count + 1):
		if not view.is_avenue(k):
			continue
		var tx0 := view.line_mid(k) - IsoCityView.TRACK_OFFSET - IsoCityView.TRAM_TRACKS.x * tw
		view._strip(false, tx0, tx0 + tw, -reach, 0.0, "tram", 0.0, 1.0, tw, 0.08)
		view._strip(false, tx0, tx0 + tw, n, n + reach, "tram", 0.0, 1.0, tw, 0.08)
		view._strip(true, tx0, tx0 + tw, n, n + reach, "tram", 0.0, 1.0, tw, 0.08)
	# junctions
	for ju in range(-rings, count + rings + 1):
		for jv in range(0, count + rings + 1):
			if ju >= 0 and ju <= count and jv <= count:
				continue
			var arms := view._arms(ju, jv)
			if arms > 0:
				view._paint(view.line_start(ju) - 0.1, view.line_start(jv) - 0.1, view.line_width(ju) + 0.2,
						view.line_width(jv) + 0.2, "flags", IsoCityView.COBBLE)
				view._junction_piece(ju, jv, arms)
	# blocks: pavement, then the yard or park, footpaths all round
	for blk: Dictionary in _blocks:
		var o: Vector2 = blk["o"]
		var c: Vector2i = blk["cell"]
		var e := IsoCityView.WALK + 0.06
		view._pass = 1
		view._paint(o.x - e, o.y - e, 3 + e * 2, 3 + e * 2, "slabs", IsoCityView.KERB)
		view._pass = 2
		if blk["park"]:
			view._paint(o.x, o.y, 3, 3, "grass", IsoCityView.GRASS)
		else:
			var yard := "yard" if (c.x + c.y) % 2 == 0 else "cinder"
			view._quad(o.x + 1, o.y + 1, 1, 1, yard, posmod(c.x * 3 + c.y, 4))
			view._pass = 3
			var dim := Color(0.0, 0.0, 0.03, IsoCityView.ALLEY_SHADE)
			view._quad_add("alley", null, view._diamond(o.x + 0.06, o.y + 0.06, 2.88, 2.88), view._cols4(dim), PackedVector2Array())
		view._pass = 11
		if blk["far"]:
			view._footpaths_round(o, c.x, 99, true, true, true, true)   ## 99: a side street's footpath both ways
		else:
			view._footpaths_round(o, c.x, c.y, true, true, true, true)
	_draw_far_ground()


## The far shore's quay wall and flags, its waterfront street, and the streets
## between its rows of blocks.
func _draw_far_ground() -> void:
	var count := maxi(view.grid.width, view.grid.height)
	var rings := IsoCityView.OUT_RINGS
	var u0 := view.cell_start(-rings - 1)
	var u1 := view.line_start(count + rings + 1)
	view._pass = 1
	view._quad_add("quay-wall", null, PackedVector2Array([IsoCityView.world(u0, FAR_QUAY), IsoCityView.world(u1, FAR_QUAY),
			IsoCityView.world(u1, FAR_QUAY) + Vector2(0, 9), IsoCityView.world(u0, FAR_QUAY) + Vector2(0, 9)]),
			view._cols4(Color(0.30, 0.28, 0.26)), PackedVector2Array())
	view._pass = 2
	view._paint(u0, FAR_QUAY - QUAY_W, u1 - u0, QUAY_W, "flags", IsoCityView.COBBLE)
	var sw := IsoCityView.SIDE_W
	var street := FAR_QUAY - QUAY_W - sw
	for row in FAR_ROWS + 1:
		var a := street - row * (3.0 + sw)        ## the street along u in front of row `row`
		_far_road(false, a, u0, u1)
	for k in range(-rings, count + rings + 1):
		var a := view.line_start(k)
		var w := view.line_width(k)
		var piece := w / (IsoCityView.ROAD_KERB.y - IsoCityView.ROAD_KERB.x)
		var x0 := a - IsoCityView.ROAD_KERB.x * piece
		for row in FAR_ROWS:
			var t1 := street - row * (3.0 + sw)
			var t0 := t1 - 3.0
			view._pass = 5
			view._strip(true, x0, x0 + piece, t0, t1, "road", 0.0, 1.0, piece)
			view._pass = 6
			view._strip(true, a + 0.03, a + w - 0.03, t0, t1, "setts", 0.0, 1.0, w, 0.03)
		for row in FAR_ROWS + 1:
			var jv := street - row * (3.0 + sw)
			view._pass = 7
			var span := IsoCityView.PIECE_KERB.y - IsoCityView.PIECE_KERB.x
			view._quad(a - IsoCityView.PIECE_KERB.x * w / span, jv - IsoCityView.PIECE_KERB.x * sw / span, w / span, sw / span,
					"setts-cross", 0)


## A side street along u (or v) with its near kerb at a, from t0 to t1.
func _far_road(along_v: bool, a: float, t0: float, t1: float) -> void:
	var w := IsoCityView.SIDE_W
	var piece := w / (IsoCityView.ROAD_KERB.y - IsoCityView.ROAD_KERB.x)
	var x0 := a - IsoCityView.ROAD_KERB.x * piece
	view._pass = 5
	view._strip(along_v, x0, x0 + piece, t0, t1, "road", 0.0, 1.0, piece)
	view._pass = 6
	view._strip(along_v, a + 0.03, a + w - 0.03, t0, t1, "setts", 0.0, 1.0, w, 0.03)


# ---------------------------------------------------------------- the dark

## A black wash over the ground that deepens with distance from the map (one
## vertex every lot, so it follows edge_light closely), then plain black out to
## the edge of any view. Drawn once; the camera only moves it.
func draw_dark(canvas: CanvasItem) -> void:
	var n := view._span()
	var reach := view.out_reach()
	var u0 := -reach
	var u1 := n + reach
	var v0 := IsoCityView.HARBOUR_EDGE - reach
	var v1 := n + reach
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var step := 1.0
	var nu := ceili((u1 - u0) / step)
	var nv := ceili((v1 - v0) / step)
	for iv in nv:
		for iu in nu:
			var a := Vector2(u0 + iu * step, v0 + iv * step)
			var corners := [a, a + Vector2(step, 0), a + Vector2(step, step), a + Vector2(0, step)]
			var dark := []
			var any := false
			for q: Vector2 in corners:
				var d := 1.0 - view.edge_light(q)
				dark.append(d)
				any = any or d > 0.002
			if not any:
				continue
			for q: Vector2 in corners:
				pts.append(IsoCityView.world(q.x, q.y))
			for d: float in dark:
				cols.append(Color(0, 0, 0, d))
	# black frame beyond: four big quads round the faded ring
	var frame := [
		[Vector2(u0 - FRAME, v0 - FRAME), Vector2(u1 + FRAME, v0)],
		[Vector2(u0 - FRAME, v1), Vector2(u1 + FRAME, v1 + FRAME)],
		[Vector2(u0 - FRAME, v0), Vector2(u0, v1)],
		[Vector2(u1, v0), Vector2(u1 + FRAME, v1)],
	]
	for f: Array in frame:
		var a: Vector2 = f[0]
		var b: Vector2 = f[1]
		for q: Vector2 in [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]:
			pts.append(IsoCityView.world(q.x, q.y))
			cols.append(Color.BLACK)
	if pts.is_empty():
		return
	var idx := PackedInt32Array()
	for q in range(0, pts.size(), 4):
		idx.append_array([q, q + 1, q + 2, q, q + 2, q + 3])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), idx, pts, cols)
