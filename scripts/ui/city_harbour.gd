extends RefCounted
class_name CityHarbour
## Boats on the water behind the waterfront (the -v edge of the map): steamers
## and barges passing along the channel both ways, and tugs and lighters that
## come in to a pier, tie up a while, back out and leave. Moored boats bob.
##
## All the water is behind every building on the map, so boats are drawn in
## one layer between the ground and the buildings (IsoCityView._harbour_layer),
## not sorted with the city. They are flat-shaded solids painted in code each
## frame (one triangle batch) until boat sprites exist (PLACEHOLDERS.md).

var view: IsoCityView
var boats: Array[Dictionary] = []
var _for: CityGrid = null
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
var _pts := PackedVector2Array()
var _cols := PackedColorArray()

const LANE_IN := -4.4         ## v of the channel lane heading +u (and in to the piers)
const LANE_OUT := -6.6        ## v of the lane heading -u
const BERTH_OFF := 0.62       ## a moored boat lies this far along u from its pier's middle
const OFF_MAP := 14.5         ## lots beyond the city's ends where boats appear and vanish (in the dark: IsoCityView.out_reach)
const TURN_RATE := 1.4        ## radians per second

## Kinds: length / beam in lots, freeboard px, colours, upper works [x0, x1, y0, y1, z0, z1, colour] in hull lengths/beams.
const KINDS := {
	"tug": {"len": 0.95, "beam": 0.34, "free": 7.0, "speed": 0.9, "hull": Color(0.42, 0.14, 0.11), "deck": Color(0.5, 0.45, 0.38),
		"works": [[-0.25, 0.2, -0.32, 0.32, 0, 12, Color(0.82, 0.8, 0.72)], [-0.02, 0.12, -0.14, 0.14, 12, 26, Color(0.1, 0.1, 0.1)]]},
	"lighter": {"len": 1.5, "beam": 0.48, "free": 6.0, "speed": 0.7, "hull": Color(0.1, 0.1, 0.11), "deck": Color(0.3, 0.25, 0.19),
		"works": [[-0.45, -0.28, -0.3, 0.3, 0, 13, Color(0.78, 0.74, 0.64)], [-0.15, 0.1, -0.35, 0.35, 0, 8, Color(0.32, 0.4, 0.3)],
			[0.15, 0.38, -0.35, 0.35, 0, 8, Color(0.66, 0.5, 0.3)]]},
	"barge": {"len": 2.1, "beam": 0.62, "free": 4.0, "speed": 0.5, "hull": Color(0.24, 0.2, 0.17), "deck": Color(0.3, 0.26, 0.22),
		"works": [[-0.46, -0.36, -0.3, 0.3, 0, 10, Color(0.45, 0.42, 0.38)], [-0.3, 0.42, -0.36, 0.36, 0, 5, Color(0.17, 0.15, 0.14)]]},
	"steamer": {"len": 2.6, "beam": 0.6, "free": 11.0, "speed": 0.75, "hull": Color(0.12, 0.12, 0.13), "deck": Color(0.62, 0.56, 0.46),
		"works": [[-0.38, 0.3, -0.36, 0.36, 0, 12, Color(0.88, 0.86, 0.8)], [-0.25, 0.15, -0.3, 0.3, 12, 22, Color(0.9, 0.88, 0.82)],
			[-0.12, -0.04, -0.11, 0.11, 22, 40, Color(0.75, 0.35, 0.18)], [0.04, 0.12, -0.11, 0.11, 22, 40, Color(0.75, 0.35, 0.18)]]},
}


func setup() -> void:
	_for = view.grid
	boats.clear()
	_rng.seed = 1921
	var span := view._span()
	# passing traffic: a few on each lane, spread out
	for i in 4:
		var inbound := i % 2 == 0
		var kind: String = ["steamer", "barge", "barge", "steamer"][i]
		var u := _rng.randf_range(0.0, span)
		var lane := LANE_IN - 0.9 if inbound else LANE_OUT
		var b := _boat(kind, Vector2(u, lane), Vector2(1, 0) if inbound else Vector2(-1, 0))
		b["mode"] = "pass"
		b["path"] = [Vector2(span + OFF_MAP if inbound else -OFF_MAP, lane)]
		boats.append(b)
	# pier boats: about half the piers have one alongside at the start
	for pier: Array in view.harbour_piers():
		if pier[4] == "wharf":
			var at := Vector2((pier[0] + pier[1]) * 0.5, pier[2] - 0.42)
			var s := _boat("steamer", at, Vector2(1, 0))
			s["mode"] = "moored"
			s["wait"] = INF                   ## the pier warehouse's ship stays
			boats.append(s)
			continue
		var centre: float = (pier[0] + pier[1]) * 0.5
		var berth := Vector2(centre + BERTH_OFF, pier[2] + 1.05)
		var kind: String = ["tug", "lighter", "lighter", "tug", "barge"][_rng.randi() % 5]
		var b := _boat(kind, berth, Vector2(0, 1))
		b["berth"] = berth
		if _rng.randf() < 0.6:
			b["mode"] = "moored"
			b["wait"] = _rng.randf_range(5.0, 60.0)
		else:
			b["mode"] = "away"
			b["hidden"] = true
			b["wait"] = _rng.randf_range(5.0, 40.0)
		boats.append(b)


func _boat(kind: String, at: Vector2, head: Vector2) -> Dictionary:
	return {"kind": kind, "pos": at, "head": head, "path": [], "rev": false, "wait": 0.0, "hidden": false,
			"speed": KINDS[kind]["speed"] * _rng.randf_range(0.85, 1.15), "phase": _rng.randf() * TAU, "mode": ""}


func step(delta: float) -> void:
	if view.grid == null:
		return
	if _for != view.grid:
		setup()
	_clock += delta
	var span := view._span()
	for b in boats:
		match b["mode"]:
			"moored":
				b["wait"] -= delta
				if b["wait"] <= 0.0:
					# back out to the channel, then steam off east
					b["mode"] = "leaving"
					b["path"] = [Vector2(b["pos"].x, LANE_IN), Vector2(span + OFF_MAP, LANE_IN)]
					b["rev"] = true
			"away":
				b["wait"] -= delta
				if b["wait"] <= 0.0:
					# come in from the west along the channel and up to the berth
					var berth: Vector2 = b["berth"]
					b["hidden"] = false
					b["pos"] = Vector2(-OFF_MAP, LANE_IN)
					b["head"] = Vector2(1, 0)
					b["path"] = [Vector2(berth.x, LANE_IN), berth]
					b["mode"] = "arriving"
					b["rev"] = false
		if b["path"].is_empty():
			if b["mode"] == "pass":
				var inbound: bool = b["head"].x > 0.0
				b["pos"] = Vector2(-OFF_MAP if inbound else span + OFF_MAP, b["pos"].y)
				b["path"] = [Vector2(span + OFF_MAP if inbound else -OFF_MAP, b["pos"].y)]
			elif b["mode"] == "arriving":
				b["mode"] = "moored"
				b["wait"] = _rng.randf_range(30.0, 90.0)
			elif b["mode"] == "leaving":
				b["mode"] = "away"
				b["hidden"] = true
				b["wait"] = _rng.randf_range(15.0, 60.0)
			continue
		var target: Vector2 = b["path"][0]
		var to: Vector2 = target - b["pos"]
		var d := to.length()
		var near_berth: bool = b["mode"] == "arriving" and b["path"].size() == 1
		var speed: float = b["speed"] * (clampf(d / 1.5, 0.25, 1.0) if near_berth else 1.0)
		if b["rev"]:
			speed *= 0.5
		var step_len := speed * delta
		if d <= step_len:
			b["pos"] = target
			b["path"].pop_front()
			if b["rev"]:
				b["rev"] = false               ## backed out: now steam ahead
		else:
			b["pos"] += to / d * step_len
			var want: Vector2 = -to / d if b["rev"] else to / d
			b["head"] = _turn(b["head"], want, TURN_RATE * delta)


static func _turn(h: Vector2, want: Vector2, max_rad: float) -> Vector2:
	var a := h.angle_to(want)
	return h.rotated(clampf(a, -max_rad, max_rad))


## Does any boat show on screen (world rect)?
func any_visible(seen: Rect2) -> bool:
	for b in boats:
		if not b["hidden"] and seen.grow(IsoCityView.UNIT_W * 2.0).has_point(IsoCityView.world(b["pos"].x, b["pos"].y)):
			return true
	return false


func draw(canvas: CanvasItem) -> void:
	_pts.clear()
	_cols.clear()
	var order := boats.filter(func(b): return not b["hidden"])
	order.sort_custom(func(a, b): return a["pos"].x + a["pos"].y < b["pos"].x + b["pos"].y)
	var glows := []
	var amb: Color = view.mood["ambient"]
	for b in order:
		_draw_boat(b, amb, glows)
	if _pts.size() >= 3:
		var idx := PackedInt32Array()
		for i in _pts.size():
			idx.append(i)
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), idx, _pts, _cols)
	var lights: float = view.mood["lights"]
	if lights > 0.05 and view._glow != null:
		for g: Vector2 in glows:
			var r := Vector2(10, 6)
			canvas.draw_texture_rect(view._glow, Rect2(g - r, r * 2.0), false, Color(1.0, 0.8, 0.45, 0.8 * lights))


func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	_pts.append(a)
	_pts.append(b)
	_pts.append(c)
	_cols.append(col)
	_cols.append(col)
	_cols.append(col)


func _fan(pts: PackedVector2Array, col: Color) -> void:
	for i in range(1, pts.size() - 1):
		_tri(pts[0], pts[i], pts[i + 1], col)


func _lit(c: Color, amb: Color, f := 1.0) -> Color:
	return Color(c.r * amb.r * f, c.g * amb.g * f, c.b * amb.b * f, c.a)


## A boat: wake, hull sides that face the viewer, deck, then its upper works.
func _draw_boat(b: Dictionary, amb: Color, glows: Array) -> void:
	var spec: Dictionary = KINDS[b["kind"]]
	var h: Vector2 = b["head"]
	var side := Vector2(-h.y, h.x)
	var pos: Vector2 = b["pos"]
	var bob := sin(_clock * 1.3 + b["phase"]) * 1.0
	var l: float = spec["len"]
	var w: float = spec["beam"]
	var free: float = spec["free"]
	var at := func(x: float, y: float, z: float) -> Vector2:
		var q: Vector2 = pos + h * (x * l) + side * (y * w)
		return IsoCityView.world(q.x, q.y) - Vector2(0, z + bob)
	var moving: bool = not b["path"].is_empty()
	if moving:
		var wake := Color(0.78, 0.84, 0.86, 0.22)
		var s0: Vector2 = at.call(-0.5, -0.5, -bob)
		var s1: Vector2 = at.call(-0.5, 0.5, -bob)
		var tail: Vector2 = at.call(-1.4, 0, -bob)
		_tri(s0, s1, tail, _lit(wake, amb))
	# hull outline at the waterline: square stern, pointed bow
	var outline := [Vector2(-0.5, -0.5), Vector2(0.28, -0.5), Vector2(0.5, 0), Vector2(0.28, 0.5), Vector2(-0.5, 0.5)]
	var hull: Color = spec["hull"]
	for i in outline.size():
		var a: Vector2 = outline[i]
		var c: Vector2 = outline[(i + 1) % outline.size()]
		var e: Vector2 = h * ((c.x - a.x) * l) + side * ((c.y - a.y) * w)
		var n := Vector2(-e.y, e.x)                      ## outward: the outline runs anticlockwise in (u, v)
		if n.x + n.y <= 0.0:
			continue                                     ## faces away from the viewer
		var shade := 0.8 if n.x > n.y else 1.0
		_fan(PackedVector2Array([at.call(a.x, a.y, 0), at.call(c.x, c.y, 0), at.call(c.x, c.y, free), at.call(a.x, a.y, free)]),
				_lit(hull, amb, shade))
	var deck := PackedVector2Array()
	for q: Vector2 in outline:
		deck.append(at.call(q.x, q.y, free))
	_fan(deck, _lit(spec["deck"], amb))
	for wk: Array in spec["works"]:
		_box(at, wk[0], wk[1], wk[2], wk[3], free + wk[4], free + wk[5], wk[6], amb, h, side, l, w)
	glows.append(at.call(0.0, 0.0, free + 14.0))


func _box(at: Callable, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col: Color, amb: Color,
		h: Vector2, side: Vector2, l: float, w: float) -> void:
	var corners := [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]
	for i in 4:
		var a: Vector2 = corners[i]
		var c: Vector2 = corners[(i + 1) % 4]
		var e: Vector2 = h * ((c.x - a.x) * l) + side * ((c.y - a.y) * w)
		var n := Vector2(-e.y, e.x)
		if n.x + n.y <= 0.0:
			continue
		var shade := 0.72 if n.x > n.y else 0.9
		_fan(PackedVector2Array([at.call(a.x, a.y, z0), at.call(c.x, c.y, z0), at.call(c.x, c.y, z1), at.call(a.x, a.y, z1)]),
				_lit(col, amb, shade))
	var top := PackedVector2Array()
	for q: Vector2 in corners:
		top.append(at.call(q.x, q.y, z1))
	_fan(top, _lit(col, amb, 1.05))
