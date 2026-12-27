extends Node
## Headless check of WeekClock: when things happen in a week, and in what order.
## Run: godot --headless --path . res://tests/test_week_clock.tscn

var failures := 0
var me: GangData
var blocks: Array = []


func _ready() -> void:
	GameState.reset_new_game(1925)
	me = GameState.get_player()
	var hq: Block = Goals.headquarters()[0]
	blocks = GameState.grid.blocks.values().filter(func(b): return not b.is_big() and b.block_id != hq.block_id)
	blocks.sort_custom(func(a, b): return WeekClock._blocks_between(hq.block_id, a.block_id) < WeekClock._blocks_between(hq.block_id, b.block_id))
	var near: Block = blocks[0]
	var far: Block = blocks.back()

	var out := WeekClock.arrange([_job("trash", far, 1, "loud"), _job("trash", near, 2, "loud")], 5)
	_expect(out[0]["block_id"] == near.block_id, "the nearer job comes first")
	for mode in ["loud", "quiet"]:
		var all: Array = []
		for k in 12:
			all.append(_job(["torch", "kill", "intimidate", "attack"][k % 4], blocks[k * 3], k, mode))
		var ok := WeekClock.arrange(all, 7).all(func(r): return WeekClock.is_night(r["at"]) == (mode == "quiet"))
		_expect(ok, "%s jobs all happen %s" % [mode, "after dark" if mode == "quiet" else "by day"])

	## One man, several jobs: one after the other, in the order given.
	out = WeekClock.arrange([_job("assault", far, 1, "loud"), _job("extort", near, 1, "loud"), _job("scout", far, 1, "quiet")], 3)
	_expect(out.map(func(r): return r["action"]) == ["assault", "extort", "scout"], "a man does his jobs in turn")

	## Cause before effect.
	var raid := {"gang_id": me.gang_id, "action": "police", "outcome": "arrested", "where": [near.block_id, 0], "people": [2], "ok": false}
	var hit := {"gang_id": "ai_0", "rival_id": me.gang_id, "action": "siege", "outcome": "took", "block_id": near.block_id, "slot": 3, "ok": true}
	for week in range(1, 40):
		var took := _job("takeover", near, 1, "loud", 3)
		var results := [took, _job("kill", far, 2, "quiet"), hit.duplicate(), {"gang_id": "ai_0", "text": "collapsed", "block_id": "", "ok": false}, raid.duplicate()]
		out = WeekClock.arrange(results, week)
		if out.find(results[2]) < out.find(took) or out.find(results[4]) < out.find(results[1]) or results[3]["at"] < results[2]["at"]:
			_expect(false, "week %d: what caused it comes first" % week)
	_expect(true, "causes come before what they led to (39 weeks)")
	var mixed := range(1, 30).any(func(week):
		var a := [_job("scout", near, 1, "loud"), _job("kill", far, 2, "loud"), hit.duplicate()]
		return WeekClock.arrange(a, week)[1]["action"] == "siege")
	_expect(mixed, "rivals' moves fall in between yours")

	## An event with its own time keeps it; one without gets a daytime hour.
	var own := {"gang_id": me.gang_id, "action": "event", "block_id": "", "slot": -1, "at": 46.0}
	var free := {"gang_id": me.gang_id, "action": "event", "block_id": "", "slot": -1}
	WeekClock.arrange([own, free], 2)
	_expect(own["at"] == 46.0 and not WeekClock.is_night(free["at"]), "events keep their own time")

	## Any amount of work fits in the week.
	var lots: Array = []
	for k in 60:
		lots.append(_job("kill", blocks[(k * 17) % blocks.size()], k % 2, "loud" if k % 3 else "quiet"))
	out = WeekClock.arrange(lots, 9)
	_expect(out.size() == 60 and out.back()["at"] < WeekClock.WEEK and out[0]["at"] >= 0.0, "sixty jobs for two men still fit")
	_expect(WeekClock.arrange([], 1).is_empty(), "an empty week is empty")
	_expect(WeekClock.text(46.0) == "Tuesday, 10 pm" and WeekClock.text(12.5) == "Monday, 12 pm" and WeekClock.text(24.2) == "Tuesday, 12 am", "times read right")
	var dice: int = GameState.rng.state
	WeekClock.arrange([hit.duplicate()], 4)
	_expect(GameState.rng.state == dice, "the game's dice aren't touched")

	print("\nALL WEEK CLOCK CHECKS PASSED" if failures == 0 else "\n%d WEEK CLOCK CHECKS FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _job(action: String, block: Block, who: int, mode: String, slot := 0) -> Dictionary:
	return {"gang_id": me.gang_id, "action": action, "outcome": "done", "mode": mode, "block_id": block.block_id, "slot": slot, "person_id": who, "ok": true}


func _expect(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	failures += int(not ok)
