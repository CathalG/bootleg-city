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
## First-guess numbers: retune after playtesting.

const CATEGORIES := ["Liquor", "Gambling", "Vice", "Money"]

const TABLE := {
	"speakeasy": {"name": "Speakeasy", "category": "Liquor", "cost": 600, "income": 260, "heat": 1.5,
		"fronts": [Business.EconType.CAFE, Business.EconType.DELI, Business.EconType.RESTAURANT, Business.EconType.BAR, Business.EconType.OFFICE],
		"synergy": "liquor_supply",
		"blurb": "A back-room bar behind a legitimate shop. Earns half again as much while you run a moonshine still."},
	"moonshine_still": {"name": "Moonshine still", "category": "Liquor", "cost": 250, "income": 90, "heat": 1.0,
		"fronts": [Business.EconType.RESIDENCE, Business.EconType.CONVENIENCE_STORE, Business.EconType.WHOLESALE_SUPPLIER, Business.EconType.AUTO_BODY,
				Business.EconType.WAREHOUSE, Business.EconType.DOCK_SHED, Business.EconType.FACTORY],
		"synergy": "supplier",
		"blurb": "Home stills cooking raw liquor. Small money, but it supplies every speakeasy you run."},
	"card_games": {"name": "Card games", "category": "Gambling", "cost": 300, "income": 120, "heat": 0.8,
		"fronts": [Business.EconType.CAFE, Business.EconType.BARBERSHOP, Business.EconType.CONVENIENCE_STORE, Business.EconType.RESIDENCE, Business.EconType.OFFICE],
		"blurb": "Poker and pinochle in the back room."},
	"dice_games": {"name": "Dice games", "category": "Gambling", "cost": 350, "income": 140, "heat": 1.0,
		"fronts": [Business.EconType.POOL_HALL, Business.EconType.BAR, Business.EconType.RESIDENCE, Business.EconType.OFFICE],
		"blurb": "Craps on a blanket, a lookout on the stoop."},
	"gambling_den": {"name": "Gambling den", "category": "Gambling", "cost": 800, "income": 280, "heat": 1.5,
		"fronts": [Business.EconType.POOL_HALL, Business.EconType.BARBERSHOP, Business.EconType.NIGHTCLUB],
		"blurb": "Cards, dice and a roulette wheel behind a locked door."},
	"numbers_racket": {"name": "Numbers racket", "category": "Gambling", "cost": 500, "income": 180, "heat": 1.0,
		"fronts": [Business.EconType.CONVENIENCE_STORE, Business.EconType.CAFE, Business.EconType.DELI, Business.EconType.BARBERSHOP, Business.EconType.SALON, Business.EconType.OFFICE,
				Business.EconType.CHURCH],
		"synergy": "neighbourhood",
		"blurb": "Penny bets on a daily number, collected door to door. Earns more for every business paying you on the block."},
	"prizefight_ring": {"name": "Prizefight ring", "category": "Gambling", "cost": 700, "income": 240, "heat": 1.5,
		"fronts": [Business.EconType.GYM, Business.EconType.POOL_HALL, Business.EconType.AUTO_BODY, Business.EconType.WHOLESALE_SUPPLIER],
		"blurb": "Bare-knuckle bouts with the betting on the side."},
	"casino": {"name": "Casino", "category": "Gambling", "cost": 2500, "income": 700, "heat": 2.5,
		"fronts": [Business.EconType.NIGHTCLUB, Business.EconType.HOLDING_COMPANY, Business.EconType.PROPERTY_INVESTMENTS],
		"blurb": "High-stakes tables for the carriage trade. The richest racket, and it draws the most attention."},
	"brothel": {"name": "Brothel", "category": "Vice", "cost": 900, "income": 300, "heat": 2.0,
		"fronts": [Business.EconType.SALON, Business.EconType.NIGHTCLUB, Business.EconType.RESIDENCE, Business.EconType.GYM],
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


static func _runs_supplier(gang_id: String, grid: CityGrid) -> bool:
	for block in grid.blocks.values():
		for b in block.businesses:
			if b.is_controlled_by(gang_id) and b.racket_id != "" and TABLE.get(b.racket_id, {}).get("synergy", "") == "supplier":
				return true
	return false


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
	var income: float = def["income"]
	match def.get("synergy", ""):
		"liquor_supply":
			if _runs_supplier(gang_id, grid):
				income *= 1.5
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
	income *= RacketGoals.INCOME[biz.racket_level]
	if biz.damaged_until >= GameState.current_turn:
		income *= 0.5
	income *= RacketCare.grip(biz)
	return int(round(income))


## Racket ids whose synergy feeds this one, or that this one feeds.
const PAIRS := {
	"speakeasy": "moonshine_still",
	"moonshine_still": "speakeasy",
}


static func _fronts_text(id: String) -> String:
	var names: Array = []
	for t in TABLE[id]["fronts"]:
		names.append(BusinessDefs.display_name(t).to_lower())
	return ", ".join(names.slice(0, 4))


static func _runs(gang_id: String, grid: CityGrid, racket: String) -> int:
	var n := 0
	for block in grid.blocks.values():
		for b in block.businesses:
			if b.is_controlled_by(gang_id) and b.racket_id == racket:
				n += 1
	return n


## A one-line tip for the Businesses lens: what to pair this front's racket
## with to earn more, or which racket to open in it. "" when there's nothing to say.
static func pairing_note(biz: Business, block: Block, grid: CityGrid) -> String:
	var gang_id := biz.owner_gang_id
	if biz.racket_id == "":
		var best := ""
		for id in fitting(biz.econ_type):
			if best == "" or TABLE[id]["income"] > TABLE[best]["income"]:
				best = id
		if best == "":
			return ""
		var note := "Room for a racket: %s would fit here (~$%d a week)." % [TABLE[best]["name"], TABLE[best]["income"]]
		## A front that could supply rackets you already run is worth more.
		for id in fitting(biz.econ_type):
			var partner: String = PAIRS.get(id, "")
			if partner != "" and _runs(gang_id, grid, partner) > 0 and _runs(gang_id, grid, id) == 0:
				note = "Pair it: a %s here would lift your %s." % [TABLE[id]["name"].to_lower(), TABLE[partner]["name"].to_lower()]
				break
		return note
	match TABLE.get(biz.racket_id, {}).get("synergy", ""):
		"liquor_supply":
			if _runs_supplier(gang_id, grid):
				return "Paired: your moonshine still supplies it (+50%)."
			return "Pair with a moonshine still (%s): +50%% here." % _fronts_text("moonshine_still")
		"supplier":
			var bars := _runs(gang_id, grid, "speakeasy")
			if bars == 0:
				return "Pair with a speakeasy (%s): the still makes it earn +50%%." % _fronts_text("speakeasy")
			return "Paired: supplies %d speakeasy%s (+50%% each)." % [bars, "" if bars == 1 else "s"]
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
