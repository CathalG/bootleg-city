extends RefCounted
class_name Gangster
## A citizen on the outfit's payroll. Name, age and attributes stay on the
## Person (GameState.population); this holds what the job adds.

var person_id: int = -1
var wage: int = 0                ## dollars a week
var hired_turn: int = 0
var is_captain := false
## What they've done for the outfit, newest last: {turn, text, ok}.
var history: Array = []


static func from_person(p: Person, turn: int, captain := false) -> Gangster:
	var g := Gangster.new()
	g.person_id = p.id
	g.hired_turn = turn
	g.is_captain = captain
	g.wage = CrewDefs.wage_for(quality_of(p), captain)
	return g


func person() -> Person:
	var pop = GameState.population
	return pop.get_person(person_id) if pop != null else null


func attr(a: String) -> int:
	var p := person()
	return p.attr(a) if p != null else 3


func full_name() -> String:
	var p := person()
	return p.full_name() if p != null else "Unknown"


func last_name() -> String:
	var p := person()
	return p.last_name if p != null else "?"


## 1-10: how good they are at their best role.
static func quality_of(p: Person) -> float:
	var best := 0.0
	for role in PopulationDefs.ROLES:
		best = maxf(best, p.role_score(role))
	return best


func quality() -> float:
	var p := person()
	return quality_of(p) if p != null else 3.0


## What they add in a fight, before weapons (about 1-10).
func strength() -> float:
	return (attr("fists") + attr("firearms") + attr("nerve") + attr("menace")) / 4.0


const HISTORY_MAX := 40

func log_job(turn: int, text: String, ok: bool) -> void:
	history.append({"turn": turn, "text": text, "ok": ok})
	if history.size() > HISTORY_MAX:
		history.pop_front()
