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
}


static func display_name(econ_type) -> String:
	return TABLE[econ_type]["name"]


static func category(econ_type) -> String:
	return TABLE[econ_type]["category"]


static func roll_type(rng: RandomNumberGenerator):
	var total := 0
	for t in TABLE:
		total += TABLE[t]["weight"]
	var roll := rng.randi_range(1, total)
	var acc := 0
	for t in TABLE:
		acc += TABLE[t]["weight"]
		if acc > 0 and roll <= acc:
			return t
	return Business.EconType.CAFE


static func roll_income(econ_type, rng: RandomNumberGenerator) -> int:
	var base: float = TABLE[econ_type]["income"]
	return int(round(base * rng.randf_range(1.0 - INCOME_VARIANCE, 1.0 + INCOME_VARIANCE)))
