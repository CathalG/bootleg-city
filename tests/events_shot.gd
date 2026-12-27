extends Node
## Plays a week in the real game screen with events in it, with the mouse and
## the keyboard: pictures of a key event and a small one, and checks that
## nothing goes on until they're answered, not even by skipping the week.
## Run: godot --path . --resolution 1920x1080 res://tests/events_shot.tscn -- <out_dir>

var out_dir := "/tmp/shots"
var main: Node
var failed := false


func _ready() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		out_dir = OS.get_cmdline_user_args()[0]
	main = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(20)
	var me := GameState.get_player()
	var ev := GameState.events
	var card: ChoiceCard = main.choice
	me.cash = 5000
	TurnManager.queue_order({"type": "act", "action": "donate", "option": "church", "block_id": Goals.headquarters()[0].block_id, "mode": "loud"})
	main._start_week()
	await _frames(5)
	ev.inbox.clear()                        ## this week's draw is chance: put known ones in
	GameState.current_turn = 6
	ev.raise("tribute")
	ev.raise("pact")
	ev.raise("rent")
	var tribute: Dictionary = ev.inbox[0]
	main._start_week()                      ## skip the scenes
	await _frames(40)
	_check("a key event stops the week before the paper", card.visible and card.event["key"] and not main.paper.visible)
	await _shot("1-key-event")
	await _key(KEY_ESCAPE)
	await _key(KEY_ENTER)
	_check("Esc and Enter don't get past it", card.visible and ev.inbox.size() == 3)
	var first: Dictionary = card.event
	await _click(card._picks[0][0])
	_check("a click on an option settles it", ev.inbox.size() == 2 and card._on != null)
	await _shot("2-settled")
	await _click(card._on)
	await _frames(30)
	_check("the second key event follows the first", card.visible and card.event["key"] and not is_same(card.event, first))
	await _key(KEY_1 + card._picks.size() - 1)
	await _key(KEY_ENTER)
	await _frames(40)
	_check("then the newspaper", main.paper.visible and not card.visible)
	await _shot("3-paper")

	main.paper.close()
	await _frames(40)
	_check("the small one waits at the start of planning", card.visible and card.event["id"] == "rent" and main.planning.visible)
	await _shot("4-small-event")
	await _key(KEY_2)
	_check("a job goes into the plan", TurnManager.pending_orders.size() == 1 and TurnManager.pending_orders[0].get("job", "") != "")
	await _key(KEY_ENTER)
	await _frames(60)
	await _shot("5-planned")
	_check("back to planning", not card.visible and main.planning.visible)
	me.heat = 45.0
	me.cash = 150
	for id in ["payoff", "contract", "reprisal"]:
		if not ev.raise(id):
			print("  (nobody to bring %s)" % id)
			continue
		main.decide(ev.inbox.back())
		await _frames(40)
		await _shot("6-" + id)
		await _key(KEY_1 + card._picks.size() - 1)
		if card.visible:
			await _key(KEY_ENTER)
		await _frames(3)
		_check("%s can be left alone" % id, not card.visible)
	## In its place on the week's timeline: the clock runs to its hour and waits.
	me.cash = 5000
	ev.inbox.clear()
	ev.raise("tribute")
	TurnManager.last_results = ev.week_entries()
	main._show_week({"week": 7, "cash": 0, "heat": 0.0, "blocks": 0, "businesses": 0, "results": TurnManager.last_results})
	_check("the week starts playing", main._reporting and not card.visible)
	Engine.time_scale = 4.0
	for k in 600:
		if not card.visible:
			await _frames(1)
	_check("it breaks in at its own hour", card.visible and main._reporting and absf(main._now - card.event["at"]) < 0.1)
	Engine.time_scale = 1.0
	await _frames(20)
	await _shot("7-on-the-timeline")
	_check("and the week waits", main._reporting and not main.paper.visible)
	await _key(KEY_1)
	await _key(KEY_ENTER)
	_check("paying comes off the week's money", main.pane.last_week["cash"] == me.cash - 5000 and me.cash < 5000)
	for k in 200:
		if not main.paper.visible:
			await _frames(1)
	_check("then it runs on to the paper", main.paper.visible and not main._reporting)
	await _frames(30)
	_check("and it's in the notes", WeekNote.jobs(main.pane.last_week["results"]).size() == 1)
	await _shot("8-notes")
	print("\nEVENTS SHOT %s" % ("FAILED" if failed else "OK"))
	get_tree().quit(1 if failed else 0)


func _check(what: String, ok: bool) -> void:
	print("  ", "ok   " if ok else "FAIL ", what)
	failed = failed or not ok


func _click(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e)
	await _frames(4)


func _key(code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code as Key
	e.pressed = true
	get_viewport().push_input(e)
	await _frames(4)


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, shot_name])
