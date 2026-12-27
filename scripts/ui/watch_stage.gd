extends RefCounted
class_name WatchStage
## The week happening on the streets (part of IsoCityView). For each order
## main.gd reports, act() sends the men who did it walking up to the place and
## plays what they do there: a burning bottle and an explosion, windows going
## in, men pacing outside, guns in the street. It says how long that takes, so
## the talking can wait for it.
##
## The rules resolve the whole week at once, so a place would already be a ruin
## before anyone reached it: hold() keeps a building looking as it did until
## its scene gets to the moment (_reveal).
##
## Fire, smoke and glass are drawn in code. Painted frames replace the blast
## and the flames when they exist (SHEETS: 8 frames in a row each).

const CAMERA_RISE := 0.62         ## lots the camera looks above a building, to leave room for the words
const APPROACH := 3.2            ## lots of the way there that are seen
const PACE := 1.35               ## lots per second, walking
const RUN := 3.4
const APART := 0.24              ## lots between men standing side by side
const SMOKING_WEEKS := 1         ## a burnt-out place smokes this long after the fire
const MAX_BITS := 420
const SHEETS := {"explosion": "fx/explosion.png", "flame-window": "fx/flame-window.png"}
const SHEET_FRAMES := 8
## Men who go along with the one who was given the order.
const COMPANY := {"intimidate": 2, "trash": 1, "kill": 1, "attack": 3, "raid": 1, "siege": 3, "squeeze": 1, "takeover": 2}

const FIRE := [Color(1.0, 0.93, 0.62, 0.95), Color(1.0, 0.52, 0.12, 0.8), Color(0.55, 0.1, 0.03, 0.0)]
const SMOKE := [Color(0.16, 0.14, 0.13, 0.0), Color(0.15, 0.13, 0.125, 0.62), Color(0.3, 0.29, 0.28, 0.0)]
const STEAM := [Color(0.9, 0.92, 0.94, 0.0), Color(0.86, 0.88, 0.9, 0.6), Color(0.9, 0.92, 0.94, 0.0)]
const DUST := [Color(0.62, 0.55, 0.46, 0.5), Color(0.6, 0.54, 0.46, 0.35), Color(0.6, 0.55, 0.48, 0.0)]
const SPARK := [Color(1.0, 0.95, 0.7), Color(1.0, 0.6, 0.2), Color(0.8, 0.2, 0.05, 0.0)]
const FLASH := [Color(1.0, 0.97, 0.8, 1.0), Color(1.0, 0.75, 0.3, 0.7), Color(1.0, 0.5, 0.1, 0.0)]
const GUNSMOKE := [Color(0.86, 0.87, 0.92, 0.0), Color(0.84, 0.86, 0.9, 0.42), Color(0.72, 0.74, 0.8, 0.0)]
const GUN_LIGHT := Color(1.0, 0.74, 0.4)
const GOLD := [Color(1.0, 0.9, 0.5), Color(0.95, 0.75, 0.25), Color(0.8, 0.55, 0.15, 0.0)]
const GLASS := [Color(0.86, 0.94, 0.98), Color(0.7, 0.82, 0.88), Color(0.6, 0.72, 0.78, 0.0)]

var view: IsoCityView
var held := {}                   ## business_id -> how it looks until its scene: "", "broken", "burnt", "rubble"

var _windows := {}               ## art name -> [[x, y, w, h], ...] as fractions of the sprite
var _frames := {}                ## SHEETS key -> Array[Texture2D]
var _men: Array[Dictionary] = []
var _cars: Array[Dictionary] = []      ## a police car pulling up, waiting, driving off
var _cues: Array = []            ## [when, Callable], soonest first
var _t := 0.0
var _bits: Array[Dictionary] = []      ## world px: fire, smoke, sparks, glass
var _fires: Array[Dictionary] = []     ## {at, size, left, business}: burning windows
var _bottles: Array[Dictionary] = []
var _blasts: Array[Dictionary] = []    ## painted explosions playing: {at, t, size}
var _at := Vector2.ZERO                ## where the effects sort among the streets, in lots
var _light := 0.0                      ## firelight on the street, 0-1
var _light_at := Vector2.ZERO
var _flares: Array[Dictionary] = []    ## muzzle flashes showing: {at, dir, t, size}
var _gun_light := 0.0                  ## what the guns light up, 0-1: jumps with a shot and dies away, so a long burst glows rather than strobes
var _gun_at := Vector2.ZERO            ## where from, world px
var _lamp := 0.0                       ## the light from an open door, 0-1
var _lamp_to := 0.0
var _lamp_at := Vector2.ZERO
var _lit: Array = []                   ## [block, slot] whose front catches it
var _smoking: Array[Dictionary] = []   ## burnt-out places still smoking: {at, pts, due}
var _smoking_check := 0.0
var _jolt := 0.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()    ## its own: what is seen never changes what happens


func _init(v: IsoCityView) -> void:
	view = v
	_rng.randomize()
	var f := FileAccess.open(IsoCityView.ART + "windows.json", FileAccess.READ)
	var data: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
	if data is Dictionary:
		_windows = data
	for key: String in SHEETS:
		var path: String = IsoCityView.ART + SHEETS[key]
		if not ResourceLoader.exists(path):
			continue
		var img := (load(path) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		var w := img.get_width() / SHEET_FRAMES
		_frames[key] = range(SHEET_FRAMES).map(func(k): return view._sprite_from(img.get_region(Rect2i(k * w, 0, w, img.get_height()))))


# ---------------------------------------------------------------- how places look

## What has become of a building, by the rules.
static func wreck_of(b: Business) -> String:
	if b.status == Business.Status.DESTROYED:
		return "burnt" if b.soft_respawn else "rubble"
	return "broken" if b.damaged_until >= GameState.current_turn else ""


## And as it is to be drawn now.
func look_of(b: Business) -> String:
	return held[b.business_id] if held.has(b.business_id) else wreck_of(b)


## How every building looks before the week happens, for hold().
static func looks_now() -> Dictionary:
	var out := {}
	for block: Block in GameState.grid.blocks.values():
		for b in block.businesses:
			out[b.business_id] = wreck_of(b)
	return out


## Keep the places these results wrecked as they were (before: looks_now()),
## until their scenes. Anything else that changed simply shows.
func hold(results: Array, before: Dictionary) -> void:
	held.clear()
	for r: Dictionary in results:
		var b := _business(r)
		if r.get("action", "") in ["torch", "trash", "attack", "police"] and b != null and before.get(b.business_id, "") != wreck_of(b):
			held[b.business_id] = before[b.business_id]


func _reveal(id: String) -> void:
	if held.erase(id):
		view.redraw_all()


static func _business(act: Dictionary) -> Business:
	var where: Array = act.get("where", [])
	if where.is_empty():
		where = [act.get("block_id", ""), act.get("slot", -1)]
	var block: Block = GameState.grid.blocks.get(where[0])
	var slot: int = where[1]
	return block.businesses[slot] if block != null and slot >= 0 and slot < block.businesses.size() else null


# ---------------------------------------------------------------- scenes

## Send the men of one result (an entry of TurnManager.last_results) to a lot
## and play it. wait: seconds before they set off, while the camera travels.
## Returns when the talking can begin, in seconds from now.
func act(result: Dictionary, block: Block, slot: int, wait: float) -> float:
	_finish_scene()
	var who: int = result.get("person_id", -1)
	var id: String = result.get("action", "")
	_at = view._origin(block) + Vector2(3.04, 3.04)
	_lit = [block, slot]
	if view.citizens == null or view.citizens.grid != view.grid:
		return wait
	if id == "neglect":                   ## nobody was there, which is the trouble
		return wait + 0.3
	var rival: bool = id != "police" and result.get("gang_id", "") != GameState.player_gang_id
	if ActionCatalog.is_money(id) or (who < 0 and id != "police" and not rival):
		_cue(wait + 0.5, func(): _coins(_middle(block, slot) if slot >= 0 else view.world(_at.x - 1.5, _at.y - 1.5), 18))
		return wait + 1.3
	var loud: bool = result.get("mode", "loud") == "loud"
	var b: Business = block.businesses[slot] if slot >= 0 and slot < block.businesses.size() else null
	var door := _door(block, b)
	if id == "police":
		return _police(door, block, slot, result, wait) if not door.is_empty() else wait
	var gang: Array[Dictionary] = []
	for k in 1 + int(COMPANY.get(id, 0)):
		gang.append(_man(maxi(who, 0) + k, _face(who) if k == 0 and who >= 0 else null, wait + 0.3 * k))
		if rival:
			gang[k]["ring"] = IsoCityView.gang_color(result["gang_id"])
	_men = gang
	if b == null or door.is_empty():
		var spot := view.orders._place(block, slot)
		return _walk(gang, spot["pos"], spot["nodes"], Vector2(1, 0)) + 0.2
	match id:
		"torch":
			return _torch(gang, door, block, slot, result.get("outcome", "") == "done") if loud else _torch_inside(gang, door, block, slot, result.get("outcome", "") == "done")
		"trash":
			return _trash(gang, door, block, slot)
		"intimidate":
			return _intimidate(gang, door)
		"kill":
			return _kill(gang, door, block, slot, result, loud)
		"attack", "siege":
			return _attack(gang, door, block, slot, result, loud)
		"takeover":
			return _intimidate(gang, door) if result.get("outcome", "") == "signed" else _takeover(gang, door, block, slot, result.get("ok", true))
		"assault":
			return _assault(gang, door, result)
		"raid":
			return _raid(gang, door, block, slot, result)
		"scout":
			var there := _walk(gang, door["across"], door["across_nodes"], door["along"])
			gang[0]["segs"].append({"do": "stand", "secs": 99.0, "head": -door["out"]})
			return there + 0.8
		"extort", "squeeze":
			return _collect(gang, door, result, block, slot)
	return _walk(gang, door["pos"], door["nodes"], door["along"]) + 0.2


## Everything stops, and every building shows what became of it.
func clear() -> void:
	_finish_scene()
	_fires.clear()
	_bits.clear()
	_light = 0.0
	_smoking_check = 0.0
	if not held.is_empty():
		held.clear()
		view.redraw_all()


## How near the camera comes: on arrival, and closed in. Right up to a killing in the dark.
static func closeness(result: Dictionary) -> Vector2:
	return Vector2(2.5, 3.3) if result.get("action", "") == "kill" and result.get("mode", "loud") == "quiet" else IsoCityView.VISIT_ZOOM


## Where the camera looks: the place itself, or its door when it all happens there.
func focus(result: Dictionary, block: Block, slot: int) -> Vector2:
	if closeness(result) != IsoCityView.VISIT_ZOOM and slot >= 0:
		var door := _door(block, block.businesses[slot])
		if not door.is_empty():
			return door["pos"] + door["out"] * 0.3 - Vector2.ONE * 0.12
	var at := view.lot_centre_units(block, slot) if slot >= 0 else view.block_centre_units(block)
	return at - Vector2.ONE * CAMERA_RISE


## Nobody is out there for now.
func clear_men() -> void:
	_finish_scene()


## Whatever was still to happen in the last scene has happened.
func _finish_scene() -> void:
	for id in _men.map(func(m): return m.get("reveals", "")):
		if id != "":
			_reveal(id)
	_men = []
	_cars.clear()
	_cues.clear()
	_bottles.clear()
	_blasts.clear()
	_fires.clear()
	_flares.clear()
	_gun_light = 0.0
	_lamp = 0.0
	_lamp_to = 0.0
	if view._shine_layer != null:
		view._shine_layer.queue_redraw()
	_t = 0.0


## Loud: from the pavement across the street, a burning bottle.
func _torch(gang: Array[Dictionary], door: Dictionary, block: Block, slot: int, done: bool) -> float:
	var m := gang[0]
	var b: Business = block.businesses[slot]
	m["reveals"] = b.business_id
	var there := _walk(gang, door["across"], door["across_nodes"], door["along"])
	m["segs"].append({"do": "light", "secs": 0.75, "head": -door["out"]})
	m["segs"].append({"do": "throw", "secs": 0.35, "head": -door["out"]})
	var panes := panes_of(block, slot)
	var target: Vector2 = _lowest(panes) if not panes.is_empty() else view.world(door["pos"].x, door["pos"].y) - Vector2(0, 22)
	var from := view.world(door["across"].x, door["across"].y) - Vector2(0, 20)
	_cue(there + 0.95, func(): _bottles.append({"from": from, "to": target, "t": 0.0, "secs": 0.6}))
	var hit := there + 1.55
	_cue(hit, func():
		_blast(target, 0.7)
		_glass(target, 14)
		if not done:
			_reveal(b.business_id))
	_run_off(m, 0.35)
	return _burn(block, slot, target, hit, done)


## By night he slips in, and is walking away when it catches.
func _torch_inside(gang: Array[Dictionary], door: Dictionary, block: Block, slot: int, done: bool) -> float:
	var b: Business = block.businesses[slot]
	gang[0]["reveals"] = b.business_id
	var there := _walk(gang, door["pos"], door["nodes"], door["along"])
	_go_in(gang, door, 1.1)
	_run_off(gang[0], 0.0, PACE)
	var panes := panes_of(block, slot)
	var target: Vector2 = _lowest(panes) if not panes.is_empty() else view.world(door["pos"].x, door["pos"].y) - Vector2(0, 22)
	var hit := there + 2.4
	_cue(hit, func():
		_glass(target, 10)
		if not done:
			_reveal(b.business_id))
	return _burn(block, slot, target, hit, done)


## From the first flames to the shell (or to the buckets). Returns when it's over.
func _burn(block: Block, slot: int, first: Vector2, hit: float, done: bool) -> float:
	var id: String = block.businesses[slot].business_id
	var panes := panes_of(block, slot)
	panes.sort_custom(func(p, q): return p.distance_squared_to(first) < q.distance_squared_to(first))
	_cue(hit, func(): _fires.append({"at": first, "size": 1.5, "left": 99.0}))
	if not done:
		for k in mini(2, panes.size()):
			_cue(hit + 0.3 + 0.3 * k, func(): _fires.append({"at": panes[k], "size": 0.9, "left": 1.4}))
		_cue(hit + 1.9, func():
			_fires.clear()
			_puffs(first, 16, STEAM, 26.0, 1.5))
		return hit + 2.7
	var catching := panes.slice(0, 16)
	for k in catching.size():
		_cue(hit + 0.25 + 1.5 * k / catching.size(), func(): _fires.append({"at": catching[k], "size": _rng.randf_range(0.8, 1.2), "left": 99.0}))
	var middle := _middle(block, slot)
	_cue(hit + 2.1, func():
		_blast(middle, 1.7)
		for p in catching:
			_glass(p, 4))
	_cue(hit + 2.28, func():
		_puffs(middle, 26, SMOKE, 46.0, 2.6)
		_reveal(id)
		_fires = _fires.filter(func(_f): return _rng.randf() < 0.45)
		for f in _fires:
			f["left"] = _rng.randf_range(3.0, 7.0))
	return hit + 3.3


## In at the door, and every window comes out.
func _trash(gang: Array[Dictionary], door: Dictionary, block: Block, slot: int) -> float:
	var id: String = block.businesses[slot].business_id
	gang[0]["reveals"] = id
	var there := _walk(gang, door["pos"], door["nodes"], door["along"])
	_go_in(gang, door, 2.0)
	var panes := panes_of(block, slot)
	panes.shuffle()
	var bang := there + 0.9
	_cue(bang, func():
		_reveal(id)
		_jolt = 0.35)
	for k in panes.size():
		_cue(bang + 0.8 * k / panes.size(), func():
			_glass(panes[k], 9)
			_puffs(panes[k], 1, DUST, 9.0, 0.7))
	return bang + 1.7


## They gather out front, walk up and down a few times, then go in.
func _intimidate(gang: Array[Dictionary], door: Dictionary) -> float:
	var there := _walk(gang, door["pos"], door["nodes"], door["along"])
	var end := there
	for k in gang.size():
		var m := gang[k]
		var here: Vector2 = m["ends"]
		var side: Vector2 = door["along"] * (0.62 if k % 2 == 0 else -0.62)
		m["segs"].append({"do": "stand", "secs": there - _busy_until(m) + 0.5, "head": -door["out"]})
		for turn in 3:
			_path(m, PackedVector2Array([here, here + side]), PACE * 0.85)
			_path(m, PackedVector2Array([here + side, here - side * 0.35]), PACE * 0.85)
			_path(m, PackedVector2Array([here - side * 0.35, here]), PACE * 0.85)
		end = maxf(end, _busy_until(m))
	for k in gang.size():
		gang[k]["segs"].append({"do": "stand", "secs": end - _busy_until(gang[k]) + 0.3 + 0.25 * k, "head": -door["out"]})
	_go_in(gang, door, 0.0)
	return end + 1.0


## The owner is hauled out on the pavement and knocked down.
func _assault(gang: Array[Dictionary], door: Dictionary, result: Dictionary) -> float:
	var there := _walk(gang, door["pos"], door["nodes"], door["along"])
	var m := gang[0]
	_go_in(gang, door, 0.5)
	var out := _busy_until(m)
	m["segs"].append({"do": "punch", "secs": 1.2, "head": -door["along"]})
	m["segs"].append({"do": "stand", "secs": 99.0, "head": -door["along"]})
	var v := _owner(result, door, there + 0.9)
	_path(v, PackedVector2Array([v["at"], door["pos"]]), PACE)
	v["segs"].append({"do": "stand", "secs": maxf(0.1, out + 0.8 - _busy_until(v)), "head": door["along"]})
	v["segs"].append({"do": "fall", "secs": 0.35, "head": door["along"]})
	v["segs"].append({"do": "down", "secs": 99.0, "head": door["along"]})
	var chin: Vector2 = view.world(door["pos"].x, door["pos"].y) - Vector2(0, 18)
	for k in 3:
		_cue(out + 0.2 + 0.35 * k, func():
			_flash(chin, 9.0)
			_puffs(chin, 2, DUST, 8.0, 0.4)
			_jolt = 0.12)
	return out + 1.7


## In at the door and things get broken. They stay if the place is theirs now,
## or come out in a hurry.
func _takeover(gang: Array[Dictionary], door: Dictionary, block: Block, slot: int, won: bool) -> float:
	var there := _walk(gang, door["pos"], door["nodes"], door["along"])
	_go_in(gang, door, 0.0 if won else 1.6)
	if not won:
		for m in gang:
			_run_off(m, 0.0)
	var panes := panes_of(block, slot)
	if panes.is_empty():
		panes = [view.world(door["pos"].x, door["pos"].y) - Vector2(0, 24)]
	for k in 4:
		_cue(there + 0.8 + 0.3 * k, func():
			_puffs(panes[_rng.randi() % panes.size()], 3, DUST, 10.0, 0.6)
			_jolt = 0.15)
	return there + 2.6


## Guns out, in and out at the double; or straight back out with a shotgun
## behind them, unless something else stopped it (ActionSystem.raid_trouble).
func _raid(gang: Array[Dictionary], door: Dictionary, block: Block, slot: int, result: Dictionary) -> float:
	var there := _walk(gang, door["pos"], door["nodes"], door["along"])
	var good: bool = result.get("ok", true)
	var at: Vector2 = view.world(door["pos"].x, door["pos"].y) - Vector2(0, 20)
	_go_in(gang, door, 1.3 if good else 0.6)
	var out := _busy_until(gang[0])
	for m in gang:
		_run_off(m, 0.0)
	_cue(there + 0.7, func(): _flash(at, 18.0))
	if good:
		_cue(out, func(): _coins(at, 12))
	elif result.get("outcome", "") == "police":
		var along: Vector2 = door["along"]
		var kerb: Vector2 = door["pos"] + door["out"] * 0.36 - along * 0.55
		_cars.append({"kind": "police", "from": kerb - along * 3.4, "to": kerb, "off": kerb + along * 3.6, "arrive": [out - 1.2, out + 0.3], "leave": out + 4.0,
				"pos": kerb - along * 3.4, "head": along, "dir": Vector2i.ZERO})
	elif result.get("outcome", "") in ["failed", "rivals"]:
		for k in 2:
			_cue(out - 0.25 + 0.4 * k, func():
				_flash(at, 26.0)
				_glass(at, 8)
				_jolt = 0.2)
	return out + 0.8


## At the door; if they pay, the money shows.
func _collect(gang: Array[Dictionary], door: Dictionary, result: Dictionary, block: Block, slot: int) -> float:
	var there := _walk(gang, door["pos"], door["nodes"], door["along"])
	for m in gang:
		m["segs"].append({"do": "stand", "secs": 99.0, "head": -door["out"]})
	var paid: bool = result["action"] == "squeeze"
	for t: Dictionary in result.get("targets", []):
		if t["block_id"] == block.block_id and t["slot"] == slot:
			paid = t["outcome"] == "paid"
	if paid:
		_cue(there + 0.4, func(): _coins(view.world(door["pos"].x, door["pos"].y) - Vector2(0, 16), 10))
	return there + 0.9


## The car pulls up, officers go in, and come out with someone, or shut the place.
func _police(door: Dictionary, block: Block, slot: int, result: Dictionary, wait: float) -> float:
	var along: Vector2 = door["along"]
	var kerb: Vector2 = door["pos"] + door["out"] * 0.36 - along * 0.55
	var here := wait + 1.1
	_cars.append({"kind": "police", "from": kerb - along * 3.4, "to": kerb, "off": kerb + along * 3.6, "arrive": [wait * 0.5, here], "leave": 9999.0,
			"pos": kerb - along * 3.4, "head": along, "dir": Vector2i.ZERO})
	var car: Dictionary = _cars.back()
	var raid: bool = result["outcome"] == "raided"
	var taken: Array = result.get("people", []).slice(0, 3)
	var officers: Array[Dictionary] = []
	for k in 3 if raid else 2:
		var o := _man(k, null, here + 0.15 + 0.25 * k)
		o["tint"] = Color(0.5, 0.62, 1.15)
		o["at"] = kerb
		o["ends"] = kerb
		_path(o, PackedVector2Array([kerb, door["pos"], _doorstep(door)]), PACE * 1.4)
		officers.append(o)
	_men = officers
	var inside := _busy_until(officers.back())
	if raid:
		var id: String = block.businesses[slot].business_id
		officers[0]["reveals"] = id
		for o in officers:
			o["segs"].append({"do": "gone", "secs": 99.0})
		var panes := panes_of(block, slot)
		_cue(inside + 0.2, func():
			_jolt = 0.4
			for p in panes:
				_glass(p, 5))
		_cue(inside + 1.0, func():
			_puffs(_middle(block, slot), 26, DUST, 46.0, 2.0)
			_reveal(id))
		return inside + 1.9
	if taken.is_empty():
		taken = [-1]                          ## indicted: the boss himself
	var back := inside + 0.9
	var way := PackedVector2Array([_doorstep(door), door["pos"], kerb])
	for k in taken.size():
		var m := _man(maxi(int(taken[k]), 0), _face(taken[k]) if taken[k] >= 0 else Deco.boss_face(), back + 0.45 * k)
		m["at"] = _doorstep(door)
		_path(m, way, PACE * 0.8)
		m["segs"].append({"do": "gone", "secs": 99.0})
		_men.append(m)
	for k in officers.size():
		officers[k]["segs"].append({"do": "gone", "secs": maxf(0.01, back - 0.25 + (0.5 + 0.45 * taken.size()) * k - _busy_until(officers[k]))})
		_path(officers[k], way, PACE * 0.8)
		officers[k]["segs"].append({"do": "gone", "secs": 99.0})
	var gone := 0.0
	for m in _men:
		gone = maxf(gone, _busy_until(m) - 99.0)
	car["leave"] = gone + 0.4
	return back + 0.7                         ## they talk as he is walked to the car


## The owner of the place, about to come out of his door.
func _owner(result: Dictionary, door: Dictionary, wait: float) -> Dictionary:
	var victim: Person = GameState.population.get_person(result.get("victim_id", -1)) if result.get("victim_id", -1) >= 0 else null
	var v := _man(0, null, wait)
	v["wears"] = view.citizens._look_for(victim) if victim != null else -1
	v["at"] = _doorstep(door)
	v["ends"] = v["at"]
	_men.append(v)
	return v


## Loud: he is called out of his door and shot down in front of it, or gets back in.
func _kill(gang: Array[Dictionary], door: Dictionary, block: Block, slot: int, result: Dictionary, loud: bool) -> float:
	var done: bool = result.get("outcome", "") == "done"
	if not loud:
		return _kill_by_night(gang, door, result, done)
	var there := _walk(gang, door["pos"] + door["out"] * 0.62, door["nodes"], door["along"])
	var v := _owner(result, door, there + 0.1)
	_path(v, PackedVector2Array([v["at"], door["pos"]]), PACE)
	v["segs"].append({"do": "stand", "secs": 0.75, "head": door["out"]})
	if done:
		v["segs"].append({"do": "fall", "secs": 0.4, "head": door["out"]})
		v["segs"].append({"do": "down", "secs": 99.0, "head": door["out"]})
	else:
		_path(v, PackedVector2Array([door["pos"], _doorstep(door)]), RUN)
		v["segs"].append({"do": "gone", "secs": 99.0})
	var fire := there + 0.95
	for m in gang:
		m["segs"].append({"do": "aim", "secs": fire + 1.0 - _busy_until(m), "head": -door["out"]})
		_run_off(m, 0.0)
	var body: Vector2 = view.world(door["pos"].x, door["pos"].y) - Vector2(0, 14)
	for k in 6:
		_cue(fire + 0.13 * k, func():
			_shot(gang[k % gang.size()], body + Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-10, 6)), k % 2 == 0))
	return fire + 1.5


## By night: he comes out to lock up. One man steps out of the dark across the
## street, walks up to him and fires; the smoke is still hanging there when he
## has gone. The other keeps watch.
func _kill_by_night(gang: Array[Dictionary], door: Dictionary, result: Dictionary, done: bool) -> float:
	var there := _walk(gang, door["across"], door["across_nodes"], door["along"])
	var m := gang[0]
	var v := _owner(result, door, there - 0.5)
	_path(v, PackedVector2Array([v["at"], door["pos"]]), PACE * 0.7)
	var near: Vector2 = door["pos"] + door["out"] * 0.6
	_path(m, PackedVector2Array([m["ends"], near]), PACE * 0.8)
	var up := _busy_until(m)
	v["segs"].append({"do": "stand", "secs": maxf(0.3, up + 0.15 - _busy_until(v)), "head": -door["out"]})     ## at the lock
	v["segs"].append({"do": "stand", "secs": 0.55, "head": door["out"]})          ## he hears him
	_lamp_at = view.world(door["pos"].x, door["pos"].y)
	_cue(maxf(0.0, there - 0.6), func(): _lamp_to = 1.0)                          ## the door opens and lights the pavement
	var fire := up + 0.6
	var body: Vector2 = view.world(door["pos"].x, door["pos"].y) - Vector2(0, 14)
	var shots: Array = [0.0, 0.3, 0.52, 1.75] if done else [0.0, 0.2, 0.42, 0.66]
	for k in shots.size():
		_cue(fire + shots[k], func():
			_shot(m, body + Vector2(_rng.randf_range(-5, 5), 12.0 if done and k == 3 else _rng.randf_range(-6, 5)), true, false, 7)
			_jolt = maxf(_jolt, 0.12))
	if done:
		v["segs"].append({"do": "fall", "secs": 0.45, "head": door["out"]})
		v["segs"].append({"do": "down", "secs": 99.0, "head": door["out"]})
	else:
		_path(v, PackedVector2Array([door["pos"], _doorstep(door)]), RUN)
		v["segs"].append({"do": "gone", "secs": 99.0})
	m["segs"].append({"do": "aim", "secs": fire + shots.back() + 0.9 - up, "head": -door["out"]})
	for other in gang.slice(1):
		other["segs"].append({"do": "stand", "secs": fire + shots.back() + 0.6 - _busy_until(other), "head": door["along"]})
	for g in gang:
		_run_off(g, 0.0, PACE if done else RUN)       ## no hurry
	return fire + shots.back() + 1.1


## A line of guns across the street, firing on the front of the place.
func _attack(gang: Array[Dictionary], door: Dictionary, block: Block, slot: int, result: Dictionary, loud: bool) -> float:
	var outcome: String = result.get("outcome", "")
	var id: String = block.businesses[slot].business_id
	gang[0]["reveals"] = id
	var there := _walk(gang, door["across"], door["across_nodes"], door["along"])
	var panes := panes_of(block, slot)
	if panes.is_empty():
		panes = [view.world(door["pos"].x, door["pos"].y) - Vector2(0, 24)]
	var stop := there + 2.6
	for m in gang:
		m["segs"].append({"do": "aim", "secs": stop - _busy_until(m), "head": -door["out"]})
	for k in 34:
		_cue(there + 0.3 + 2.1 * k / 34.0, func():
			_shot(gang[_rng.randi() % gang.size()], panes[_rng.randi() % panes.size()], k % 2 == 0))
	for k in 9 if outcome == "failed" else 4:       ## they shoot back
		_cue(there + 0.7 + 0.22 * k, func(): _flash(panes[_rng.randi() % panes.size()], 13.0))
	match outcome:
		"failed":
			var hit := gang.back() as Dictionary
			hit["segs"].back()["secs"] -= 0.8
			hit["segs"].append({"do": "fall", "secs": 0.4, "head": -door["out"]})
			hit["segs"].append({"do": "down", "secs": 99.0, "head": -door["out"]})
			for m in gang.slice(0, -1):
				_run_off(m, 0.0)
		"destroyed":
			var middle := _middle(block, slot)
			_cue(stop, func(): _blast(middle, 1.8))
			_cue(stop + 0.18, func():
				_puffs(middle, 30, SMOKE, 48.0, 2.6)
				_reveal(id))
			for m in gang:
				_run_off(m, 0.5)
			return stop + 1.5
		_:
			for m in gang:
				_path(m, PackedVector2Array([m["ends"], door["pos"], _doorstep(door)]), PACE * 1.5)
				m["segs"].append({"do": "gone", "secs": 99.0})
	return stop + 0.7


# ---------------------------------------------------------------- the men

func _man(look: int, face: Texture2D, wait: float) -> Dictionary:
	return {"look": look, "face": face, "segs": [{"do": "gone", "secs": wait}], "k": 0, "in": 0.0, "at": Vector2.ZERO, "ends": Vector2.ZERO,
			"head": Vector2(0, 1), "alpha": 0.0, "do": "gone", "steps": 0.0}


static func _face(id: int) -> Texture2D:
	var p := GameState.population.get_person(id)
	return Portraits.of(p, true) if p != null else null


static func _busy_until(m: Dictionary) -> float:
	var secs := 0.0
	for s in m["segs"]:
		secs += s["secs"]
	return secs


func _path(m: Dictionary, pts: PackedVector2Array, pace: float) -> void:
	m["segs"].append({"do": "walk" if pace <= PACE * 1.6 else "run", "pts": pts, "secs": maxf(0.01, OrderMap.length_of(pts) / pace), "pace": pace})
	m["ends"] = pts[-1]


## Bring them up the pavement from headquarters' side to `to`, ending side by
## side. Only the last stretch is walked. Returns when the last one is there.
func _walk(gang: Array[Dictionary], to: Vector2, nodes: Array, along: Vector2) -> float:
	var hq := Goals.headquarters()
	var start: Dictionary = view.orders._place(hq[0], hq[1]) if not hq.is_empty() else {"pos": to, "nodes": nodes}
	var pts := PackedVector2Array([to])
	if not start["pos"].is_equal_approx(to):
		var w := {}
		view.citizens._route_into(w, {"pos": to, "nodes": nodes}, start["pos"], start["nodes"])
		pts = OrderMap._joined(PackedVector2Array(), w["pts"])
	pts = _tail(pts, APPROACH)
	if OrderMap.length_of(pts) < 1.0:       ## next door, or headquarters itself: up the street a little
		pts = PackedVector2Array([to + along * 1.6, to])
	var there := 0.0
	for k in gang.size():
		var mine := pts.duplicate()
		mine[-1] = to + along * APART * (k - (gang.size() - 1) * 0.5)
		_path(gang[k], mine, PACE)
		there = maxf(there, _busy_until(gang[k]))
	for m in gang:
		if gang.size() > 1:
			m["segs"].append({"do": "stand", "secs": there - _busy_until(m) + 0.01, "head": Vector2(0, 1)})
	return there


static func _tail(pts: PackedVector2Array, length: float) -> PackedVector2Array:
	var out := PackedVector2Array([pts[-1]])
	for i in range(pts.size() - 2, -1, -1):
		var l := out[-1].distance_to(pts[i])
		if l >= length:
			out.append(out[-1].move_toward(pts[i], length))
			break
		length -= l
		out.append(pts[i])
	out.reverse()
	return out


## Through the door one after another; back out after `inside` seconds (0: they stay in).
func _go_in(gang: Array[Dictionary], door: Dictionary, inside: float) -> void:
	for k in gang.size():
		var m := gang[k]
		m["segs"].append({"do": "stand", "secs": 0.01 + 0.2 * k, "head": -door["out"]})
		_path(m, PackedVector2Array([m["ends"], door["pos"], _doorstep(door)]), PACE)
		m["segs"].append({"do": "gone", "secs": inside if inside > 0.0 else 99.0})
		if inside > 0.0:
			_path(m, PackedVector2Array([_doorstep(door), door["pos"], door["pos"] + door["along"] * APART * (k + 1)]), PACE)


## Away along the pavement he is on, and out of sight.
func _run_off(m: Dictionary, wait: float, pace := RUN) -> void:
	if wait > 0.0:
		m["segs"].append({"do": "stand", "secs": wait, "head": m.get("faces", Vector2(0, 1))})
	var way := Vector2(1, 0)
	for s in m["segs"]:
		if s.has("pts") and s["pts"].size() > 1 and m["segs"].find(s) <= 1:
			way = (s["pts"][-2] - s["pts"][-1]).normalized()      ## back the way he came
	_path(m, PackedVector2Array([m["ends"], m["ends"] + way * 2.6]), pace)
	m["segs"].back()["fades"] = true
	m["segs"].append({"do": "gone", "secs": 99.0})


## A business's door with the pavement facing it across the street:
## {pos, nodes, out, along, across, across_nodes}, {} if it has none.
func _door(block: Block, b: Business) -> Dictionary:
	var d: Dictionary = view.citizens._doors.get(b.business_id, {}) if b != null else {}
	if d.is_empty():
		return {}
	var out: Vector2 = d["out"]
	var gx: int = block.grid_x
	var gy: int = block.grid_y
	var on_u := out.x != 0.0
	var line := (gx if on_u else gy) + int(out.x + out.y > 0.0)
	var far: float = view.line_width(line) - view._foot(line)
	var res := {"pos": d["pos"], "nodes": [d["a"], d["b"]], "out": out, "along": d["along"],
			"across": d["pos"] + out * far * 0.6, "across_nodes": [d["a"], d["b"]]}      ## at the city's edge: out in the road
	if view.citizens._has_block(Vector2i(gx + int(out.x), gy + int(out.y))):
		var c := view.citizens
		var pair: Array = [c._node(line, gy, int(out.x), 1), c._node(line, gy + 1, int(out.x), -1)] if on_u \
				else [c._node(gx, line, 1, int(out.y)), c._node(gx + 1, line, -1, int(out.y))]
		if pair.all(func(k): return c._node_ok[k] == 1):
			## Facing us, the pavement over there is behind the next block's roofs: he steps into the road.
			res["across"] = d["pos"] + out * far * (0.52 if out.x + out.y > 0.0 else 1.0)
			res["across_nodes"] = pair
	return res


static func _doorstep(door: Dictionary) -> Vector2:
	return door["pos"] - door["out"] * 0.12


# ---------------------------------------------------------------- the building

## The middles of a building's windows that can be seen, in world px.
func panes_of(block: Block, slot: int) -> Array:
	var art := view._art_at(block, slot)
	var out: Array = []
	if not view._tex.has(art):
		return out
	var r := view._lot_rect(block, slot, art)
	var flip := view._flipped(block, slot) and not block.is_big()
	for w: Array in _windows.get(art, []):
		var p := r.position + Vector2(1.0 - w[0] if flip else w[0], w[1]) * r.size
		var hit := view.pick(view.to_screen(p))
		if hit["block"] == block and hit["slot"] == slot:
			out.append(p)
	return out


func _middle(block: Block, slot: int) -> Vector2:
	var c := view.lot_centre_units(block, slot)
	return (view.lot_top(block, slot) + view.world(c.x, c.y)) * 0.5


static func _lowest(panes: Array) -> Vector2:
	return panes.reduce(func(a, p): return p if p.y > a.y else a)


# ---------------------------------------------------------------- fire, smoke, glass

func _cue(when: float, what: Callable) -> void:
	_cues.append([when, what])


func _bit(at: Vector2, v: Vector2, life: float, size: Vector2, ink: Array, weight := 0.0, solid := false) -> void:
	if _bits.size() < MAX_BITS:
		_bits.append({"at": at, "v": v, "t": 0.0, "life": life, "size": size, "ink": ink, "weight": weight, "solid": solid, "spin": _rng.randf() * TAU,
				"floor": at.y + _rng.randf_range(14, 60)})


func _puffs(at: Vector2, n: int, ink: Array, spread: float, life: float) -> void:
	for k in n:
		var d := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * Vector2(1, 0.6)
		_bit(at + d * spread * 0.4, d * spread * 0.7 + Vector2(5, -16), life * _rng.randf_range(0.6, 1.0), Vector2(spread * 0.3, spread * 0.85), ink)


func _flash(at: Vector2, size: float) -> void:
	_bit(at, Vector2.ZERO, 0.1, Vector2(size, size * 0.7), FLASH)


func _blast(at: Vector2, size: float) -> void:
	_jolt = maxf(_jolt, 0.45 * size)
	_light = 1.0
	_light_at = at
	if _frames.has("explosion"):
		_blasts.append({"at": at, "t": 0.0, "size": size})
	else:
		_bit(at, Vector2.ZERO, 0.22, Vector2(40, 95) * size, FLASH)
		for k in int(20 * size):
			var d := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf())
			_bit(at + d * 10.0 * size, d * 78.0 * size + Vector2(0, -20), _rng.randf_range(0.4, 0.85), Vector2(12, 24) * size, FIRE)
	for k in int(16 * size):
		_bit(at, Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(50, 150) + Vector2(0, -50), _rng.randf_range(0.5, 1.1), Vector2(1.8, 0.8), SPARK, 210.0, true)
	_puffs(at, int(8 * size), SMOKE, 30.0 * size, 1.9)


func _glass(at: Vector2, n: int) -> void:
	for k in n:
		_bit(at + Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-5, 5)), Vector2(_rng.randf_range(-42, 42), _rng.randf_range(-48, 12)),
				_rng.randf_range(0.7, 1.4), Vector2(_rng.randf_range(1.2, 2.8), 1.0), GLASS, 230.0, true)


func _coins(at: Vector2, n: int) -> void:
	for k in n:
		_bit(at + Vector2(_rng.randf_range(-6, 6), 0), Vector2(_rng.randf_range(-26, 26), _rng.randf_range(-85, -45)), _rng.randf_range(0.8, 1.3), Vector2(2.2, 1.6), GOLD, 190.0, true)


## A muzzle flash, and chips flying where it lands.
## A gun going off: the flash, what it lights, and smoke that hangs about.
func _shot(m: Dictionary, target: Vector2, tracer: bool, at_glass := true, smoke := 2) -> void:
	var toward := view.world(m["head"].x, m["head"].y).normalized()
	var muzzle := view.world(m["at"].x, m["at"].y) + Vector2(0, -15) + toward * 11.0
	_flash(muzzle, 11.0)
	_flares.append({"at": muzzle, "dir": (target - muzzle).angle(), "t": 0.0, "size": _rng.randf_range(0.85, 1.25)})
	_gun_light = minf(1.0, _gun_light + 0.75)
	_gun_at = muzzle
	for k in smoke:
		_bit(muzzle + toward * _rng.randf_range(2, 9), toward * _rng.randf_range(3, 11) + Vector2(_rng.randf_range(-3, 5), _rng.randf_range(-9, -3)),
				_rng.randf_range(2.6, 4.6), Vector2(3.0, _rng.randf_range(13, 21)), GUNSMOKE)
	if tracer:
		_bit(muzzle, (target - muzzle) / 0.09, 0.09, Vector2(1.6, 1.2), FLASH, 0.0, true)
	if at_glass:
		_glass(target, 3)
	_puffs(target, 1, DUST, 7.0, 0.5)


static func _ink(ink: Array, t: float) -> Color:
	return ink[0].lerp(ink[1], t / 0.35) if t < 0.35 else ink[1].lerp(ink[2], (t - 0.35) / 0.65)


# ---------------------------------------------------------------- moving

func is_busy() -> bool:
	return not (_men.is_empty() and _bits.is_empty() and _fires.is_empty() and _cues.is_empty() and _cars.is_empty())


func step(delta: float) -> void:
	_clock += delta
	_smoulder(delta)
	if not is_busy() and _jolt <= 0.0:
		return
	_t += delta
	var due := _cues.filter(func(c): return c[0] <= _t)
	_cues = _cues.filter(func(c): return c[0] > _t)
	due.sort_custom(func(a, b): return a[0] < b[0])
	for c in due:
		c[1].call()
	for m in _men:
		_step_man(m, delta)
	for c in _cars:
		var came := smoothstep(c["arrive"][0], c["arrive"][1], _t)
		var went := clampf((_t - c["leave"]) / 1.8, 0.0, 1.0)
		c["pos"] = c["from"].lerp(c["to"], came) if went <= 0.0 else c["to"].lerp(c["off"], went * went)
	_cars = _cars.filter(func(c): return _t < c["leave"] + 1.8)
	for b in _bottles:
		b["t"] += delta / b["secs"]
		_bit(_bottle_at(b), Vector2(0, -8), 0.25, Vector2(4.5, 2.0), FIRE)
	_bottles = _bottles.filter(func(b): return b["t"] < 1.0)
	for b in _blasts:
		b["t"] += delta
	_blasts = _blasts.filter(func(b): return b["t"] < 0.8)
	for f in _fires:
		f["left"] -= delta
		if not _frames.has("flame-window") and _rng.randf() < delta * 34.0:
			var s: float = f["size"]
			_bit(f["at"] + Vector2(_rng.randf_range(-3.5, 3.5) * s, 3), Vector2(_rng.randf_range(-3, 5), _rng.randf_range(-40, -22)),
					_rng.randf_range(0.35, 0.7), Vector2(5.2, 1.6) * s, FIRE)
		if _rng.randf() < delta * 1.6:
			_bit(f["at"] - Vector2(0, 12), Vector2(_rng.randf_range(4, 12), _rng.randf_range(-32, -22)), _rng.randf_range(1.6, 2.6), Vector2(7, 24), SMOKE)
		if _rng.randf() < delta * 1.2:
			_bit(f["at"], Vector2(_rng.randf_range(-10, 16), _rng.randf_range(-60, -35)), 1.2, Vector2(1.2, 0.5), SPARK, -8.0, true)
	_fires = _fires.filter(func(f): return f["left"] > 0.0)
	if not _fires.is_empty():
		_light_at = _fires[0]["at"]
	_light = move_toward(_light, clampf(_fires.size() / 7.0, 0.0, 0.8), delta * 1.6)
	for f in _flares:
		f["t"] += delta / 0.075
	_flares = _flares.filter(func(f): return f["t"] < 1.0)
	if _lamp != _lamp_to:
		_lamp = move_toward(_lamp, _lamp_to, delta * 2.5)
		view._shine_layer.queue_redraw()
	if _gun_light > 0.0:
		_gun_light = maxf(0.0, _gun_light - delta * lerpf(2.2, 7.0, _gun_light))
		view._shine_layer.queue_redraw()
	for b in _bits:
		b["t"] += delta / b["life"]
		b["v"].y += b["weight"] * delta
		b["at"] += b["v"] * delta
		if b["weight"] > 100.0 and b["at"].y > b["floor"]:       ## lands and lies there
			b["v"] = Vector2.ZERO
			b["weight"] = 0.0
	_bits = _bits.filter(func(b): return b["t"] < 1.0)
	_jolt = maxf(0.0, _jolt - delta)
	view.jolt = Vector2(sin(_clock * 71.0), cos(_clock * 57.0)) * _jolt * 9.0
	view._apply_camera()                   ## (also redraws the faces that follow the men)


func _step_man(m: Dictionary, delta: float) -> void:
	m["in"] += delta
	while m["k"] < m["segs"].size() - 1 and m["in"] >= m["segs"][m["k"]]["secs"]:
		m["in"] -= m["segs"][m["k"]]["secs"]
		m["k"] += 1
	var s: Dictionary = m["segs"][m["k"]]
	m["do"] = s["do"]
	var t: float = clampf(m["in"] / s["secs"], 0.0, 1.0)
	m["part"] = t
	if s.has("pts"):
		var p := OrderMap.along(s["pts"], t * s["secs"] * s["pace"])
		m["at"] = p[0]
		m["head"] = p[1]
		m["steps"] += s["pace"] * delta
	elif s.has("head"):
		m["head"] = s["head"]
	var shown := 0.0 if s["do"] == "gone" else 1.0
	if s.get("fades", false):
		shown = clampf((1.0 - t) * 3.0, 0.0, 1.0)
	m["alpha"] = move_toward(m["alpha"], shown, delta / 0.18)


static func _bottle_at(b: Dictionary) -> Vector2:
	return b["from"].lerp(b["to"], b["t"]) - Vector2(0, sin(b["t"] * PI) * 46.0)


## Places that burnt this week go on smoking while the next one is planned.
func _smoulder(delta: float) -> void:
	_smoking_check -= delta
	if _smoking_check <= 0.0:
		_smoking_check = 2.0
		_smoking.clear()
		for block: Block in view.grid.blocks.values():
			for i in block.businesses.size():
				var b: Business = block.businesses[i]
				if b.status == Business.Status.DESTROYED and look_of(b) == "burnt" and b.destroyed_on_turn >= GameState.current_turn - SMOKING_WEEKS:
					_smoking.append({"block": block, "at": view.lot_top(block, i) + Vector2(0, 26)})
	if _smoking.is_empty():
		return
	var seen := Rect2(view.to_world(Vector2.ZERO), view.size / view.zoom).grow(60.0)
	for s in _smoking:
		if seen.has_point(s["at"]) and _rng.randf() < delta * 2.6 and _bits.size() < MAX_BITS / 2:
			if _men.is_empty() and _fires.is_empty():
				_at = view._origin(s["block"]) + Vector2(3.04, 3.04)
			_bit(s["at"] + Vector2(_rng.randf_range(-22, 22), _rng.randf_range(-6, 8)), Vector2(_rng.randf_range(4, 11), _rng.randf_range(-19, -12)),
					_rng.randf_range(2.4, 3.8), Vector2(5, 21), SMOKE)


# ---------------------------------------------------------------- drawing

## The men and the effects, for the view to sort with the traffic.
func each_mover(add: Callable) -> void:
	for m in _men:
		if m["alpha"] > 0.0:
			add.call(m["at"], m)
	for c in _cars:
		if _t >= c["arrive"][0]:
			add.call(c["pos"], c)
	if not (_bits.is_empty() and _fires.is_empty() and _bottles.is_empty() and _blasts.is_empty()):
		add.call(_at, {"effects": true})


func draw_mover(m: Dictionary) -> void:
	if m.has("effects"):
		_draw_effects()
		return
	if m.has("kind"):
		view._draw_car(m)
		return
	var p := view.world(m["at"].x, m["at"].y)
	var to: Vector2 = m["head"]
	var near := to.x > 0.0 or to.y > 0.0
	var flip := to.x > 0.0 or to.y < 0.0
	var toward := view.world(to.x, to.y).normalized()
	var pose := "idle"
	var frame := 0 if near else 1
	var turn := 0.0
	if m.has("ring"):                          ## a rival's man: his gang's colour under his feet
		view._c.draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
		view._c.draw_circle(Vector2.ZERO, 7.5, Color(m["ring"], 0.35 * m["alpha"]))
		view._c.draw_arc(Vector2.ZERO, 7.5, 0.0, TAU, 20, Color(m["ring"], m["alpha"]), 1.5)
		view._c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	match m["do"]:
		"punch":
			turn = signf(toward.x) * 0.35 * maxf(0.0, sin(m["part"] * TAU * 3.0))
		"walk", "run":
			pose = "walk_dl" if near else "walk_ul"
			frame = int(m["steps"] / CityCitizens.STRIDE * 6.0) if m["do"] == "walk" else int(_clock * 14.0)
			turn = signf(toward.x) * 0.16 if m["do"] == "run" else 0.0
		"throw":                               ## leans back, then into it
			turn = signf(toward.x) * lerpf(-0.3, 0.3, smoothstep(0.35, 0.8, m["part"]))
		"fall":
			turn = -signf(toward.x) * smoothstep(0.0, 1.0, m["part"]) * PI * 0.5
		"down":
			turn = -signf(toward.x) * PI * 0.5
	_draw_man(m, p, pose, frame, flip, turn)
	if m["do"] == "aim":
		var hand := p + Vector2(0, -14)
		view._c.draw_line(hand + toward * 3.0, hand + toward * 12.0, view._amb(Color(0.08, 0.08, 0.09)), 1.8)
	elif m["do"] == "light" or (m["do"] == "throw" and m["part"] < 0.7):
		var hand := p + Vector2(-toward.x * 7.0, -14.0 - (6.0 if m["do"] == "throw" else 0.0))
		_draw_bottle(hand, 0.0)
		view._blit(view._glow, Rect2(hand - Vector2(6, 11), Vector2(12, 12)), false, Color(1.0, 0.66, 0.2, 0.7 + 0.3 * sin(_clock * 30.0)))


func _draw_man(m: Dictionary, foot: Vector2, pose: String, frame: int, flip: bool, turn: float) -> void:
	var worn: int = m.get("wears", -1)
	var looks: Array = view.citizens._looks if worn >= 0 else view._gang_looks
	if looks.is_empty():
		return
	var frames: Array = looks[worn if worn >= 0 else posmod(m["look"], looks.size())][pose]
	var tex: Texture2D = frames[posmod(frame, frames.size())]
	var h := CityCitizens.CELL_H
	var w := tex.get_width() * h / tex.get_height()
	if turn != 0.0:
		view._c.draw_set_transform(foot, turn, Vector2.ONE)
		foot = Vector2.ZERO
	var light := view._amb(Color.WHITE)
	if _lamp > 0.0:
		light = light.lerp(Color(1.0, 0.85, 0.62), 0.75 * _lamp * clampf(1.3 - view.world(m["at"].x, m["at"].y).distance_to(_lamp_at) / 45.0, 0.0, 1.0))
	if _gun_light > 0.0:
		light = light.lerp(Color(1.0, 0.9, 0.75), _gun_light * clampf(1.4 - view.world(m["at"].x, m["at"].y).distance_to(_gun_at) / 110.0, 0.0, 1.0))
	view._blit(tex, Rect2(foot - Vector2(w * 0.5, h * 0.97), Vector2(w, h)), flip, Color(1, 1, 1, m["alpha"]) * m.get("tint", Color.WHITE) * light)
	if turn != 0.0:
		view._c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_bottle(at: Vector2, turn: float) -> void:
	var up := Vector2.UP.rotated(turn)
	view._c.draw_line(at, at + up * 4.5, Color(0.2, 0.36, 0.22), 2.8)
	view._c.draw_line(at + up * 4.5, at + up * 6.8, Color(0.3, 0.48, 0.32), 1.4)


func _draw_effects() -> void:
	if _light > 0.01:                          ## firelight on everything round it
		var reach := Vector2(150, 95) * (0.92 + 0.08 * sin(_clock * 19.0) * sin(_clock * 7.0))
		view._blit(view._glow, Rect2(_light_at + Vector2(0, 18) - reach, reach * 2.0), false, Color(1.0, 0.48, 0.12, 0.34 * _light))
	if _frames.has("flame-window"):
		for f in _fires:
			var tex: Texture2D = _frames["flame-window"][int(_clock * 12.0 + f["at"].x) % SHEET_FRAMES]
			var h: float = 26.0 * f["size"]
			var w := h * tex.get_width() / tex.get_height()
			view._blit(tex, Rect2(f["at"] + Vector2(-w * 0.5, 5.0 - h), Vector2(w, h)), false, Color.WHITE)
	for pass_no in 2:                          ## smoke behind, fire and splinters in front
		for b in _bits:
			if (b["ink"] == SMOKE or b["ink"] == STEAM or b["ink"] == DUST or b["ink"] == GUNSMOKE) != (pass_no == 0):
				continue
			var c := _ink(b["ink"], b["t"])
			if b["ink"] == GUNSMOKE:           ## grey in the lamplight, bright while a gun flashes
				var a: float = c.a
				c = (c * view._amb(Color.WHITE).lerp(Color.WHITE, 0.3 + 0.25 * _lamp)).lerp(GUN_LIGHT, 0.75 * _gun_light)
				c.a = a
			var s := lerpf(b["size"].x, b["size"].y, b["t"])
			if not b["solid"]:
				var r := Vector2(s, s * 1.5) if b["ink"] == FIRE else Vector2(s, s)       ## flames lick upwards
				view._blit(view._glow, Rect2(b["at"] - r, r * 2.0), false, c)
			else:
				var d := Vector2.from_angle(b["spin"] + b["t"] * 9.0) * s
				view._c.draw_line(b["at"] - d, b["at"] + d, c, maxf(0.9, s * 0.7))
	for b in _blasts:
		var tex: Texture2D = _frames["explosion"][mini(int(b["t"] / 0.1), SHEET_FRAMES - 1)]
		var h: float = 110.0 * b["size"]
		var w := h * tex.get_width() / tex.get_height()
		view._blit(tex, Rect2(b["at"] - Vector2(w, h) * 0.5, Vector2(w, h)), false, Color.WHITE)
	for b in _bottles:
		_draw_bottle(_bottle_at(b), b["t"] * 11.0)


## What the guns light up in the dark, added over the city: the street round the
## muzzle, the fronts nearby, and the flash itself. By day hardly any of it shows.
func draw_shine(layer: Node2D) -> void:
	if _gun_light <= 0.01 and _flares.is_empty() and _lamp <= 0.0:
		return
	view._c = layer
	var dark := clampf(1.25 - view.mood["ambient"].g, 0.12, 1.0)
	var glow := _gun_light * dark
	var ground := _gun_at + Vector2(0, 15)
	if _lamp > 0.0:
		view._blit(view._glow, Rect2(_lamp_at - Vector2(52, 25), Vector2(104, 54)), false, Color(1.0, 0.68, 0.32, 0.5 * _lamp * dark))
		view._blit(view._glow, Rect2(_lamp_at - Vector2(13, 26), Vector2(26, 32)), false, Color(1.0, 0.75, 0.4, 0.5 * _lamp * dark))
	for reach: Vector2 in [Vector2(120, 62), Vector2(46, 25)]:
		view._blit(view._glow, Rect2(ground - reach, reach * 2.0), false, Color(GUN_LIGHT, 0.42 * glow))
	if not _lit.is_empty():
		var block: Block = _lit[0]
		for i in block.businesses.size():
			var art := view._art_at(block, i)
			if not view._tex.has(art) or view.is_down(block, i) or (i != _lit[1] and block.is_big()):
				continue
			var r := view._lot_rect(block, i, art)
			var far := Vector2(r.get_center().x, r.end.y - r.size.x * 0.25).distance_to(_gun_at)
			var catches := clampf(1.25 - far / 130.0, 0.0, 1.0)
			if catches > 0.0:
				var wreck := view._wreck_tex(look_of(block.businesses[i]), art)
				view._blit(wreck if wreck != null else view._tex[art], r, view._flipped(block, i) and not block.is_big(), Color(GUN_LIGHT, 0.6 * catches * glow))
	for f in _flares:                          ## a spike down the barrel's line, two shorter ones across it, a hot heart
		var s: float = 13.0 * f["size"] * (1.0 - 0.5 * f["t"])
		var d := Vector2.from_angle(f["dir"])
		var side := d.orthogonal()
		var at: Vector2 = f["at"]
		layer.draw_colored_polygon(PackedVector2Array([at - side * s * 0.22, at + d * s * 1.7, at + side * s * 0.22, at - d * s * 0.3]), Color(1.0, 0.86, 0.5, 0.95))
		layer.draw_colored_polygon(PackedVector2Array([at - side * s * 0.75, at + d * s * 0.5, at + side * s * 0.75, at + d * s * 0.05]), Color(1.0, 0.62, 0.22, 0.85))
		view._blit(view._glow, Rect2(at - Vector2(s, s) * 1.5, Vector2(s, s) * 3.0), false, Color(1.0, 0.72, 0.35, 0.8))
		layer.draw_circle(at + d * s * 0.2, s * 0.24, Color(1.0, 0.98, 0.88))


## The face of the man the order went to, over his head.
func draw_badges(layer: CanvasItem) -> void:
	for m in _men:
		if m["face"] == null or m["alpha"] < 0.5:
			continue
		var at := view.to_screen(view.world(m["at"].x, m["at"].y)) - Vector2(0, CityCitizens.CELL_H * view.zoom + 17)
		layer.draw_circle(at, 15.0, Deco.BRASS)
		Deco.draw_face(layer, m["face"], at, 13.0)
