extends RefCounted
class_name Person
## One citizen of the city. Plain data: the Population (scripts/systems/
## population.gd) creates every Person and keeps the indexes for looking
## people up by home, job, household or family.
##
## Ids are indexes into Population.people, so links between people are ints
## (-1 for nobody).

var id: int = -1
var first_name: String = ""
var last_name: String = ""
var nickname: String = ""           ## empty until earned (later: gangsters)
var gender: String = "M"            ## "M" or "F"
var age: int = 0
var birth_year: int = 0
var ethnicity: String = ""          ## a PopulationDefs.GROUPS key
var born_abroad: bool = false
var surname_first: bool = false     ## written "Wong Sing" rather than "Sing Wong"
var traits: Array[String] = []
var attributes: Dictionary = {}     ## PopulationDefs.ATTRIBUTES name -> 1..10

## Family
var household_id: int = -1
var spouse_id: int = -1
var widowed: bool = false
var parent_ids: Array[int] = []
var child_ids: Array[int] = []
var sibling_ids: Array[int] = []    ## only siblings with no parent in the city; others share parent_ids

## Where they live and work. Business ids are Business.business_id.
var home_business_id: String = ""
var home_block_id: String = ""
var job_business_id: String = ""    ## "" when they work off the map or not at all
var occupation: String = ""         ## job title, or School / Homemaker / Retired / Out of work / Child
var is_business_owner: bool = false
var owned_business_ids: Array[String] = []   ## a landlord can own several buildings
var deceased: bool = false          ## killed (ActionSystem kill); stays in the records


func full_name() -> String:
	var n := "%s %s" % [last_name, first_name] if surname_first else "%s %s" % [first_name, last_name]
	if nickname != "":
		n = "%s \"%s\" %s" % [first_name, nickname, last_name]
	return n


func is_adult() -> bool:
	return age >= 18


func is_married() -> bool:
	return spouse_id >= 0


## Earns a wage (in the city or off the map).
func is_working() -> bool:
	return not occupation in ["", "Child", "School", "Homemaker", "Retired", "Out of work"]


func attr(name: String) -> int:
	return attributes.get(name, 0)


## The three numbers the game screen shows for anyone (1-10); every attribute
## behind them is on the person's page.
func muscle() -> int:
	return int(round((attr("fists") + attr("firearms")) / 2.0))


func talk() -> int:
	return int(round((attr("charm") + attr("brains")) / 2.0))


func grit() -> int:
	return int(round((attr("nerve") + attr("menace")) / 2.0))


## How well they'd fill each gangster role (1-10), from PopulationDefs.ROLES.
func role_score(role: String) -> float:
	var parts: Array = PopulationDefs.ROLES[role]
	var total := 0.0
	for a in parts:
		total += attr(a)
	return total / parts.size()


func best_role() -> String:
	var best := ""
	for role in PopulationDefs.ROLES:
		if best == "" or role_score(role) > role_score(best):
			best = role
	return best


## 0-1: how well they hold out against violence (fight back, don't fold).
func toughness() -> float:
	return (attr("fists") + attr("nerve")) / 20.0


func summary() -> String:
	return "%s, %d, %s, %s" % [full_name(), age, PopulationDefs.label(ethnicity), occupation.to_lower()]


func to_dict() -> Dictionary:
	return {
		"id": id, "first_name": first_name, "last_name": last_name, "nickname": nickname,
		"gender": gender, "age": age, "birth_year": birth_year, "ethnicity": ethnicity,
		"born_abroad": born_abroad, "traits": traits, "attributes": attributes, "household_id": household_id,
		"spouse_id": spouse_id, "widowed": widowed, "parent_ids": parent_ids, "child_ids": child_ids,
		"sibling_ids": sibling_ids, "home_business_id": home_business_id, "home_block_id": home_block_id,
		"job_business_id": job_business_id, "occupation": occupation, "is_business_owner": is_business_owner,
		"owned_business_ids": owned_business_ids,
	}
