extends RefCounted
class_name RacketCare
## Use it or lose it: a racket needs your people seen there. Any job a crew
## does on its block counts as a visit, and so does a patrol through it. After
## GRACE weeks without one its grip slips a step a week, which lowers its
## takings (RacketDefs.weekly_income) and dims its light on the map
## (RacketBeams). One visit puts it right. The headquarters never slips: the
## crews are in and out of it all week. Gangs without crews (the AI) are spared.
## A racket that's looked after also spreads: the ground painted round it widens
## with every good week, faster the more it earns and further the higher its
## level. That is how it looks on the map; it doesn't change who can be extorted.
## First-guess numbers: retune after playtesting.

const GRACE := 2                ## weeks unseen before it starts to slip
const STEP := 0.2               ## grip lost each week after that
const FLOOR := 0.2              ## a few regulars always come


const REACH := 2.6              ## lots of ground round a new racket (a paying shop has TerritoryPaint.RADIUS)
const FULL_GROWN := 12.0        ## good weeks until it has spread as far as its level lets it
const SPREAD := 1.2             ## lots gained by then at level 0
const SPREAD_PER_LEVEL := 0.8   ## and more for each level
const SHRINK := 1.0             ## weeks of growth lost each week it's slipping


## Levels gained since the racket opened. Business.racket_level (1 to 3) comes
## with the racket goals; until that is in, the front's fittings stand in for it.
static func level(b: Business) -> int:
	var l: Variant = b.get("racket_level")
	return b.upgrades.size() if l == null else int(l) - 1


## How far its territory reaches, in lots.
static func reach(b: Business) -> float:
	return REACH + minf(b.racket_growth / FULL_GROWN, 1.0) * (SPREAD + SPREAD_PER_LEVEL * level(b))


## Weeks since any of your people were there, as things stand in week `turn`.
static func weeks_unseen(b: Business, turn: int) -> int:
	return maxi(0, turn - b.racket_seen_on) if b.racket_seen_on >= 0 else 0


## 1 for a racket that's looked after, down to FLOOR for a forgotten one.
static func grip(b: Business, turn := -1) -> float:
	if not _needs_care(b):
		return 1.0
	var late := weeks_unseen(b, GameState.current_turn if turn < 0 else turn) - GRACE
	return clampf(1.0 - STEP * late, FLOOR, 1.0)


static func _needs_care(b: Business) -> bool:
	if b.racket_id == "" or b.econ_type == Business.EconType.OFFICE:
		return false
	var gang: GangData = GameState.get_gang(b.owner_gang_id)
	return gang != null and gang.has_crews()


## A crew went out on `order`: every racket of the gang's on the way was seen to.
static func visit(gang: GangData, order: Dictionary) -> void:
	var seen := {order.get("block_id", ""): true}
	for bid in order.get("path", []):
		seen[bid] = true
	for t in order.get("targets", []):
		seen[t.get("block_id", "")] = true
	for bid in seen:
		var block: Block = GameState.grid.blocks.get(bid)
		if block == null:
			continue
		for b in block.businesses:
			if b.racket_id != "" and b.is_controlled_by(gang.gang_id):
				b.racket_seen_on = GameState.current_turn


## End of the week, after the takings are in: which rackets need a word said
## about them. [{block, slot, stage}], stage "slipping" the week before one
## first loses money and "fading" when it reaches the bottom.
static func week_end(gang: GangData) -> Array:
	var out: Array = []
	var turn := GameState.current_turn
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			if b.racket_id == "":
				b.racket_seen_on = -1
				b.racket_growth = 0.0
				continue
			if not b.is_controlled_by(gang.gang_id):
				continue
			if b.racket_seen_on < 0:
				b.racket_seen_on = turn       ## new this week
			var now := grip(b, turn)
			var next := grip(b, turn + 1)
			var takings := clampf(RacketDefs.weekly_income(b, block, GameState.grid) / 400.0, 0.0, 1.0)
			b.racket_growth = clampf(b.racket_growth + (lerpf(0.6, 1.4, takings) if now >= 1.0 else -SHRINK), 0.0, FULL_GROWN)
			if now >= 1.0 and next < 1.0:
				out.append({"block": block, "slot": i, "stage": "slipping"})
			elif now > FLOOR and next <= FLOOR:
				out.append({"block": block, "slot": i, "stage": "fading"})
	return out
