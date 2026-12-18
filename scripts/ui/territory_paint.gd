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

var _tex_new: ImageTexture
var _tex_old: ImageTexture
var _tex_unrest: ImageTexture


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
			parts.append(hash([b.status, who, b.racket_id != ""]))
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


## Splat a blob for every controlled lot. Returns [field image, unrest image].
func _build(view: IsoCityView, grid: CityGrid) -> Array:
	extent = view.city_span() + PAD * 2.0
	var n := int(ceil(extent * RES))
	size = Vector2i(n, n)
	# One flat array, five values per texel: four gangs, then holdouts.
	var acc := PackedFloat32Array()
	acc.resize(n * n * 5)
	var reach := int(ceil(RADIUS * RES))
	var r2 := RADIUS * RADIUS
	for block: Block in grid.blocks.values():
		for i in range(mini(block.businesses.size(), IsoCityView.RING.size())):
			var b: Business = block.businesses[i]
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
					w = 1.0
			if ch < 0:
				continue
			var c := view.lot_centre_units(block, i) + Vector2(PAD, PAD)
			var cx := c.x * RES
			var cy := c.y * RES
			var x0 := maxi(0, int(cx) - reach)
			var x1 := mini(n - 1, int(cx) + reach)
			var y0 := maxi(0, int(cy) - reach)
			var y1 := mini(n - 1, int(cy) + reach)
			for y in range(y0, y1 + 1):
				var dy := (y + 0.5 - cy) / RES
				for x in range(x0, x1 + 1):
					var dx := (x + 0.5 - cx) / RES
					var q := 1.0 - (dx * dx + dy * dy) / r2
					if q > 0.0:
						acc[(y * n + x) * 5 + ch] += w * q * q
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
