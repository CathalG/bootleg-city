extends RefCounted
class_name TerritoryPaint
## Painted territory for IsoCityView. Instead of colouring whole blocks, every
## business or home a gang controls drops a soft blob of influence on a small
## field texture (one half-float RGBA channel per gang, a few texels per lot). The shader
## (territory_paint.gdshader) draws the field's contour, so each gang's turf
## has rounded borders that hug its buildings, merges across a side street when
## both sides are held, and fills a block in as more of it falls. Holdouts go
## in a second texture. The field is rebuilt only when control changes (a few
## ms, once a week); after that it is one quad on the ground and one over the
## buildings, whatever the zoom, and a change eases in on the GPU alone.

const GANGS := ["player", "ai_0", "ai_1", "ai_2"]   ## channel order R, G, B, A
const RES := 3.0          ## field texels per lot
const PAD := 2.5          ## field margin round the city, in lots
const RADIUS := 2.0       ## reach of one building's blob, in lots
const W_PAYING := 1.0
const W_FRONT := 1.5      ## a front (and the HQ) holds its ground harder
const W_RACKET := 0.4     ## a racket in a front adds to it
const W_HOME := 0.8       ## a home that pays is a little lighter than a shop
const GAP_LEVEL := 0.5    ## below this a texel is outside the turf (the shader's threshold)
const GAP_FILL := 1.0     ## what an enclosed gap is raised to
const W_HOLDOUT := 1.6    ## size of a holdout's brown patch; the shader cuts it out of every gang's turf
const EASE := 0.9         ## seconds for a change to spread
const FLASH := 1.8        ## seconds freshly taken ground glows

var fill_mat: ShaderMaterial      ## on the ground, under the buildings
var edge_mat: ShaderMaterial      ## over the buildings: border lines only
var size := Vector2i.ZERO
var extent := 0.0                 ## field side, in lots
var sig := 0                      ## what the field was last built from
var blend := 1.0
var flash := 0.0
var build_ms := 0.0

var plan: Array = []              ## [[block_id, slot], ...] the week's orders would win: hatched

var _plan_sig := 0
var _tex_new: ImageTexture
var _tex_old: ImageTexture
var _tex_unrest: ImageTexture
var _acc := PackedFloat32Array()    ## working field while building (helpers edit it in place)


func _init() -> void:
	var shader := preload("res://scripts/ui/territory_paint.gdshader")
	fill_mat = ShaderMaterial.new()
	fill_mat.shader = shader
	edge_mat = ShaderMaterial.new()
	edge_mat.shader = shader
	edge_mat.set_shader_parameter("mode", 1.0)
	for m in [fill_mat, edge_mat]:
		for i in GANGS.size():
			m.set_shader_parameter("col%d" % i, IsoCityView.gang_color(GANGS[i]))


## Everything the paint depends on, hashed: who controls what, fronts, rackets
## and holdouts. Cheap enough to check on every redraw.
static func signature(grid: CityGrid) -> int:
	var parts := PackedInt32Array()
	for block: Block in grid.blocks.values():
		for b: Business in block.businesses:
			if b.status == Business.Status.NEUTRAL or b.status == Business.Status.DESTROYED:
				parts.append(0)
				continue
			var who: String = b.owner_gang_id if b.status != Business.Status.RESISTING else b.resisting_against_gang_id
			parts.append(hash([b.status, who, b.racket_id != "", _reach(b)]))
	return hash(parts)


## Rebuild the field if control changed. Returns true when it did. With
## animate, the old field stays on screen and the new one spreads over it.
func update(view: IsoCityView, grid: CityGrid, animate: bool) -> bool:
	var s := signature(grid)
	if s == sig and _tex_new != null:
		return false
	var first := _tex_new == null
	sig = s
	var started := Time.get_ticks_usec()
	var imgs := _build(view, grid)
	if first or not animate:
		_tex_old = ImageTexture.create_from_image(imgs[0])
		blend = 1.0
		flash = 0.0
	else:
		_tex_old = _tex_new
		blend = 0.0
		flash = 1.0
	_tex_new = ImageTexture.create_from_image(imgs[0])
	_tex_unrest = ImageTexture.create_from_image(imgs[1])
	for m in [fill_mat, edge_mat]:
		m.set_shader_parameter("field_new", _tex_new)
		m.set_shader_parameter("field_old", _tex_old)
		m.set_shader_parameter("unrest", _tex_unrest)
		m.set_shader_parameter("tex_size", Vector2(size))
	_push()
	build_ms = (Time.get_ticks_usec() - started) / 1000.0
	return true


## Rebuild the plan's own field: a blob for every lot in `plan` you don't hold
## yet. The shader adds it to your turf and hatches what that gains.
func update_plan(view: IsoCityView, grid: CityGrid) -> void:
	var s := hash([plan, sig])
	if s == _plan_sig:
		return
	_plan_sig = s
	var n := size.x
	var field := PackedFloat32Array()
	field.resize(n * n)
	var any := false
	for spot: Array in plan:
		var block: Block = grid.blocks.get(spot[0])
		if block == null or spot[1] >= block.businesses.size() or block.businesses[spot[1]].is_controlled_by(GANGS[0]):
			continue
		any = true
		var c := (view.lot_centre_units(block, spot[1]) + Vector2(PAD, PAD)) * RES
		var reach := int(ceil(RADIUS * RES))
		for y in range(maxi(0, int(c.y) - reach), mini(n - 1, int(c.y) + reach) + 1):
			for x in range(maxi(0, int(c.x) - reach), mini(n - 1, int(c.x) + reach) + 1):
				var q := 1.0 - (Vector2(x + 0.5, y + 0.5) - c).length_squared() / (RES * RES * RADIUS * RADIUS)
				if q > 0.0:
					field[y * n + x] += W_PAYING * q * q
	var tex: ImageTexture = null
	if any:
		var img := Image.create_from_data(n, n, false, Image.FORMAT_RF, field.to_byte_array())
		img.convert(Image.FORMAT_RH)
		tex = ImageTexture.create_from_image(img)
	for m in [fill_mat, edge_mat]:
		m.set_shader_parameter("planned", tex)
		m.set_shader_parameter("plan_on", 1.0 if any else 0.0)


## Ease a change in. Returns true while something is still moving.
func step(delta: float) -> bool:
	if blend >= 1.0 and flash <= 0.0:
		return false
	blend = minf(1.0, blend + delta / EASE)
	flash = maxf(0.0, flash - delta / FLASH)
	_push()
	return true


func animating() -> bool:
	return blend < 1.0 or flash > 0.0


func _push() -> void:
	var b := smoothstep(0.0, 1.0, blend)
	for m in [fill_mat, edge_mat]:
		m.set_shader_parameter("blend", b)
		m.set_shader_parameter("flash", flash)


## The ground quad the field covers, in world space, with its UVs.
func quad(view: IsoCityView) -> Array:
	var pts := PackedVector2Array([
		view.world(-PAD, -PAD), view.world(-PAD + extent, -PAD),
		view.world(-PAD + extent, -PAD + extent), view.world(-PAD, -PAD + extent)])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	return [pts, uvs]


func draw(canvas: CanvasItem, view: IsoCityView) -> void:
	if _tex_new == null:
		return
	var q := quad(view)
	canvas.draw_colored_polygon(q[0], Color.WHITE, q[1], _tex_new)


## Splat a blob for every controlled lot and fill enclosed gaps; holdouts go
## in their own field (the shader cuts them out of everyone's turf).
## Returns [field, unrest].
func _build(view: IsoCityView, grid: CityGrid) -> Array:
	extent = view.city_span() + PAD * 2.0
	var n := int(ceil(extent * RES))
	size = Vector2i(n, n)
	# One flat array, five values per texel: four gangs, then holdouts.
	_acc = PackedFloat32Array()
	_acc.resize(n * n * 5)
	var boxes: Array[Rect2i] = []           ## texels each gang touches, for the gap fill
	for g in GANGS.size():
		boxes.append(Rect2i())
	var blockers: Array[Vector2i] = []      ## (texel, owner channel or -1) of every lot not held
	for block: Block in grid.blocks.values():
		for i in range(mini(block.businesses.size(), IsoCityView.RING.size())):
			var b: Business = block.businesses[i]
			var c := (view.lot_centre_units(block, i) + Vector2(PAD, PAD)) * RES
			var ch := -1
			var w := 0.0
			match b.status:
				Business.Status.PAYING, Business.Status.FRONT:
					ch = GANGS.find(b.owner_gang_id)
					if b.status == Business.Status.FRONT:
						w = W_FRONT + (W_RACKET if b.racket_id != "" else 0.0)
					else:
						w = W_HOME if b.econ_type == Business.EconType.RESIDENCE else W_PAYING
				Business.Status.RESISTING:
					ch = 4
					w = W_HOLDOUT
			if b.status == Business.Status.DESTROYED:
				continue                    ## rubble doesn't hold a gap open
			var texel := clampi(int(c.y), 0, n - 1) * n + clampi(int(c.x), 0, n - 1)
			blockers.append(Vector2i(texel, ch if ch < 4 else -1))
			if ch < 0:
				continue
			var area := _splat(n, c, ch, w, _reach(b) if ch < 4 else RADIUS)
			if ch < 4:
				boxes[ch] = area if boxes[ch].size == Vector2i.ZERO else boxes[ch].merge(area)
	for g in GANGS.size():
		if boxes[g].size != Vector2i.ZERO:
			_fill_gaps(n, g, boxes[g], blockers)
	var acc := _acc
	_acc = PackedFloat32Array()
	# Half floats: an 8-bit field left grain in the lines (their width comes
	# from the field's slope), and RGBAH still filters on any GLES3 GPU.
	var rgba := PackedFloat32Array()
	rgba.resize(n * n * 4)
	var holdouts := PackedFloat32Array()
	holdouts.resize(n * n * 4)
	for k in n * n:
		var a := k * 5
		rgba[k * 4] = acc[a]
		rgba[k * 4 + 1] = acc[a + 1]
		rgba[k * 4 + 2] = acc[a + 2]
		rgba[k * 4 + 3] = acc[a + 3]
		holdouts[k * 4] = acc[a + 4]
	var field_img := Image.create_from_data(n, n, false, Image.FORMAT_RGBAF, rgba.to_byte_array())
	field_img.convert(Image.FORMAT_RGBAH)
	var unrest_img := Image.create_from_data(n, n, false, Image.FORMAT_RGBAF, holdouts.to_byte_array())
	unrest_img.convert(Image.FORMAT_RGBAH)
	return [field_img, unrest_img]


## How far a building's blob spreads: a racket's grows as it does well. A
## rival's looks like any front until you've scouted it.
static func _reach(b: Business) -> float:
	return snappedf(RacketCare.reach(b), 0.05) if RacketBeams.shows(b) else RADIUS


## Add w * (1 - d²/r²)² round c (texels) to channel ch. Returns the texels touched.
func _splat(n: int, c: Vector2, ch: int, w: float, radius: float) -> Rect2i:
	var reach := int(ceil(radius * RES))
	var r2 := radius * radius
	var x0 := maxi(0, int(c.x) - reach)
	var x1 := mini(n - 1, int(c.x) + reach)
	var y0 := maxi(0, int(c.y) - reach)
	var y1 := mini(n - 1, int(c.y) + reach)
	for y in range(y0, y1 + 1):
		var dy := (y + 0.5 - c.y) / RES
		for x in range(x0, x1 + 1):
			var dx := (x + 0.5 - c.x) / RES
			var q := 1.0 - (dx * dx + dy * dy) / r2
			if q <= 0.0:
				continue
			var k := (y * n + x) * 5
			_acc[k + ch] += w * q * q
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)


## Turf that rings a patch of ground (a junction where four held blocks meet)
## fills it in, unless the patch holds a building the gang doesn't control:
## a neutral shop, a rival's, or a holdout stays a hole you can see.
func _fill_gaps(n: int, g: int, box: Rect2i, blockers: Array[Vector2i]) -> void:
	box = box.grow(1).intersection(Rect2i(0, 0, n, n))
	var bw := box.size.x
	var bh := box.size.y
	var comp := PackedInt32Array()          ## 0 unvisited, -1 held, else component id
	comp.resize(bw * bh)
	for y in bh:
		for x in bw:
			if _acc[((box.position.y + y) * n + box.position.x + x) * 5 + g] >= GAP_LEVEL:
				comp[y * bw + x] = -1
	var open := {}                          ## component id -> true if it reaches the box edge or a blocker
	var next_id := 0
	var queue := PackedInt32Array()
	for start in bw * bh:
		if comp[start] != 0:
			continue
		next_id += 1
		comp[start] = next_id
		queue.clear()
		queue.append(start)
		var head := 0
		var reaches_edge := false
		while head < queue.size():
			var t := queue[head]
			head += 1
			var x := t % bw
			var y := t / bw
			if x == 0 or y == 0 or x == bw - 1 or y == bh - 1:
				reaches_edge = true
			for d in [-1, 1, -bw, bw]:
				var o: int = t + d
				if o < 0 or o >= bw * bh or (d == -1 and x == 0) or (d == 1 and x == bw - 1):
					continue
				if comp[o] == 0:
					comp[o] = next_id
					queue.append(o)
		if reaches_edge:
			open[next_id] = true
	for blk in blockers:
		if blk.y == g:
			continue
		var x := blk.x % n - box.position.x
		var y := blk.x / n - box.position.y
		if x >= 0 and y >= 0 and x < bw and y < bh and comp[y * bw + x] > 0:
			open[comp[y * bw + x]] = true
	for y in bh:
		for x in bw:
			var id := comp[y * bw + x]
			if id > 0 and not open.has(id):
				var k := ((box.position.y + y) * n + box.position.x + x) * 5 + g
				_acc[k] = maxf(_acc[k], GAP_FILL)
