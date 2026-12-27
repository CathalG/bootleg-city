extends Control
class_name GangMap
## The player's people on the city (a layer of IsoCityView): a round portrait
## over the building each of them is in, or over his head when he's out on the
## street. They are the portraits of the CrewRow, so a captain's ring is his
## crew's week. Men of one crew in the same building share a portrait, the
## captain's if he's there, with how many they are. main.gd says who is picked
## (refresh) and opens the page of whoever is clicked (at).
##
## Where people are comes from CityCitizens.whereabouts, except while the map
## walks them through the plan (OrderMap.out). Francie keeps to the office.

const BOSS := -2                 ## stands in for a person id: the boss isn't one of the citizens
const R_IN := Vector2(29, 44)    ## portrait radius over a building, screen px, zoomed out and in
const R_OUT := Vector2(26, 36)   ## and over a man on the street
const STEM := 12.0               ## from the portrait down to what it points at
const GAP := 6.0
const OVER_ICON := 72.0          ## room for an order's icon on the same roof
const DIM := 0.35                ## while an order is being aimed: the buildings matter then

var view: IsoCityView
var _faces: Array[Dictionary] = []     ## {who, ids, crew, captain, tex, left, total, tip (world px), raise, door, nth, of}
var _key := 0
var _office := ""                       ## business id of the headquarters, looked up in refresh()
var _tips := {}                        ## business id -> top of the building in world px, likewise
var _lifts := {}                       ## who -> how far his face on the street is lifted off another, screen px
var _pictures := {}                    ## person id -> portrait
var _picked: Array = []
var _hot := -1                         ## the face under the mouse: its who (-1 for none)
var _hovering := false


func _init(v: IsoCityView) -> void:
	view = v
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


# ---------------------------------------------------------------- who and where

## After anything changed: who is in the crews, who is picked, is an order being aimed.
func refresh(picked: Array, aiming: bool) -> void:
	var ids: Array = []
	for crew: Crew in GameState.get_player().crews:
		for g in crew.people():
			ids.append(g.person_id)
	view.citizens.set_crew(ids)
	var hq := Goals.headquarters()
	_office = hq[0].businesses[hq[1]].business_id if not hq.is_empty() else ""
	_tips.clear()
	_picked = picked
	modulate.a = DIM if aiming else 1.0
	queue_redraw()


## Every frame: find everybody, and draw again only if somebody moved.
func step(delta: float) -> void:
	if view.citizens.grid != view.grid:
		return
	_faces = _find()
	_make_room(delta)
	var key := hash(_faces)
	if key != _key:
		_key = key
		queue_redraw()


## Faces on the street ride up over any face they'd cover, so everyone can be
## seen and clicked: men coming and going at the office door, mostly.
func _make_room(delta: float) -> void:
	var placed: Array = _faces.filter(func(f): return f["door"] != "").map(_spot)
	var was := _lifts
	_lifts = {}
	for f in _faces:
		if f["door"] != "":
			continue
		var s := _spot(f)
		var from: Vector2 = s[0]
		var r: float = s[1]
		var to := from
		for pass_no in placed.size():
			var clear := true
			for p in placed:
				var apart: float = p[1] + r + 3.0
				if to.distance_to(p[0]) < apart - 0.5:
					to.y = p[0].y - sqrt(apart * apart - pow(to.x - p[0].x, 2.0))
					clear = false
			if clear:
				break
		placed.append([to, r])
		var lift: float = lerpf(was.get(f["who"], 0.0), from.y - to.y, 1.0 - exp(-10.0 * delta))
		if lift > 0.5:
			_lifts[f["who"]] = lift
			f["raise"] = lift


func _find() -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	var inside := {}                       ## business id -> [faces over it]
	var out := view.orders.out()
	var add := func(face: Dictionary, door: String):
		face["door"] = door
		if not inside.has(door):
			inside[door] = []
		inside[door].append(face)
		faces.append(face)
	if _office != "" and not view.orders.is_out(BOSS):
		add.call(_face([BOSS], -1), _office)
	var crews := GameState.get_player().crews
	for i in crews.size():
		var together := {}                 ## business id -> this crew's face over it
		for g: Gangster in crews[i].people():
			if view.orders.is_out(g.person_id):
				continue
			var spot := view.citizens.whereabouts(g.person_id)
			if spot.has("at"):
				faces.append(_on_street(_face([g.person_id], i), spot["at"]))
			elif spot.has("door"):
				if together.has(spot["door"]):
					together[spot["door"]]["ids"].append(g.person_id)
				else:
					together[spot["door"]] = _face([g.person_id], i)
					add.call(together[spot["door"]], spot["door"])
	for o in out:
		var i := crews.find_custom(func(c): return c.has_person(o[0]))
		if i >= 0 or o[0] == BOSS:
			faces.append(_on_street(_face([o[0]], i), o[1]))
	for door: String in inside:
		if not _tips.has(door):
			var d: Dictionary = view.citizens._doors[door]
			_tips[door] = view.lot_top(d["block"], d["slot"])
		var lot: Dictionary = view.citizens._doors[door]
		var tip: Vector2 = _tips[door]
		var raise := OVER_ICON if view.orders.has_icon(lot["block"], lot["slot"]) else 0.0
		for k in inside[door].size():
			inside[door][k].merge({"tip": tip, "raise": raise, "nth": k, "of": inside[door].size()}, true)
	return faces


## A face not placed yet: the first of ids is whose it is.
func _face(ids: Array, crew_index: int) -> Dictionary:
	var f := {"who": ids[0], "ids": ids, "crew": crew_index, "captain": false, "left": 0, "total": 0,
			"door": "", "tip": Vector2.ZERO, "raise": 0.0, "nth": 0, "of": 1}
	if crew_index < 0:
		f["tex"] = Deco.boss_face()
		return f
	var crew: Crew = GameState.get_player().crews[crew_index]
	if not _pictures.has(ids[0]):
		_pictures[ids[0]] = Portraits.of(GameState.population.get_person(ids[0]), true)
	f["tex"] = _pictures[ids[0]]
	if crew.captain != null and crew.captain.person_id == ids[0]:
		f["captain"] = true
		f["left"] = crew.actions_left
		f["total"] = maxi(CrewSystem.max_actions(crew), crew.actions_left)
	return f


func _on_street(face: Dictionary, at: Vector2) -> Dictionary:
	face["tip"] = IsoCityView.world(at.x, at.y) - Vector2(0, CityCitizens.CELL_H)
	return face


## Where somebody is, in lots, for the camera (null when nowhere).
func place_of(who: int) -> Variant:
	for o in view.orders.out():
		if o[0] == who:
			return o[1]
	var spot := view.citizens.whereabouts(who)
	if spot.has("at"):
		return spot["at"]
	if spot.has("door"):
		var d: Dictionary = view.citizens._doors[spot["door"]]
		return view.lot_centre_units(d["block"], d["slot"])
	var hq := Goals.headquarters()
	return view.lot_centre_units(hq[0], hq[1]) if not hq.is_empty() else null


# ---------------------------------------------------------------- on the screen

## Middle and radius of a face on the screen.
func _spot(f: Dictionary) -> Array:
	var span: Vector2 = R_OUT if f["door"] == "" else R_IN
	var r := lerpf(span.x, span.y, clampf(inverse_lerp(0.3, 1.2, view.zoom), 0.0, 1.0))
	var aside: float = (f["nth"] - (f["of"] - 1) * 0.5) * (r * 2.0 + GAP)
	return [view.to_screen(f["tip"]) + Vector2(aside, -r - STEM - f["raise"]), r]


## The face at a point of the view, the front one if several ({} for none).
func at(point: Vector2) -> Dictionary:
	for i in range(_faces.size() - 1, -1, -1):
		var s := _spot(_faces[i])
		if point.distance_to(s[0]) <= s[1]:
			return _faces[i]
	return {}


## The mouse is over this face ({} for none). True while the name tag is this
## layer's business: over a face, or just off one.
func hover(face: Dictionary) -> bool:
	var was := _hovering
	_hovering = not face.is_empty()
	var who: int = face.get("who", -1)
	if who != _hot:
		_hot = who
		queue_redraw()
	return _hovering or was


## "Joe Doyle and 1 more, at Rosie's.  2 of 3 actions left"
func describe(f: Dictionary) -> String:
	var name: String = GameState.get_player().boss_name if f["who"] == BOSS else GameState.population.get_person(f["who"]).full_name()
	if f["ids"].size() > 1:
		name += " and %d more" % (f["ids"].size() - 1)
	var where := "out on the street"
	if f["door"] != "":
		where = "at " + view.citizens._doors[f["door"]]["biz"].display_name
	var text := "%s, %s" % [name, where]
	if f["captain"]:
		text += ".  %d of %d actions left" % [f["left"], f["total"]]
	return text


func _draw() -> void:
	var seen := Rect2(Vector2.ZERO, size).grow(R_IN.y * 2.0)
	var shown := _faces.filter(func(f): return seen.has_point(_spot(f)[0]))
	for f in shown:                        ## the pointers first, so none crosses a face
		var s := _spot(f)
		var tip := view.to_screen(f["tip"]) - Vector2(0, 2)
		var down: Vector2 = (tip - s[0]).normalized()
		var side: Vector2 = down.orthogonal() * s[1] * 0.3
		var root: Vector2 = s[0] + down * (s[1] - 2.0)
		draw_colored_polygon(PackedVector2Array([root + side, root - side, tip]), Deco.INK if _is_on(f) else Deco.BRASS)
	for f in shown:
		var s := _spot(f)
		_draw_face(f, s[0], s[1])


## Picked, or under the mouse.
func _is_on(f: Dictionary) -> bool:
	return f["who"] == _hot or f["ids"].any(func(id): return _picked.has(id))


func _draw_face(f: Dictionary, c: Vector2, r: float) -> void:
	var on := _is_on(f)
	draw_circle(c + Vector2(0, 3), r + 3.0, Color(0, 0, 0, 0.35))
	draw_circle(c, r + (4.0 if on else 1.5), Deco.INK if on else Deco.BG)
	CrewRow.draw_cap(self, f["tex"], c, r, r * 0.16, f["left"], f["total"])
	if f["ids"].size() > 1:
		var text := "×%d" % f["ids"].size()
		var px := int(r * 0.52)
		var b := c + Vector2(r, r) * 0.72
		draw_circle(b, r * 0.42, Deco.INK)
		var w := Deco.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(Deco.bold(), b + Vector2(-w * 0.5, px * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Deco.DARK)
