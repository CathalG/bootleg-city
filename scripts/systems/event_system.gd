extends RefCounted
class_name EventSystem
## Brings people to you with something to decide (EventDefs). Lives on
## GameState.events, one per game.
##   new_week(results)      after a week resolves: pays out jobs taken on, sees
##                          what earlier choices led to, and draws new events
##   next("week")           the next one waiting for that moment, {} when none
##   options(e)             its options with prices, and why one can't be picked
##   choose(e, option_id)   settle it; returns what came of it, in words
##
## An event waiting for an answer is a Dictionary of plain values: {id, key, when,
## at (hours since Monday 00:00, for the week's clock), title, text, name, detail, person_id, face, gang_id, other_id, block_id, slot
## (the speaker's place), mark_block, mark_slot, mark_id (who it's about), shops
## [[block_id, slot]], nums, words}.
##
## It rolls its own dice, so events don't change how the rest of a seeded city
## turns out.

const TROUBLE := ["assault", "trash", "torch", "kill", "raid", "attack"]   ## what a neighbour might have seen

static var muted := false          ## for tests of other things: nobody comes

var inbox: Array = []              ## waiting to be answered
var _later: Array = []             ## {id, turn, base}: what earlier choices led to
var _jobs := {}                    ## order tag -> {won, word, missed, base}
var _last := {}                    ## event id -> turn it last came
var _next_job := 1
var _rng := RandomNumberGenerator.new()


func _init(world_seed: int = 0) -> void:
	_rng.seed = hash([world_seed, "events"])


# ---------------------------------------------------------------- the week turns

func new_week(results: Array) -> void:
	inbox.clear()
	var me := GameState.get_player()
	if me.is_eliminated or muted:
		_later.clear()
		_jobs.clear()
		return
	_settle_jobs(results)
	_check_truces(results)
	for l in _later.duplicate():
		if l["turn"] <= GameState.current_turn:
			_later.erase(l)
			raise(l["id"], l["base"])
	if GameState.current_turn < EventDefs.FIRST_WEEK:
		return
	if me.heat_slow_weeks <= 0 and _rested("payoff"):
		raise("payoff")
	if not inbox.any(func(e): return e["key"]) and _rng.randf() < EventDefs.KEY_CHANCE:
		_draw(true)
	for chance in EventDefs.SMALL_CHANCES:
		if _rng.randf() >= chance:
			break
		_draw(false)


## Put an event in the inbox, if there is anyone to bring it. base: people and
## places already settled (a follow-up is about the same ones).
func raise(id: String, base: Dictionary = {}) -> bool:
	var def: Dictionary = EventDefs.EVENTS[id]
	var e := {"id": id, "key": def.get("key", false), "person_id": -1, "gang_id": "", "other_id": "", "block_id": "", "slot": -1,
		"mark_block": "", "mark_slot": -1, "mark_id": -1, "shops": [], "nums": {}, "name": "", "detail": "", "face": ""}
	e.merge(base.duplicate(true), true)
	e["id"] = id
	e["key"] = def.get("key", false)
	e["when"] = def.get("when", EventDefs.KEY_WHEN if e["key"] else EventDefs.SMALL_WHEN)
	e["at"] = _hour(def.get("hours", "day"))
	if not _cast(def["cast"], e):
		return false
	for effect in def.get("before", []):
		_apply(effect, e)
	e["words"] = _words(e)
	e["title"] = str(def["title"]).format(e["words"])
	e["text"] = str(def["text"][_rng.randi_range(0, def["text"].size() - 1)]).format(e["words"])
	_last[id] = GameState.current_turn
	inbox.append(e)
	return true


func next(when: String) -> Dictionary:
	var first := {}
	for e in inbox:
		if e["when"] == when and (first.is_empty() or e["at"] < first["at"]):
			first = e
	return first


## The events that belong in the week as it plays out, as entries for
## TurnManager.last_results.
func week_entries() -> Array:
	return inbox.filter(func(e): return e["when"] == "week").map(func(e):
		return {"gang_id": GameState.player_gang_id, "action": "event", "outcome": e["id"], "text": "", "ok": true,
			"block_id": e["block_id"], "slot": e["slot"], "at": e["at"], "event": e})


func _hour(hours: String) -> float:
	var span: Array = EventDefs.HOURS[hours]
	var day := 6 if hours == "late" else _rng.randi_range(0, 5)
	return day * 24.0 + _rng.randi_range(span[0], span[1] - 1)


## Pick one that fits by weight, trying others if nobody can bring it.
func _draw(key: bool) -> void:
	var pool := {}
	for id in EventDefs.EVENTS:
		var def: Dictionary = EventDefs.EVENTS[id]
		if def.get("key", false) == key and def["weight"] > 0 and GameState.current_turn >= def.get("from", 0) and _rested(id):
			pool[id] = def["weight"]
	while not pool.is_empty():
		var total := 0
		for id in pool:
			total += pool[id]
		var roll := _rng.randi_range(1, total)
		for id in pool:
			roll -= pool[id]
			if roll <= 0:
				if raise(id):
					return
				pool.erase(id)
				break


func _rested(id: String) -> bool:
	return GameState.current_turn - _last.get(id, -1000) >= EventDefs.EVENTS[id].get("rest", EventDefs.REST)


## Jobs taken on through an event: did they come off?
func _settle_jobs(results: Array) -> void:
	var went := {}
	for r in results:
		if r.get("job", "") != "":
			went[r["job"]] = r["ok"]
	for tag in _jobs:
		var job: Dictionary = _jobs[tag]
		if went.get(tag, false):
			for effect in job["won"]:
				_apply(effect, job["base"])
			if job["word"] != "":
				raise(job["word"], job["base"])
		elif job["missed"] != "":        ## it failed, or was taken out of the plan
			raise(job["missed"], job["base"])
	_jobs.clear()


## Going after a gang you have a truce with ends it.
func _check_truces(results: Array) -> void:
	for r in results:
		if r.get("gang_id", "") != GameState.player_gang_id:
			continue
		var hit: Array = r.get("targets", []).map(func(t): return t.get("rival_id", ""))
		hit.append(r.get("rival_id", ""))
		for id in hit:
			var gang := GameState.get_gang(id) if id != "" else null
			## The week that just played out was the turn before this one.
			if gang != null and not gang.is_player and gang.truce_until >= GameState.current_turn - 1 and gang.truce_until >= 0 and r.get("action", "") != "scout":
				gang.truce_until = -1
				_later.append({"id": "broken_word", "turn": GameState.current_turn, "base": {"gang_id": id}})


# ---------------------------------------------------------------- choosing

func waiting(e: Dictionary) -> bool:
	return inbox.any(func(x): return is_same(x, e))


## [{id, label, hint, problem}]: problem says why it can't be picked ("" when it can).
func options(e: Dictionary) -> Array:
	var out: Array = []
	for o in EventDefs.EVENTS[e["id"]]["options"]:
		var cost := _cost(o, e)
		var bits: Array = []
		if cost > 0:
			bits.append(HudStyle.money(cost))
		var men: int = o.get("men", 1 if o.has("order") else 0)
		if men > 0:
			bits.append("%d action%s" % [men, "" if men == 1 else "s"])
		if o.has("order"):
			bits.append("%s, by night" % ActionCatalog.action_name(o["order"]))
		if o.has("odds") and o["id"] != "ignore":
			bits.append("%s chance" % ("Good" if o["odds"] >= 0.65 else ("Even" if o["odds"] >= 0.45 else "Poor")))
		if o.has("hint"):
			bits.append(str(o["hint"]).format(e["words"]))
		out.append({"id": o["id"], "label": str(o["label"]).format(e["words"]), "hint": ". ".join(bits), "problem": _problem(o, e, cost, men)})
	return out


func _problem(o: Dictionary, e: Dictionary, cost: int, men: int) -> String:
	if cost > free_cash():
		return "You don't have %s to spare." % HudStyle.money(cost)
	if men > 0 and _idle_crew(men) == null:
		return "Nobody has an action left this week."
	if o.has("order"):
		return _order_problem(o["order"], e)
	return ""


static func _order_problem(action: String, e: Dictionary) -> String:
	var me := GameState.get_player()
	return ActionSystem.business_problem(action, GameState.grid.blocks.get(e["mark_block"]), e["mark_slot"], me)


## Settle an event. Returns {say, order}: what came of it, and the order it put
## in the plan ({} for none). {} when the option can't be picked.
func choose(e: Dictionary, option_id: String) -> Dictionary:
	var o := {}
	for each in EventDefs.EVENTS[e["id"]]["options"]:
		if each["id"] == option_id:
			o = each
	var men: int = o.get("men", 1 if o.has("order") else 0)
	if o.is_empty() or not waiting(e) or _problem(o, e, _cost(o, e), men) != "":
		return {}
	var me := GameState.get_player()
	var order := {}
	if o.has("order"):
		order = _give_order(o, e)
		if order.is_empty():
			return {}
	elif men > 0:
		CrewSystem.spend(_idle_crew(men), men)
	inbox = inbox.filter(func(x): return not is_same(x, e))
	me.cash -= _cost(o, e)
	var way := o
	if o.has("odds") and _rng.randf() >= o["odds"]:
		way = o["bad"]
		if way.get("refund", false):
			me.cash += _cost(o, e)
	for effect in way.get("do", []):
		_apply(effect, e)
	var then: Array = way.get("then", [])
	if not then.is_empty() and _rng.randf() < then[2]:
		_later.append({"id": then[0], "turn": GameState.current_turn + then[1], "base": {"gang_id": e["gang_id"]}})
	for r in TurnManager.last_results:      ## for the notes on the week
		if r.get("action", "") == "event" and is_same(r["event"], e):
			r["text"] = "%s: %s" % [e["name"], str(o["label"]).format(e["words"]).to_lower()]
			r["ok"] = way == o
	return {"say": str(way.get("say", "")).format(e["words"]), "order": order}


## A real order, played out with the rest of the week.
func _give_order(o: Dictionary, e: Dictionary) -> Dictionary:
	var block: Block = GameState.grid.blocks[e["mark_block"]]
	var tag := "job_%d" % _next_job
	var order := {"type": "act", "action": o["order"], "block_id": block.block_id, "slot": e["mark_slot"], "mode": "quiet",
		"label": block.businesses[e["mark_slot"]].display_name, "crew_id": _idle_crew(1).crew_id, "job": tag}
	if not TurnManager.queue_order(order):
		return {}
	_next_job += 1
	var base := e.duplicate(true)
	for k in ["id", "key", "when", "at", "title", "text", "words"]:
		base.erase(k)
	_jobs[tag] = {"won": o.get("won", []), "word": o.get("word", ""), "missed": o.get("missed", "let_down" if o.get("word", "") == "thanks" else ""), "base": base}
	return order


static func _cost(o: Dictionary, e: Dictionary) -> int:
	var c: Variant = o.get("cost", 0)
	return e["nums"].get(c, 0) if c is String else c


## Cash not already spoken for by this week's plan.
static func free_cash() -> int:
	var me := GameState.get_player()
	return me.cash - ActionSystem.pending_cash(TurnManager.pending_orders, me)


static func _idle_crew(n: int) -> Crew:
	var me := GameState.get_player()
	var first := me.active_crew()
	if first != null and first.actions_left >= n:
		return first
	for c in me.crews:
		if c.actions_left >= n:
			return c
	return null


# ---------------------------------------------------------------- effects

func _apply(effect: Array, e: Dictionary) -> void:
	var me := GameState.get_player()
	var n: Variant = effect[1] if effect.size() > 1 else 0
	if n is String and e["nums"].has(n):
		n = e["nums"][n]
	var b := Dialogue._business(e["block_id"], e["slot"])
	var block: Block = GameState.grid.blocks.get(e["block_id"])
	match effect[0]:
		"cash":
			me.cash += n
		"heat":
			HeatSystem.add_heat(me, n)
		"fear":                       ## your name: GangData.reputation
			me.reputation = clampf(me.reputation + n, 0.0, 1.0)
		"liked":
			me.popularity = clampf(me.popularity + n, 0.0, 1.0)
		"goodwill", "block_fear":     ## on the speaker's block
			if block != null:
				var feel: Dictionary = block.goodwill if effect[0] == "goodwill" else block.fear
				feel[me.gang_id] = clampf(feel.get(me.gang_id, 0.0) + n, 0.0, 1.0)
		"resist":
			_sway(b, n)
		"mark_resist":
			_sway(Dialogue._business(e["mark_block"], e["mark_slot"]), n)
		"pays":
			if b != null:
				_hand_over(b, me.gang_id)
		"buy_shops":
			for s in e["shops"]:
				_hand_over(Dialogue._business(s[0], s[1]), me.gang_id)
		"wreck":                      ## windows in: half takings for a while
			if b != null:
				b.damaged_until = maxi(b.damaged_until, GameState.current_turn + ActionCatalog.TRASH_WEEKS - 1)
		"weapon":
			var crew := me.active_crew()
			if crew != null:
				crew.weapons[n] = crew.weapons.get(n, 0) + 1
				CrewSystem.sync(me)
		"recruit":
			_take_on(e["person_id"])
		"wage":
			var g := CrewSystem.find_gangster(me, e["person_id"])
			if g != null:
				g.wage += n
		"quit":
			CrewSystem.dismiss(me, e["person_id"])
		"truce", "other_truce":
			var gang := GameState.get_gang(e["gang_id" if effect[0] == "truce" else "other_id"])
			if gang != null:
				gang.truce_until = maxi(gang.truce_until, GameState.current_turn + n - 1)
		"payoff":                     ## the price is already paid as the option's cost
			me.cash += e["offer"]["cost"]
			HeatSystem.pay_off(me, e["offer"])
		_:
			push_error("No such event effect: %s" % effect[0])


static func _sway(b: Business, n: float) -> void:
	if b == null or b.is_front() or b.status == Business.Status.DESTROYED:
		return
	b.resistance = clampf(b.resistance + n, 0.0, 1.0)
	ActionSystem.give_in_if_broken(b)


static func _hand_over(b: Business, gang_id: String) -> void:
	if b == null or b.is_front() or b.status == Business.Status.DESTROYED:
		return
	b.status = Business.Status.PAYING
	b.owner_gang_id = gang_id
	b.resisting_against_gang_id = ""
	b.backed_by_gang_id = ""


## Into the smallest crew, with no signing money.
static func _take_on(person_id: int) -> void:
	var me := GameState.get_player()
	var p := GameState.population.get_person(person_id)
	if p == null or me.crews.is_empty() or CrewSystem.find_gangster(me, person_id) != null:
		return
	var crew: Crew = me.crews[0]
	for c in me.crews:
		if c.headcount() < crew.headcount():
			crew = c
	crew.members.append(Gangster.from_person(p, GameState.current_turn))
	crew.actions_left += CrewDefs.ACTIONS_PER_HEAD
	me.recruit_pool = me.recruit_pool.filter(func(r): return r["person_id"] != person_id)
	CrewSystem.sync(me)


# ---------------------------------------------------------------- casting

## Find who brings this one and who it's about. false: nobody can.
func _cast(kind: String, e: Dictionary) -> bool:
	var me := GameState.get_player()
	match kind:
		"":                           ## follow-ups keep the people they had
			return true
		"loudmouth":
			var payer := _any_shop(_shops(func(b): return b.status == Business.Status.PAYING and b.owner_gang_id == me.gang_id))
			if payer.is_empty() or not _mark(e, payer[0], func(b): return b.status in [Business.Status.NEUTRAL, Business.Status.RESISTING] and not b.is_residence(), "assault"):
				return false
			_at(e, payer)
			e["nums"] = {"price": _round(_shop(payer).gross_income * 0.6, 60)}
		"tenant":
			for home in _shuffled(_near(func(b): return b.is_residence())):
				var b := _shop(home)
				var landlord := GameState.population.owner_of(b.business_id)
				if landlord == null or ActionSystem.business_problem("intimidate", home[0], home[1], me) != "":
					continue
				var ids: Array = GameState.population.residents_of(b.business_id).filter(func(id): return _free(id) and id != landlord.id)
				if ids.is_empty():
					continue
				_at(e, home)
				_speaker(e, _any(ids))
				e.merge({"mark_block": home[0].block_id, "mark_slot": home[1], "mark_id": landlord.id}, true)
				e["nums"] = {"price": 60 + 10 * _rng.randi_range(0, 4)}
				return true
			return false
		"payer":
			var payer := _any_shop(_shops(func(b): return b.status == Business.Status.PAYING and b.owner_gang_id == me.gang_id))
			if payer.is_empty():
				return false
			_at(e, payer)
			var weekly := _shop(payer).base_protection_revenue
			e["nums"] = {"price": _round(weekly * 0.8, 30), "gain": _round(weekly * 1.5, 40)}
		"debtor":
			var shop := _any_shop(_near(func(b): return b.status == Business.Status.NEUTRAL and not b.is_residence()))
			if shop.is_empty():
				return false
			_at(e, shop)
			e["nums"] = {"price": _round(_shop(shop).base_protection_revenue * 6.0, 200)}
		"hopeful":
			var id := _candidate(4.5)
			if id < 0:
				return false
			_speaker(e, id)
		"street", "striker":
			var id := _candidate(0.0, "worker" if kind == "striker" else "")
			if id < 0:
				return false
			_speaker(e, id)
			var worth := 250 + 50 * _rng.randi_range(0, 4)
			e["nums"] = {"price": 70 if e["id"] == "iron" else worth, "gain": _round(worth * 1.9, 100) if e["id"] == "boat" else worth}
		"witness":
			## Somebody living where last week's trouble was.
			var where := {}
			for r in TurnManager.last_results:
				if r.get("gang_id", "") == me.gang_id and r.get("action", "") in TROUBLE and r["block_id"] != "":
					where[r["block_id"]] = true
			var ids: Array = []
			for bid in where:
				ids.append_array(GameState.population.people_living_in_block(bid).map(func(p): return p.id if p is Person else p).filter(_free))
			if ids.is_empty():
				return false
			_speaker(e, _any(ids))
			e["nums"] = {"price": 100 + 10 * _rng.randi_range(0, 8)}
		"own_man":
			var gang := _rival(false)
			var men: Array = []
			for c in me.crews:
				men.append_array(c.members)
			if gang == null or men.size() < 2:
				return false
			e["gang_id"] = gang.gang_id
			_speaker(e, _any(men).person_id)
			e["nums"] = {"price": 100}
		"priest":
			e.merge({"name": "Father Tierney", "detail": "Parish priest", "face": _face("priest")}, true)
			e["nums"] = {"price": 200}
		"reporter":
			e.merge({"name": "Vera Lindqvist", "detail": "The Harbor Beacon", "face": _face("woman")}, true)
			e["nums"] = {"price": 150}
		"payoff":
			var offer := HeatSystem.payoff_offer(me)
			if offer.is_empty():
				return false
			e["offer"] = offer
			e["nums"] = {"price": offer["cost"]}
			var high := HeatSystem.stage(me.heat) >= 2
			e.merge({"name": "Lieutenant Straub" if high else "Sergeant Coughlin", "detail": "City police", "face": _face("police")}, true)
		"rival", "seller", "contract", "reprisal":
			return _cast_rival(kind, e)
		_:
			push_error("No such cast: %s" % kind)
			return false
	return true


func _cast_rival(kind: String, e: Dictionary) -> bool:
	var me := GameState.get_player()
	var gang := GameState.get_gang(e["gang_id"]) if e["gang_id"] != "" else _rival(true)
	if gang == null or gang.is_eliminated:
		return false
	e["gang_id"] = gang.gang_id
	var boss: Array = EventDefs.BOSSES.get(gang.gang_id, [gang.boss_name, "gangster-1-light.png"])
	e.merge({"name": boss[0], "detail": gang.display_name, "face": Portraits.KINDS + boss[1]}, true)
	var size := income_size()
	match kind:
		"rival":
			e["nums"] = {"price": _round(150 + size * 0.5, 150), "gain": _round(100 + size * 0.3, 100)}
		"seller":
			var his := _near(func(b): return b.status == Business.Status.PAYING and b.owner_gang_id == gang.gang_id)
			if his.size() < 2:
				return false
			his = _shuffled(his).slice(0, 4)
			var worth := 0
			for s in his:
				worth += _shop(s).base_protection_revenue
			e["shops"] = his.map(func(s): return [s[0].block_id, s[1]])
			e["nums"] = {"price": _round(worth * 6.0, 200), "less": _round(worth * 3.0, 100), "count": his.size()}
		"contract":
			var others: Array = GameState.gangs.values().filter(func(g): return not g.is_player and not g.is_eliminated and g != gang and g.truce_until < GameState.current_turn)
			for other in _shuffled(others):
				if _mark(e, null, func(b): return b.status == Business.Status.PAYING and b.owner_gang_id == other.gang_id and not b.is_residence(), "assault"):
					e["other_id"] = other.gang_id
					e["nums"] = {"gain": _round(200 + size * 0.4, 250)}
					return true
			return false
		"reprisal":
			var hit := _any_shop(_shops(func(b): return b.is_controlled_by(me.gang_id) and b.econ_type != Business.EconType.OFFICE and not b.is_residence()))
			if hit.is_empty():
				return false
			e["block_id"] = hit[0].block_id
			e["slot"] = hit[1]
			if e["id"] == "reprisal":
				_mark(e, null, func(b): return b.status == Business.Status.PAYING and b.owner_gang_id == gang.gang_id and not b.is_residence(), "trash")
			e["nums"] = {"price": _round(200 + size * 0.5, 200)}
	return true


## Roughly what a week is worth to you, so prices keep up as you grow.
static func income_size() -> int:
	var flow := TurnManager.income_breakdown(GameState.player_gang_id)
	return flow["legal"] + flow["illegal"]


## A rival still standing; fresh: one you have no truce with.
func _rival(fresh: bool) -> GangData:
	return _any(GameState.gangs.values().filter(func(g): return not g.is_player and not g.is_eliminated and (not fresh or g.truce_until < GameState.current_turn)))


## Pick who the trouble is about: a place `fits` that `action` can be ordered on,
## on the given block if there is one, then nearest to where you are.
func _mark(e: Dictionary, near: Block, fits: Callable, action: String) -> bool:
	var me := GameState.get_player()
	var found := _shuffled(_shops(func(b): return fits.call(b)).filter(func(s): return ActionSystem.business_problem(action, s[0], s[1], me) == ""))
	if found.is_empty():
		return false
	var from: Block = near
	if from == null:
		var hq := Goals.headquarters()
		from = hq[0] if not hq.is_empty() else found[0][0]
	var best: Array = found[0]
	for s in found:
		if _steps(s[0], from) < _steps(best[0], from):
			best = s
	if near != null and _steps(best[0], near) > 1:
		return false
	e["mark_block"] = best[0].block_id
	e["mark_slot"] = best[1]
	e["mark_id"] = GameState.population.owner_of(_shop(best).business_id).id
	return true


static func _steps(a: Block, b: Block) -> int:
	return absi(a.grid_x - b.grid_x) + absi(a.grid_y - b.grid_y)


## Every standing place with a living owner that `fits`: [[Block, slot]].
static func _shops(fits: Callable) -> Array:
	var out: Array = []
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			var b := block.businesses[i]
			if b.status == Business.Status.DESTROYED or not fits.call(b):
				continue
			var owner := GameState.population.owner_of(b.business_id)
			if owner != null and not owner.deceased:
				out.append([block, i])
	return out


## The same, on your blocks and the ones beside them.
static func _near(fits: Callable) -> Array:
	var me := GameState.get_player()
	var close := {}
	for block: Block in GameState.grid.blocks.values():
		if block.has_any_presence_of(me.gang_id):
			close[block.block_id] = true
			for adj: Block in GameState.grid.get_adjacent_blocks(block.grid_x, block.grid_y):
				close[adj.block_id] = true
	return _shops(fits).filter(func(s): return close.has(s[0].block_id))


static func _shop(s: Array) -> Business:
	return s[0].businesses[s[1]]


## A grown citizen near your turf who works for nobody in this line.
## worker: someone with a hired job.
func _candidate(quality: float, sort := "") -> int:
	var pop := GameState.population
	var ids := CrewSystem._candidates(GameState.get_player()).filter(func(id):
		var p := pop.get_person(id)
		return _free(id) and p.gender == "M" and Gangster.quality_of(p) >= quality and (sort == "" or (p.is_working() and Portraits._manual(p))))
	return _any(ids) if not ids.is_empty() else -1


## Alive, grown, and not in the outfit or a cell.
static func _free(id: int) -> bool:
	var me := GameState.get_player()
	var p := GameState.population.get_person(id)
	return p != null and p.is_adult() and not p.deceased and CrewSystem.find_gangster(me, id) == null and not me.in_custody.has(id)


## Put the owner of a place in front of you.
func _at(e: Dictionary, s: Array) -> void:
	e["block_id"] = s[0].block_id
	e["slot"] = s[1]
	_speaker(e, GameState.population.owner_of(_shop(s).business_id).id)


func _speaker(e: Dictionary, id: int) -> void:
	var p := GameState.population.get_person(id)
	var mine := CrewSystem.find_gangster(GameState.get_player(), id) != null
	var b := Dialogue._business(e["block_id"], e["slot"])
	e["person_id"] = id
	e["name"] = p.full_name()
	e["detail"] = "One of yours" if mine else (b.display_name if b != null and p.owned_business_ids.has(b.business_id) else p.occupation)
	if e["block_id"] == "":
		e["block_id"] = p.home_block_id


static func _face(kind: String) -> String:
	var skins: Dictionary = Portraits._index(Portraits.KINDS).get(kind, {})
	return skins.values()[0][0] if not skins.is_empty() else ""


## The picture to show with it.
static func portrait(e: Dictionary) -> Texture2D:
	if e["person_id"] >= 0:
		return Portraits.of(GameState.population.get_person(e["person_id"]), CrewSystem.find_gangster(GameState.get_player(), e["person_id"]) != null)
	return load(e["face"]) if e["face"] != "" and ResourceLoader.exists(e["face"]) else null


static func _words(e: Dictionary) -> Dictionary:
	var me := GameState.get_player()
	var w := {"who": e["name"], "boss": "Mr. " + me.boss_name.get_slice(" ", 1), "rival": e["name"], "count": e["nums"].get("count", 0)}
	var b := Dialogue._business(e["block_id"], e["slot"])
	var m := Dialogue._business(e["mark_block"], e["mark_slot"])
	w["shop"] = b.display_name if b != null else "the place"
	w["markshop"] = m.display_name if m != null else "one of his places"
	var mark := GameState.population.get_person(e["mark_id"]) if e["mark_id"] >= 0 else null
	w["mark"] = mark.full_name() if mark != null else "him"
	for k in ["gang", "other"]:
		var gang := GameState.get_gang(e[k + "_id"]) if e[k + "_id"] != "" else null
		w[k] = gang.display_name if gang != null else "them"
	for k in ["price", "gain", "less"]:
		w[k] = HudStyle.money(e["nums"].get(k, 0))
	w["weeks"] = e["offer"]["weeks"] if e.has("offer") else 0
	return w


# ---------------------------------------------------------------- dice

func _any(list: Array) -> Variant:
	if list.is_empty():
		return null
	return list[_rng.randi_range(0, list.size() - 1)]


func _any_shop(list: Array) -> Array:
	return _any(list) if not list.is_empty() else []


func _shuffled(list: Array) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var keep: Variant = out[i]
		out[i] = out[j]
		out[j] = keep
	return out


static func _round(n: float, least: int) -> int:
	return maxi(least, int(round(n / 10.0)) * 10)
