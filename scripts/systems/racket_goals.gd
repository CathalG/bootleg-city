extends RefCounted
class_name RacketGoals
## What a racket has to do before it can be upgraded. Progress is kept on the
## Business (racket_earned, racket_weeks, racket_defended) and starts again
## at every level. A level asks for some of its goals, not all of them, so a
## racket no rival ever bothers can still grow.
## First-guess numbers: tune after playtesting.

const MAX_LEVEL := 3

## By the level the racket is at now: what each goal takes, and how many of
## the three must be met to go up one.
const TO_LEAVE := {
	1: {"earn": 1000, "weeks": 6, "defend": 1, "any": 1},
	2: {"earn": 2500, "weeks": 10, "defend": 2, "any": 2},
}

## Weekly takings at each level, against a new racket's.
const INCOME := {1: 1.0, 2: 1.5, 3: 2.0}


## A new racket, or one in new hands (keep_level: it is taken over running).
static func start(b: Business, keep_level := false) -> void:
	if not keep_level:
		b.racket_level = 1
	b.racket_earned = 0
	b.racket_weeks = 0
	b.racket_defended = 0


static func is_top(b: Business) -> bool:
	return b.racket_level >= MAX_LEVEL


## The goals at this level: [{id, name, have, need, text, done}]. Empty with no
## racket, or at the top level.
static func progress(b: Business) -> Array:
	if b.racket_id == "" or is_top(b):
		return []
	var want: Dictionary = TO_LEAVE[b.racket_level]
	return [
		_goal("earn", "Earned", b.racket_earned, want["earn"], "%s of %s" % [HudStyle.money(b.racket_earned), HudStyle.money(want["earn"])]),
		_goal("weeks", "Weeks open", b.racket_weeks, want["weeks"], "%d of %d" % [b.racket_weeks, want["weeks"]]),
		_goal("defend", "Rivals seen off", b.racket_defended, want["defend"], "%d of %d" % [b.racket_defended, want["defend"]]),
	]


static func _goal(id: String, name: String, have: int, need: int, text: String) -> Dictionary:
	return {"id": id, "name": name, "have": have, "need": need, "text": text, "done": have >= need}


## How many goals must be met to leave this level.
static func needed(b: Business) -> int:
	return TO_LEAVE.get(b.racket_level, {}).get("any", 0)


static func met(b: Business) -> int:
	return progress(b).filter(func(g): return g["done"]).size()


static func is_ready(b: Business) -> bool:
	return b.racket_id != "" and not is_top(b) and met(b) >= needed(b)


## Why this racket can't be upgraded yet ("" when it can).
static func problem(b: Business) -> String:
	if is_top(b):
		return "The racket is already as big as it gets."
	if is_ready(b):
		return ""
	var want: Dictionary = TO_LEAVE[b.racket_level]
	return "Not ready to upgrade. Meet %s of these first: earn %s, stay open %d weeks, see off %s." % [
		["none", "one", "two", "all"][needed(b)], HudStyle.money(want["earn"]), want["weeks"],
		"a rival" if want["defend"] == 1 else "%d rival moves" % want["defend"]]


## End of the week, after income: every racket this gang runs. A week spent
## wrecked (trashed) doesn't count as open.
static func week_done(b: Business, block: Block, grid: CityGrid) -> void:
	b.racket_earned += RacketDefs.weekly_income(b, block, grid)
	if b.damaged_until < GameState.current_turn:
		b.racket_weeks += 1


## The gang's people beat back a rival's move on this block: it counts for
## every racket they run there.
static func saw_off_rival(block: Block, gang_id: String) -> void:
	for b in block.businesses:
		if b.racket_id != "" and b.is_controlled_by(gang_id):
			b.racket_defended += 1
