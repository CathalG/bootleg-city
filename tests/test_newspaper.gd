extends Node
## Headless check of the newspaper: every story's blanks can be filled, the
## front page always has a lead, three stories and some made-up news, and
## printing it changes nothing in the game.
## Run: godot --headless --path . res://tests/test_newspaper.tscn

var failures := 0
var finished := 0              ## sections that ran to the end (a script error stops one short)


func _ready() -> void:
	GameState.reset_new_game(1925)
	_calendar()
	_quiet_year()
	_every_story()
	_real_weeks()
	_expect(finished == 4, "every section ran to the end")
	print("\nALL NEWSPAPER CHECKS PASSED" if failures == 0 else "\n%d NEWSPAPER CHECKS FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	failures += int(not ok)


func _calendar() -> void:
	_expect(Newspaper.date(1) == "Sunday, January 11, 1920", "week 1 ends on Sunday 11 January 1920")
	_expect(Newspaper.date(2) == "Sunday, January 18, 1920", "Prohibition is news the day after it starts")
	_expect(Newspaper.date(44) == "Sunday, November 7, 1920", "the election is in the right week")
	finished += 1


## A year with nothing done: always a full page, and no story twice running.
func _quiet_year() -> void:
	var sheet := NewspaperSheet.new()
	add_child(sheet)
	var bad := 0
	var repeats := 0
	var before: Array = []
	for week in range(1, 54):
		var e := Newspaper.edition(_result(week, []))
		sheet.put(e, {})
		bad += int(not _whole(e) or NewsDefs.DATED.has(week) != (e["lead"]["head"] == NewsDefs.DATED.get(week, {}).get("head", "")))
		var heads: Array = [e["lead"]["head"]] + e["stories"].map(func(s): return s["head"])
		repeats += heads.filter(func(h): return h in before).size()
		before = heads
	_expect(bad == 0, "53 quiet weeks fill the page (%d didn't)" % bad)
	_expect(repeats <= 4, "stories don't run two weeks in a row, bar the odd one as the season turns (%d did)" % repeats)
	sheet.queue_free()
	finished += 1


## Every kind of event, told every way it can be.
func _every_story() -> void:
	for key in NewsDefs.STORIES:
		_expect(NewsDefs.WORTH.has(key) or key == "rival_police/done", "%s has a worth" % key)
	var spot := _lot()
	var owner := GameState.population.owner_of(spot[0].businesses[spot[1]].business_id)
	var hood := GameState.get_player().crews[0].captain.person_id
	for key in NewsDefs.STORIES:
		var a: String = key.get_slice("/", 0)
		var o: String = key.get_slice("/", 1)
		var heads := {}
		var holes := 0
		for week in range(1, 1 + NewsDefs.STORIES[key].size()):
			var mine := not a in ["squeeze", "siege", "collapse", "rival_police"]
			var r := {"gang_id": GameState.player_gang_id if mine else "ai_0", "text": "", "ok": o != "failed", "action": a, "outcome": o,
				"block_id": spot[0].block_id, "slot": spot[1], "victim_id": owner.id, "rival_id": "ai_1"}
			if a == "donate":
				r.merge({"outcome": "done", "option": o}, true)
			elif a == "extort":
				r["targets"] = [{"block_id": spot[0].block_id, "slot": spot[1], "person_id": owner.id, "outcome": "paid" if o == "paid" else "resisted"}]
			elif a == "police":
				r.merge({"block_id": "", "slot": -1, "people": [hood] if o == "arrested" else []}, true)
			var e := Newspaper._event(r, week, 0)
			if e.is_empty() or "{" in str(e["head"] + e["deck"] + e["body"] + e["brief"]):
				holes += 1
			else:
				heads[e["head"]] = true
		_expect(holes == 0 and heads.size() == NewsDefs.STORIES[key].size(), "%s: all %d tellings print" % [key, NewsDefs.STORIES[key].size()])
	finished += 1


## Real weeks: orders and rivals' moves reach the paper, and the paper changes nothing.
func _real_weeks() -> void:
	var note := WeekNote.new()
	add_child(note)
	var spot := _lot()
	GameState.get_player().cash = 5000
	TurnManager.pending_orders = [{"type": "act", "action": "torch", "block_id": spot[0].block_id, "slot": spot[1], "cost": 0, "crew_id": ""}]
	var bad := 0
	var rivals := 0
	for k in 30:
		TurnManager.end_turn()
		var result := _result(GameState.current_turn, TurnManager.last_results.duplicate(true))
		var roll := GameState.rng.state
		var e := Newspaper.edition(result)
		note.put(result)
		bad += int(not _whole(e) or GameState.rng.state != roll or str(e) != str(Newspaper.edition(result)))
		if k == 0:
			_expect(e["lead"]["key"].begins_with("torch/"), "a fire leads the week it happens")
			_expect(WeekNote.jobs(result["results"]).size() == 1, "and it's on the notepaper")
		rivals += int(([e["lead"]] + e["stories"]).any(func(s): return s["key"].begins_with("squeeze") or s["key"].begins_with("siege")))
	_expect(bad == 0, "30 real weeks print whole, the same twice, without touching the dice (%d didn't)" % bad)
	_expect(rivals > 0, "rival gangs make the paper (%d weeks)" % rivals)
	finished += 1


func _whole(e: Dictionary) -> bool:
	var all: Array = [e["lead"]] + e["stories"]
	return e["stories"].size() == Newspaper.SMALL_STORIES and all.all(func(s): return s["head"] != "" and s["body"] != "" and not "{" in s["head"] + s["deck"] + s["body"]) \
		and all.any(func(s): return s["key"] == "made-up") and e["adverts"].size() == 3 and not e["blotter"].any(func(t): return "{" in t)


func _result(week: int, results: Array) -> Dictionary:
	return {"week": week, "cash": 10, "heat": 0.0, "blocks": 0, "businesses": 0, "results": results}


func _lot() -> Array:
	var me := GameState.get_player()
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			var b := block.businesses[i]
			if not b.is_residence() and GameState.population.owner_of(b.business_id) != null and ActionSystem.business_problem("torch", block, i, me, CrewSystem.reachable_blocks(me, me.active_crew())) == "":
				return [block, i]
	return []
