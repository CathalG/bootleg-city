extends RefCounted
class_name CrewDefs
## Tuning for crews, captains, recruits, thugs, weapons and vehicles.
## First-guess numbers: the intent is that cash and the size of the recruit
## pool, not a flat action count, set how fast the outfit can grow.

# --- People
const HIRE_COST := 150              ## one-off signing money for a recruit
const WAGE_BASE := 5                ## weekly wage = WAGE_BASE + WAGE_PER_QUALITY x quality (1-10)
const WAGE_PER_QUALITY := 5
const CAPTAIN_WAGE_BONUS := 15      ## captains draw this much more a week
const PROMOTE_COST := 250           ## making a gangster a captain: a new crew, and his raise
const CAPTAIN_SWING := 0.04         ## per attribute point above/below 5: +-4% on the crew's actions
const CAPTAIN_SWING_MAX := 0.2
const ASSIGNEE_SWING := 0.025       ## the gangster sent on an order: +-2.5% per point above/below 5 in its stats
const ASSIGNEE_SWING_MAX := 0.12

# --- Actions
const ACTIONS_PER_HEAD := 1         ## every gangster (captain included) is one action a week
const EXTORT_PER_ACTION := 2        ## one action leans on this many businesses
const MOB_SWING := 0.08             ## each person sent beyond what an order needs: +8% on how it goes
const MOB_SWING_MAX := 0.4

# --- Thugs: hired muscle for one week, always worse than real gangsters
const THUG_COST := 60               ## per thug, for this week only
const THUG_STRENGTH := 2.0
const THUGS_PER_HEAD := 2           ## a crew can only keep this many thugs per member in line

# --- Recruit pool (grows with influence)
const POOL_BASE := 3
const POOL_PER_INFLUENCE := 0.3     ## extra places per point of influence
const POOL_MAX := 16
const POOL_ARRIVALS := 2            ## new faces a week (more with influence)
const POOL_LEAVE_CHANCE := 0.2      ## each candidate may drift away each week
const POOL_REACH := 2               ## recruits come from within this many blocks of your turf
const MIN_AGE := 17
const MAX_AGE := 48

# --- Heat: instead of losing abstract muscle, people get arrested
const ARREST_CHANCE_PER_HEAT := 0.012   ## per point over HEAT_LOW_THRESHOLD, per week

## Which of the captain's attributes steer each kind of order. Keys match the
## action ids of the action menu (scripts/data/action_catalog.gd).
const CAPTAIN_STATS := {
	"extort":        ["menace", "charm"],
	"assault":       ["fists", "menace"],
	"trash":         ["fists", "menace"],
	"torch":         ["explosives", "nerve"],
	"kill":          ["firearms", "nerve"],
	"scout":         ["brains", "charm"],
	"kidnap":        ["nerve", "driving"],
	"raid":          ["firearms", "nerve"],
	"heist":         ["brains", "explosives"],
	"donate":        ["charm", "business"],
	"bribe":         ["charm", "business"],
	"fortify":       ["firearms", "nerve"],
	"upgrade":       ["business", "brains"],
	"patrol":        ["fists", "menace"],
	"attack":        ["firearms", "nerve"],
	"takeover":      ["menace", "nerve"],
	"siege":         ["firearms", "nerve"],
	"open_business": ["business", "brains"],
	"open_racket":   ["business", "brains"],
}

## Orders where weapons count.
const VIOLENT := ["assault", "trash", "torch", "kill", "kidnap", "raid", "heist", "fortify", "patrol", "attack", "takeover", "siege"]

## Each gangster or thug carries at most one weapon; the crew's best are used.
const WEAPONS := {
	"knuckles": {"name": "Brass knuckles",   "price": 40,  "power": 1.0, "heat": 0.0},
	"revolver": {"name": "Revolver",         "price": 120, "power": 3.0, "heat": 0.0},
	"shotgun":  {"name": "Sawn-off shotgun", "price": 260, "power": 5.0, "heat": 1.0},
	"tommy":    {"name": "Tommy gun",        "price": 900, "power": 9.0, "heat": 3.0},
}

## Vehicles: one more action a week each (a car needs people to fill it, so at
## most one per two heads counts), longer reach for extorting away from your turf,
## and a bonus on some orders.
const VEHICLES := {
	"jalopy": {"name": "Used jalopy",    "price": 350,  "reach": 1, "bonus": {"raid": 0.05, "scout": 0.05}},
	"truck":  {"name": "Delivery truck", "price": 700,  "reach": 1, "bonus": {"raid": 0.10, "heist": 0.10, "open_racket": 0.10}},
	"sedan":  {"name": "Touring sedan",  "price": 1100, "reach": 2, "bonus": {"raid": 0.15, "kidnap": 0.25, "attack": 0.10, "takeover": 0.10, "scout": 0.10, "kill": 0.10}},
}


static func wage_for(quality: float, captain := false) -> int:
	return WAGE_BASE + int(round(quality * WAGE_PER_QUALITY)) + (CAPTAIN_WAGE_BONUS if captain else 0)
