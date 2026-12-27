extends RefCounted
class_name Dialogue
## Finds the right words. Three questions, all answered with lines for the
## SpeakerPane (or anything else that wants to show or voice them):
##   greeting(person, business)   someone was picked
##   accepted(order)              an order was taken on
##   scene(result)                how an order turned out: the man sent, then
##                                the people it was done to
## A line is a Dictionary: {key, text, mood, name, detail, face, person_id,
## block_id, slot}. key names the words (greet/owner/afraid/0), for voices.
##
## Reads the game, never changes it, and never touches GameState.rng, so what
## people say can't alter what happens. The words are in LineDefs.

const BOLD_TRAITS := ["Hot-headed", "Brawler", "Proud", "Tough"]
const LOYAL_TRAITS := ["Loyal", "Devout", "Hard-working"]
const FELT := 0.15               ## fear or liking below this doesn't show
const EXTORT_VOICES := 3         ## owners heard after one extort order

static var _used := {}           ## pool key -> how many times it has been drawn from


# ---------------------------------------------------------------- the three questions

## What someone says when picked; {} if there's nobody to say it. Picking an
## owner through their building or by name gives the same line all week.
static func greeting(p: Person, b: Business = null) -> Dictionary:
	if p == null or p.deceased:
		return {}
	if b == null:
		b = business_of(p)
	var role := role_of(p, b)
	var mood := mood_of(p, b)
	var pool := _pool(LineDefs.GREET, ["greet", role, mood])
	if role == "owner" and mood == "neutral":
		var type: String = Business.EconType.keys()[b.econ_type]
		pool = _pool(LineDefs.BUSINESS, ["business", type])
	var n: int = -1 if role in ["captain", "gangster"] else hash([p.id, GameState.current_turn])
	return _line(pool, p, b, n)


static func boss_greeting() -> Dictionary:
	return _boss_line(_pool(LineDefs.GREET, ["greet", "boss", "neutral"]))


## The man an order went to takes it on. Money moves are the boss's own.
static func accepted(order: Dictionary) -> Dictionary:
	var action: String = order.get("action", order.get("type", ""))
	var pool := _pool(LineDefs.ACCEPT, ["accept", action])
	if TurnManager.is_money_order(order):
		return _boss_line(pool)
	var b := _business(order.get("block_id", ""), order.get("slot", -1))
	var target := speaker_for(b)
	## Now and then a plain "On it" instead of the action's own words.
	if pool["lines"].is_empty() or _draw("accept", 3) == 2:
		pool = _pool(LineDefs.ACCEPT, ["accept", "any"])
	return _line(pool, _person(order.get("gangster_id", -1)), null, -1, target)


## Everything said about one entry of TurnManager.last_results, in order.
## [] for results nobody speaks about (rivals, income).
static func scene(result: Dictionary) -> Array:
	var where: Array = result.get("where", [])
	if where.is_empty():
		where = [result.get("block_id", ""), result.get("slot", -1)]
	var out := _said_about(result).filter(func(l): return not l.is_empty())
	for l in out:
		if l["block_id"] == "":
			l["block_id"] = where[0]
			l["slot"] = where[1]
		l["result"] = result           ## what it's about, for the map to act out
	return out


static func _said_about(result: Dictionary) -> Array:
	var action: String = result.get("action", "")
	if action == "police":
		return _police_scene(result)
	if action == "neglect":
		return _neglect_scene(result)
	if action in ["", "event"]:
		return []
	if result.get("gang_id", "") != GameState.player_gang_id:
		return _rival_scene(result) if result.get("rival_id", "") == GameState.player_gang_id else []
	var out: Array = []
	var outcome: String = result.get("outcome", "done")
	var doer := _outcome_pool(action, outcome, "doer")
	var b := _business(result.get("block_id", ""), result.get("slot", -1))
	var target := _person(result.get("victim_id", -1))
	if target == null:
		target = speaker_for(b)
	if ActionCatalog.is_money(action):
		out.append(_boss_line(doer, b))
	else:
		out.append(_line(doer, _person(result.get("person_id", -1)), b, -1, target))
	if action == "extort":
		out.append_array(_extort_voices(result.get("targets", [])))
	elif action in ["donate", "bribe"]:
		var option: String = result.get("option", "")
		var who := "police" if action == "bribe" else option
		if outcome == "done" and LineDefs.STOCK.has(who):
			out.append(_stock_line(who, _outcome_pool(action, outcome, option)))
	else:
		## The dead don't talk: whoever has the business now does.
		var victim := target
		if victim == null or victim.deceased:
			victim = speaker_for(b)
		var mood := mood_of(victim, b) if victim != null else "neutral"
		out.append(_line(_outcome_pool(action, outcome, "victim", mood), victim, b, -1, target))
	return out


# ---------------------------------------------------------------- who they are to you

## A LineDefs.GREET role. b: the business they're met in, if they own it.
static func role_of(p: Person, b: Business) -> String:
	var me := GameState.get_player()
	var g := CrewSystem.find_gangster(me, p.id)
	if g != null:
		return "captain" if g.is_captain else "gangster"
	if me.in_custody.has(p.id):
		return "jailed"
	for r in me.recruit_pool:
		if r["person_id"] == p.id:
			return "recruit"
	var job := p.occupation.to_lower()
	if "priest" in job or "curate" in job:
		return "priest"
	if "police" in job:
		return "police"
	if b != null and b.status != Business.Status.DESTROYED:
		if b.is_front():
			return "front" if b.owner_gang_id == me.gang_id else "rival"
		if b.status == Business.Status.PAYING and b.owner_gang_id == me.gang_id:
			return "paying"
		if b.status == Business.Status.RESISTING and b.resisting_against_gang_id == me.gang_id:
			return "holdout"
		if p.owned_business_ids.has(b.business_id):
			return "landlord" if b.is_residence() else "owner"
	return "child" if p.age < 16 else "citizen"


## How they feel about you: "afraid", "aggressive", "respectful" or "neutral".
## From how much their block fears and likes you, your name in the city, and
## whether they are the sort to stand up to it.
static func mood_of(p: Person, b: Business = null) -> String:
	var me := GameState.get_player()
	var role := role_of(p, b)
	var bold := p.attr("nerve") >= 7 or p.traits.any(func(t): return t in BOLD_TRAITS)
	match role:
		"captain", "gangster":
			if p.traits.has("Hot-headed") or p.traits.has("Brawler"):
				return "aggressive"
			return "respectful" if p.traits.any(func(t): return t in LOYAL_TRAITS) else "neutral"
		"holdout":
			return "aggressive" if bold or b.resistance > 0.35 else "afraid"
		"recruit", "jailed", "rival":
			return "neutral"
		"police":
			if me.bribe_tiers.get(p.home_block_id, 0) > 0:
				return "respectful"
			if me.heat >= ActionDefs.HEAT_LOW_THRESHOLD:
				return "aggressive"
	var block := _block_of(b) if b != null else null
	if block == null:
		block = GameState.grid.blocks.get(p.home_block_id)
	var fear := me.reputation * 0.5
	var liking := me.popularity * 0.5
	if block != null:
		fear += block.fear.get(me.gang_id, 0.0)
		liking += block.goodwill.get(me.gang_id, 0.0)
	if b != null and b.damaged_until >= GameState.current_turn:
		fear += 0.3
	if maxf(fear, liking) < FELT:
		return "neutral"
	if liking > fear:
		return "respectful"
	return "aggressive" if bold else "afraid"


## Who answers the door at a business: the owner, or a tenant where a home has
## no landlord in the city. null for nobody (a gang's office).
static func speaker_for(b: Business) -> Person:
	if b == null:
		return null
	if b.is_police():
		return GameState.population.police.captain_of(b.business_id)
	var owner := GameState.population.owner_of(b.business_id)
	if owner != null:
		return owner
	for id in GameState.population.residents_of(b.business_id):
		var p := _person(id)
		if p.is_adult() and not p.deceased:
			return p
	return null


## The business someone owns that's still theirs to speak for (the first of
## several), or null.
static func business_of(p: Person) -> Business:
	if not p.is_business_owner:
		return null
	for block: Block in GameState.grid.blocks.values():
		for b in block.businesses:
			if p.owned_business_ids.has(b.business_id):
				return b
	return null


# ---------------------------------------------------------------- outcomes

## One owner per way it went, the refusals first, so an order on ten shops
## doesn't take ten speeches.
static func _extort_voices(targets: Array) -> Array:
	var out: Array = []
	for outcome in ["hostile", "resisted", "guarded", "paid"]:
		for t in targets:
			if t["outcome"] != outcome:
				continue
			var b := _business(t["block_id"], t["slot"])
			var p := _person(t["person_id"]) if t["person_id"] >= 0 else speaker_for(b)
			if p == null or b == null:
				continue
			var mood := "neutral" if outcome == "guarded" else mood_of(p, b)
			out.append(_line(_outcome_pool("extort", outcome, "victim", mood), p, b))
			break
	return out.slice(0, EXTORT_VOICES)


## A rival's move against you: one of your men brings the news, and whoever it
## was done to has something to say.
static func _rival_scene(result: Dictionary) -> Array:
	var action: String = result["action"]
	var outcome: String = result.get("outcome", "")
	var b := _business(result.get("block_id", ""), result.get("slot", -1))
	var me := GameState.get_player()
	var man: Person = me.crews[0].captain.person() if me.has_crews() and me.crews[0].captain != null else null
	var out := [_line(_pool(LineDefs.RIVALS, ["rival", action, outcome, "messenger"]), man, null)]
	if man == null:
		out = [_boss_line(_pool(LineDefs.RIVALS, ["rival", action, outcome, "messenger"]))]
	out.append(_line(_pool(LineDefs.RIVALS, ["rival", action, outcome, "victim"]), speaker_for(b), b))
	var gang := GameState.get_gang(result["gang_id"])
	for l in out:
		if not l.is_empty():
			l["text"] = l["text"].replace("{rival}", gang.display_name if gang != null else "They")
	return out


static func _police_scene(result: Dictionary) -> Array:
	var kind: String = result.get("outcome", "")
	var out := [_stock_line("police", _pool(LineDefs.POLICE, ["police", kind, "police"]))]
	for id in result.get("people", []):
		var l := _line(_pool(LineDefs.POLICE, ["police", kind, "victim"]), _person(id), null)
		if not l.is_empty():
			out.append(l)
	return out


## Whoever minds the shop over a neglected racket sends word.
static func _neglect_scene(result: Dictionary) -> Array:
	var b := _business(result["block_id"], result["slot"])
	if b == null or b.racket_id == "":
		return []
	var pool := _pool(LineDefs.NEGLECT, ["neglect", b.racket_id, result["outcome"]])
	if pool["lines"].is_empty():
		return []
	var words := {}
	var rival := _nearest_rival(_block_of(b))
	if rival != null:
		words["gang"] = "the " + rival.display_name.trim_prefix("The ")
	var lines: Array = pool["lines"]
	var n := _draw(pool["key"], lines.size())
	while "{gang}" in lines[n] and rival == null:
		n = (n + 1) % lines.size()
	var said := {"key": pool["key"], "lines": lines.map(func(l): return l.format(words))}
	var who := speaker_for(b)
	if who == null:
		who = GameState.get_player().active_crew().captain.person()
	return [_line(said, who, b, n)]


## The rival gang with a place closest to this block, or null.
static func _nearest_rival(block: Block) -> GangData:
	var best: GangData = null
	var near := INF
	for other: Block in GameState.grid.blocks.values():
		var d := Vector2(other.grid_x - block.grid_x, other.grid_y - block.grid_y).length()
		if d >= near:
			continue
		for b in other.businesses:
			var gang: GangData = GameState.get_gang(b.owner_gang_id) if b.is_controlled_by(b.owner_gang_id) else null
			if gang != null and not gang.is_player and not gang.is_eliminated:
				best = gang
				near = d
				break
	return best


## Lines for one side of an outcome, from the action itself or
## from the ones it shares.
static func _outcome_pool(action: String, outcome: String, side: String, mood := "neutral") -> Dictionary:
	for a in [action, "money" if ActionCatalog.is_money(action) else "any"]:
		var pool := _pool(LineDefs.OUTCOMES, ["outcome", a, outcome, side, mood])
		if not pool["lines"].is_empty():
			return pool
	return {"key": "", "lines": []}


# ---------------------------------------------------------------- picking words

## Walk a LineDefs table down path (path[0] only names the table) to a list of
## lines: {key, lines}. A tone that isn't there falls back to neutral, then
## to the first one that is; anything else missing gives no lines.
static func _pool(table: Dictionary, path: Array) -> Dictionary:
	var at: Variant = table
	var key: String = path[0]
	for i in range(1, path.size()):
		if at is Array:
			break                     ## these lines don't change with the mood
		var step: String = path[i]
		if not at.has(step):
			if not LineDefs.MOODS.has(step):
				return {"key": "", "lines": []}
			step = "neutral" if at.has("neutral") else at.keys()[0]
		at = at[step]
		key += "/" + step
	return {"key": key, "lines": at if at is Array else []}


## Next number for a pool, so its lines come round in turn and never twice
## running.
static func _draw(key: String, size: int) -> int:
	_used[key] = _used.get(key, -1) + 1
	return _used[key] % size


## n: which variant (any number); -1 takes the next one round.
## about: who "he" is in the line.
static func _line(pool: Dictionary, p: Person, b: Business, n := -1, about: Person = null) -> Dictionary:
	if p == null:
		return {}
	var mine := CrewSystem.find_gangster(GameState.get_player(), p.id)
	var mood := mood_of(p, b)
	var detail := p.occupation
	if mine != null:
		detail = "Captain" if mine.is_captain else "Gangster"
		mood = "neutral"              ## his temper colours his words, but he's on your side
	elif GameState.get_player().in_custody.has(p.id):
		detail = "Under arrest"
	elif b != null and p.owned_business_ids.has(b.business_id):
		detail = b.display_name       ## the shop says what he does
	return _finish(pool, n, p.full_name(), detail, Portraits.of(p, mine != null or detail == "Under arrest"), mood, b, p.id, about)


static func _boss_line(pool: Dictionary, b: Business = null) -> Dictionary:
	return _finish(pool, -1, GameState.get_player().boss_name, "You", Deco.boss_face(), "neutral", b, -1)


static func _stock_line(who: String, pool: Dictionary) -> Dictionary:
	var spec: Array = LineDefs.STOCK[who]
	return _finish(pool, -1, spec[0], "", Portraits.stock(spec[1]), "neutral", null, -1)


static func _finish(pool: Dictionary, n: int, name: String, detail: String, face: Texture2D, mood: String, b: Business, id: int, about: Person = null) -> Dictionary:
	var lines: Array = pool["lines"]
	if lines.is_empty():
		return {}
	var i := posmod(n, lines.size()) if n != -1 else _draw(pool["key"], lines.size())
	var block := _block_of(b) if b != null else null
	var she := about != null and about.gender == "F"
	var text: String = lines[i].format({"boss": "Mr. " + GameState.get_player().boss_name.get_slice(" ", 1),
			"he": "she" if she else "he", "He": "She" if she else "He", "him": "her" if she else "him", "his": "her" if she else "his"})
	return {"key": "%s/%d" % [pool["key"], i], "text": text, "mood": mood, "name": name, "detail": detail, "face": face,
		"person_id": id, "block_id": block.block_id if block != null else "", "slot": block.businesses.find(b) if block != null else -1}


# ---------------------------------------------------------------- looking things up

static func _person(id: int) -> Person:
	return GameState.population.get_person(id) if id >= 0 else null


static func _business(block_id: String, slot: int) -> Business:
	var block: Block = GameState.grid.blocks.get(block_id)
	return block.businesses[slot] if block != null and slot >= 0 and slot < block.businesses.size() else null


static func _block_of(b: Business) -> Block:
	for block: Block in GameState.grid.blocks.values():
		if block.businesses.has(b):
			return block
	return null
