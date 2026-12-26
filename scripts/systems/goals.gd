extends RefCounted
class_name Goals
## What the player is working towards. Read straight from the game state, so
## nothing is stored: the first unfinished goal is the one pinned to the map.

const QUARTER_SHOPS := 20


## Every goal in order: [{title, text, unit, have, need, done}].
static func all() -> Array:
	var me := GameState.get_player()
	var out: Array = []
	var hood := home_district()
	if hood != "":
		var shops := 0
		var held := 0
		for bid in GameState.population.blocks_in_district(hood):
			var block: Block = GameState.grid.blocks.get(bid)
			for b in block.businesses:
				if b.is_residence() or b.is_police() or b.econ_type == Business.EconType.OFFICE:
					continue
				shops += 1
				if b.is_controlled_by(me.gang_id):
					held += 1
		out.append(_goal("Run %s" % PopulationDefs.district_name(hood), "Get enough of its shops paying you, or buy them.", "shops", held, mini(QUARTER_SHOPS, shops)))
	var rackets := 0
	for block: Block in GameState.grid.blocks.values():
		for b in block.businesses:
			if b.racket_id != "" and b.is_controlled_by(me.gang_id):
				rackets += 1
	out.append(_goal("Open a racket", "Buy or take over a building, then put something illegal in the back room.", "rackets", rackets, 1))
	out.append(_goal("Pour your own booze", "Run a still or something bigger, and a bar or a card table for it to supply.", "crates", Booze.ledger(me.gang_id, GameState.grid)["poured"], 2))
	out.append(_goal("Raise a second crew", "Hire a man you trust and make him a captain.", "crews", me.crews.size(), 2))
	var infl := CrewSystem.influence(me)
	var next: Dictionary = InfluenceDefs.TIERS[mini(InfluenceDefs.tier_of(infl) + 1, InfluenceDefs.TIERS.size() - 1)]
	out.append(_goal("Be known across the %s" % next["name"].to_lower(), "Hold more, and be feared or liked. Either one works.", "influence", infl, next["at"]))
	return out


static func _goal(title: String, text: String, unit: String, have: int, need: int) -> Dictionary:
	return {"title": title, "text": text, "unit": unit, "have": have, "need": need, "done": have >= need}


## The goal pinned to the map.
static func pinned() -> Dictionary:
	var goals := all()
	for g in goals:
		if not g["done"]:
			return g
	return goals[goals.size() - 1]


## The neighbourhood your headquarters stands in
## ("" when you have no front left).
static func home_district() -> String:
	var hq := headquarters()
	return GameState.population.district_of(hq[0].block_id) if not hq.is_empty() else ""


## Block and slot of the player's office, or of any front if it's gone.
static func headquarters() -> Array:
	var spare: Array = []
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			if b.is_front() and b.owner_gang_id == GameState.player_gang_id:
				if b.econ_type == Business.EconType.OFFICE:
					return [block, i]
				if spare.is_empty():
					spare = [block, i]
	return spare
