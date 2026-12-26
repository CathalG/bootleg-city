extends RefCounted
class_name BusinessDefs
## Static data for every kind of business. Incomes are per-turn gross takings
## (first-guess game dollars); an extorted business pays PROTECTION_RATE of
## that. Weights set how common each type is among non-residence slots.

const PROTECTION_RATE := 0.20
const INCOME_VARIANCE := 0.15   ## each instance earns its type's income +/- this much

const TABLE := {
	# Cash-heavy retail and hospitality
	Business.EconType.CAFE:               {"name": "Cafe",                   "category": "hospitality",  "income": 250, "weight": 8},
	Business.EconType.CONVENIENCE_STORE:  {"name": "Convenience store",      "category": "hospitality",  "income": 300, "weight": 8},
	Business.EconType.RESTAURANT:         {"name": "Restaurant",             "category": "hospitality",  "income": 400, "weight": 7},
	Business.EconType.BAR:                {"name": "Bar",                    "category": "hospitality",  "income": 350, "weight": 7},
	Business.EconType.POOL_HALL:          {"name": "Pool hall",              "category": "hospitality",  "income": 300, "weight": 4},
	Business.EconType.DELI:               {"name": "Deli",                   "category": "hospitality",  "income": 280, "weight": 6},
	Business.EconType.NIGHTCLUB:          {"name": "Nightclub",              "category": "hospitality",  "income": 600, "weight": 2},
	# Service and personal care
	Business.EconType.CAR_WASH:           {"name": "Car wash",               "category": "service",      "income": 200, "weight": 5},
	Business.EconType.BARBERSHOP:         {"name": "Barbershop",             "category": "service",      "income": 150, "weight": 6},
	Business.EconType.SALON:              {"name": "Salon",                  "category": "service",      "income": 200, "weight": 5},
	Business.EconType.NAIL_TATTOO:        {"name": "Nail and tattoo parlor", "category": "service",      "income": 180, "weight": 4},
	Business.EconType.GYM:                {"name": "Gym",                    "category": "service",      "income": 300, "weight": 4},
	Business.EconType.AUTO_BODY:          {"name": "Auto body shop",         "category": "service",      "income": 350, "weight": 4},
	# Construction, waste and supply chains
	Business.EconType.CONTRACTOR:         {"name": "Building contractor",    "category": "construction", "income": 500, "weight": 3},
	Business.EconType.WASTE_HAULING:      {"name": "Waste hauling",          "category": "construction", "income": 450, "weight": 2},
	Business.EconType.REAL_ESTATE_AGENCY: {"name": "Real estate agency",     "category": "construction", "income": 400, "weight": 3},
	Business.EconType.WHOLESALE_SUPPLIER: {"name": "Wholesale supplier",     "category": "construction", "income": 500, "weight": 2},
	Business.EconType.VENDING_SUPPLIER:   {"name": "Vending supplier",       "category": "construction", "income": 280, "weight": 3},
	# Finance and shell companies
	Business.EconType.HOLDING_COMPANY:    {"name": "Holding company",        "category": "finance",      "income": 700, "weight": 1},
	Business.EconType.PROPERTY_INVESTMENTS: {"name": "Property investments", "category": "finance",      "income": 600, "weight": 1},
	Business.EconType.FINANCIAL_SERVICES: {"name": "Financial services",     "category": "finance",      "income": 650, "weight": 1},
	# Not rolled randomly
	Business.EconType.OFFICE:             {"name": "Office",                 "category": "office",       "income": 200, "weight": 0},
	Business.EconType.RESIDENCE:          {"name": "Residence",              "category": "residence",    "income": 80,  "weight": 0},
	# Placed by CityGrid (landmarks, docks), never rolled by weight alone
	Business.EconType.CHURCH:             {"name": "Church",                 "category": "civic",        "income": 150, "weight": 0},
	Business.EconType.WAREHOUSE:          {"name": "Warehouse",              "category": "construction", "income": 380, "weight": 0},
	Business.EconType.FACTORY:            {"name": "Factory",                "category": "construction", "income": 900, "weight": 0},
	Business.EconType.DOCK_SHED:          {"name": "Pier warehouse",         "category": "construction", "income": 1100, "weight": 0},
	Business.EconType.POLICE_STATION:     {"name": "Police station",         "category": "civic",        "income": 0,   "weight": 0},
}


static func display_name(econ_type) -> String:
	return TABLE[econ_type]["name"]


static func category(econ_type) -> String:
	return TABLE[econ_type]["category"]


static func roll_type(rng: RandomNumberGenerator, zone := ""):
	var mult: Dictionary = ZONE_MIX.get(zone, {}).get("mult", {})
	var extra: Dictionary = ZONE_MIX.get(zone, {}).get("extra", {})
	var total := 0.0
	for t in TABLE:
		total += TABLE[t]["weight"] * float(mult.get(t, 1.0)) + float(extra.get(t, 0.0))
	var roll := rng.randf() * total
	var acc := 0.0
	for t in TABLE:
		var w: float = TABLE[t]["weight"] * float(mult.get(t, 1.0)) + float(extra.get(t, 0.0))
		acc += w
		if w > 0.0 and roll <= acc:
			return t
	return Business.EconType.CAFE


## Neighbourhood leanings. Every type keeps some chance everywhere (a block is
## always mixed); "mult" scales a type's base weight, "extra" adds weight for
## types that are never rolled citywide; "homes" is the range a block's share
## of residences is rolled from.
const ZONE_MIX := {
	"tenement": {"homes": [0.45, 0.7], "mult": {
		Business.EconType.CONVENIENCE_STORE: 4.0, Business.EconType.DELI: 3.0, Business.EconType.BARBERSHOP: 3.0,
		Business.EconType.CAFE: 2.0, Business.EconType.SALON: 2.0, Business.EconType.BAR: 1.5,
		Business.EconType.NIGHTCLUB: 0.4, Business.EconType.HOLDING_COMPANY: 0.2, Business.EconType.PROPERTY_INVESTMENTS: 0.2,
		Business.EconType.FINANCIAL_SERVICES: 0.2, Business.EconType.WHOLESALE_SUPPLIER: 0.5, Business.EconType.WASTE_HAULING: 0.5}},
	"offices": {"homes": [0.1, 0.25], "mult": {
		Business.EconType.REAL_ESTATE_AGENCY: 5.0, Business.EconType.HOLDING_COMPANY: 8.0, Business.EconType.PROPERTY_INVESTMENTS: 8.0,
		Business.EconType.FINANCIAL_SERVICES: 8.0, Business.EconType.CONTRACTOR: 2.0, Business.EconType.CAFE: 2.0,
		Business.EconType.RESTAURANT: 2.0, Business.EconType.BARBERSHOP: 1.5, Business.EconType.CAR_WASH: 0.3,
		Business.EconType.AUTO_BODY: 0.3, Business.EconType.WASTE_HAULING: 0.2, Business.EconType.NAIL_TATTOO: 0.5}},
	"nightlife": {"homes": [0.15, 0.35], "mult": {
		Business.EconType.NIGHTCLUB: 7.0, Business.EconType.BAR: 3.0, Business.EconType.POOL_HALL: 3.0,
		Business.EconType.RESTAURANT: 2.5, Business.EconType.NAIL_TATTOO: 2.0, Business.EconType.HOLDING_COMPANY: 0.3,
		Business.EconType.PROPERTY_INVESTMENTS: 0.3, Business.EconType.FINANCIAL_SERVICES: 0.3, Business.EconType.CONTRACTOR: 0.4,
		Business.EconType.WASTE_HAULING: 0.3, Business.EconType.WHOLESALE_SUPPLIER: 0.4}},
	"docks": {"homes": [0.05, 0.2], "mult": {
		Business.EconType.WHOLESALE_SUPPLIER: 5.0, Business.EconType.WASTE_HAULING: 4.0, Business.EconType.AUTO_BODY: 3.0,
		Business.EconType.CONTRACTOR: 3.0, Business.EconType.VENDING_SUPPLIER: 3.0, Business.EconType.BAR: 2.0,
		Business.EconType.SALON: 0.3, Business.EconType.NIGHTCLUB: 0.3, Business.EconType.HOLDING_COMPANY: 0.1,
		Business.EconType.PROPERTY_INVESTMENTS: 0.1, Business.EconType.FINANCIAL_SERVICES: 0.1, Business.EconType.REAL_ESTATE_AGENCY: 0.3},
		"extra": {Business.EconType.WAREHOUSE: 30.0}},
}


static func roll_income(econ_type, rng: RandomNumberGenerator) -> int:
	var base: float = TABLE[econ_type]["income"]
	return int(round(base * rng.randf_range(1.0 - INCOME_VARIANCE, 1.0 + INCOME_VARIANCE)))
