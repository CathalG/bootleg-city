extends RefCounted
class_name RacketDefs
## Illegal operations run hidden inside one of your fronts.
##
## PLACEHOLDER NAMES: Cathal asked (2026-12-18) for the racket names of
## Gangsters: Organized Crime (1998) as temporary labels while we design.
## They MUST be replaced with our own names before any public build or
## Steam page (IP rule; see docs/ACTIONS.md). The ids are ours to keep.
##
## Each racket fits only certain front types, and every type fits at least one:
## any building you own can hold a racket. "income" is weekly takings at
## full strength; "heat" is added every week it runs (police dampeners from
## bribes and home turf apply). "synergy" names a bonus rule in weekly_income().
## Booze ties the rest together (see Booze): "makes" is crates a week from a
## still; "takes" is crates a week a place can pour, each worth "per_crate" more
## when it comes from your own source. "needs" is a second kind of business the
## gang must hold to open it, and without it the source only makes "makes_without".
## First-guess numbers: retune after playtesting.

const CATEGORIES := ["Liquor", "Gambling", "Vice", "Money"]

const TABLE := {
	"speakeasy": {"name": "Speakeasy", "category": "Liquor", "cost": 600, "income": 260, "heat": 1.5,
		"fronts": [Business.EconType.CAFE, Business.EconType.DELI, Business.EconType.RESTAURANT, Business.EconType.BAR, Business.EconType.OFFICE],
		"takes": 2, "per_crate": 75,
		"blurb": "A back-room bar behind a legitimate shop. Pours whatever it can get, and keeps far more of the money when the booze is yours."},
	"moonshine_still": {"name": "Moonshine still", "category": "Liquor", "cost": 250, "income": 100, "heat": 1.0,
		"fronts": [Business.EconType.RESIDENCE, Business.EconType.CONVENIENCE_STORE, Business.EconType.WHOLESALE_SUPPLIER, Business.EconType.AUTO_BODY,
				Business.EconType.WAREHOUSE, Business.EconType.DOCK_SHED, Business.EconType.FACTORY],
		"makes": 4,
		"blurb": "Cooks raw liquor by the crate. Your own bars and tables get it first. Strangers buy the rest."},
	"brewery": {"name": "Brewery", "category": "Liquor", "cost": 1400, "income": 250, "heat": 1.8,
		"fronts": [Business.EconType.FACTORY, Business.EconType.WAREHOUSE],
		"makes": 10,
		"blurb": "Vats behind the loading bay and a yard full of barrels. Needs a big building, and fills a lot of glasses."},
	"distillery": {"name": "Distillery", "category": "Liquor", "cost": 2400, "income": 350, "heat": 2.5,
		"fronts": [Business.EconType.FACTORY],
		"makes": 14,
		"blurb": "Copper columns three floors high, inside a working factory. Enough for a whole district, and you can smell it from the next one."},
	"rum_running": {"name": "Rum running", "category": "Liquor", "cost": 900, "income": 200, "heat": 1.5,
		"fronts": [Business.EconType.WAREHOUSE],
		"makes": 8, "verb": "Lands",
		"blurb": "Small boats after dark, and a dry warehouse to unload into."},
	"import_ring": {"name": "Import ring", "category": "Liquor", "cost": 3000, "income": 500, "heat": 3.0,
		"fronts": [Business.EconType.DOCK_SHED],
		"makes": 20, "verb": "Lands", "needs": Business.EconType.WAREHOUSE, "makes_without": 5,
		"blurb": "Whole cargoes off the ships, under somebody else's paperwork. You need a warehouse as well, to store it all."},
	"card_games": {"name": "Card games", "category": "Gambling", "cost": 300, "income": 120, "heat": 0.8,
		"fronts": [Business.EconType.CAFE, Business.EconType.BARBERSHOP, Business.EconType.CONVENIENCE_STORE, Business.EconType.RESIDENCE, Business.EconType.OFFICE],
		"takes": 1, "per_crate": 55,
		"blurb": "Poker and pinochle in the back room."},
	"dice_games": {"name": "Dice games", "category": "Gambling", "cost": 350, "income": 140, "heat": 1.0,
		"fronts": [Business.EconType.POOL_HALL, Business.EconType.BAR, Business.EconType.RESIDENCE, Business.EconType.OFFICE],
		"takes": 1, "per_crate": 55,
		"blurb": "Craps on a blanket, a lookout on the stoop."},
	"gambling_den": {"name": "Gambling den", "category": "Gambling", "cost": 800, "income": 280, "heat": 1.5,
		"fronts": [Business.EconType.POOL_HALL, Business.EconType.BARBERSHOP, Business.EconType.NIGHTCLUB],
		"takes": 2, "per_crate": 60,
		"blurb": "Cards, dice and a roulette wheel behind a locked door."},
	"numbers_racket": {"name": "Numbers racket", "category": "Gambling", "cost": 500, "income": 180, "heat": 1.0,
		"fronts": [Business.EconType.CONVENIENCE_STORE, Business.EconType.CAFE, Business.EconType.DELI, Business.EconType.BARBERSHOP, Business.EconType.SALON, Business.EconType.OFFICE,
				Business.EconType.CHURCH],
		"synergy": "neighbourhood",
		"blurb": "Penny bets on a daily number, collected door to door. Earns more for every business paying you on the block."},
	"prizefight_ring": {"name": "Prizefight ring", "category": "Gambling", "cost": 700, "income": 240, "heat": 1.5,
		"fronts": [Business.EconType.GYM, Business.EconType.POOL_HALL, Business.EconType.AUTO_BODY, Business.EconType.WHOLESALE_SUPPLIER],
		"takes": 1, "per_crate": 55,
		"blurb": "Bare-knuckle bouts with the betting on the side."},
	"casino": {"name": "Casino", "category": "Gambling", "cost": 2500, "income": 700, "heat": 2.5,
		"fronts": [Business.EconType.NIGHTCLUB, Business.EconType.HOLDING_COMPANY, Business.EconType.PROPERTY_INVESTMENTS],
		"takes": 3, "per_crate": 80,
		"blurb": "High-stakes tables for the carriage trade. The richest racket, and it draws the most attention."},
	"brothel": {"name": "Brothel", "category": "Vice", "cost": 900, "income": 300, "heat": 2.0,
		"fronts": [Business.EconType.SALON, Business.EconType.NIGHTCLUB, Business.EconType.RESIDENCE, Business.EconType.GYM],
		"takes": 1, "per_crate": 60,
		"blurb": "Rooms upstairs, a madam at the door."},
	"grifters": {"name": "Grifters", "category": "Vice", "cost": 400, "income": 150, "heat": 1.0,
		"fronts": [Business.EconType.NAIL_TATTOO, Business.EconType.POOL_HALL, Business.EconType.CONVENIENCE_STORE, Business.EconType.CAR_WASH],
		"blurb": "Pickpockets and short cons working the crowds."},
	"counterfeit_press": {"name": "Counterfeit press", "category": "Money", "cost": 1500, "income": 380, "heat": 2.0,
		"fronts": [Business.EconType.FINANCIAL_SERVICES, Business.EconType.WHOLESALE_SUPPLIER, Business.EconType.VENDING_SUPPLIER],
		"blurb": "Prints fake bills in a back room."},
	"loan_shark": {"name": "Loan shark", "category": "Money", "cost": 1200, "income": 320, "heat": 1.0,
		"fronts": [Business.EconType.FINANCIAL_SERVICES, Business.EconType.REAL_ESTATE_AGENCY, Business.EconType.HOLDING_COMPANY, Business.EconType.POOL_HALL],
		"blurb": "Borrow five on Monday, owe six by Friday."},
	"insider_trading": {"name": "Insider trading", "category": "Money", "cost": 2000, "income": 600, "heat": 1.0,
		"fronts": [Business.EconType.FINANCIAL_SERVICES, Business.EconType.REAL_ESTATE_AGENCY, Business.EconType.PROPERTY_INVESTMENTS],
		"blurb": "Tips and rigged deals for men in good suits. Quiet and rich."},
	"teamsters": {"name": "Teamsters", "category": "Money", "cost": 1400, "income": 120, "heat": 1.5,
		"fronts": [Business.EconType.CONTRACTOR, Business.EconType.WASTE_HAULING, Business.EconType.WHOLESALE_SUPPLIER],
		"synergy": "trade",
		"blurb": "Control the drivers and you control the trade. Earns for every business in the same trade you hold."},
}


static func get_def(id: String) -> Dictionary:
	return TABLE.get(id, {})


static func racket_name(id: String) -> String:
	return TABLE.get(id, {}).get("name", id)


## What the back room looks like: assets/art/rackets/<id>.png (null if missing).
static func picture(id: String) -> Texture2D:
	var path := "res://assets/art/rackets/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null


## Rackets this business could host.
static func fitting(econ_type) -> Array:
	var out: Array = []
	for id in TABLE:
		if TABLE[id]["fronts"].has(econ_type):
			out.append(id)
	return out


static func runs_racket_with_synergy(gang_id: String, grid: CityGrid, synergy: String) -> bool:
	for block in grid.blocks.values():
		for b in block.businesses:
			if b.is_controlled_by(gang_id) and b.racket_id != "" and TABLE.get(b.racket_id, {}).get("synergy", "") == synergy:
				return true
	return false


## What a racket in `biz` (on `block`) pays its gang this week.
static func weekly_income(biz: Business, block: Block, grid: CityGrid) -> int:
	var def := get_def(biz.racket_id)
	if def.is_empty() or grid == null:
		return 0
	var gang_id := biz.owner_gang_id
	if def.has("makes"):
		return Booze.income_at(biz, grid)   ## output_of() already allows for strength
	var income: float = def["income"]
	match def.get("synergy", ""):
		"neighbourhood":
			var paying := 0
			for b in block.businesses:
				if b.is_controlled_by(gang_id) and b != biz:
					paying += 1
			income += paying * 25
		"route":
			var paying := 0
			for bl in grid.blocks.values():
				for b in bl.businesses:
					if b.status == Business.Status.PAYING and b.owner_gang_id == gang_id:
						paying += 1
			income += paying * 15
		"trade":
			var cat := BusinessDefs.category(biz.econ_type)
			for bl in grid.blocks.values():
				for b in bl.businesses:
					if b != biz and b.is_controlled_by(gang_id) and BusinessDefs.category(b.econ_type) == cat:
						income += 40
	var total := int(round(income * strength(biz)))
	return total + (Booze.income_at(biz, grid) if def.has("takes") else 0)   ## the ledger allows for strength


## How well a racket is running, against a new one that's looked after: its
## level, half if it's trashed, and less if it's neglected. Scales what it
## takes in, the crates a source brings in and what a crate is worth to a place.
static func strength(biz: Business) -> float:
	var trashed := biz.damaged_until >= GameState.current_turn
	return RacketGoals.INCOME[biz.racket_level] * (0.5 if trashed else 1.0) * RacketCare.grip(biz)


## Weekly takings plus what its crates earn at the gang's other places, so a
## source gets credit for supplying them. For goals, territory and beams, not cash.
static func weekly_worth(biz: Business, block: Block, grid: CityGrid) -> int:
	return weekly_income(biz, block, grid) + Booze.supplied_by(biz, grid)


## Why the gang can't open this racket yet, whatever the front ("" when it can).
static func opening_problem(id: String, gang_id: String, grid: CityGrid) -> String:
	if has_needs(id, gang_id, grid):
		return ""
	return "You need a %s in your pocket first: buy one, or get one paying you." % BusinessDefs.display_name(TABLE[id]["needs"]).to_lower()


## Does the gang hold the second building this racket relies on?
static func has_needs(id: String, gang_id: String, grid: CityGrid) -> bool:
	var def := get_def(id)
	if not def.has("needs"):
		return true
	for block in grid.blocks.values():
		for b in block.businesses:
			if b.econ_type == def["needs"] and b.is_controlled_by(gang_id):
				return true
	return false


## About what this racket would bring in a week if the gang opened it now,
## counting the booze it would make for, or pour from, what's already running.
static func opening_income(id: String, gang_id: String, grid: CityGrid) -> int:
	var def := get_def(id)
	return (0 if def.has("makes") else def.get("income", 0)) + Booze.worth_opening(gang_id, grid, id)


## A one-line tip for the Businesses lens: what to pair this front's racket
## with to earn more, or which racket to open in it. "" when there's nothing to say.
static func pairing_note(biz: Business, block: Block, grid: CityGrid) -> String:
	var gang_id := biz.owner_gang_id
	if biz.racket_id == "":
		var best := ""
		var source := ""
		for id in fitting(biz.econ_type):
			if opening_problem(id, gang_id, grid) != "":
				continue
			if TABLE[id].has("makes") and (source == "" or opening_income(id, gang_id, grid) > opening_income(source, gang_id, grid)):
				source = id
			if best == "" or opening_income(id, gang_id, grid) > opening_income(best, gang_id, grid):
				best = id
		if best == "":
			for id in fitting(biz.econ_type):
				return "Right for a racket: %s. %s" % [TABLE[id]["name"].to_lower(), opening_problem(id, gang_id, grid)]
			return ""
		var note := "Room for a racket: %s would fit here (~$%d a week)." % [TABLE[best]["name"].to_lower(), opening_income(best, gang_id, grid)]
		## Places going dry, and a front that could hide a source to fix it.
		var book := Booze.ledger(gang_id, grid)
		if source != "" and book["wanted"] > book["made"]:
			note = "Your places could pour %s more a week. Room here for a source: %s, about $%d a week." % [
				Booze.crates(book["wanted"] - book["made"]), TABLE[source]["name"].to_lower(), opening_income(source, gang_id, grid)]
		for id in fitting(biz.econ_type):
			if opening_problem(id, gang_id, grid) != "":
				note += " It's also right for something bigger: %s. %s" % [TABLE[id]["name"].to_lower(), opening_problem(id, gang_id, grid)]
		return note
	if TABLE.get(biz.racket_id, {}).has("makes") or TABLE.get(biz.racket_id, {}).has("takes"):
		return _booze_note(biz, grid)
	match TABLE.get(biz.racket_id, {}).get("synergy", ""):
		"neighbourhood":
			var paying := 0
			for b in block.businesses:
				if b.is_controlled_by(gang_id) and b != biz:
					paying += 1
			return "+$25 a week for each business on this block that pays you (%d now): extort the rest." % paying
		"route":
			return "+$15 a week for every business paying you, city-wide."
		"trade":
			return "+$40 a week for each other %s business you hold." % BusinessDefs.category(biz.econ_type).to_lower()
	return ""


## Where a source's crates go, or where a place gets its drink.
static func _booze_note(biz: Business, grid: CityGrid) -> String:
	var book := Booze.ledger(biz.owner_gang_id, grid)
	var e := Booze.entry_for(book, biz)
	if e.is_empty():
		return ""
	if e.has("makes"):
		var def := get_def(biz.racket_id)
		var t := "%s %s a week. " % [def.get("verb", "Makes"), Booze.crates(e["makes"])]
		if not has_needs(biz.racket_id, biz.owner_gang_id, grid):
			t += "It could land far more, but you've lost your %s and there's nowhere to store it. " % BusinessDefs.display_name(def["needs"]).to_lower()
		if e["makes"] == 0:
			return t
		if e["poured"] == 0:
			return t + "Strangers buy the lot at $%d each. Your own bar or card table would make more of them." % Booze.STREET_PRICE
		var lift := 0
		for run in book["runs"]:
			if is_same(run["source"], e):
				lift += run["crates"] * run["place"]["per_crate"]
		t += "%s to your own places, worth $%d there. " % [_cap(Booze.crates(e["poured"])), lift]
		return t + ("Strangers buy the other %d for $%d." % [e["sold"], e["sold"] * Booze.STREET_PRICE] if e["sold"] > 0 else "None left for the street.")
	if e["got"] == 0:
		return "Buys its booze at street prices. A source of your own would add up to $%d a week here." % (e["takes"] * e["per_crate"])
	var t := "Pours %s a week of your own, worth $%d more." % [Booze.crates(e["got"]), e["got"] * e["per_crate"]]
	if e["got"] < e["takes"]:
		t += " It could pour %d more." % (e["takes"] - e["got"])
	return t


static func _cap(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)
