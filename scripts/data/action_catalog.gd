extends RefCounted
class_name ActionCatalog
## Every order the player can give, grouped into the five menu categories.
## Pure data: ActionSystem resolves orders, ActionMenu draws the list.
##
## target:  "business"  click one lot on the map
##          "block"     click a block
##          "path"      click a chain of neighbouring blocks, then confirm (patrol)
##          "none"      no map target
##          "selection" uses the blocks already selected (extort; another system owns it)
## modes:   true when Quiet (night: less heat, less softening, nobody else
##          scared) vs Loud (day: more heat, scares neighbours and the blocks
##          around) changes the outcome.
## money:   true for the boss's own moves. They cost cash and no actions, and no
##          crew carries them out (TurnManager.queue_order).
## heat / soften: base values at Loud; Quiet scales them by MODES.
## First-guess numbers: tune after playtesting.

const CATEGORIES := [
	{"id": "muscle",    "name": "Muscle",    "icon": "muscle",    "blurb": "Violence: soften, wreck, rob and fight."},
	{"id": "intel",     "name": "Intel",     "icon": "news",      "blurb": "Find out who runs what, where they live and how."},
	{"id": "influence", "name": "Influence", "icon": "influence", "blurb": "Money that buys goodwill and blind eyes."},
	{"id": "protect",   "name": "Protect",   "icon": "territory", "blurb": "Guard what is yours."},
	{"id": "business",  "name": "Business",  "icon": "business",  "blurb": "Make money: protection, fronts and rackets."},
]

const ACTIONS := {
	"intimidate": {"name": "Intimidate", "category": "muscle", "icon": "intimidate", "target": "business", "modes": true,
		"heat": 2.0, "soften": 0.15,
		"tip": "Lean on the owner with threats, no fists. Softens a little for very little heat. Loud, it unsettles the neighbours too."},
	"assault": {"name": "Assault", "category": "muscle", "icon": "assault", "target": "business", "modes": true,
		"heat": 5.0, "soften": 0.25,
		"tip": "Rough up the owner and staff. Softens the target; done loud it scares the rest of the block and the blocks around."},
	"trash": {"name": "Trash", "category": "muscle", "icon": "crate", "target": "business", "modes": true,
		"heat": 8.0, "soften": 0.35,
		"tip": "Wreck the place. Softens harder and halves its takings for 3 weeks."},
	"torch": {"name": "Torch", "category": "muscle", "icon": "torch", "target": "business", "modes": true,
		"heat": 14.0, "soften": 0.6,
		"tip": "Burn it down. The lot sits empty for a few weeks, then a new, easily scared tenant moves in."},
	"kill": {"name": "Kill", "category": "muscle", "icon": "attack", "target": "business", "modes": true,
		"heat": 20.0, "soften": 0.7,
		"tip": "Murder the owner. No downtime: a frightened relative or employee takes over. Scouting first makes it likelier to work."},
	"raid": {"name": "Raid", "category": "muscle", "icon": "safe", "target": "business", "modes": true,
		"heat": 9.0, "soften": 0.2,
		"tip": "Rob the till at gunpoint for cash. Softens holdouts. On your own businesses it is a gamble: some fall in line, some waver. Where you hold nothing, expect somebody to call the police."},
	"attack": {"name": "Attack", "category": "muscle", "icon": "rivals", "target": "business", "modes": true,
		"heat": 16.0, "soften": 0.0,
		"tip": "Hit a rival front with half your muscle, then take it over or destroy it. Scouting it first helps. Taking or destroying a rival's office wipes that gang out."},
	"takeover": {"name": "Take over", "category": "muscle", "icon": "flag", "target": "business", "modes": true,
		"heat": 12.0, "soften": 0.2,
		"tip": "Make any building in the city yours: the owner is thrown out and it becomes your front, ready for a racket. Soften him first and he signs it over without a fight. A rival's front has to be won from the men inside."},
	"scout": {"name": "Scout", "category": "intel", "icon": "news", "target": "business", "modes": true,
		"heat": 1.0, "soften": 0.0,
		"tip": "Watch a business for a week: who owns it, where they live, their routine, and any hidden racket. Boosts violence against it for 4 weeks."},
	"donate": {"name": "Donate", "money": true, "category": "influence", "icon": "cash", "target": "block", "modes": true,
		"heat": 0.0, "soften": 0.0,
		"tip": "Spend money in a neighbourhood: church, soup kitchen, orphanage, newspaper or radio. Loud buys popularity; quiet buys goodwill and a cooler head at the precinct."},
	"bribe": {"name": "Bribe police", "money": true, "category": "influence", "icon": "bribe", "target": "block", "modes": false,
		"heat": 0.0, "soften": 0.0,
		"tip": "Pick a beat (block): grease the precinct once, or keep cops on the payroll there each week."},
	"fortify": {"name": "Fortify", "category": "protect", "icon": "fortify", "target": "business", "modes": true,
		"heat": 0.0, "soften": 0.0,
		"tip": "Dig in at one of your businesses: men on the door this week (strong guard on its block against rival extortion and attacks), and a front keeps +2 garrison for good."},
	"patrol": {"name": "Patrol", "category": "protect", "icon": "territory", "target": "path", "modes": true,
		"heat": 1.0, "soften": 0.04,
		"tip": "Walk a route of up to 6 neighbouring blocks. Lighter defence along it, and loud patrols scare the shops they pass."},
	"extort": {"name": "Extort", "category": "business", "icon": "extort", "target": "selection", "modes": true,
		"heat": 0.0, "soften": 0.0,
		"tip": "Lean on businesses that don't pay you yet."},
	"open_business": {"name": "Buy business", "money": true, "category": "business", "icon": "business", "target": "business", "modes": false,
		"heat": 0.0, "soften": 0.0,
		"tip": "Buy a business legally (or rebuild a burnt-out lot) as a front you run. Fronts earn clean money, give you a foothold in the block and can hide a racket."},
	"open_racket": {"name": "Open racket", "money": true, "category": "business", "icon": "safe", "target": "business", "modes": false,
		"heat": 0.0, "soften": 0.0,
		"tip": "Hide an illegal operation inside one of your fronts (your office works too, or a place you're buying or taking over this week). Weekly income and weekly heat; rivals can't see it unless they scout."},
	"upgrade": {"name": "Upgrade", "money": true, "category": "business", "icon": "stats", "target": "business", "modes": false,
		"heat": 0.0, "soften": 0.0,
		"tip": "Refit one of your fronts: a better fit-out and more trade, +25% takings (and protection) for good. Up to 3 times; each costs more. With a racket in the back, this makes the racket bigger instead, once it has proved itself."},
}

## Shown greyed in the menu so the plan stays visible.
const PHASE_TWO := [
	{"name": "Kidnap", "category": "muscle", "tip": "Phase two: snatch anyone, then ransom, trade or bargain."},
	{"name": "Heist", "category": "muscle", "tip": "Phase two: multi-week jobs on banks and department stores."},
	{"name": "Bribe DA / judge", "category": "influence", "tip": "Phase two: get cases dropped, lean on witnesses and juries."},
]

const MODES := {
	"quiet": {"name": "Night", "heat": 0.55, "soften": 0.7, "spread": 0.0, "popularity": 0.3,
		"tip": "Quiet, at night: less heat and less softening, and nobody but the target is scared."},
	"loud": {"name": "Day", "heat": 1.0, "soften": 1.0, "spread": 1.0, "popularity": 1.0,
		"tip": "Loud, in daylight: more heat, but it scares the neighbours and the blocks around."},
}

## How far loud violence spreads fear: share of the softening that hits the
## other businesses on the block, and the businesses on adjacent blocks.
const SPREAD_BLOCK := 0.4
const SPREAD_ADJACENT := 0.15

const DONATIONS := {
	"church":       {"name": "Church",       "cost": 300,  "goodwill": 0.25, "adjacent": 0.10, "popularity": 0.03, "heat": 0.0,
		"tip": "Pay for the roof and the priest's good word on Sunday."},
	"soup_kitchen": {"name": "Soup kitchen", "cost": 200,  "goodwill": 0.30, "adjacent": 0.0,  "popularity": 0.02, "heat": 0.0,
		"tip": "Feed the block. Cheap, local, remembered."},
	"orphanage":    {"name": "Orphanage",    "cost": 400,  "goodwill": 0.20, "adjacent": 0.15, "popularity": 0.04, "heat": 0.0,
		"tip": "Hard to call a man a monster who keeps orphans fed."},
	"newspaper":    {"name": "Newspaper",    "cost": 600,  "goodwill": 0.0,  "adjacent": 0.0,  "popularity": 0.06, "heat": -6.0,
		"tip": "Advertising money buys kinder headlines city-wide and cools the police."},
	"radio":        {"name": "Radio station", "cost": 1000, "goodwill": 0.0, "adjacent": 0.0,  "popularity": 0.10, "heat": -4.0,
		"tip": "Sponsor a show. The whole city hears your name, kindly."},
}

## Police bribes on a beat (block). Tier 1 and 2 are weekly payroll.
const BRIBES := {
	"grease":     {"name": "Grease the precinct", "cost": 500, "weekly": 0,   "tier": 0, "heat": -25.0,
		"tip": "One envelope: heat down 25 now."},
	"look_away":  {"name": "Look the other way",  "cost": 0,   "weekly": 40,  "tier": 1, "heat": 0.0,
		"tip": "Beat cops ignore you here: heat from actions and rackets on this block is halved."},
	"dirty_cops": {"name": "Dirty cops",          "cost": 0,   "weekly": 150, "tier": 2, "heat": 0.0,
		"tip": "Cops who work for you: heat here drops by two thirds and they defend your businesses."},
	"chief":      {"name": "Chief on the payroll", "cost": 5000, "weekly": 500, "tier": 3, "heat": 0.0, "locked": true,
		"tip": "Late game: needs 60% popularity. Police take your orders (not built yet)."},
	"stop":       {"name": "Stop paying",         "cost": 0,   "weekly": 0,   "tier": -1, "heat": 0.0,
		"tip": "Take this beat off the payroll."},
}
const GREASE_PER_WEEK := 1       ## precincts you can grease in one week, over the whole city
const BRIBE_DAMPENER := {1: 0.5, 2: 0.35}

const FORTIFY_GUARD := 0.6      ## chance a rival extortion on a fortified block is seen off; also siege defence
const FORTIFY_GARRISON := 2     ## lasting garrison a front gains each time it is fortified
const FORTIFY_MAX_GARRISON := 12
const UPGRADE_MAX := 3
const UPGRADE_GAIN := 1.25       ## takings multiplier per upgrade
const UPGRADE_MIN_PRICE := 300
const PATROL_GUARD := 0.3
const DIRTY_COP_GUARD := 0.35
const GUARD_SIEGE_STRENGTH := 12.0   ## extra garrison per 1.0 guard when a rival attacks a front
const PATROL_MAX := 6

const SCOUT_WEEKS := 4
const SCOUT_EXTRA_WEEKS_MAX := 4       ## a report lasts a week longer per extra person sent, up to this
const GUARD_MAX := 0.9                 ## however many men stand on a door
const EXTORT_NIGHT_BONUS := 0.1        ## the owner is alone after closing: fewer stand up to you
const EXTORT_DAY_SOFTEN := 0.04        ## by day the rest of the block sees each shop that pays, and softens
const SCOUT_SOFTEN_BONUS := 1.25
const TRASH_WEEKS := 3
const TORCH_RESPAWN := 4
const ATTACK_COMMIT := 0.5
const TAKEOVER_BASE := 0.85            ## chance against an owner with no fight in him
const TAKEOVER_RESISTANCE := 0.6       ## chance lost against a fully stubborn one
const TAKEOVER_SCOUTED := 0.1
const TAKEOVER_PAYS_YOU := 0.15        ## he already answers to you
const TAKEOVER_SIGNS_AT := 0.15        ## resistance at or under this: he signs, no violence
const TAKEOVER_SIGN_CHANCE := 0.95

## What stops a raid that has failed: relative weights (ActionSystem.raid_trouble).
const RAID_SHOTGUN := 1.0              ## x 0.5-1.5 for how tough the owner is
const RAID_POLICE := 3.0               ## on a block where you hold nothing; none on one that's yours
const RAID_POLICE_NIGHT := 0.6         ## fewer patrolmen about after dark
const RAID_RIVALS := 2.0               ## only where the place pays another gang; more if it's guarded
const RAID_NEIGHBOURS := 0.8           ## also fades as the block becomes yours
const RAID_EMPTY := 0.7
const RAID_POLICE_HEAT := 5.0
const RAID_NEIGHBOURS_NERVE := 0.1     ## resistance the owner gains
const OPEN_BUSINESS_PRICE_WEEKS := 3   ## buy price = weekly takings x this
const OPEN_OUTSIDE_MARKUP := 1.5       ## where you can't operate yet, the owner asks more
const OPEN_GARRISON := 3
const REBUILD_COST := 800

## Weekly drift of block fear and goodwill back toward nothing.
const LOCAL_DECAY := 0.85


static func get_def(id: String) -> Dictionary:
	return ACTIONS.get(id, {})


static func action_name(id: String) -> String:
	return ACTIONS.get(id, {}).get("name", id)


static func actions_in(category_id: String) -> Array:
	var out: Array = []
	for id in ACTIONS:
		if ACTIONS[id]["category"] == category_id:
			out.append(id)
	return out


## The boss's money moves: cash, no actions, no crew.
static func is_money(id: String) -> bool:
	return ACTIONS.get(id, {}).get("money", false)


static func uses_mode(id: String) -> bool:
	return ACTIONS.get(id, {}).get("modes", false)


## Heat at a given mode, before police dampeners.
static func heat_for(id: String, mode: String) -> float:
	var h: float = ACTIONS.get(id, {}).get("heat", 0.0)
	if uses_mode(id):
		h *= MODES[mode]["heat"]
	return h


## Short cost line under an action's name in the menu.
static func cost_line(id: String, mode: String) -> String:
	match id:
		"donate": return "$200+"
		"bribe": return "$40+"
		"extort": return "low heat"
		"open_business": return "price"
		"open_racket": return "$250+"
		"upgrade": return "price"
		"fortify", "patrol":
			return "no heat" if heat_for(id, mode) < 0.5 else "+%d heat" % int(round(heat_for(id, mode)))
	var h := heat_for(id, mode)
	return "+%d heat" % int(round(h)) if h >= 0.5 else "tiny heat"
