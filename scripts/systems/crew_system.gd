extends RefCounted
class_name CrewSystem
## Crews, captains, recruiting, thugs, weapons and vehicles for gangs that
## have crews (the player for now; AI gangs still use the flat strength pool).
##
## Actions a week per crew = one per head + one per vehicle (at most one per
## two heads) + thugs hired this week. The captain's attributes give the
## crew a small bonus or penalty on every order (action_modifier). Wages are
## the gang's weekly upkeep, so cash and the recruit pool pace expansion.


# ---------------------------------------------------------------- setup

## The outfit starts as one crew: a captain and one gangster. Two Irish
## brothers when the city has a pair (the demo story); otherwise the best
## two young men available.
static func start_player_crew(gang: GangData, rng: RandomNumberGenerator) -> void:
	gang.crews.clear()
	gang.recruit_pool.clear()
	var pop: Population = GameState.population
	if pop == null:
		return
	var pair := _find_brothers(pop, "irish")
	if pair.is_empty():
		pair = _best_two(pop)
	if pair.is_empty():
		return
	var crew := Crew.new()
	crew.crew_id = "crew_%d" % gang.next_crew_number
	gang.next_crew_number += 1
	crew.captain = Gangster.from_person(pop.get_person(pair[0]), GameState.current_turn, true)
	crew.members.append(Gangster.from_person(pop.get_person(pair[1]), GameState.current_turn))
	crew.weapons = {"knuckles": 1, "revolver": 1}
	gang.crews.append(crew)
	crew.actions_left = max_actions(crew)
	refresh_pool(gang, rng, true)
	sync(gang)


static func _fit_young_man(p: Person) -> bool:
	return p.gender == "M" and p.age >= 20 and p.age <= 38 and not p.is_business_owner and not GameState.population.police.is_officer(p.id)


static func _find_brothers(pop: Population, group: String) -> Array:
	var best := []
	var best_score := -1.0
	for p in pop.people:
		if p.ethnicity != group or not _fit_young_man(p):
			continue
		var rel := pop.relatives_of(p.id)
		for s in rel["siblings"]:
			var q: Person = pop.get_person(s)
			if q == null or q.id <= p.id or not _fit_young_man(q):
				continue
			var score := Gangster.quality_of(p) + Gangster.quality_of(q)
			if score > best_score:
				best_score = score
				## the elder brother leads
				best = [p.id, q.id] if p.age >= q.age else [q.id, p.id]
	return best


static func _best_two(pop: Population) -> Array:
	var ids := []
	for p in pop.people:
		if _fit_young_man(p):
			ids.append(p.id)
	ids.sort_custom(func(a, b): return Gangster.quality_of(pop.get_person(a)) > Gangster.quality_of(pop.get_person(b)))
	return ids.slice(0, 2) if ids.size() >= 2 else []


# ---------------------------------------------------------------- per crew

static func max_actions(crew: Crew) -> int:
	var heads := crew.headcount()
	var cars := mini(crew.vehicle_count(), int(ceil(heads / 2.0)))
	return heads * CrewDefs.ACTIONS_PER_HEAD + cars + crew.thugs


static func spend(crew: Crew, n: int = 1) -> bool:
	if crew == null or crew.actions_left < n:
		return false
	crew.actions_left -= n
	return true


static func refund(crew: Crew, n: int = 1) -> void:
	if crew != null:
		crew.actions_left = mini(crew.actions_left + n, max_actions(crew))


## Best weapons first, one per gangster or thug.
static func weapon_power(crew: Crew) -> float:
	var hands := crew.headcount() + crew.thugs
	var powers: Array = []
	for k in crew.weapons:
		for i in crew.weapons[k]:
			powers.append(CrewDefs.WEAPONS[k]["power"])
	powers.sort()
	powers.reverse()
	var total := 0.0
	for i in mini(hands, powers.size()):
		total += powers[i]
	return total


## Fighting strength: people, thugs and weapons.
static func strength(crew: Crew) -> float:
	var s := 0.0
	for g in crew.people():
		s += g.strength()
	s += crew.thugs * CrewDefs.THUG_STRENGTH
	return s + weapon_power(crew)


## 0.8-1.2: the captain's say on how an order goes (plus vehicle bonuses).
## Multiply success chances or strength by it. action_key: see CrewDefs.CAPTAIN_STATS.
static func action_modifier(crew: Crew, action_key: String) -> float:
	if crew == null or crew.captain == null:
		return 1.0
	var stats: Array = CrewDefs.CAPTAIN_STATS.get(action_key, ["brains", "nerve"])
	var avg := 0.0
	for a in stats:
		avg += crew.captain.attr(a)
	avg /= stats.size()
	var m := clampf((avg - 5.0) * CrewDefs.CAPTAIN_SWING, -CrewDefs.CAPTAIN_SWING_MAX, CrewDefs.CAPTAIN_SWING_MAX)
	return 1.0 + m + vehicle_bonus(crew, action_key)


## How well one person suits an order (average of its CAPTAIN_STATS, 1-10).
static func fit_for(g: Gangster, action_key: String) -> float:
	var stats: Array = CrewDefs.CAPTAIN_STATS.get(action_key, ["brains", "nerve"])
	var avg := 0.0
	for a in stats:
		avg += g.attr(a)
	return avg / stats.size()


## The crew member to send on an order: the best fit for it, spreading the
## work so nobody is sent twice while someone else is free.
## load: person_id -> orders they already have this week.
static func best_for(crew: Crew, action_key: String, load: Dictionary = {}) -> int:
	if crew == null:
		return -1
	var best: Gangster = null
	var best_score := -INF
	for g in crew.people():
		var score: float = fit_for(g, action_key) - 100.0 * load.get(g.person_id, 0)
		if score > best_score:
			best_score = score
			best = g
	return best.person_id if best != null else -1


## Orders each crew member already has in this list.
static func order_load(orders: Array, crew_id: String) -> Dictionary:
	var load := {}
	for o in orders:
		if o.get("crew_id", "") == crew_id and o.has("gangster_id"):
			load[o["gangster_id"]] = load.get(o["gangster_id"], 0) + 1
	return load


## The gangster's own say on top of the captain's: +-12% at most.
static func assignee_bonus(crew: Crew, action_key: String, person_id: int) -> float:
	var g := member(crew, person_id)
	if g == null:
		return 0.0
	return clampf((fit_for(g, action_key) - 5.0) * CrewDefs.ASSIGNEE_SWING, -CrewDefs.ASSIGNEE_SWING_MAX, CrewDefs.ASSIGNEE_SWING_MAX)


## Fewest actions an order can take: one, or enough for the shops being extorted.
static func base_cost(order: Dictionary) -> int:
	return maxi(1, TurnManager.extort_cost(order["targets"].size())) if order.has("targets") else 1


## Most actions (one per person) that can go on one order: everyone who is still free.
static func mob_room(crew: Crew, base: int) -> int:
	return maxi(base, mini(crew.actions_left, crew.headcount() + crew.thugs)) if crew != null else base


## People sent beyond what the order needs.
static func extra_people(order: Dictionary) -> int:
	return maxi(0, int(order.get("cost", 1)) - base_cost(order))


## What the extra people add to how an order goes, on top of the captain and
## the gangster leading it.
static func mob_bonus(order: Dictionary) -> float:
	return minf(extra_people(order) * CrewDefs.MOB_SWING, CrewDefs.MOB_SWING_MAX)


static func member(crew: Crew, person_id: int) -> Gangster:
	if crew == null:
		return null
	for g in crew.people():
		if g.person_id == person_id:
			return g
	return null


static func find_gangster(gang: GangData, person_id: int) -> Gangster:
	for c in gang.crews:
		var g := member(c, person_id)
		if g != null:
			return g
	return null


static func vehicle_bonus(crew: Crew, action_key: String) -> float:
	var best := 0.0
	for k in crew.vehicles:
		if crew.vehicles[k] > 0:
			best = maxf(best, CrewDefs.VEHICLES[k]["bonus"].get(action_key, 0.0))
	return best


## Extortion: a good captain makes hostile blocks less likely to stand up,
## and holdouts more likely to fold. Returned as an additive chance (-0.2..0.2).
static func extort_bonus(crew: Crew) -> float:
	return action_modifier(crew, "extort") - 1.0


static func reach(crew: Crew) -> int:
	var r := 0
	for k in crew.vehicles:
		if crew.vehicles[k] > 0:
			r = maxi(r, CrewDefs.VEHICLES[k]["reach"])
	return r


## Blocks this crew can extort in (no other order is limited): the usual expansion rule (presence, or next to a
## block you hold completely), plus, with a vehicle, anything within its reach
## of a block where you have presence. Returns block_id -> true.
static func reachable_blocks(gang: GangData, crew: Crew) -> Dictionary:
	var grid: CityGrid = GameState.grid
	var out := {}
	var presence: Array = []
	for block: Block in grid.blocks.values():
		if TerritorySystem.can_operate_in(block, gang, grid):
			out[block.block_id] = true
		if block.has_any_presence_of(gang.gang_id):
			presence.append(block)
	var r := reach(crew) if crew != null else 0
	if r > 0:
		for block: Block in grid.blocks.values():
			if out.has(block.block_id):
				continue
			for p: Block in presence:
				if maxi(absi(p.grid_x - block.grid_x), absi(p.grid_y - block.grid_y)) <= r:
					out[block.block_id] = true
					break
	return out


# ---------------------------------------------------------------- gang-wide

static func find_crew(gang: GangData, crew_id: String) -> Crew:
	for c in gang.crews:
		if c.crew_id == crew_id:
			return c
	return null


static func crew_of(gang: GangData, person_id: int) -> Crew:
	for c in gang.crews:
		if c.has_person(person_id):
			return c
	return null


static func wages(gang: GangData) -> int:
	var w := 0
	for c in gang.crews:
		for g in c.people():
			w += g.wage
	return w


static func headcount(gang: GangData) -> int:
	var n := 0
	for c in gang.crews:
		n += c.headcount()
	return n


## Keeps the gang-level numbers the older systems read (total_strength,
## capo_count) in step with the crews.
static func sync(gang: GangData) -> void:
	if gang.crews.is_empty():
		return
	var s := 0.0
	for c in gang.crews:
		s += strength(c)
	gang.total_strength = int(round(s))
	gang.capo_count = gang.crews.size()


## Start of a week: thugs go home, every crew gets its actions back, and the
## recruit pool turns over.
static func new_week(gang: GangData, rng: RandomNumberGenerator) -> void:
	for c in gang.crews:
		c.thugs = 0
		c.actions_left = max_actions(c)
	refresh_pool(gang, rng)
	sync(gang)


## Pull with the street, for the recruit pool: what you hold, plus your name
## (reputation, from violence) and popularity (from donations), which counts
## double: people would rather work for a man they like.
static func influence(gang: GangData) -> int:
	var held := 0
	for block: Block in GameState.grid.blocks.values():
		for b in block.businesses:
			if b.is_controlled_by(gang.gang_id):
				held += 1
	return held + int(round(gang.reputation * 10.0 + gang.popularity * 20.0))


static func pool_capacity(gang: GangData) -> int:
	return mini(CrewDefs.POOL_MAX, CrewDefs.POOL_BASE + int(influence(gang) * CrewDefs.POOL_PER_INFLUENCE))


# ---------------------------------------------------------------- recruiting

## Weekly turnover: some candidates drift off, new ones turn up (more and
## better ones as influence grows). Candidates live near your turf.
## Each entry: {person_id, wage, quality, role, arrived}.
static func refresh_pool(gang: GangData, rng: RandomNumberGenerator, fill := false) -> void:
	var keep: Array = []
	for r in gang.recruit_pool:
		if fill or rng.randf() >= CrewDefs.POOL_LEAVE_CHANCE:
			keep.append(r)
	gang.recruit_pool = keep
	var cap := pool_capacity(gang)
	var infl := influence(gang)
	var arrivals := cap if fill else CrewDefs.POOL_ARRIVALS + int(infl / 10)
	var candidates := _candidates(gang)
	if candidates.is_empty():
		return
	## Influence buys a better look at the street: draw several, keep the best.
	var draws := 1 + int(infl / 8)
	var tries := 0
	while gang.recruit_pool.size() < cap and arrivals > 0 and tries < 200:
		tries += 1
		var best := -1
		for d in draws:
			var id: int = candidates[rng.randi_range(0, candidates.size() - 1)]
			if best < 0 or Gangster.quality_of(GameState.population.get_person(id)) > Gangster.quality_of(GameState.population.get_person(best)):
				best = id
		if _in_pool(gang, best):
			continue
		var p: Person = GameState.population.get_person(best)
		var q := Gangster.quality_of(p)
		gang.recruit_pool.append({"person_id": best, "quality": q, "wage": CrewDefs.wage_for(q), "role": p.best_role(), "arrived": GameState.current_turn})
		arrivals -= 1


static func _in_pool(gang: GangData, person_id: int) -> bool:
	for r in gang.recruit_pool:
		if r["person_id"] == person_id:
			return true
	return false


## People nobody employs yet, of age, living within reach of your turf.
static func _candidates(gang: GangData) -> Array:
	var pop: Population = GameState.population
	var grid: CityGrid = GameState.grid
	var near := {}
	for block: Block in grid.blocks.values():
		if not block.has_any_presence_of(gang.gang_id):
			continue
		for y in range(block.grid_y - CrewDefs.POOL_REACH, block.grid_y + CrewDefs.POOL_REACH + 1):
			for x in range(block.grid_x - CrewDefs.POOL_REACH, block.grid_x + CrewDefs.POOL_REACH + 1):
				near[CityGrid.key(x, y)] = true
	var taken := {}
	for g in GameState.gangs.values():
		for c in g.crews:
			for m in c.people():
				taken[m.person_id] = true
		for id in g.in_custody:
			taken[id] = true
	var out: Array = []
	for p in pop.people:
		if p.age < CrewDefs.MIN_AGE or p.age > CrewDefs.MAX_AGE or p.is_business_owner or taken.has(p.id) or pop.police.is_officer(p.id):
			continue
		if not near.is_empty() and not near.has(p.home_block_id):
			continue
		out.append(p.id)
		if p.gender == "M":
			out.append(p.id)    ## 1920s outfits: men turn up about twice as often
	return out


## Hire candidate `index` of the pool into a crew. Returns "" or why not.
static func hire(gang: GangData, index: int, crew: Crew) -> String:
	if index < 0 or index >= gang.recruit_pool.size():
		return "No such recruit."
	if crew == null:
		return "Pick a crew first."
	if gang.cash < CrewDefs.HIRE_COST:
		return "Hiring costs %s." % HudStyle.money(CrewDefs.HIRE_COST)
	var r: Dictionary = gang.recruit_pool[index]
	var p: Person = GameState.population.get_person(r["person_id"])
	gang.cash -= CrewDefs.HIRE_COST
	var g := Gangster.from_person(p, GameState.current_turn)
	g.wage = r["wage"]
	crew.members.append(g)
	crew.actions_left += CrewDefs.ACTIONS_PER_HEAD    ## starts this week
	gang.recruit_pool.remove_at(index)
	sync(gang)
	return ""


## Let a gangster go. A captain can only go once his crew is empty, and the
## last captain cannot go at all.
static func dismiss(gang: GangData, person_id: int) -> String:
	var crew := crew_of(gang, person_id)
	if crew == null:
		return "Not one of yours."
	if crew.captain != null and crew.captain.person_id == person_id:
		if not crew.members.is_empty():
			return "Move his men to another crew first."
		if gang.crews.size() <= 1:
			return "You can't let your last captain go."
		gang.crews.erase(crew)
	else:
		for g in crew.members:
			if g.person_id == person_id:
				crew.members.erase(g)
				break
		crew.actions_left = mini(crew.actions_left, max_actions(crew))
	sync(gang)
	return ""


## Make a gangster the captain of a new crew of his own.
static func promote(gang: GangData, person_id: int) -> String:
	var crew := crew_of(gang, person_id)
	if crew == null or (crew.captain != null and crew.captain.person_id == person_id):
		return "Only a gangster can be made captain."
	if gang.cash < CrewDefs.PROMOTE_COST:
		return "Making a captain costs %s." % HudStyle.money(CrewDefs.PROMOTE_COST)
	var g: Gangster = null
	for m in crew.members:
		if m.person_id == person_id:
			g = m
	crew.members.erase(g)
	crew.actions_left = mini(crew.actions_left, max_actions(crew))
	gang.cash -= CrewDefs.PROMOTE_COST
	g.is_captain = true
	g.wage += CrewDefs.CAPTAIN_WAGE_BONUS
	var nc := Crew.new()
	nc.crew_id = "crew_%d" % gang.next_crew_number
	gang.next_crew_number += 1
	nc.captain = g
	nc.actions_left = 0          ## he spends this week setting up
	gang.crews.append(nc)
	sync(gang)
	return ""


static func move(gang: GangData, person_id: int, to: Crew) -> String:
	var from := crew_of(gang, person_id)
	if from == null or to == null or from == to:
		return "Nothing to move."
	if from.captain != null and from.captain.person_id == person_id:
		return "A captain stays with his crew."
	for g in from.members:
		if g.person_id == person_id:
			from.members.erase(g)
			to.members.append(g)
			break
	if from.actions_left > 0:
		from.actions_left -= 1
		to.actions_left += 1
	from.actions_left = mini(from.actions_left, max_actions(from))
	sync(gang)
	return ""


# ---------------------------------------------------------------- thugs, gear

## Hired muscle for this week: +1 action and a little strength each. Every
## job they do is counted (later: snitches, standouts worth recruiting).
static func hire_thugs(gang: GangData, crew: Crew, n: int = 1) -> String:
	if crew == null:
		return "Pick a crew first."
	if crew.thugs + n > crew.headcount() * CrewDefs.THUGS_PER_HEAD:
		return "%s can't keep more than %d thugs in line." % [crew.display_name(), crew.headcount() * CrewDefs.THUGS_PER_HEAD]
	if gang.cash < CrewDefs.THUG_COST * n:
		return "Thugs cost %s each this week." % HudStyle.money(CrewDefs.THUG_COST)
	gang.cash -= CrewDefs.THUG_COST * n
	crew.thugs += n
	crew.actions_left += n
	gang.thugs_hired_total += n
	sync(gang)
	return ""


static func buy_weapon(gang: GangData, crew: Crew, kind: String) -> String:
	var def: Dictionary = CrewDefs.WEAPONS.get(kind, {})
	if def.is_empty() or crew == null:
		return "Nothing to buy."
	if gang.cash < def["price"]:
		return "%s costs %s." % [def["name"], HudStyle.money(def["price"])]
	gang.cash -= def["price"]
	crew.weapons[kind] = crew.weapons.get(kind, 0) + 1
	sync(gang)
	return ""


static func buy_vehicle(gang: GangData, crew: Crew, kind: String) -> String:
	var def: Dictionary = CrewDefs.VEHICLES.get(kind, {})
	if def.is_empty() or crew == null:
		return "Nothing to buy."
	if gang.cash < def["price"]:
		return "%s costs %s." % [def["name"], HudStyle.money(def["price"])]
	var before := max_actions(crew)
	gang.cash -= def["price"]
	crew.vehicles[kind] = crew.vehicles.get(kind, 0) + 1
	crew.actions_left += max_actions(crew) - before    ## usable this week
	return ""


# ---------------------------------------------------------------- heat

## Over the low heat line, the police pick people up: thugs scatter first,
## then a gangster may be arrested (captains only once nobody else is left).
## Returns the names arrested this week.
static func heat_arrests(gang: GangData, rng: RandomNumberGenerator) -> Array[String]:
	var names: Array[String] = []
	var excess := gang.heat - ActionDefs.HEAT_LOW_THRESHOLD
	if excess <= 0.0:
		return names
	var chance := excess * CrewDefs.ARREST_CHANCE_PER_HEAT
	var arrests := int(chance) + (1 if rng.randf() < fmod(chance, 1.0) else 0)
	for i in arrests:
		var pick: Gangster = null
		var from: Crew = null
		for c in gang.crews:
			if not c.members.is_empty():
				from = c
				pick = c.members[rng.randi_range(0, c.members.size() - 1)]
				break
		if pick == null:
			break
		from.members.erase(pick)
		from.actions_left = mini(from.actions_left, max_actions(from))
		gang.in_custody.append(pick.person_id)
		names.append(pick.full_name())
	sync(gang)
	return names
