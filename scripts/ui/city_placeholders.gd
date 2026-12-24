extends RefCounted
class_name CityPlaceholders
## Code-painted stand-ins for city art that hasn't been generated yet. Every
## one is listed in assets/art/PLACEHOLDERS.md with its Gemini prompt. They
## are painted once at load into Images framed exactly as the real sprite
## will be, so dropping a PNG with the listed name into assets/art/sprites/
## replaces the stand-in with no code change.
##
## Big buildings are framed on their footprint: the image is as wide as the
## footprint's diamond and its bottom edge is the footprint's bottom corner
## (the same rule as every 1-lot sprite, just more lots).


## Paints flat-shaded iso solids into an Image. Coordinates: u, v in lots,
## z in world px (at zoom 1) above the ground.
class Painter:
	var img: Image
	var lit: Image                     ## lit windows for the night (same framing), or null
	var sil: Image                     ## white silhouette for hover outlines (buildings only), or null
	var k := 1.0                       ## image px per world px
	var origin := Vector2.ZERO         ## image px of (0, 0, 0)

	func _init(bounds: Array, scale: float, with_lights := false) -> void:
		k = scale
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q: Vector3 in bounds:
			var s := Vector2((q.x - q.y) * 64.0, (q.x + q.y) * 32.0 - q.z)
			lo = lo.min(s)
			hi = hi.max(s)
		origin = -lo * k
		var size := Vector2i(int(ceil((hi.x - lo.x) * k)), int(ceil((hi.y - lo.y) * k)))
		img = Image.create(maxi(size.x, 1), maxi(size.y, 1), false, Image.FORMAT_RGBA8)
		if with_lights:
			lit = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
			sil = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)

	func p(u: float, v: float, z := 0.0) -> Vector2:
		return origin + Vector2((u - v) * 64.0, (u + v) * 32.0 - z) * k

	## Convex polygon, scanline filled (opaque).
	func poly(pts: PackedVector2Array, c: Color, target: Image = null) -> void:
		var im := target if target != null else img
		var y0 := maxi(0, int(floor(_min_y(pts))))
		var y1 := mini(im.get_height() - 1, int(ceil(_max_y(pts))))
		for y in range(y0, y1 + 1):
			var yc := y + 0.5
			var xa := INF
			var xb := -INF
			for i in pts.size():
				var a := pts[i]
				var b := pts[(i + 1) % pts.size()]
				if (a.y <= yc and b.y > yc) or (b.y <= yc and a.y > yc):
					var x := a.x + (yc - a.y) / (b.y - a.y) * (b.x - a.x)
					xa = minf(xa, x)
					xb = maxf(xb, x)
			if xa > xb:
				continue
			var x0 := maxi(0, int(round(xa)))
			var x1 := mini(im.get_width(), int(round(xb)))
			if x1 > x0:
				im.fill_rect(Rect2i(x0, y, x1 - x0, 1), c)
				if im == img and sil != null and c.a > 0.0:
					sil.fill_rect(Rect2i(x0, y, x1 - x0, 1), Color.WHITE)

	func _min_y(pts: PackedVector2Array) -> float:
		var m := INF
		for q in pts:
			m = minf(m, q.y)
		return m

	func _max_y(pts: PackedVector2Array) -> float:
		var m := -INF
		for q in pts:
			m = maxf(m, q.y)
		return m

	## A face from 3D points.
	func face(pts3: Array, c: Color, target: Image = null) -> void:
		var pts := PackedVector2Array()
		for q: Vector3 in pts3:
			pts.append(p(q.x, q.y, q.z))
		poly(pts, c, target)

	## Ground-level (or flat at height z) quad.
	func flat(u0: float, u1: float, v0: float, v1: float, z: float, c: Color) -> void:
		face([Vector3(u0, v0, z), Vector3(u1, v0, z), Vector3(u1, v1, z), Vector3(u0, v1, z)], c)

	## A box: top, then its +v face (lit side, down-left) and +u face (shade side, down-right).
	func box(u0: float, u1: float, v0: float, v1: float, z0: float, z1: float, top: Color, left: Color, right: Color) -> void:
		face([Vector3(u0, v1, z0), Vector3(u1, v1, z0), Vector3(u1, v1, z1), Vector3(u0, v1, z1)], left)
		face([Vector3(u1, v0, z0), Vector3(u1, v1, z0), Vector3(u1, v1, z1), Vector3(u1, v0, z1)], right)
		flat(u0, u1, v0, v1, z1, top)

	## Gabled roof with its ridge along u (at v = mid), on walls of height z0.
	func roof_u(u0: float, u1: float, v0: float, v1: float, z0: float, ridge: float, back: Color, front: Color, gable: Color) -> void:
		var m := (v0 + v1) * 0.5
		face([Vector3(u0, v0, z0), Vector3(u1, v0, z0), Vector3(u1, m, ridge), Vector3(u0, m, ridge)], back)
		face([Vector3(u0, m, ridge), Vector3(u1, m, ridge), Vector3(u1, v1, z0), Vector3(u0, v1, z0)], front)
		face([Vector3(u1, v0, z0), Vector3(u1, v1, z0), Vector3(u1, m, ridge)], gable)

	## Gabled roof with its ridge along v (at u = mid).
	func roof_v(u0: float, u1: float, v0: float, v1: float, z0: float, ridge: float, back: Color, front: Color, gable: Color) -> void:
		var m := (u0 + u1) * 0.5
		face([Vector3(u0, v0, z0), Vector3(m, v0, ridge), Vector3(m, v1, ridge), Vector3(u0, v1, z0)], back)
		face([Vector3(m, v0, ridge), Vector3(u1, v0, z0), Vector3(u1, v1, z0), Vector3(m, v1, ridge)], front)
		face([Vector3(u0, v1, z0), Vector3(u1, v1, z0), Vector3(m, v1, ridge)], gable)

	## A window on the +v face (at v), across u0..u1, z0..z1; pointed adds an arch point.
	func window_v(v: float, u0: float, u1: float, z0: float, z1: float, glass: Color, glow: Color, pointed := false) -> void:
		var pts := [Vector3(u0, v, z0), Vector3(u1, v, z0), Vector3(u1, v, z1)]
		if pointed:
			pts.append(Vector3((u0 + u1) * 0.5, v, z1 + (u1 - u0) * 40.0))
		pts.append(Vector3(u0, v, z1))
		face(pts, glass)
		if lit != null and glow.a > 0.0:
			face(pts, glow, lit)

	## A window on the +u face (at u), across v0..v1.
	func window_u(u: float, v0: float, v1: float, z0: float, z1: float, glass: Color, glow: Color, pointed := false) -> void:
		var pts := [Vector3(u, v0, z0), Vector3(u, v1, z0), Vector3(u, v1, z1)]
		if pointed:
			pts.append(Vector3(u, (v0 + v1) * 0.5, z1 + (v1 - v0) * 40.0))
		pts.append(Vector3(u, v0, z1))
		face(pts, glass)
		if lit != null and glow.a > 0.0:
			face(pts, glow, lit)

	## Anti-aliased line in image px (blended over what is there).
	func line(a: Vector2, b: Vector2, hw: float, c: Color) -> void:
		var ab := b - a
		var len2 := maxf(ab.length_squared(), 0.0001)
		var lo := Vector2i(int(floor(minf(a.x, b.x) - hw - 1.0)), int(floor(minf(a.y, b.y) - hw - 1.0)))
		var hi := Vector2i(int(ceil(maxf(a.x, b.x) + hw + 1.0)), int(ceil(maxf(a.y, b.y) + hw + 1.0)))
		for y in range(maxi(lo.y, 0), mini(hi.y, img.get_height())):
			for x in range(maxi(lo.x, 0), mini(hi.x, img.get_width())):
				var q := Vector2(x + 0.5, y + 0.5)
				var t := clampf((q - a).dot(ab) / len2, 0.0, 1.0)
				var cover := clampf(hw + 0.5 - q.distance_to(a + ab * t), 0.0, 1.0)
				if cover <= 0.0:
					continue
				var under := img.get_pixel(x, y)
				var out_a := cover + under.a * (1.0 - cover)
				var col := (Color(c.r, c.g, c.b) * cover + Color(under.r, under.g, under.b) * under.a * (1.0 - cover)) / maxf(out_a, 0.001)
				img.set_pixel(x, y, Color(col.r, col.g, col.b, out_a))
				if sil != null:
					sil.set_pixel(x, y, Color(1, 1, 1, out_a))


## Footprint framing: the corners of an a x b lot footprint plus headroom above its top corner.
static func _frame(a: float, b: float, headroom: float) -> Array:
	return [Vector3(0, 0, 0), Vector3(a, 0, 0), Vector3(0, b, 0), Vector3(a, b, 0), Vector3(0, 0, headroom)]


static func shade(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, c.a)


# ---------------------------------------------------------------- buildings

## A stone parish church filling a 3 x 3 block: nave and transepts, the west
## tower and spire facing the near (+v) street, a churchyard with headstones.
static func church(k := 1.5) -> Painter:
	var pt := Painter.new(_frame(3, 3, 190), k, true)
	var stone := Color(0.70, 0.66, 0.58)
	var s_l := shade(stone, 0.86)
	var s_r := shade(stone, 0.64)
	var slate := Color(0.30, 0.32, 0.36)
	var glass := Color(0.13, 0.15, 0.2)
	var glow := Color(0.98, 0.62, 0.3)
	var grass := Color(0.33, 0.40, 0.24)
	pt.flat(0, 3, 0, 3, 0, grass)
	pt.flat(1.33, 1.67, 2.8, 3.0, 0, Color(0.6, 0.57, 0.5))     ## path to the door
	for g in [Vector2(0.25, 0.3), Vector2(0.45, 0.3), Vector2(0.25, 0.6), Vector2(0.45, 0.62), Vector2(2.5, 0.3), Vector2(2.72, 0.35),
			Vector2(0.3, 2.2), Vector2(0.5, 2.45), Vector2(2.55, 2.3), Vector2(2.7, 2.55)]:
		pt.box(g.x, g.x + 0.07, g.y, g.y + 0.03, 0, 9, Color(0.66, 0.65, 0.62), Color(0.56, 0.55, 0.52), Color(0.42, 0.41, 0.39))
	# left transept (behind the nave)
	pt.box(0.35, 0.8, 0.95, 1.55, 0, 78, stone, s_l, s_r)
	pt.roof_u(0.35, 0.8, 0.95, 1.55, 78, 118, slate, shade(slate, 0.85), s_r)
	# nave, ridge along v
	pt.box(0.8, 2.2, 0.3, 2.25, 0, 92, stone, s_l, s_r)
	for v in [0.42, 0.72, 1.62, 1.92]:
		pt.window_u(2.2, v, v + 0.14, 30, 70, glass, glow, true)
	pt.roof_v(0.8, 2.2, 0.3, 2.25, 92, 152, shade(slate, 1.12), shade(slate, 0.78), s_l)
	# right transept (in front of the nave's right wall), gable with a rose window
	pt.box(2.2, 2.65, 0.95, 1.55, 0, 78, stone, s_l, s_r)
	pt.roof_u(2.2, 2.65, 0.95, 1.55, 78, 118, slate, shade(slate, 0.85), s_r)
	pt.window_u(2.65, 1.14, 1.36, 34, 74, glass, Color(0.85, 0.35, 0.45), true)
	pt.window_v(1.55, 2.3, 2.55, 30, 64, glass, glow, true)
	# west tower and spire
	pt.box(1.15, 1.85, 2.15, 2.85, 0, 185, stone, s_l, s_r)
	pt.box(1.12, 1.88, 2.12, 2.88, 180, 190, shade(stone, 1.05), s_l, s_r)    ## cornice
	pt.face([Vector3(1.36, 2.85, 0), Vector3(1.64, 2.85, 0), Vector3(1.64, 2.85, 40), Vector3(1.5, 2.85, 52), Vector3(1.36, 2.85, 40)],
			Color(0.24, 0.16, 0.11))
	pt.window_v(2.85, 1.38, 1.62, 82, 118, glass, Color(0.6, 0.4, 0.9), true)   ## rose
	pt.window_v(2.85, 1.38, 1.62, 140, 168, Color(0.08, 0.08, 0.09), Color(0, 0, 0, 0), true)   ## belfry
	pt.window_u(1.85, 2.38, 2.62, 140, 168, Color(0.08, 0.08, 0.09), Color(0, 0, 0, 0), true)
	var apex := Vector3(1.5, 2.5, 300)
	var copper := Color(0.40, 0.58, 0.50)
	pt.face([Vector3(1.85, 2.15, 190), Vector3(1.85, 2.85, 190), apex], shade(copper, 0.7))
	pt.face([Vector3(1.15, 2.85, 190), Vector3(1.85, 2.85, 190), apex], copper)
	pt.line(pt.p(1.5, 2.5, 300), pt.p(1.5, 2.5, 318), 1.2 * k, Color(0.2, 0.2, 0.2))   ## cross
	pt.line(pt.p(1.5, 2.5, 312) + Vector2(-4, 0) * k, pt.p(1.5, 2.5, 312) + Vector2(4, 0) * k, 1.0 * k, Color(0.2, 0.2, 0.2))
	return pt


## A brick works filling a 3 x 3 block: sawtooth-roofed shed, an office front
## on the near street, a tall chimney, a cinder yard.
static func factory(k := 1.5) -> Painter:
	var pt := Painter.new(_frame(3, 3, 135), k, true)
	var brick := Color(0.60, 0.34, 0.25)
	var b_l := shade(brick, 0.88)
	var b_r := shade(brick, 0.66)
	var tar := Color(0.24, 0.23, 0.23)
	var glass := Color(0.30, 0.36, 0.38)
	var glow := Color(1.0, 0.78, 0.45)
	pt.flat(0, 3, 0, 3, 0, Color(0.27, 0.26, 0.25))
	# main shed
	pt.box(0.25, 2.75, 0.25, 1.9, 0, 78, tar, b_l, b_r)
	for row in 2:
		for i in 9:
			var u := 0.4 + i * 0.26
			pt.window_v(1.9, u, u + 0.14, 16 + row * 30, 36 + row * 30, glass, glow if (i + row) % 3 != 0 else Color(0, 0, 0, 0))
	for i in 5:
		var us := 0.25 + i * 0.5
		var ue := us + 0.5
		pt.face([Vector3(us, 0.25, 78), Vector3(ue, 0.25, 106), Vector3(ue, 1.9, 106), Vector3(us, 1.9, 78)], shade(tar, 1.25))
		pt.face([Vector3(us, 1.9, 78), Vector3(ue, 1.9, 78), Vector3(ue, 1.9, 106)], b_l)
		pt.face([Vector3(ue, 0.25, 78), Vector3(ue, 1.9, 78), Vector3(ue, 1.9, 106), Vector3(ue, 0.25, 106)], glass)
	# loading door on the right
	pt.face([Vector3(2.75, 0.9, 0), Vector3(2.75, 1.4, 0), Vector3(2.75, 1.4, 52), Vector3(2.75, 0.9, 52)], Color(0.2, 0.17, 0.15))
	# office front
	pt.box(0.3, 1.7, 2.0, 2.75, 0, 105, Color(0.30, 0.28, 0.27), b_l, b_r)
	pt.box(0.28, 1.72, 1.98, 2.77, 105, 112, shade(brick, 0.8), shade(brick, 0.95), shade(brick, 0.72))
	for row in 3:
		for i in 6:
			var u := 0.38 + i * 0.22
			pt.window_v(2.75, u, u + 0.12, 14 + row * 30, 34 + row * 30, glass, glow if (i * 3 + row) % 4 != 0 else Color(0, 0, 0, 0))
		for i in 2:
			var v := 2.1 + i * 0.3
			pt.window_u(1.7, v, v + 0.14, 14 + row * 30, 34 + row * 30, glass, glow if (i + row) % 2 == 0 else Color(0, 0, 0, 0))
	pt.face([Vector3(0.9, 2.75, 0), Vector3(1.1, 2.75, 0), Vector3(1.1, 2.75, 36), Vector3(0.9, 2.75, 36)], Color(0.18, 0.14, 0.12))
	# chimney
	pt.box(2.08, 2.52, 2.08, 2.52, 0, 22, Color(0.4, 0.3, 0.26), b_l, b_r)
	pt.box(2.15, 2.45, 2.15, 2.45, 22, 255, Color(0.1, 0.1, 0.1), b_l, b_r)
	pt.box(2.12, 2.48, 2.12, 2.48, 240, 262, Color(0.08, 0.08, 0.08), Color(0.2, 0.18, 0.17), Color(0.14, 0.13, 0.12))
	return pt


## The pier warehouse: one long corrugated-iron shed along the quay, spanning
## two blocks and the street between them (footprint a x b lots, long along u).
static func dock_shed(a: float, b: float, k := 1.5) -> Painter:
	var pt := Painter.new(_frame(a, b, 95), k, true)
	var wall := Color(0.52, 0.56, 0.52)
	var w_l := shade(wall, 0.9)
	var w_r := shade(wall, 0.7)
	var roof := Color(0.46, 0.45, 0.43)
	pt.flat(0, a, 0, b, 0, Color(0.42, 0.41, 0.39))
	for v in [b - 0.3, b - 0.18]:      ## rail siding along the near side
		pt.flat(0, a, v, v + 0.025, 0, Color(0.2, 0.19, 0.18))
	var v0 := 0.25
	var v1 := b - 0.55
	pt.box(0.15, a - 0.15, v0, v1, 0, 80, roof, w_l, w_r)
	var u := 0.4
	while u + 0.55 < a - 0.3:
		pt.face([Vector3(u, v1, 0), Vector3(u + 0.55, v1, 0), Vector3(u + 0.55, v1, 58), Vector3(u, v1, 58)], Color(0.62, 0.58, 0.5))
		pt.face([Vector3(u + 0.04, v1, 0), Vector3(u + 0.51, v1, 0), Vector3(u + 0.51, v1, 54), Vector3(u + 0.04, v1, 54)], Color(0.2, 0.19, 0.17))
		pt.window_v(v1, u + 0.1, u + 0.45, 64, 74, Color(0.25, 0.3, 0.32), Color(1.0, 0.8, 0.5))
		u += 1.1
	pt.face([Vector3(0.6, v1, 62), Vector3(a - 0.6, v1, 62), Vector3(a - 0.6, v1, 62.5), Vector3(0.6, v1, 62.5)], shade(wall, 0.6))
	pt.roof_u(0.15, a - 0.15, v0, v1, 80, 122, shade(roof, 1.1), shade(roof, 0.86), w_r)
	# corrugation on the near roof slope
	var m := (v0 + v1) * 0.5
	var s := 0.3
	while s < a - 0.3:
		pt.face([Vector3(s, m, 122), Vector3(s + 0.03, m, 122), Vector3(s + 0.03, v1, 80), Vector3(s, v1, 80)], shade(roof, 0.74))
		s += 0.18
	# big doors in the gable end, and a vent
	var g := a - 0.15
	pt.face([Vector3(g, 0.8, 0), Vector3(g, 1.6, 0), Vector3(g, 1.6, 62), Vector3(g, 0.8, 62)], Color(0.2, 0.19, 0.17))
	pt.window_u(g, 1.1, 1.3, 88, 100, Color(0.18, 0.18, 0.18), Color(0, 0, 0, 0))
	return pt


# ---------------------------------------------------------------- park railings

const RAIL_LEN := 0.25        ## lots per railing piece
const RAIL_H := 13.0          ## world px: about chest height on a walker
const RAIL_PAD := 2.0


## One piece of wrought-iron railing running along +u, painted at 4x. Mirror it
## for railings along v. Returns [image, image px of the piece's start at the ground].
static func railing(post := false) -> Array:
	var k := 4.0
	var pt := Painter.new([Vector3(0, 0, 0), Vector3(RAIL_LEN, 0, 0), Vector3(0, 0, RAIL_H + RAIL_PAD),
			Vector3(RAIL_LEN, 0, -RAIL_PAD), Vector3(-RAIL_PAD / 64.0, 0, 0), Vector3(RAIL_LEN + RAIL_PAD / 64.0, 0, 0)], k)
	var iron := Color(0.07, 0.07, 0.08)
	if post:
		pt.line(pt.p(0, 0, 0), pt.p(0, 0, RAIL_H + 1.0), 1.0 * k, iron)
		pt.line(pt.p(0, 0, RAIL_H + 1.5) + Vector2(-0.6, 0) * k, pt.p(0, 0, RAIL_H + 1.5) + Vector2(0.6, 0) * k, 1.4 * k, iron)
		return [pt.img, pt.origin]
	for z in [2.5, RAIL_H - 2.5]:
		pt.line(pt.p(0, 0, z), pt.p(RAIL_LEN, 0, z), 0.35 * k, iron)
	var bars := 5
	for i in bars:
		var u := (i + 0.5) / bars * RAIL_LEN
		pt.line(pt.p(u, 0, 0), pt.p(u, 0, RAIL_H - 1.0), 0.28 * k, iron)
		pt.line(pt.p(u, 0, RAIL_H - 1.0), pt.p(u, 0, RAIL_H), 0.5 * k, iron)    ## spear tip
	return [pt.img, pt.origin]


# ---------------------------------------------------------------- elevated motorway

const DECK_PIECE := 0.5       ## lots of deck per sprite (each sorts with what's near it)
const DECK_WIDTH := 2.4       ## lots across, centred on the street line
const DECK_FASCIA := 12.0     ## world px: depth of the deck's edge beam
const PARAPET := 5.0


## One piece of deck, DECK_PIECE long along u, centred across v on 0, its
## road surface at z = 0. Returns [image, image px of (0, 0, 0), k].
static func deck_piece() -> Array:
	var k := 2.0
	var l := DECK_PIECE + 0.012          ## overlaps the next piece a hair, so no seams
	var h := DECK_WIDTH * 0.5
	var pt := Painter.new([Vector3(0, -h - 0.05, PARAPET + 1), Vector3(l, -h, 0), Vector3(0, h + 0.05, -DECK_FASCIA - 1),
			Vector3(l, h + 0.05, -DECK_FASCIA - 1), Vector3(l, h, PARAPET + 1)], k)
	var asphalt := Color(0.33, 0.33, 0.34)
	var concrete := Color(0.66, 0.64, 0.6)
	pt.flat(0, l, -h, h, 0, asphalt)
	pt.flat(0, l, -0.025, 0.025, 0.1, Color(0.86, 0.8, 0.55))         ## centre line
	for v in [-0.6, 0.6]:
		pt.flat(0.05, 0.27, v - 0.018, v + 0.018, 0.1, Color(0.85, 0.84, 0.8))  ## lane dashes
	# far parapet: its near face and cap
	pt.face([Vector3(0, -h, 0), Vector3(l, -h, 0), Vector3(l, -h, PARAPET), Vector3(0, -h, PARAPET)], shade(concrete, 0.95))
	pt.flat(0, l, -h - 0.05, -h, PARAPET, concrete)
	# near edge: fascia beam from under the deck up to the parapet cap
	pt.face([Vector3(0, h, -DECK_FASCIA), Vector3(l, h, -DECK_FASCIA), Vector3(l, h, PARAPET), Vector3(0, h, PARAPET)], shade(concrete, 0.86))
	pt.face([Vector3(0, h, -DECK_FASCIA), Vector3(l, h, -DECK_FASCIA), Vector3(l, h, -DECK_FASCIA + 3.5), Vector3(0, h, -DECK_FASCIA + 3.5)],
			shade(concrete, 0.6))
	pt.flat(0, l, h, h + 0.05, PARAPET, shade(concrete, 1.08))
	return [pt.img, pt.origin, k]


## A concrete pier holding up the deck: a square column with a wider cap.
## Returns [image, image px of the column's foot centre, k].
static func deck_pillar(height: float) -> Array:
	var k := 2.0
	var r := 0.12
	var pt := Painter.new([Vector3(-r - 0.12, -r - 0.12, height), Vector3(r + 0.12, r + 0.12, 0), Vector3(-r - 0.12, r + 0.12, 0),
			Vector3(r + 0.12, -r - 0.12, 0), Vector3(r + 0.12, r + 0.12, height)], k)
	var concrete := Color(0.62, 0.6, 0.56)
	pt.box(-r, r, -r, r, 0, height - 8, concrete, shade(concrete, 0.88), shade(concrete, 0.62))
	pt.box(-r - 0.1, r + 0.1, -r - 0.1, r + 0.1, height - 8, height, concrete, shade(concrete, 0.9), shade(concrete, 0.66))
	return [pt.img, pt.origin, k]
