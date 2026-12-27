extends Node
## Headless check of the events with choices: each can be cast, reads whole, and
## every option does what it says; jobs, follow-ups, truces and prices hold.
## Run: godot --headless --path . res://tests/test_events.tscn

var failures := 0
var finished := 0
var me: GangData
var ev: EventSystem


func _ready() -> void:
	_defs()
	_every_event()
	_jobs()
	_truces()
	_a_long_game()
	_expect(finished == 5, "every section ran to the end")
	print("\nALL EVENT CHECKS PASSED" if failures == 0 else "\n%d EVENT CHECKS FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	failures += int(not ok)


## A city where every event has somebody to bring it.
func _city(seed_value: int = 1925) -> void:
	TurnManager.pending_orders.clear()
	TurnManager.last_results.clear()
	GameState.reset_new_game(seed_value)
	me = GameState.get_player()
	ev = GameState.events
	me.cash = 20000
	GameState.current_turn = 12
	var hq: Block = Goals.headquarters()[0]
	var near: Array = [hq] + GameState.grid.get_adjacent_blocks(hq.grid_x, hq.grid_y)
	for i in near.size():
		var n := 0
		for b in near[i].businesses:
			if b.status == Business.Status.NEUTRAL and not b.is_residence() and n < 4:
				b.status = Business.Status.PAYING
				b.owner_gang_id = ["player", "ai_0", "ai_1", ""][n]
				if n == 3:
					b.status = Business.Status.NEUTRAL
				n += 1
	## and a rival with several shops within reach, for the one who sells
	var spare: Array = EventSystem._near(func(b): return b.status == Business.Status.NEUTRAL and not b.is_residence()).slice(0, 6)
	for i in spare.size() / 2:
		var b: Business = EventSystem._shop(spare[i])
		b.status = Business.Status.PAYING
		b.owner_gang_id = "ai_0"
	for id in CrewSystem._candidates(me).slice(0, 3):
		EventSystem._take_on(id)
	var hit := EventSystem._shops(func(b): return b.is_residence())[0] as Array
	TurnManager.last_results = [{"gang_id": "player", "action": "assault", "ok": true, "block_id": hit[0].block_id, "slot": hit[1]}]


func _defs() -> void:
	for id in EventDefs.EVENTS:
		var def: Dictionary = EventDefs.EVENTS[id]
		var last: Dictionary = def["options"].back()
		_expect(last["id"] == "ignore" and not last.has("cost") and not last.has("men") and not last.has("order"), "%s can always be left alone" % id)
		for o in def["options"]:
			for t in [o.get("then", []), o.get("bad", {}).get("then", [])]:
				if not t.is_empty() and not EventDefs.EVENTS.has(t[0]):
					_expect(false, "%s/%s leads to %s, which exists" % [id, o["id"], t[0]])
			if o.has("odds") != o.has("bad"):
				_expect(false, "%s/%s has both odds and a bad ending" % [id, o["id"]])
	finished += 1


## Every option of every event, a few times over so chances fall both ways.
func _every_event() -> void:
	for id in EventDefs.EVENTS:
		var def: Dictionary = EventDefs.EVENTS[id]
		var bad: Array = []
		for round in 3:
			_city(1925 + round)
			for o in def["options"]:
				if ev.inbox.size() > 0 or TurnManager.pending_orders.size() > 0:
					bad.append("something left over")
				var base := {}
				me.heat = 45.0
				if id in ["thanks", "let_down", "hit_paid", "hit_missed"]:
					ev.raise("loudmouth")
					base = ev.inbox.pop_back() if not ev.inbox.is_empty() else {}
				elif def["cast"] in ["reprisal", "seller"]:
					base = {"gang_id": "ai_0"}
				if not ev.raise(id, base):       ## the last option may have used them up
					_city(1925 + round)
					me.heat = 45.0
					if not ev.raise(id, base):
						bad.append("nobody to bring it")
						continue
				var e: Dictionary = ev.inbox.back()
				var shown := ev.options(e)
				var words: String = e["title"] + e["text"] + "".join(shown.map(func(s): return s["label"] + s["hint"]))
				if "{" in words or "null" in words or e["name"] == "" or EventSystem.portrait(e) == null:
					bad.append("blanks: %s" % words)
				var mine: Dictionary = shown.filter(func(s): return s["id"] == o["id"])[0]
				if mine["problem"] != "":
					bad.append("%s: %s" % [o["id"], mine["problem"]])
					continue
				var cash := me.cash
				var men := me.actions_remaining()
				var out := ev.choose(e, o["id"])
				if out.is_empty() or "{" in out["say"] or not ev.choose(e, o["id"]).is_empty():
					bad.append("%s: not settled once" % o["id"])
				if o.has("cost") and not o.has("odds") and me.cash != cash - EventSystem._cost(o, e):
					bad.append("%s: paid %d" % [o["id"], cash - me.cash])
				if (o.has("order") or o.has("men")) and me.actions_remaining() != men - 1:
					bad.append("%s: cost %d actions" % [o["id"], men - me.actions_remaining()])
				if o.has("order") and TurnManager.pending_orders.size() != 1:
					bad.append("%s: no order in the plan" % o["id"])
				TurnManager.pending_orders.clear()
				me.cash = 20000
				for c in me.crews:
					c.actions_left = CrewSystem.max_actions(c)
		_expect(bad.is_empty(), "%s: every option works %s" % [id, "" if bad.is_empty() else str(bad)])
	_city()
	me.cash = 0
	for c in me.crews:
		c.actions_left = 0
	ev.raise("tribute")
	var open := ev.options(ev.inbox[0]).filter(func(o): return o["problem"] == "").map(func(o): return o["id"])
	_expect(open == ["refuse", "ignore"], "broke and with no men free, you can only talk")
	finished += 1


## An order given through an event is played, and its reward waits on how it goes.
func _jobs() -> void:
	var seen := {}
	for s in range(1, 13):
		_city(s)
		ev.raise("contract")
		if ev.inbox.is_empty():
			continue
		var e: Dictionary = ev.inbox[0]
		ev.choose(e, "take")
		if s % 4 == 0:
			TurnManager.cancel_order(0)
		TurnManager.end_turn()
		if me.is_eliminated:                 ## the rivals finished you that week
			print("  seed %d: game over that week: %s" % [s, me.get("ended_by") if "ended_by" in me else ""])
			continue
		var r: Array = TurnManager.last_results.filter(func(x): return x.get("job", "") != "")
		var won: bool = not r.is_empty() and r[0]["ok"]
		var news := ev.inbox.map(func(x): return x["id"]).filter(func(x): return x.begins_with("hit_"))
		seen["cancelled" if r.is_empty() else ("won" if won else "lost")] = true
		if news != (["hit_paid"] if won else ["hit_missed"]):
			_expect(false, "seed %d: the job went %s and the news was %s" % [s, won, news])
	_expect(seen.has("won") and seen.has("cancelled"), "jobs were won and dropped (%s)" % str(seen.keys()))
	finished += 1


func _truces() -> void:
	_city()
	ev.raise("pact")
	var e: Dictionary = ev.inbox[0]
	var gang := GameState.get_gang(e["gang_id"])
	ev.choose(e, "shake")
	var touched := 0
	for week in EventDefs.PACT_TRUCE:
		for i in 60:
			var d := GangAIHeuristic.decide_action(gang, GameState.grid, GameState.rng)
			if d.has("business") and d["business"].owner_gang_id == me.gang_id:
				touched += 1
			if d.get("block") != null and TurnManager.extort_targets(d["block"], gang.gang_id).any(func(b): return b.owner_gang_id == me.gang_id):
				touched += 1
		GameState.current_turn += 1
	_expect(touched == 0, "a truce holds for %d weeks" % EventDefs.PACT_TRUCE)
	_expect(gang.truce_until == GameState.current_turn - 1, "and then it's over")
	gang.truce_until = GameState.current_turn + 5
	GameState.current_turn += 1
	ev.new_week([{"gang_id": "player", "action": "torch", "ok": true, "block_id": "", "rival_id": gang.gang_id}])
	_expect(gang.truce_until == -1 and ev.inbox.any(func(x): return x["id"] == "broken_word" and x["gang_id"] == gang.gang_id), "breaking it brings an answer")
	finished += 1


## Three years played at random: nothing breaks, key and small events both turn
## up often enough, and the dice of the rest of the game are left alone.
func _a_long_game() -> void:
	var tally := {}
	var weeks := 0
	var most := 0
	var early := 0
	for s in 5:
		TurnManager.pending_orders.clear()
		GameState.reset_new_game(100 + s)
		me = GameState.get_player()
		ev = GameState.events
		_expect(ev.inbox.is_empty(), "a new game opens with no events")
		for week in 30:
			me.cash = maxi(me.cash, 800)
			if me.heat > 60:
				me.heat = 30.0
			var lot := _lot()
			if not lot.is_empty():
				TurnManager.queue_order({"type": "act", "action": ["assault", "intimidate"][week % 2], "block_id": lot[0].block_id, "slot": lot[1], "mode": "loud", "crew_id": ""})
			TurnManager.end_turn()
			if me.is_eliminated:
				break
			weeks += 1
			most = maxi(most, ev.inbox.size())
			if week < 5:
				early += ev.inbox.size()
			var entries := TurnManager.last_results.filter(func(r): return r.get("action", "") == "event")
			if entries.size() != ev.inbox.filter(func(e): return e["key"]).size() or entries.any(func(r): return r["at"] < 0 or r["at"] >= 168):
				_expect(false, "key events are in the week's results, with an hour")
			for e in ev.inbox.duplicate():
				tally[e["id"]] = tally.get(e["id"], 0) + 1
				var open := ev.options(e).filter(func(o): return o["problem"] == "")
				if ev.choose(e, open[randi() % open.size()]["id"]).is_empty():
					_expect(false, "%s settles" % e["id"])
	var total := 0
	var key := 0
	for id in tally:
		total += tally[id]
		key += tally[id] * int(EventDefs.EVENTS[id].get("key", false))
	print("  %d weeks: %.2f events a week, %d key, at most %d at once. %s" % [weeks, float(total) / weeks, key, most, tally])
	_expect(weeks >= 60, "the games ran on (%d weeks)" % weeks)
	_expect(float(total) / weeks > 0.7 and most <= 5, "events come steadily and never in a crowd")
	_expect(early > 0 and key > weeks / 12, "some come early, and key ones are not too rare")
	_expect(tally.size() >= 16, "most kinds turned up (%d)" % tally.size())
	finished += 1


func _lot() -> Array:
	for s in EventSystem._near(func(b): return not b.is_residence()):
		if ActionSystem.business_problem("assault", s[0], s[1], me) == "":
			return s
	return []
