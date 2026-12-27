extends RefCounted
class_name Booze
## The booze supply chain, the trade the whole city turns on. Sources
## (stills, breweries, distilleries, boats at the docks) bring in crates every
## week. Crates go first to the gang's own places that pour drink
## (best payer first) and whatever is left is sold to strangers on the street,
## so a source earns on its own and earns more with somewhere to send it.
##
## A place with no crates of its own still trades: it buys at street prices,
## which its RacketDefs "income" already allows for. Each crate from the gang's
## own sources adds that racket's "per_crate" on top.
##
## Nothing is stored. The ledger is worked out from who runs what right now, so
## losing a source dries up everything it fed that same week.
## First-guess numbers: retune after playtesting. Keep every per_crate above
## twice STREET_PRICE, so that sending a crate to your own place always beats
## selling it, even in a week when that place is trashed. (A place left to
## slip by RacketCare can fall below that until somebody looks in on it.)

const STREET_PRICE := 25   ## what strangers pay for a crate


## Crates a source brings in this week. The one place to change its output.
static func output_of(biz: Business) -> int:
	var def := RacketDefs.get_def(biz.racket_id)
	var crates: int = def.get("makes", 0)
	if def.has("needs") and not RacketDefs.has_needs(biz.racket_id, biz.owner_gang_id, GameState.grid):
		crates = def["makes_without"]
	return int(round(crates * RacketDefs.strength(biz)))


## The gang's week in booze. `opening` adds one more racket of that id, as if it
## were already running somewhere (to price it before it's bought).
## {sources: [{block, slot, id, makes, poured, sold}],
##  places: [{block, slot, id, takes, per_crate, got}],
##  runs: [{source, place, crates}]  (the entries above),
##  made, poured, sold, wanted: crates; worth: dollars a week}
static func ledger(gang_id: String, grid: CityGrid, opening := "") -> Dictionary:
	var sources: Array = []
	var places: Array = []
	if grid != null:
		for block: Block in grid.blocks.values():
			for i in block.businesses.size():
				var b: Business = block.businesses[i]
				if b.racket_id == "" or not b.is_controlled_by(gang_id):
					continue
				_enter(sources, places, b.racket_id, block, i, output_of(b), RacketDefs.strength(b))
	if opening != "":
		_enter(sources, places, opening, null, -1, RacketDefs.get_def(opening).get("makes", 0))
	var order := range(places.size())
	order.sort_custom(func(x, y):
		var a: int = places[x]["per_crate"]
		var b: int = places[y]["per_crate"]
		return a > b if a != b else x < y)

	var out := {"sources": sources, "places": places, "runs": [], "made": 0, "poured": 0, "sold": 0, "wanted": 0, "worth": 0}
	for s in sources:
		out["made"] += s["makes"]
	for i in order:
		var p: Dictionary = places[i]
		out["wanted"] += p["takes"]
		for s in sources:
			var n: int = mini(s["makes"] - s["poured"], p["takes"] - p["got"])
			if n <= 0:
				continue
			s["poured"] += n
			p["got"] += n
			out["poured"] += n
			out["worth"] += n * p["per_crate"]
			out["runs"].append({"source": s, "place": p, "crates": n})
	for s in sources:
		s["sold"] = s["makes"] - s["poured"]
		out["sold"] += s["sold"]
	out["worth"] += out["sold"] * STREET_PRICE
	return out


static func _enter(sources: Array, places: Array, id: String, block: Block, slot: int, makes: int, strength := 1.0) -> void:
	var def := RacketDefs.get_def(id)
	if def.has("makes"):
		sources.append({"block": block, "slot": slot, "id": id, "makes": makes, "poured": 0, "sold": 0})
	elif def.has("takes"):
		places.append({"block": block, "slot": slot, "id": id, "takes": def["takes"], "per_crate": int(round(def["per_crate"] * strength)), "got": 0})


## This business's line in a ledger ({} if it neither makes nor pours).
static func entry_for(book: Dictionary, biz: Business) -> Dictionary:
	for e in book["sources"] + book["places"]:
		if e["block"] != null and e["block"].businesses[e["slot"]] == biz:
			return e
	return {}


## Dollars a week booze adds at this one business: street sales for a source,
## the lift from its own crates for a place that pours.
static func income_at(biz: Business, grid: CityGrid) -> int:
	var e := entry_for(ledger(biz.owner_gang_id, grid), biz)
	if e.is_empty():
		return 0
	return e["sold"] * STREET_PRICE if e.has("makes") else e["got"] * e["per_crate"]


## What the crates a source sends to the gang's own places earn there.
static func supplied_by(biz: Business, grid: CityGrid) -> int:
	var book := ledger(biz.owner_gang_id, grid)
	var here := entry_for(book, biz)
	var total := 0
	for run in book["runs"]:
		if is_same(run["source"], here):
			total += run["crates"] * run["place"]["per_crate"]
	return total


## What one more racket of this kind would add to the gang's week in booze,
## counting what it does for the places and sources already running.
static func worth_opening(gang_id: String, grid: CityGrid, id: String) -> int:
	return ledger(gang_id, grid, id)["worth"] - ledger(gang_id, grid)["worth"]


## "1 crate", "3 crates".
static func crates(n: int) -> String:
	return "%d crate%s" % [n, "" if n == 1 else "s"]
