extends RefCounted
class_name WeekClock
## When in the week each thing happened. The rules settle a week in one go:
## your orders, then the rivals', then the police. arrange() spreads those
## results over Monday to Sunday and puts them in the order they happened, so
## the week can be watched as one story.
##
## Every result gets "at", hours since Monday midnight (Tuesday 22:00 = 46):
##   - a man sets out on Monday morning. He needs time to get there, by how many
##     blocks away it is, and time for the job; then he goes on to his next
##   - a night job waits for dark, a day job for daylight
##   - rivals keep their own time, from their nearest front
##   - what one thing led to comes after it: anything done to a place comes after
##     what was done there before, the police come after the violence
## A result that already has "at" keeps it.
##
## Only for showing: it changes nothing about what happened, and never touches
## GameState.rng.

const WEEK := 168.0
const LAST := 164.0                    ## nothing starts later than Sunday evening
const FIRST := 9.0                     ## Monday, when the men set out
const BLOCK := 3.0                     ## hours a block of distance adds: finding the way there unseen, and back
const DAY := [9.0, 18.0]
const NIGHT := [21.0, 27.0]            ## to three in the morning
const DAWN := [5.0, 8.0]               ## when the police call
const GAP := 1.0                       ## at least this long between two things at one place
const RIVALS_START := 60.0             ## a rival's first move may take this long to get going
## Hours of getting ready for a job. Anything else: READY_ANY.
const READY := {"extort": 1.0, "intimidate": 2.0, "scout": 2.0, "assault": 5.0, "trash": 5.0, "raid": 14.0, "torch": 10.0,
		"attack": 26.0, "siege": 26.0, "kill": 30.0, "takeover": 20.0}
const READY_ANY := 3.0
## What brings the police.
const VIOLENT := ["assault", "trash", "torch", "raid", "kill", "attack", "siege", "takeover"]
## Hours from the violence to each police call.
const POLICE := {"arrested": 6.0, "raided": 14.0, "indicted": 30.0}
const DAYS := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]


## The results in the order they happened, each with "at". The entries are the
## same dictionaries; the array is new.
static func arrange(results: Array, week: int) -> Array:
	for pace in [1.0, 0.7, 0.45, 0.25]:
		var times := _times(results, week, pace)
		if pace > 0.3 and times.any(func(t): return t > LAST):
			continue                   ## more than a week's work at this pace
		_write(results, times)
		break
	var order := range(results.size())
	order.sort_custom(func(a, b): return results[a]["at"] < results[b]["at"] or (results[a]["at"] == results[b]["at"] and a < b))
	return order.map(func(i): return results[i])


## Whether a result's own time is after dark.
static func is_night(at: float) -> bool:
	var h := fposmod(at, 24.0)
	return h >= 20.0 or h < 5.0


## "Tuesday, 10 pm"
static func text(at: float) -> String:
	var h := int(fposmod(at, 24.0))
	return "%s, %d %s" % [DAYS[clampi(int(at / 24.0), 0, 6)], 12 if h % 12 == 0 else h % 12, "am" if h < 12 else "pm"]


## Too much for one week even at the quickest pace: what runs over is squeezed
## into Sunday, still in order.
static func _write(results: Array, times: Array) -> void:
	var late := range(times.size()).filter(func(i): return times[i] > LAST and not results[i].has("at"))
	late.sort_custom(func(a, b): return times[a] < times[b] or (times[a] == times[b] and a < b))
	for k in late.size():
		times[late[k]] = LAST + (WEEK - 0.5 - LAST) * (k + 1.0) / late.size()
	for i in results.size():
		results[i]["at"] = times[i]


static func _times(results: Array, week: int, pace: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([week, "week clock"])
	var me := GameState.player_gang_id
	var free := {}                     ## who -> when he's done with his last job
	var stands := {}                   ## who -> the block he's in then
	var lots := {}                     ## [block, slot] -> when something last happened there
	var blocks := {}                   ## block -> the same
	var trouble := 0.0                 ## your last violence so far
	var last_mine := 0.0
	var out: Array = []
	for r: Dictionary in results:
		var action: String = r.get("action", "")
		var mine: bool = r.get("gang_id", "") == me
		var where: Array = r.get("where", [])
		if where.is_empty():
			where = [r.get("block_id", ""), r.get("slot", -1)]
		var at := 0.0
		if r.has("at"):
			at = r["at"]
		elif action == "police":
			var after := trouble
			for id in r.get("people", []):
				after = maxf(after, free.get(id, 0.0))
			after = maxf(after, lots.get(where, 0.0))
			if r["outcome"] == "indicted":
				after = maxf(after, last_mine)
			at = _within(maxf(after, FIRST) + POLICE.get(r["outcome"], 6.0) * pace, DAWN, rng)
		elif action == "event":
			at = _within(rng.randf_range(FIRST, 130.0), DAY, rng)
		elif action == "":
			## News that follows from what came before it (a gang collapsing).
			at = (out.back() if not out.is_empty() else FIRST) + 0.01
		else:
			var who: Variant = r.get("person_id", -1) if mine else r.get("gang_id", "")
			if not free.has(who):
				free[who] = FIRST if mine else FIRST + rng.randf() * RIVALS_START * pace
				stands[who] = _base(r.get("gang_id", ""), where[0])
			var ready: float = float(READY.get(action, READY_ANY)) + BLOCK * _blocks_between(stands[who], where[0])
			at = free[who] + ready * pace
			at = maxf(at, lots.get(where, -GAP) + GAP)
			if not mine:
				at = maxf(at, blocks.get(where[0], -GAP) + GAP)       ## your patrols and sandbags were there first
			at = _within(at, NIGHT if r.get("mode", "loud") == "quiet" else DAY, rng)
			free[who] = at + 1.0
			if where[0] != "":
				stands[who] = where[0]
		out.append(at)
		if where[0] != "":
			lots[where] = maxf(at, lots.get(where, 0.0))
			blocks[where[0]] = maxf(at, blocks.get(where[0], 0.0))
		if mine and action != "police":
			last_mine = maxf(last_mine, at)
			if action in VIOLENT:
				trouble = maxf(trouble, at)
	return out


## The first moment from `at` on inside these hours of a day; a while into
## them when it had to wait, so not everything starts on the stroke.
static func _within(at: float, hours: Array, rng: RandomNumberGenerator) -> float:
	var late: float = rng.randf() * (hours[1] - hours[0]) * 0.4       ## always drawn, so one wait doesn't shift the rest
	var day := floorf(at / 24.0) * 24.0
	for opens in [day - 24.0 + hours[0], day + hours[0], day + 24.0 + hours[0]]:
		if at < opens:
			return opens + late
		if at <= opens + hours[1] - hours[0]:
			return at
	return at


## Where a gang's men set out from: your headquarters, or a rival's front
## nearest the place.
static func _base(gang_id: String, to: String) -> String:
	if gang_id == GameState.player_gang_id:
		var hq := Goals.headquarters()
		return hq[0].block_id if not hq.is_empty() else to
	var best := to
	var near := INF
	for block: Block in GameState.grid.blocks.values():
		if block.businesses.any(func(b): return b.is_front() and b.owner_gang_id == gang_id):
			var far := _blocks_between(block.block_id, to)
			if far < near:
				near = far
				best = block.block_id
	return best


static func _blocks_between(a: String, b: String) -> float:
	var from: Block = GameState.grid.blocks.get(a)
	var to: Block = GameState.grid.blocks.get(b)
	if from == null or to == null:
		return 0.0
	return absi(from.grid_x - to.grid_x) + absi(from.grid_y - to.grid_y)
