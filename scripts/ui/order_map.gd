extends RefCounted
class_name OrderMap
## The week's plan, shown on the city (part of IsoCityView):
##   - an order that is picked (its card, or whoever is doing it) gets a dotted
##     line along the pavements from headquarters to its target, the action's
##     icon over the target, and its gangster walking the way there once
##   - a planned patrol is walked by its men, round and round, all the while;
##     its dotted route shows when it is picked, or while it is being drawn
##   - places the plan would win are hatched (TerritoryPaint draws that)
##   - dug-in places have sandbags and gunmen at the door, or on the roof when
##     the door is round the back: every gang's office, your fronts with extra
##     men, and, see-through, what you plan to fortify
## main.gd says what the plan is (set_plan), which orders are picked (pick) and
## the patrol being drawn (sketch). Routes use the citizens' pavement graph, so
## they are worked out in step(), once that exists.

const DOT_GAP := 13.0            ## screen px between dots
const DOT_R := 3.9               ## screen px
const DOT_SIDES := 10
const HIDDEN := 0.42             ## how strong the line is where buildings stand in front of it
const WALK_TIME := Vector2(1.6, 6.0)   ## the walk to a target takes this long, at least and at most
const WALK_PACE := 4.5           ## lots per second in between
const PATROL_PACE := 0.45        ## lots per second: an unhurried beat
const STAGGER := 0.35            ## seconds between one gangster setting off and the next
const LINGER := 1.4              ## seconds he stands at the target
const FADE := 0.4
const BAGS_ART := "fortify/sandbags"
const BAGS_W := 0.5              ## length of the sandbag wall, in lots
const GHOST := 0.55              ## planned, not there yet

## Line and icon ring by kind of action.
const TINTS := {"muscle": Color("#ff8a5c"), "business": Color("#f0c06a"), "influence": Color("#a5dc92"),
		"protect": Color("#e4f4fb"), "intel": Color("#f1e6cd")}
## Icons that read better on the map than the order card's own.
const ICONS := {"open_business": "cash"}

var view: IsoCityView
var _plan: Array = []
var _plan_key := 0
var _picked: Array = []
var _picked_key := 0
var _sketch: Array = []
var _sketch_tail := -1           ## blocks of the sketch that are only a suggestion, from this one on
var _dirty := false

var _lines: Array[Dictionary] = []     ## {pts, colour, dim_from}
var _icons: Array[Dictionary] = []     ## {block, slot, at, tex, colour, pop}
var _men: Array[Dictionary] = []       ## walking to a target: {pts, len, d, wait, pace, state, ...}
var _beats: Array[Dictionary] = []     ## the men on planned patrols
var _forts: Array[Dictionary] = []     ## {at, kind "bags"/"man", flip or out, alpha, look}
var _roofs := {}                       ## block_id -> {slot -> [men, planned]}: forts the view draws on the roof
var _roof_tops := {}                   ## art name -> how far down the sprite its roof's back corner is (0-1)
var _clock := 0.0


func _init(v: IsoCityView) -> void:
	view = v


# ---------------------------------------------------------------- what to show

## The whole plan. turn: forts also change when a week has passed.
func set_plan(orders: Array, turn: int) -> void:
	var key := hash([orders, turn])
	if key == _plan_key:
		return
	_plan_key = key
	_plan = orders.duplicate(true)
	_dirty = true
	view.set_provisional(winnable(orders))


## The orders to draw lines for. Orders already showing don't start over.
func pick(orders: Array) -> void:
	var key := hash(orders.map(_order_key))
	if key == _picked_key:
		return
	_picked_key = key
	_picked = orders.duplicate(true)
	_dirty = true


## The patrol being drawn: block ids, the last of them only hovered if suggested.
func sketch(path: Array, suggested := false) -> void:
	var tail := path.size() - 1 if suggested else -1
	if path == _sketch and tail == _sketch_tail:
		return
	_sketch = path.duplicate()
	_sketch_tail = tail
	_dirty = true


## Lots that would be yours if every order came off: [[block_id, slot], ...]
static func winnable(orders: Array) -> Array:
	var out: Array = []
	for o: Dictionary in orders:
		var id: String = o.get("action", o.get("type", ""))
		if id == "extort":
			for t: Dictionary in o.get("targets", []):
				out.append([t["block_id"], t["slot"]])
		elif id == "open_business" or (id == "attack" and o.get("option", "take") == "take"):
			out.append([o["block_id"], o["slot"]])
	return out


## What makes it the same errand: a new man or a new target walks again,
## moving it to the night doesn't.
static func _order_key(o: Dictionary) -> int:
	return hash([o.get("action", o.get("type", "")), o.get("block_id", ""), o.get("slot", -1), o.get("targets", []),
			o.get("path", []), o.get("gangster_id", -1)])


# ---------------------------------------------------------------- routes

func _rebuild() -> void:
	var walking := {}                      ## errands already under way keep their man where he is
	for m in _men:
		walking[m["key"]] = m
	var beats := {}                        ## and patrols carry on from where they'd got to
	for m in _beats:
		beats[[m["key"], m["who"]]] = m
	_lines.clear()
	_icons.clear()
	_men.clear()
	_beats.clear()
	var delay := 0.0
	for o: Dictionary in _picked:
		if o.has("path"):
			continue
		var key := _order_key(o)
		var c := _tint(o)
		var icon := _icon(o)
		var route := route_for(o)
		for s: Array in route["stops"]:
			_icons.append({"block": s[0], "slot": s[1], "at": s[2], "tex": icon, "colour": c, "pop": 0.0, "key": key})
		if route["length"] < 0.3:
			continue                       ## the target is headquarters itself
		_lines.append({"pts": route["pts"], "colour": c, "alpha": 1.0})
		if walking.has(key):
			_men.append(walking[key])
			continue
		var pace := route["length"] / clampf(route["length"] / WALK_PACE, WALK_TIME.x, WALK_TIME.y) as float
		_men.append({"key": key, "pts": route["pts"], "length": route["length"], "d": 0.0, "wait": delay, "pace": pace,
				"rest": 0.0, "look": int(o.get("gangster_id", 0)), "face": _face(o), "at": route["pts"][0], "head": Vector2(0, 1), "alpha": 0.0})
		delay += STAGGER
	for o: Dictionary in _plan:
		if not o.has("path"):
			continue
		var pts := beat(o["path"])
		if pts.size() < 2:
			continue
		var on := _picked.any(func(p): return _order_key(p) == _order_key(o))
		if on:
			_lines.append({"pts": pts, "colour": _tint(o), "alpha": 1.0})
			_icons.append({"block": null, "slot": -1, "at": pts[0], "tex": _icon(o), "colour": _tint(o), "pop": 0.0, "key": 0})
		for k in 2:
			var who: int = o.get("gangster_id", -1) if k == 0 else -1     ## -1: the man with him
			var was: Dictionary = beats.get([_order_key(o), who], {})
			_beats.append({"key": _order_key(o), "who": who, "pts": pts, "length": length_of(pts), "d": was.get("d", 0.6 * (1 - k)), "dir": was.get("dir", 1.0), "loop": pts[0].is_equal_approx(pts[-1]),
					"look": int(o.get("gangster_id", 0)) + k, "at": was.get("at", pts[0]), "head": was.get("head", Vector2(0, 1)), "alpha": 1.0,
					"face": _face(o) if on and k == 0 else null})
	if not _sketch.is_empty():
		var sure := _sketch.slice(0, _sketch_tail) if _sketch_tail >= 0 else _sketch
		var pts := beat(_sketch)
		if pts.size() > 1:
			_lines.append({"pts": pts, "colour": TINTS["protect"], "alpha": 0.5 if sure.size() < _sketch.size() else 1.0})
		if not sure.is_empty() and sure.size() < _sketch.size():
			pts = beat(sure)
			_lines.append({"pts": pts, "colour": TINTS["protect"], "alpha": 1.0})
	_build_forts()


static func _tint(o: Dictionary) -> Color:
	return TINTS.get(ActionCatalog.get_def(o.get("action", o.get("type", ""))).get("category", ""), TINTS["intel"])


static func _icon(o: Dictionary) -> Texture2D:
	var id: String = o.get("action", o.get("type", ""))
	return HudBrass.icon_tex(ICONS[id]) if ICONS.has(id) else Deco.order_icon(o)


static func _face(o: Dictionary) -> Texture2D:
	if TurnManager.is_money_order(o):
		return Deco.boss_face()
	var g := CrewSystem.find_gangster(GameState.get_player(), o.get("gangster_id", -1))
	return Portraits.of(g.person(), true) if g != null else null


## The way from headquarters to an order's target (or round all its targets,
## nearest first): {pts, length, stops: [[block, slot, point], ...]}.
func route_for(o: Dictionary) -> Dictionary:
	var out := {"pts": PackedVector2Array(), "length": 0.0, "stops": []}
	var left: Array = []                   ## [block, slot, place]
	for t: Dictionary in o.get("targets", [o]):
		var block: Block = view.grid.blocks.get(t.get("block_id", ""))
		if block != null:
			left.append([block, t.get("slot", -1), _place(block, t.get("slot", -1))])
	if left.is_empty():
		return out
	var hq := Goals.headquarters()
	var here: Dictionary = _place(hq[0], hq[1]) if not hq.is_empty() else left[0][2]
	out["pts"].append(here["pos"])
	while not left.is_empty():
		left.sort_custom(func(a, b): return here["pos"].distance_squared_to(a[2]["pos"]) < here["pos"].distance_squared_to(b[2]["pos"]))
		var next: Array = left.pop_front()
		out["stops"].append([next[0], next[1], next[2]["pos"]])
		if next[2]["pos"].is_equal_approx(here["pos"]):
			continue
		var w := {}
		view.citizens._route_into(w, next[2], here["pos"], here["nodes"])
		out["pts"] = _joined(out["pts"], w["pts"])
		here = next[2]
	out["length"] = length_of(out["pts"])
	return out


## Where on the pavement a lot is reached: its door, or for an order on a whole
## block with no building to knock at, the block's near corner.
func _place(block: Block, slot: int) -> Dictionary:
	if slot >= 0 and slot < block.businesses.size():
		var spot := view.citizens._place_ends({"door": block.businesses[slot].business_id})
		if not spot.is_empty():
			return spot
	var k := _corner(block, 1, 1)
	return {"pos": view.citizens._node_pos[k], "nodes": [k]}


## The pavement corner of a block on its su, sv side (-1 or 1 each).
func _corner(block: Block, su: int, sv: int) -> int:
	return view.citizens._node(block.grid_x + int(su > 0), block.grid_y + int(sv > 0), -su, -sv)


## A patrol's beat: down the near side of each block and across to the next,
## there and back; round the block when there is only one.
func beat(path: Array) -> PackedVector2Array:
	var blocks: Array = path.map(func(id): return view.grid.blocks.get(id)).filter(func(b): return b != null)
	var stops: Array[int] = []
	if blocks.size() == 1:
		for c: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1)]:
			stops.append(_corner(blocks[0], c.x, c.y))
	for i in range(1, blocks.size()):
		var a: Block = blocks[i - 1]
		var b: Block = blocks[i]
		var d := Vector2i(b.grid_x - a.grid_x, b.grid_y - a.grid_y)
		if i == 1:
			stops.append(_end(a, -d))
		stops.append(_end(a, d))
		stops.append(_end(b, -d))
		if i == blocks.size() - 1:
			stops.append(_end(b, d))
	var pts := PackedVector2Array()
	for i in stops.size():
		if i == 0:
			pts.append(view.citizens._node_pos[stops[0]])
			continue
		var way: PackedInt32Array = view.citizens._towards(stops[i])[1]
		var k := stops[i - 1]
		while k != stops[i] and k >= 0:
			k = way[k]
			if k >= 0:
				pts.append(view.citizens._node_pos[k])
	return pts


## The corner at a block's d end, on the side facing the camera.
func _end(block: Block, d: Vector2i) -> int:
	return _corner(block, d.x if d.x != 0 else 1, d.y if d.y != 0 else 1)


static func _joined(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	for p in b:
		if a.is_empty() or not a[-1].is_equal_approx(p):
			a.append(p)
	return a


static func length_of(pts: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, pts.size()):
		l += pts[i - 1].distance_to(pts[i])
	return l


## [point, heading] d lots along a route.
static func along(pts: PackedVector2Array, d: float) -> Array:
	var head := Vector2(0, 1)
	for i in range(1, pts.size()):
		var l := pts[i - 1].distance_to(pts[i])
		if l < 0.001:
			continue
		head = (pts[i] - pts[i - 1]) / l
		if d <= l:
			return [pts[i - 1] + head * maxf(d, 0.0), head]
		d -= l
	return [pts[-1], head]


# ---------------------------------------------------------------- forts

func _build_forts() -> void:
	_forts.clear()
	_roofs.clear()
	var planned := {}
	for o in _plan:
		if o.get("action", "") == "fortify":
			planned[o["block_id"] + "|" + str(o["slot"])] = true
	for block: Block in view.grid.blocks.values():
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			var wanted: bool = planned.has(block.block_id + "|" + str(i))
			var men := guards_at(b)
			if men > 0 or wanted:
				if view.lot_side(block, i) in ["mu", "mv"]:
					if not _roofs.has(block.block_id):
						_roofs[block.block_id] = {}
					_roofs[block.block_id][i] = [men, wanted]
				else:
					_dig_in(b, men, wanted)


## Gunmen showing at a building's door (0: not dug in). Offices are from the
## start; the extra men in a rival's other fronts are his secret.
static func guards_at(b: Business) -> int:
	if not b.is_front() or b.garrison_strength <= 0:
		return 0
	var extra := b.garrison_strength > ActionCatalog.OPEN_GARRISON and b.owner_gang_id == GameState.player_gang_id
	if b.econ_type != Business.EconType.OFFICE and not extra:
		return 0
	return 1 if b.garrison_strength < 8 else 2


## Sandbags to one side of the door with a man behind them, another across from him.
func _dig_in(b: Business, men: int, wanted: bool) -> void:
	var door: Dictionary = view.citizens._doors.get(b.business_id, {})
	if door.is_empty():
		return
	var out: Vector2 = door["out"]
	var side: Vector2 = door["along"]
	var at: Vector2 = door["pos"]
	var solid := 1.0 if men > 0 else GHOST
	var flip := side.x == 0.0
	_forts.append({"kind": "bags", "at": at + side * 0.24 + out * 0.03, "flip": flip, "alpha": solid})
	_forts.append({"kind": "man", "at": at + side * 0.24 - out * 0.07, "out": out, "look": 0, "alpha": solid})
	var more := maxi(men, 1) - 1 + int(wanted and men > 0)
	for k in more:
		_forts.append({"kind": "man", "at": at - side * (0.2 + 0.2 * k) - out * 0.04, "out": out, "look": k + 1,
				"alpha": 1.0 if k < men - 1 else GHOST})


## What a block's roofs show, for the view to know when to draw it again.
func roof_state(block_id: String) -> Dictionary:
	return _roofs.get(block_id, {})


## Sandbags along the roof's front edge with the gunmen behind them. Drawn with
## the building (r: its sprite's rect), so nearer buildings cover it.
func draw_roof(block: Block, slot: int, art: String, r: Rect2) -> void:
	var fort: Array = roof_state(block.block_id).get(slot, [])
	if fort.is_empty():
		return
	var back := r.position + Vector2(r.size.x * 0.5, r.size.y * _roof_top(art, r))
	var men: int = fort[0]
	var solid := 1.0 if men > 0 else GHOST
	var spots := [Vector2(0.66, 0.5), Vector2(0.32, 0.5), Vector2(0.88, 0.42)]
	for k in maxi(men, 1) + int(fort[1] and men > 0):
		var at: Vector2 = spots[mini(k, 2)]
		_draw_man(back + view.world(at.x, at.y) * 0.8, k, "idle", 0, false, 1.0 if k < men else GHOST)
	_draw_bags(back + view.world(0.54, 0.66) * 0.8, false, solid)


## Where the back corner of a building's flat roof is, down its sprite. The
## outline falls away from it at the roof's own slope; whatever sticks up
## above that (water tank, chimney) is passed over.
func _roof_top(art: String, r: Rect2) -> float:
	if _roof_tops.has(art):
		return _roof_tops[art]
	var img: Image = view._img[art]
	var k := img.get_width() / r.size.x             ## image px per world px
	var top := 0.0
	for dx in range(-24, 25, 4):
		var x := clampi(int((r.size.x * 0.5 + dx) * k), 0, img.get_width() - 1)
		for y in img.get_height():
			if img.get_pixel(x, y).a > 0.5:
				top = maxf(top, y / k - absf(dx) * 0.5)
				break
	_roof_tops[art] = top / r.size.y
	return _roof_tops[art]


# ---------------------------------------------------------------- moving

func step(delta: float) -> void:
	if view.citizens.grid != view.grid:
		return
	if _dirty:
		_dirty = false
		_rebuild()
		view.redraw_all()                    ## (blocks whose roof forts changed redraw too)
	_clock += delta
	for ic in _icons:
		if ic["pop"] > 0.0:
			ic["pop"] = maxf(0.0, ic["pop"] - delta * 2.5)
			view.redraw_screen()
	for m in _men:
		if m["rest"] >= LINGER + FADE:
			continue
		view.redraw_screen()                ## his face follows him
		if m["wait"] > 0.0:
			m["wait"] -= delta
			continue
		if m["d"] < m["length"]:
			m["d"] = minf(m["length"], m["d"] + m["pace"] * delta)
			var p := along(m["pts"], m["d"])
			m["at"] = p[0]
			m["head"] = p[1]
			m["alpha"] = minf(1.0, m["alpha"] + delta / 0.2)
			if m["d"] >= m["length"]:
				for ic in _icons:
					if ic["key"] == m["key"]:
						ic["pop"] = 1.0
		else:
			m["rest"] += delta
			m["alpha"] = clampf((LINGER + FADE - m["rest"]) / FADE, 0.0, 1.0)
	for m in _beats:
		m["d"] += m["dir"] * PATROL_PACE * delta
		if m["loop"]:
			m["d"] = fposmod(m["d"], m["length"])
		elif m["d"] >= m["length"] or m["d"] <= 0.0:
			m["d"] = clampf(m["d"], 0.0, m["length"])
			m["dir"] = -m["dir"]
		var p := along(m["pts"], m["d"])
		m["at"] = p[0]
		m["head"] = p[1] * m["dir"]
		if m["face"] != null:
			view.redraw_screen()


## Where a gangster is on his planned patrol, in lots (null when he has none).
func patrolling(person_id: int) -> Variant:
	for m in _beats:
		if m["who"] == person_id:
			return m["at"]
	return null


## Everyone and everything standing on the streets, for the view to sort with
## the traffic: calls add(point, thing, moving).
func each_mover(add: Callable) -> void:
	for m in _men:
		if m["alpha"] > 0.0:
			add.call(m["at"], m, true)
	for m in _beats:
		add.call(m["at"], m, true)
	for f in _forts:
		add.call(f["at"], f, false)


# ---------------------------------------------------------------- drawing

func draw_mover(m: Dictionary) -> void:
	var p := view.world(m["at"].x, m["at"].y)
	if m.get("kind", "") == "bags":
		_draw_bags(p, m["flip"], m["alpha"])
		return
	var to: Vector2 = m["out"] if m.has("out") else m["head"]
	var near := to.x > 0.0 or to.y > 0.0
	var flip := to.x > 0.0 or to.y < 0.0
	if m.has("out") or m.get("rest", 0.0) > 0.0:
		_draw_man(p, m["look"], "idle", 0 if near else 1, flip, m["alpha"])
	else:
		## on patrol the steps follow the ground; hurrying to a target they'd blur
		var steps: float = _clock * 10.0 if m.has("pace") else m["d"] / CityCitizens.STRIDE * 6.0
		_draw_man(p, m["look"], "walk_dl" if near else "walk_ul", int(steps), flip, m["alpha"])


func _draw_man(foot: Vector2, who: int, pose: String, step_no: int, flip: bool, alpha: float) -> void:
	var looks: Array = view._gang_looks
	if looks.is_empty():
		return
	var frames: Array = looks[posmod(who, looks.size())][pose]
	var frame: Texture2D = frames[posmod(step_no, frames.size())]
	var h := CityCitizens.CELL_H
	var w := frame.get_width() * h / frame.get_height()
	view._blit(frame, Rect2(foot - Vector2(w * 0.5, h * 0.97), Vector2(w, h)), flip, Color(1, 1, 1, alpha) * view._amb(Color.WHITE))


func _draw_bags(middle: Vector2, flip: bool, alpha: float) -> void:
	var tex: Texture2D = view._tex.get(BAGS_ART)
	if tex == null:
		return
	var w := IsoCityView.UNIT_W * 0.5 * BAGS_W
	var h := w * tex.get_height() / tex.get_width()
	view._blit(tex, Rect2(middle - Vector2(w * 0.5, h - w * 0.25), Vector2(w, h)), flip, Color(1, 1, 1, alpha) * view._amb(Color.WHITE))


## The dotted lines, in world space: full strength on the ground, and again
## faintly over the buildings (over = true) so a route is never lost. All the
## dots go out as one mesh.
func draw_lines(layer: CanvasItem, over: bool) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var px := 1.0 / view.zoom
	for pass_no in 2:                      ## dark rims first, then the dots
		for line in _lines:
			var c: Color = Color(0.05, 0.04, 0.03) if pass_no == 0 else line["colour"]
			c.a = line["alpha"] * (HIDDEN if over else 1.0) * (0.75 if pass_no == 0 else 1.0)
			var r := (DOT_R + (1.3 if pass_no == 0 else 0.0)) * px
			for p in dots(line["pts"], DOT_GAP * px):
				var first := pts.size()
				for k in DOT_SIDES:
					var a := TAU * k / DOT_SIDES
					pts.append(p + Vector2(cos(a), sin(a) * 0.62) * r)      ## lying on the ground
					cols.append(c)
					if k >= 2:
						idx.append_array([first, first + k - 1, first + k])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(), idx, pts, cols)


## Points every `gap` world px along a route, carried evenly round its corners.
func dots(route: PackedVector2Array, gap: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var left := 0.0
	for i in range(1, route.size()):
		var a := view.world(route[i - 1].x, route[i - 1].y)
		var b := view.world(route[i].x, route[i].y)
		var l := a.distance_to(b)
		var d := left
		while d < l:
			out.append(a.lerp(b, d / l))
			d += gap
		left = d - l
	return out


## Icons over the targets and the face of whoever is on his way, at screen size.
func draw_badges(layer: CanvasItem) -> void:
	for ic in _icons:
		var tip: Vector2
		if ic["block"] != null and ic["slot"] >= 0:
			tip = view.to_screen(view.lot_top(ic["block"], ic["slot"]))
		else:
			tip = view.to_screen(view.world(ic["at"].x, ic["at"].y))
		var grow: float = 1.0 + 0.35 * sin(ic["pop"] * PI)
		var r := 19.0 * grow
		var c := tip - Vector2(0, 46)
		layer.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, r - 3), c + Vector2(7, r - 3), c + Vector2(0, r + 9)]), ic["colour"])
		layer.draw_circle(c, r + 2.5, ic["colour"])
		layer.draw_circle(c, r, Deco.DARK)
		if ic["tex"] != null:
			var s := Vector2(27, 27) * grow
			layer.draw_texture_rect(ic["tex"], Rect2(c - s * 0.5, s), false)
	for m in _men + _beats:
		if m["face"] == null or m["alpha"] < 0.5:
			continue
		var at := view.to_screen(view.world(m["at"].x, m["at"].y)) - Vector2(0, CityCitizens.CELL_H * view.zoom + 17)
		layer.draw_circle(at, 15.0, Deco.BRASS)
		Deco.draw_face(layer, m["face"], at, 13.0)
