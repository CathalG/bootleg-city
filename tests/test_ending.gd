extends Node
## Headless check of police heat and how the game ends: payoffs, the warning
## before a plan that could finish you, raids that spare the last front, the
## three ways to lose, and a clean new game afterwards.
## Run: godot --headless --path . res://tests/test_ending.tscn

var failures := 0


func _ready() -> void:
	_payoffs()
	_forecast()
	_raids()
	_downfalls()
	await _screens()
	print("\nALL ENDING CHECKS PASSED" if failures == 0 else "\n%d ENDING CHECKS FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	failures += int(not ok)


## A new game in which the player holds his whole home block.
func _fresh(new_seed: int) -> GangData:
	TurnManager.reset()
	GameState.reset_new_game(new_seed)
	for b: Business in Goals.headquarters()[0].businesses:
		if not b.is_front():
			b.status = Business.Status.PAYING
			b.owner_gang_id = GameState.player_gang_id
	return GameState.get_player()


func _held() -> int:
	var n := 0
	for block: Block in GameState.grid.blocks.values():
		n += block.businesses.filter(func(b): return b.is_controlled_by(GameState.player_gang_id)).size()
	return n


func _payoffs() -> void:
	var me := _fresh(1)
	me.cash = 5000
	me.heat = 10.0
	_expect(HeatSystem.payoff_offer(me).is_empty(), "no cop comes while it's quiet")
	me.heat = 95.0
	_expect(HeatSystem.payoff_offer(me).is_empty(), "or when it's too late")
	me.heat = 40.0
	var first := HeatSystem.payoff_offer(me)
	_expect(HeatSystem.pay_off(me, first) and me.cash == 5000 - first["cost"] and me.heat == 30.0, "a payoff costs money and cools things")
	HeatSystem.add_heat(me, 10.0)
	_expect(is_equal_approx(me.heat, 36.5), "and slows what comes after")
	me.heat = 40.0
	_expect(HeatSystem.payoff_offer(me)["cost"] > first["cost"], "the next one is dearer")
	me.cash = 0
	_expect(not HeatSystem.pay_off(me, HeatSystem.payoff_offer(me)) and me.heat == 40.0, "no money, no favour")
	me.cash = 5000
	for week in ActionDefs.PAYOFF_WEEKS:
		HeatSystem.resolve_turn(me, GameState.rng)
	_expect(me.heat_slow == 1.0, "it wears off")


func _forecast() -> void:
	var me := _fresh(2)
	var hq := Goals.headquarters()
	hq[0].businesses[hq[1]].racket_id = "speakeasy"
	me.heat = 20.0
	for slow in [1.0, 0.65]:
		me.heat_slow = slow
		me.heat_slow_weeks = 5
		var said := HeatSystem.forecast(me, [])
		var before := me.heat
		ActionSystem.weekly_for_gang(me)
		_expect(said > before and is_equal_approx(said, me.heat), "the forecast counts the rackets (x%.2f)" % slow)
	me.heat = 20.0
	_expect(HeatSystem.danger(me, []) == "", "no warning when it's cool")
	me.heat = 86.0
	_expect(HeatSystem.danger(me, []) == "indicted", "a warning close to the arrest")
	me.heat = 65.0
	_expect(HeatSystem.danger(me, []) == "", "a raid can't finish an outfit with other places")
	for b: Business in hq[0].businesses:
		if not b.is_front():
			b.status = Business.Status.NEUTRAL
			b.owner_gang_id = ""
	_expect(HeatSystem.danger(me, []) == "raided", "but it can when there's one left")


func _raids() -> void:
	var wiped := 0
	for s in range(1, 101):
		var me := _fresh(s)
		me.heat = 70.0
		TurnManager.end_turn()
		wiped += int(me.is_eliminated or _held() != 7)
	_expect(wiped == 0, "in 100 games one raid never takes more than one place (%d did)" % wiped)


func _downfalls() -> void:
	var me := _fresh(3)
	me.heat = 95.0
	TurnManager.end_turn()
	_expect(me.is_eliminated and me.downfall == "indicted", "at %d the boss is arrested and it's over" % int(ActionDefs.HEAT_HIGH_THRESHOLD))
	me = _fresh(3)
	var hq := Goals.headquarters()
	for b: Business in hq[0].businesses:
		if not b.is_front():
			b.status = Business.Status.NEUTRAL
			b.owner_gang_id = ""
	me.heat = 70.0
	TurnManager.end_turn()
	_expect(me.is_eliminated and me.downfall == "raided", "losing the last place to the police ends it")
	me = _fresh(3)
	hq = Goals.headquarters()
	hq[0].businesses[hq[1]].garrison_strength = 0
	TurnManager._do_siege(GameState.get_gang("ai_0"), hq[0], hq[0].businesses[hq[1]], 500)
	_expect(me.is_eliminated and me.downfall == "rivals" and me.downfall_by == "ai_0" and _held() == 0, "so does losing it to a rival")


## The same through the real screen: warning, newspaper, ending.
func _screens() -> void:
	var main: Node = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(5)
	var me := GameState.get_player()
	me.heat = 95.0
	main._start_week()
	_expect(GameState.current_turn == 0 and main.pane.page["kind"] == "danger", "Start week stops to warn first")
	main._start_week()
	_expect(GameState.current_turn == 1 and me.is_eliminated, "and goes ahead when asked again")
	if main._reporting:
		main.speaker.skip()
	while not main.paper.visible:
		await get_tree().process_frame
	main.paper.close()
	_expect(main.ending.visible and not main.planning.visible, "after the newspaper comes the ending, not another week")
	main.queue_free()
	await _frames(2)
	TurnManager.queue_order({"type": "bribe", "cost": 0})
	TurnManager.reset()
	main = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(5)
	_expect(not GameState.get_player().is_eliminated and GameState.current_turn == 0 and TurnManager.pending_orders.is_empty() and not main.ending.visible, "a new game starts clean")


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame
