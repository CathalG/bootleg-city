extends Node
## Plays the game screen for a visual check: pictures of picking a captain,
## a building, the boss and an order, aiming, the overlays, and the week's
## news. Fails if an order or a money move doesn't land in the plan.
## Run: godot --path . --resolution 1920x1080 res://tests/screen_shot.tscn -- <out_dir>

var out_dir := "/tmp/shots"
var main: Node
var _failed := false
var _mouse_at := Vector2.ZERO


func _ready() -> void:
	EventSystem.muted = true
	if OS.get_cmdline_user_args().size() > 0:
		out_dir = OS.get_cmdline_user_args()[0]
	main = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	var view: IsoCityView = main.city_view
	var pane: DetailPane = main.pane
	view.set_mood("Clear day", true)
	view.set_cycle(false)
	await _frames(30)
	await _shot("1-start")
	GameState.get_player().cash = 5000       ## a city can price the first shop out of reach

	pane.open({"kind": "crew", "index": 0})
	await _frames(3)
	await _shot("2-captain")

	main._on_action_picked("extort")
	for bid in main.extort_area.valid:
		for slot in main.extort_area.valid[bid]:
			if main.extort_area.picks.size() < CrewDefs.EXTORT_PER_ACTION:
				main.extort_area.picks.append({"block_id": bid, "slot": slot})
	main.extort_area.picks_changed.emit()
	await _frames(3)
	await _shot("3-extort")
	main._confirm_aim()
	_check("extort planned", TurnManager.pending_orders.size() == 1)

	var lot := _lot(func(b, s): return main._lot_problem("assault", b, s) == "" and main._lot_problem("open_business", b, s) == "")
	pane.open({"kind": "lot", "block": lot[0], "slot": lot[1]})
	main._on_action_picked("assault")
	_check("assault waits for a yes", TurnManager.pending_orders.size() == 1 and main.dialog.visible)
	await _frames(40)
	await _shot("4-building")
	main._confirm_aim()
	_check("assault planned", TurnManager.pending_orders.size() == 2)
	main._on_action_picked("open_business")
	await _frames(3)
	await _shot("4b-buy")
	main._confirm_aim()
	_check("buy planned with no action", TurnManager.pending_orders.size() == 3 and TurnManager.pending_orders[2]["cost"] == 0)
	main._on_action_picked("donate")
	await _frames(5)
	await _shot("5-choice")
	main._on_option_chosen(0)
	main._options.hide()
	await _frames(3)
	await _shot("5b-donate")
	main._confirm_aim()
	_check("donation planned", TurnManager.pending_orders.size() == 4)

	pane.open({"kind": "boss"})
	main._on_action_picked("bribe")
	await _frames(30)
	await _shot("6-boss")
	main._stop_aiming()
	pane.open({"kind": "order", "index": 1})
	main._set_overlay("heat")
	await _frames(3)
	await _shot("7-order-heat")
	main._set_overlay("mood")
	pane.open({"kind": "person", "id": GameState.get_player().crews[0].captain.person_id})
	await _frames(3)
	await _shot("8-person")
	main._set_overlay("rivals")
	pane.open({"kind": "rivals"})
	await _frames(3)
	await _shot("9-rivals")
	main._set_overlay("turf")
	pane.open_tab("people")
	await _frames(3)
	await _shot("10-people")
	for kind in ["influence", "heat", "cash", "goals", "menu"]:
		pane.open({"kind": kind})
		await _frames(2)
		await _shot("page-" + kind)
	main._toggle_personnel()
	await _frames(3)
	await _shot("11-gear")
	main._start_week()
	await _frames(20)
	await _shot("12-week")
	_check("plan cleared", TurnManager.pending_orders.is_empty())
	var bar: Control = main.order_bar._go
	await _click(bar.global_position + bar.size * 0.5)
	for k in 60:
		if not main.paper.visible:
			await _frames(1)
	_check("the button skips to the newspaper", main.paper.visible and not main.planning.visible)
	await _frames(40)
	await _shot("12b-paper")
	var go: Control = main.paper._go
	await _click(go.global_position + go.size * 0.5)
	_check("Plan next week goes back to the plan", main.planning.visible and not main.paper.visible and pane.page["kind"] == "idle")
	pane.open_tab("businesses")
	await _frames(3)
	await _shot("13-businesses")
	await _mouse(view, pane)
	print("SCREEN CHECKS ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


## The same screen worked with a real mouse and keyboard.
func _mouse(view: IsoCityView, pane: DetailPane) -> void:
	var hq := Goals.headquarters()
	view.look_at_units(view.lot_centre_units(hq[0], hq[1]), 1.0)
	await _frames(3)
	var at := view.global_position + view.lot_screen(hq[0], hq[1]) - Vector2(0, 30)
	await _click(at)
	_check("click opens the building", pane.tab == "details" and pane.page["kind"] in ["lot", "person"])
	var before := view.pan
	await _move(at)
	_button(at, true)
	await _move(at + Vector2(90, 40), true)
	await _move(at + Vector2(160, 60), true)
	_button(at + Vector2(160, 60), false)
	await _frames(2)
	_check("dragging moves the map", view.pan.distance_to(before + Vector2(160, 60)) < 2.0)
	var face: Control = main.crew_row.get_child(1)
	await _click(face.global_position + face.size * 0.5)
	_check("click a captain", pane.page["kind"] == "crew")
	await get_tree().create_timer(0.6).timeout       ## the camera goes to him
	var tile: Control = main.action_menu._tiles["scout"]
	await _click(tile.global_position + tile.size * 0.5)
	_check("click an action to aim it", main.aiming == "scout")
	var spot := _lot(func(b, s): return main._lot_problem("scout", b, s) == "" and view.pick(view.lot_screen(b, s)) == {"block": b, "slot": s} and Rect2(400, 100, 700, 600).has_point(view.lot_screen(b, s)))
	await _click(view.global_position + view.lot_screen(spot[0], spot[1]))
	_check("click a place to see the order", main.dialog.send != null and TurnManager.pending_orders.is_empty())
	var plus: Control = main.dialog._list.get_child(1).get_child(2)
	await _click(plus.global_position + plus.size * 0.5)
	var night: Control = main.dialog._list.get_child(1).get_child(-1).get_child(0).get_child(1)
	await _click(night.global_position + night.size * 0.5)
	await _shot("13b-mob")
	var yes: Control = main.dialog.send
	await _click(yes.global_position + yes.size * 0.5)
	_check("confirm to plan it", main.aiming == "" and TurnManager.pending_orders.size() == 1)
	_check("two people, by night", TurnManager.pending_orders[0]["cost"] == 2 and TurnManager.pending_orders[0]["mode"] == "quiet")
	TurnManager.cancel_order(0)
	for g: Gangster in GameState.get_player().crews[0].people():
		pane.open({"kind": "person", "id": g.person_id})
		main._aim_at(spot[0], spot[1], Vector2.ZERO, "scout")
		_check("the man whose page is open leads", main._order_so_far()["gangster_id"] == g.person_id)
	main._confirm_aim()
	await _frames(40)
	var card: Control = main.order_bar._cards[0]
	await _click(card.global_position + card.size * 0.5)
	_check("click the card", pane.page["kind"] == "order")
	await _key(KEY_ESCAPE)
	_check("Esc backs out", pane.page["kind"] == "idle")
	await _key(KEY_TAB)
	_check("Tab turns the page", pane.tab == "people")
	await _hire(pane)
	await _key(KEY_1)
	_check("1 picks the boss", pane.page["kind"] == "boss" and pane.tab == "details")
	await _shot("14-mouse")


## One click on the People tab takes a candidate on, into the crew picked there.
func _hire(pane: DetailPane) -> void:
	var me := GameState.get_player()
	me.cash = 5000
	if me.recruit_pool.size() < 3:
		_check("three candidates to hire from", false)
		return
	pane.refresh()
	await _frames(3)
	var id: int = me.recruit_pool[1]["person_id"]
	var cash := me.cash
	await _click_hire(pane, 1)
	_check("one click hires the candidate above the button", CrewSystem.crew_of(me, id) == me.crews[0] and me.cash == cash - CrewDefs.HIRE_COST)
	_check("still on the People tab", pane.tab == "people")
	CrewSystem.promote(me, id)
	pane._hire_crew = me.crews[1]
	pane.refresh()
	await _frames(3)
	id = me.recruit_pool[0]["person_id"]
	await _shot("15-hire")
	await _click_hire(pane, 0)
	_check("hires into the picked crew", CrewSystem.crew_of(me, id) == me.crews[1])
	me.cash = 0
	pane.refresh()
	await _frames(3)
	var left := me.recruit_pool.size()
	if left > 0:
		await _click_hire(pane, 0)
		_check("no hiring without the cash", me.recruit_pool.size() == left)


func _click_hire(pane: DetailPane, index: int) -> void:
	var b: Control = pane._hire_hits[index]
	pane._scroll.ensure_control_visible(b)
	await _frames(3)
	await _click(b.global_position + b.size * 0.5)


func _button(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	get_viewport().push_input(e)


func _move(at: Vector2, held := false) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.relative = at - _mouse_at
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	_mouse_at = at
	get_viewport().push_input(e)
	await _frames(1)


func _click(at: Vector2) -> void:
	await _move(at)
	_button(at, true)
	_button(at, false)
	await _frames(3)


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	get_viewport().push_input(e)
	await _frames(3)


func _lot(fits: Callable) -> Array:
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			if fits.call(block, i):
				return [block, i]
	return []


func _check(what: String, ok: bool) -> void:
	print("  ", "ok   " if ok else "FAIL ", what)
	_failed = _failed or not ok


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, shot_name])
