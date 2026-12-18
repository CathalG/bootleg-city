extends RefCounted
class_name RacketDefs
## Illegal operations run hidden inside one of your fronts. Our own list,
## drawn from real Prohibition-era vice and crime (blind pigs, alky cooking,
## policy wheels, handbooks, slot routes, six-for-five loans, trade
## associations, bucket shops), not from any other game.
##
## Each racket fits only certain front types. "income" is weekly takings at
## full strength; "heat" is added every week it runs (police dampeners from
## bribes and home turf apply). "synergy" names a bonus rule in weekly_income().
## First-guess numbers: retune after playtesting.

const CATEGORIES := ["Liquor", "Gambling", "Vice", "Stolen goods", "Money and labour"]

const TABLE := {
	# Liquor: the heart of Prohibition
	"blind_pig": {"name": "Blind pig", "category": "Liquor", "cost": 600, "income": 260, "heat": 1.5,
		"fronts": [Business.EconType.CAFE, Business.EconType.DELI, Business.EconType.RESTAURANT, Business.EconType.BAR, Business.EconType.BARBERSHOP],
		"synergy": "liquor_supply",
		"blurb": "A back-room bar behind a legitimate shop. Earns half again as much while you run a still or a bootleg drop to supply it."},
	"alky_cooking": {"name": "Alky cooking", "category": "Liquor", "cost": 250, "income": 90, "heat": 1.0,
		"fronts": [Business.EconType.RESIDENCE, Business.EconType.CONVENIENCE_STORE, Business.EconType.WHOLESALE_SUPPLIER],
		"synergy": "supplier",
		"blurb": "Tenement families paid to cook raw alcohol in home stills. Small money, but it supplies every blind pig and supper club you run."},
	"bootleg_drop": {"name": "Bootleg drop", "category": "Liquor", "cost": 900, "income": 200, "heat": 2.0,
		"fronts": [Business.EconType.WHOLESALE_SUPPLIER, Business.EconType.WASTE_HAULING, Business.EconType.AUTO_BODY, Business.EconType.CONTRACTOR],
		"synergy": "supplier",
		"blurb": "A depot for smuggled Canadian whisky and rum. Supplies your liquor rackets; worth more with trucks (vehicles, later)."},
	"supper_club": {"name": "Supper club", "category": "Liquor", "cost": 1500, "income": 520, "heat": 2.5,
		"fronts": [Business.EconType.NIGHTCLUB, Business.EconType.RESTAURANT],
		"synergy": "liquor_supply",
		"blurb": "A swanky members-only club with a band and a dry-looking menu. Big money, needs a liquor supply to shine."},
	# Gambling
	"policy_wheel": {"name": "Policy wheel", "category": "Gambling", "cost": 500, "income": 180, "heat": 1.0,
		"fronts": [Business.EconType.CONVENIENCE_STORE, Business.EconType.CAFE, Business.EconType.DELI, Business.EconType.BARBERSHOP, Business.EconType.SALON],
		"synergy": "neighbourhood",
		"blurb": "Penny bets on a daily number, collected by runners door to door. Earns more for every business paying you in the block."},
	"handbook": {"name": "Handbook", "category": "Gambling", "cost": 700, "income": 240, "heat": 1.5,
		"fronts": [Business.EconType.POOL_HALL, Business.EconType.BAR, Business.EconType.BARBERSHOP, Business.EconType.GYM],
		"blurb": "Off-track horse betting with race results off the wire."},
	"slot_route": {"name": "Slot machine route", "category": "Gambling", "cost": 1000, "income": 60, "heat": 1.0,
		"fronts": [Business.EconType.VENDING_SUPPLIER, Business.EconType.WHOLESALE_SUPPLIER],
		"synergy": "route",
		"blurb": "One-armed bandits placed in shops that pay you protection. Earns for every business paying you, city-wide."},
	# Vice
	"taxi_dance_hall": {"name": "Taxi-dance hall", "category": "Vice", "cost": 900, "income": 300, "heat": 2.0,
		"fronts": [Business.EconType.NIGHTCLUB, Business.EconType.GYM, Business.EconType.POOL_HALL],
		"blurb": "Dime-a-dance hostesses, watered drinks and whatever else is on offer upstairs."},
	"buffet_flat": {"name": "Buffet flat", "category": "Vice", "cost": 400, "income": 150, "heat": 1.5,
		"fronts": [Business.EconType.RESIDENCE, Business.EconType.SALON],
		"blurb": "An after-hours apartment party with liquor, cards and company, moving room to room."},
	# Stolen goods
	"fence": {"name": "Fence", "category": "Stolen goods", "cost": 500, "income": 170, "heat": 1.0,
		"fronts": [Business.EconType.WHOLESALE_SUPPLIER, Business.EconType.CONVENIENCE_STORE, Business.EconType.NAIL_TATTOO, Business.EconType.AUTO_BODY],
		"synergy": "raids",
		"blurb": "Moves stolen goods. Every successful raid you pull pays a fifth more while you run one."},
	"hot_car_ring": {"name": "Hot car ring", "category": "Stolen goods", "cost": 800, "income": 230, "heat": 2.0,
		"fronts": [Business.EconType.AUTO_BODY, Business.EconType.CAR_WASH],
		"blurb": "Stolen cars re-plated, repainted and sold out of state (later: a source of vehicles)."},
	# Money and labour
	"six_for_five": {"name": "Six-for-five loans", "category": "Money and labour", "cost": 1200, "income": 320, "heat": 1.0,
		"fronts": [Business.EconType.FINANCIAL_SERVICES, Business.EconType.REAL_ESTATE_AGENCY, Business.EconType.HOLDING_COMPANY, Business.EconType.POOL_HALL],
		"blurb": "Borrow five on Monday, owe six by Friday. Collectors keep the neighbourhood afraid."},
	"trade_association": {"name": "Trade association", "category": "Money and labour", "cost": 1400, "income": 120, "heat": 1.5,
		"fronts": [Business.EconType.CONTRACTOR, Business.EconType.WASTE_HAULING, Business.EconType.WHOLESALE_SUPPLIER],
		"synergy": "trade",
		"blurb": "A strong-arm 'association' that sets prices and collects dues. Earns for every business in the same trade paying you."},
	"bucket_shop": {"name": "Bucket shop", "category": "Money and labour", "cost": 2000, "income": 600, "heat": 1.0,
		"fronts": [Business.EconType.FINANCIAL_SERVICES, Business.EconType.HOLDING_COMPANY, Business.EconType.PROPERTY_INVESTMENTS],
		"blurb": "A fake brokerage taking bets on stock prices it never buys. Quiet, rich and dangerous if the market turns."},
}


static func get_def(id: String) -> Dictionary:
	return TABLE.get(id, {})


static func racket_name(id: String) -> String:
	return TABLE.get(id, {}).get("name", id)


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
	if biz.damaged_until >= GameState.current_turn:
		income *= 0.5
	return int(round(income))
