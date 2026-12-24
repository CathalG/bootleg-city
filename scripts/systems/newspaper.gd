extends RefCounted
class_name Newspaper
## The editor of The Harbor Beacon: turns a week's results into a front page.
##   edition(result)   result: main.gd's {week, results, ...}; gives
##     {week, date, number, weather, lead, stories, blotter, squibs, adverts}
## lead and each of stories are {key, head, deck, body, photo, caption}; photo
## is {"face": Texture2D}, {"block_id", "slot"} for a picture of the place (slot
## -1: the whole block), or {} for none. What happened leads; made-up news from
## NewsDefs fills the rest, so there is always some of both.
##
## Papers print what a reporter could know: nobody is named for a crime, and
## scouting, bribes and rackets stay out of it. Reads the game and never
## touches GameState.rng, so the news can't alter what happens. The same city
## and week always print the same page.

const SMALL_STORIES := 3           ## under and beside the lead
const REAL_STORIES := 2            ## at most this many of them are events
const BLOTTER := 5


static func edition(result: Dictionary) -> Dictionary:
	var week: int = result["week"]
	var events := _events(result["results"], week)
	var dated: Dictionary = NewsDefs.DATED.get(week, {})
	var quiet := _made_up(NewsDefs.QUIET, "quiet", week, 1)
	var lead := {}
	if not events.is_empty() and events[0]["worth"] >= NewsDefs.LEAD_AT:
		lead = events.pop_front()
	elif not dated.is_empty():
		lead = _invented(dated)
		dated = {}
	else:
		lead = _invented(quiet[0])
	var stories: Array = []
	if not dated.is_empty():
		stories.append(_invented(dated))
	var rest: Array = []
	for e in events:
		if e["body"] != "" and stories.size() < REAL_STORIES:
			stories.append(e)
		else:
			rest.append(e)
	for f in _made_up(NewsDefs.FILLERS, "filler", week, SMALL_STORIES - stories.size()):
		stories.append(_invented(f))
	## The place beside the lead has room for a picture: give it to a story with a face.
	for i in stories.size():
		if stories[i]["photo"].has("face") and i > 0 and not stories[0]["photo"].has("face"):
			stories.push_front(stories.pop_at(i))
			break
	return {
		"week": week,
		"date": date(week),
		"number": 11200 + week,
		"weather": _turn_of(NewsDefs.WEATHER[season(week)], "weather", week, 1)[0],
		"lead": lead,
		"stories": stories,
		"blotter": rest.slice(0, BLOTTER).map(func(e): return e["brief"]),
		"squibs": _turn_of(NewsDefs.SQUIBS, "squib", week, 12),
		"adverts": _adverts(week),
	}


## The Sunday that ends week `week`: "Sunday, January 11, 1920".
static func date(week: int) -> String:
	const MONTHS := {"Jan": "January", "Feb": "February", "Mar": "March", "Apr": "April", "May": "May", "Jun": "June",
		"Jul": "July", "Aug": "August", "Sep": "September", "Oct": "October", "Nov": "November", "Dec": "December"}
	var d := HudStyle.date_for_turn(week - 1, 6).split(" ")
	return "Sunday, %s %s, %s" % [MONTHS[d[1]], d[0], d[2]]


static func season(week: int) -> String:
	match HudStyle.date_for_turn(week - 1, 6).split(" ")[1]:
		"Dec", "Jan", "Feb": return "winter"
		"Mar", "Apr", "May": return "spring"
		"Jun", "Jul", "Aug": return "summer"
	return "autumn"


# ---------------------------------------------------------------- what happened

## The week's printable events as stories, biggest first.
static func _events(results: Array, week: int) -> Array:
	var out: Array = []
	var told := {}             ## a rival's rounds make the paper once a week
	for r in results:
		var e := _event(r, week, out.size())
		if e.is_empty():
			continue
		if e["key"].begins_with("squeeze") or e["key"].begins_with("rival_police"):
			var once: String = e["key"] + r["gang_id"]
			if told.has(once):
				continue
			told[once] = true
		out.append(e)
	var order := range(out.size())      ## sort_custom isn't stable: ties keep the order they happened in
	order.sort_custom(func(a, b): return a < b if out[a]["worth"] == out[b]["worth"] else out[a]["worth"] > out[b]["worth"])
	return order.map(func(i): return out[i])


static func _event(r: Dictionary, week: int, nth: int) -> Dictionary:
	var mine: bool = r["gang_id"] == GameState.player_gang_id
	var action: String = r.get("action", "rival_police" if r.get("police", false) else "")
	var outcome: String = r.get("outcome", "done")
	var bid: String = r["block_id"]
	var slot: int = r.get("slot", -1)
	var victim: Person = Dialogue._person(r.get("victim_id", -1))
	var gang: GangData = GameState.get_gang(r["gang_id"] if not mine else r.get("rival_id", ""))
	if action == "extort":
		var t := _telling_shop(r.get("targets", []))
		if t.is_empty():
			return {}
		outcome = "paid" if t["outcome"] == "paid" else "refused"
		bid = t["block_id"]
		slot = t["slot"]
		victim = Dialogue._person(t["person_id"])
	elif action == "attack" and r["ok"] and gang != null and gang.is_eliminated:
		action = "collapse"
		outcome = "done"
	elif action == "donate" and r["ok"]:
		outcome = r.get("option", "")
	var key := "%s/%s" % [action, outcome]
	if not NewsDefs.STORIES.has(key):
		return {}
	var b := Dialogue._business(bid, slot)
	var words := _words(b, bid, victim, gang, r.get("people", []))
	## Only tellings whose blanks can all be filled.
	var fits: Array = NewsDefs.STORIES[key].filter(func(s): return not "{" in _fill(s["head"] + s["deck"] + s["body"] + s["brief"], words))
	if fits.is_empty():
		return {}
	var s: Dictionary = fits[posmod(week + nth, fits.size())]
	var e := {"key": key, "worth": NewsDefs.WORTH.get(key, 5)}
	for k in ["head", "deck", "body", "brief"]:
		e[k] = _fill(s[k], words)
	e["photo"] = {}
	e["caption"] = ""
	if s.has("face"):
		e["photo"] = {"face": Portraits.stock(s["face"])}
		if action == "police":
			e["place_caption"] = "The captain in charge declined to smile."
	elif action == "police":
		var who: Person = Dialogue._person(r["people"][0])
		e["photo"] = {"face": Portraits.of(who, true)}
		e["caption"] = who.full_name()
		e["place_caption"] = "%s, in a picture supplied by the police." % who.full_name()
	elif action in ["kill", "assault"] and Portraits.is_painted(victim):
		e["photo"] = {"face": Portraits.of(victim)}
		e["caption"] = victim.full_name()
	if b != null:
		e["place"] = {"block_id": bid, "slot": slot}
		e["place_caption"] = "%s, %s, photographed this week." % [words["Shop"], words["where"]]
	return e


## The shop an extortion story is about: one that said no, if any did.
static func _telling_shop(targets: Array) -> Dictionary:
	for t in targets:
		if t["outcome"] in ["hostile", "resisted"]:
			return t
	for t in targets:
		if t["outcome"] == "paid":
			return t
	return {}


## Everything a story's blanks can be filled with.
static func _words(b: Business, block_id: String, victim: Person, gang: GangData, people: Array) -> Dictionary:
	var w := {"boss": GameState.get_player().boss_name.get_slice(" ", 1)}
	var hood := GameState.population.district_of(block_id)
	w["where"] = PopulationDefs.district_name(hood) if hood != "" else "the harbor district"
	if b != null:
		## "Rafferty's Bar", but "the Kelly Tenement" and "the Church".
		var plain := b.is_residence() or b.display_name == BusinessDefs.display_name(b.econ_type)
		w["shop"] = ("the " if plain else "") + b.display_name
		w["trade"] = DetailPane.kind_name(b)
		w["role"] = ("landlord of " if b.is_residence() else "owner of ") + w["shop"]
		var heir := GameState.population.owner_of(b.business_id)
		w["heir"] = heir.full_name() if heir != null and heir != victim else "a stranger"
	if victim != null:
		w["victim"] = victim.full_name()
		w["surname"] = victim.last_name
		w["age"] = str(victim.age)
		var she := victim.gender == "F"
		w["he"] = "she" if she else "he"
		w["him"] = "her" if she else "him"
		w["his"] = "her" if she else "his"
	if gang != null:
		var many := gang.display_name.ends_with("s")
		w["gang"] = "the " + gang.display_name.trim_prefix("The ")
		w["are"] = "are" if many else "is"
		w["have"] = "have" if many else "has"
	if not people.is_empty():
		var names := people.map(func(id): return Dialogue._person(id).full_name())
		w["men"] = names[0] if names.size() == 1 else "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]
		w["n"] = ["one", "two", "three", "four", "five", "six"][names.size() - 1] if names.size() <= 6 else str(names.size())
	for k in w.keys():
		w[k.substr(0, 1).to_upper() + k.substr(1)] = w[k].substr(0, 1).to_upper() + w[k].substr(1)
		w[k.to_upper()] = w[k].to_upper()
	return w


static func _fill(text: String, words: Dictionary) -> String:
	return text.format(words)


# ---------------------------------------------------------------- made-up news

static func _invented(s: Dictionary) -> Dictionary:
	var e := {"key": "made-up", "worth": 0, "head": s["head"], "deck": s.get("deck", ""), "body": s["body"], "photo": {}, "caption": ""}
	if s.has("face"):
		e["photo"] = {"face": Portraits.stock(s["face"])}
	if s.has("photo"):
		e["place"] = _view_of(s["photo"])
		e["place_caption"] = {"docks": "The harbor piers this week.", "factory": "The works in the harbor district.", "church": "The church, seen from the avenue.",
			"park": "The park, as our photographer found it.", "bar": "One of the city's better known bars."}.get(s["photo"], "The scene in the city this week.")
	return e


## Somewhere in the city that suits a made-up story.
static func _view_of(what: String) -> Dictionary:
	var types: Array = {"docks": [Business.EconType.DOCK_SHED, Business.EconType.WAREHOUSE], "factory": [Business.EconType.FACTORY],
		"church": [Business.EconType.CHURCH], "bar": [Business.EconType.BAR], "uptown": [Business.EconType.FINANCIAL_SERVICES],
		"street": [Business.EconType.RESTAURANT]}.get(what, [])
	var blocks: Array = GameState.grid.blocks.values()
	if what == "park":
		for block: Block in blocks:
			if block.shape == Block.Shape.PARK:
				return {"block_id": block.block_id, "slot": -1}
	for type in types:                 ## the best match first
		for block: Block in blocks:
			for i in block.businesses.size():
				if block.businesses[i].econ_type == type and block.businesses[i].status != Business.Status.DESTROYED:
					return {"block_id": block.block_id, "slot": i}
	return {"block_id": GameState.grid.blocks.keys()[0], "slot": -1}


## `count` items of a pool for this week, out-of-season ones skipped.
static func _made_up(pool: Array, what: String, week: int, count: int) -> Array:
	var now := season(week)
	return _turn_of(pool, what, week, count, func(s): return s.get("season", now) == now)


## The next `count` of a pool. Each city has its own order and works through
## it, so nothing comes back until the pool has been round (or, now and then,
## when the season changes what's in it).
static func _turn_of(pool: Array, what: String, week: int, count: int, fits := Callable()) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.population.seed_value, what])
	var order := pool.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: Variant = order[i]
		order[i] = order[j]
		order[j] = keep
	var stride := {"filler": SMALL_STORIES, "squib": 6, "advert": 2}.get(what, 1) as int
	if fits.is_valid():
		order = order.filter(fits)
	return range(mini(count, order.size())).map(func(k): return order[(week * stride + k) % order.size()])


## Two made-up adverts and one for a real shop: one of your fronts if you have any.
static func _adverts(week: int) -> Array:
	var ours: Array = []
	var others: Array = []
	for block: Block in GameState.grid.blocks.values():
		for b in block.businesses:
			if b.is_residence() or b.status == Business.Status.DESTROYED or b.econ_type == Business.EconType.OFFICE or BusinessNames.ad(b) == "":
				continue
			(ours if b.is_front() and b.owner_gang_id == GameState.player_gang_id else others).append(b)
	var shops := ours if not ours.is_empty() else others
	var out := _turn_of(NewsDefs.ADVERTS, "advert", week, 2)
	if not shops.is_empty():
		var b: Business = shops[posmod(hash([week, GameState.population.seed_value]), shops.size())]
		out.push_front([b.display_name.to_upper(), BusinessNames.ad(b)])
	return out
