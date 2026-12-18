extends RefCounted
class_name Crew
## A captain and the gangsters under him. Orders are given to a crew: its
## people, weapons and vehicles set how many actions it has a week and how
## well they go (see CrewSystem).

var crew_id: String = ""
var captain: Gangster
var members: Array[Gangster] = []    ## not counting the captain
var weapons: Dictionary = {}         ## CrewDefs.WEAPONS key -> count
var vehicles: Dictionary = {}        ## CrewDefs.VEHICLES key -> count
var thugs := 0                       ## hired for this week only
var actions_left := 0


func people() -> Array[Gangster]:
	var all: Array[Gangster] = []
	if captain != null:
		all.append(captain)
	all.append_array(members)
	return all


func headcount() -> int:
	return members.size() + (1 if captain != null else 0)


func display_name() -> String:
	return "%s crew" % (captain.last_name() if captain != null else "Leaderless")


func vehicle_count() -> int:
	var n := 0
	for k in vehicles:
		n += vehicles[k]
	return n


func weapon_count() -> int:
	var n := 0
	for k in weapons:
		n += weapons[k]
	return n


func has_person(person_id: int) -> bool:
	for g in people():
		if g.person_id == person_id:
			return true
	return false
