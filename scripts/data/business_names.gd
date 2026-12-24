extends RefCounted
class_name BusinessNames
## A trading name for every business, taken from its owner ("Rafferty's Bar"),
## and the line it runs in the trade directory. Names are settled once, when
## the city is made, and depend only on the business id and its owner.
## All names and lines are written for this game.

## {s} = surname, {p} = possessive surname. Types left out keep their own name.
const NAMES := {
	Business.EconType.BAR: ["{p} Bar", "{p} Saloon", "The {s} Arms"],
	Business.EconType.CAFE: ["{p} Cafe", "{p} Coffee Room", "{p} Lunch Counter"],
	Business.EconType.CONVENIENCE_STORE: ["{p} Corner Shop", "{p} Grocery", "{s} & Sons, Grocers"],
	Business.EconType.RESTAURANT: ["{p} Restaurant", "{p} Chop House", "{p} Dining Rooms"],
	Business.EconType.POOL_HALL: ["{p} Billiards", "{p} Pool Hall"],
	Business.EconType.DELI: ["{p} Deli", "{p} Provisions"],
	Business.EconType.NIGHTCLUB: ["The Velvet Lantern", "The Copper Palm", "The Midnight Heron", "Club Marigold", "The Gilded Oar", "The Amber Room", "The Tin Swallow"],
	Business.EconType.CAR_WASH: ["{p} Car Wash", "{p} Motor Laundry"],
	Business.EconType.BARBERSHOP: ["{p} Barbers", "{p} Barbershop"],
	Business.EconType.SALON: ["{p} Salon", "{p} Beauty Parlor"],
	Business.EconType.NAIL_TATTOO: ["{p} Tattoo Parlor", "{p} Ink & Nails"],
	Business.EconType.GYM: ["{p} Gym", "{p} Boxing Gym"],
	Business.EconType.AUTO_BODY: ["{p} Garage", "{p} Auto Repair"],
	Business.EconType.CONTRACTOR: ["{s} Builders", "{s} & Sons, Builders"],
	Business.EconType.WASTE_HAULING: ["{s} Haulage", "{s} Ash & Refuse"],
	Business.EconType.REAL_ESTATE_AGENCY: ["{s} Realty", "{s} & Co., Real Estate"],
	Business.EconType.WHOLESALE_SUPPLIER: ["{s} Wholesale", "{s} Supply Co."],
	Business.EconType.VENDING_SUPPLIER: ["{s} Vending", "{s} Slot & Vending"],
	Business.EconType.HOLDING_COMPANY: ["{s} Holdings"],
	Business.EconType.PROPERTY_INVESTMENTS: ["{s} Property"],
	Business.EconType.FINANCIAL_SERVICES: ["{s} Savings & Loan", "{s} Finance"],
	Business.EconType.WAREHOUSE: ["{s} Storage", "{p} Warehouse"],
	Business.EconType.FACTORY: ["{s} Works", "{s} Manufacturing"],
	Business.EconType.DOCK_SHED: ["{s} Pier Warehouse"],
}

const ADS := {
	Business.EconType.BAR: ["Minerals, milk and orange juice. Nothing stronger, officer.", "Good company from noon. Singing by arrangement."],
	Business.EconType.CAFE: ["Coffee, pie and a window seat.", "Open before the first tram."],
	Business.EconType.CONVENIENCE_STORE: ["Penny sweets and paraffin.", "If we haven't got it, you don't need it.", "Tea, flour, sugar. A great deal of sugar."],
	Business.EconType.RESTAURANT: ["Family tables. Sunday roast a speciality.", "Private room upstairs for occasions."],
	Business.EconType.POOL_HALL: ["Twelve tables. No spitting.", "Gentlemen's billiards, day and night."],
	Business.EconType.DELI: ["Cured meats, pickles by the barrel.", "Sandwiches a working man can't finish."],
	Business.EconType.NIGHTCLUB: ["Dancing nightly. Evening dress preferred.", "A ten-piece band and no questions."],
	Business.EconType.CAR_WASH: ["Mud off in ten minutes. We never look in the trunk.", "Your motor, better than new."],
	Business.EconType.BARBERSHOP: ["Hot towels. Cold opinions.", "Shave and a haircut, no waiting."],
	Business.EconType.SALON: ["Bobs, waves and all the news.", "The modern cut, modestly priced."],
	Business.EconType.NAIL_TATTOO: ["Anchors, hearts, names removed.", "Sailors welcome."],
	Business.EconType.GYM: ["Learn the noble art. Bring your own gloves.", "Bouts on the last Friday."],
	Business.EconType.AUTO_BODY: ["Any make mended. Repainting while you wait.", "Tires, springs, discretion."],
	Business.EconType.CONTRACTOR: ["Walls, roofs and deep foundations.", "Estimates given. Inspectors known."],
	Business.EconType.WASTE_HAULING: ["You drop it, we lose it.", "Collections before dawn."],
	Business.EconType.REAL_ESTATE_AGENCY: ["Rooms, flats and whole buildings.", "Your landlord's landlord."],
	Business.EconType.WHOLESALE_SUPPLIER: ["By the crate, by the cartload.", "Trade only. Ask for the foreman."],
	Business.EconType.VENDING_SUPPLIER: ["Gum, cigarettes and small change.", "A machine for every counter."],
	Business.EconType.HOLDING_COMPANY: ["By appointment only."],
	Business.EconType.PROPERTY_INVESTMENTS: ["Sound investments, quietly made."],
	Business.EconType.FINANCIAL_SERVICES: ["Your money sleeps here.", "Loans arranged. Terms explained later."],
	Business.EconType.OFFICE: ["Members only. Cards on Thursdays."],
	Business.EconType.RESIDENCE: ["Clean rooms, quiet neighbors.", "Hot water most evenings.", "No dogs, no trumpets."],
	Business.EconType.CHURCH: ["All welcome. Collection at the second bell."],
	Business.EconType.WAREHOUSE: ["Dry storage by the week.", "Goods in, goods out, nobody's business."],
	Business.EconType.FACTORY: ["Hands wanted. Early start."],
	Business.EconType.DOCK_SHED: ["Freight held and forwarded.", "Deep water, long hours."],
}


## Name every business in a new city (GameState.reset_new_game).
static func assign(grid: CityGrid, population: Population, gangs: Dictionary) -> void:
	for block: Block in grid.blocks.values():
		for b in block.businesses:
			b.display_name = _name_for(b, population, gangs)


static func _name_for(b: Business, population: Population, gangs: Dictionary) -> String:
	if b.econ_type == Business.EconType.OFFICE and gangs.has(b.owner_gang_id):
		var g: GangData = gangs[b.owner_gang_id]
		return "The Hulahan Social Club" if g.is_player else "%s office" % g.display_name.trim_prefix("The ")
	var owner := population.owner_of(b.business_id)
	if b.is_residence():
		var kind: String = population.home_kind_by_business.get(b.business_id, "Residence")
		return "%s %s" % [owner.last_name, kind] if owner != null else kind
	var options: Array = NAMES.get(b.econ_type, [])
	if options.is_empty():
		return b.display_name
	var pick: String = options[absi(hash(b.business_id)) % options.size()]
	if not pick.contains("{"):
		return pick
	if owner == null:
		return BusinessDefs.display_name(b.econ_type)
	var s := owner.last_name
	return pick.format({"s": s, "p": s + ("'" if s.ends_with("s") else "'s")})


static func ad(b: Business) -> String:
	var lines: Array = ADS.get(b.econ_type, [])
	return lines[absi(hash(b.business_id + "ad")) % lines.size()] if not lines.is_empty() else ""
