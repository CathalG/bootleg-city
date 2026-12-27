extends Node
## The plan on the map, in pictures: a captain's orders with their dotted
## lines and walkers, the hatched ground they'd win, a patrol being drawn with
## the mouse and then walked, and a place being fortified. Also checks that
## lines show only while an order or whoever is doing it is picked.
## Run: godot --path . --resolution 1920x1080 res://tests/orders_shot.tscn -- <out_dir>

var out_dir := "/tmp/shots"
var main: Node
var _failed := false


func _ready() -> void:
	EventSystem.muted = true
	if OS.get_cmdline_user_args().size() > 0:
		out_dir = OS.get_cmdline_user_args()[0]
	seed(7)
	main = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	var view: IsoCityView = main.city_view
	var pane: DetailPane = main.pane
	view.set_mood("Clear day", true)
	view.set_cycle(false)
	await _frames(10)
	var me := GameState.get_player()
	me.cash = 5000
	me.crews[0].actions_left = 9
	var hq := Goals.headquarters()
	view.look_at_units(view.lot_centre_units(hq[0], hq[1]), 1.6)
	await _shot("orders-0-hq")
	view.look_at_units(view.block_centre_units(hq[0]), 0.62)

	pane.open({"kind": "crew", "index": 0})
	main._on_action_picked("extort")
	for bid in main.extort_area.valid:
		for slot in main.extort_area.valid[bid]:
			if main.extort_area.picks.size() < CrewDefs.EXTORT_PER_ACTION:
				main.extort_area.picks.append({"block_id": bid, "slot": slot})
	main._confirm_aim()
	await _frames(3)
	_check("the captain's order has a line", view.orders._lines.size() == 1 and view.orders._men.size() == 1)
	_check("ground it would win is hatched", view._turf.fill_mat.get_shader_parameter("plan_on") == 1.0)
	var spot := _lot(func(b, s): return main._lot_problem("torch", b, s) == "" and not _planned(b, s))
	main._aim_at(spot[0], spot[1], Vector2.ZERO, "torch")
	main._confirm_aim()
	pane.open({"kind": "crew", "index": 0})
	await _wait(1.0)
	await _shot("orders-1-crew")

	pane.open({"kind": "lot", "block": hq[0], "slot": hq[1]})
	await _frames(3)
	_check("no lines with a building picked", view.orders._lines.is_empty() and view.orders._men.is_empty())
	await _shot("orders-2-unpicked")

	spot = _lot(func(b, s): return main._lot_problem("open_business", b, s) == "" and main._price("open_business", b, s) < 4000 and b.grid_x >= 4 and not _planned(b, s))
	main._aim_at(spot[0], spot[1], Vector2.ZERO, "open_business")
	main._confirm_aim()
	pane.open({"kind": "order", "index": 2})
	await _wait(1.0)
	_check("one picked order, one line", view.orders._lines.size() == 1)
	await _shot("orders-3-buy")
	await _wait(8.0)
	_check("he walks it once", view.orders._men[0]["rest"] > 0.0 and view.orders._men[0]["alpha"] == 0.0)

	for d in [Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)]:      ## somewhere to patrol
		var b: Block = GameState.grid.get_block(hq[0].grid_x + d.x, hq[0].grid_y + d.y)
		if not b.businesses.is_empty():
			TerritorySystem.establish_front(b.businesses[b.businesses.size() / 2], me, 0, 6)
	pane.open({"kind": "crew", "index": 0})
	main._on_action_picked("patrol")
	var path := _route(me)
	var last := Vector2.ZERO
	for i in path.size():
		var c: Vector2 = view.block_centre_units(path[i])
		var at := view.to_screen(IsoCityView.world(c.x, c.y))
		if i == 0:
			_mouse(at, true)
		else:
			_drag(last, at)
		last = at
	await _frames(3)
	_check("dragging draws the route (%s)" % [main.patrol_path], main.patrol_path == path.map(func(b): return b.block_id))
	await _shot("orders-4-drawing")
	_mouse(last, false)
	main._confirm_aim()
	_check("patrol planned", TurnManager.pending_orders.size() == 4)
	pane.open({"kind": "order", "index": 3})
	await _wait(3.0)
	_check("two men walk it", view.orders._beats.size() == 2)
	_check("the man on patrol has his face over him", view.gang._faces.any(func(f): return f["who"] == view.orders._beats[0]["who"] and f["door"] == ""))
	view.fit_city()
	pane.open({"kind": "person", "id": TurnManager.pending_orders[3]["gangster_id"]})
	await _wait(1.0)
	_check("picking the man on patrol goes to his beat", _centre(view).distance_to(view.orders._beats[0]["at"]) < 1.0)
	await _shot("orders-5-patrol")

	var mine := _lot(func(b, s): return main._lot_problem("fortify", b, s) == "" and b != hq[0])
	main._aim_at(mine[0], mine[1], Vector2.ZERO, "fortify")
	main._confirm_aim()
	var roofs: Array = []                  ## two with the door round the back: dug in, and only planned
	for i in 8:
		if roofs.size() < 2 and view.lot_side(mine[0], i) in ["mu", "mv"] and mine[0].shape == Block.Shape.STREET:
			TerritorySystem.establish_front(mine[0].businesses[i], me, 0, 3)
			roofs.append(i)
	if roofs.size() == 2:
		mine[0].businesses[roofs[0]].garrison_strength = 10
		main._aim_at(mine[0], roofs[1], Vector2.ZERO, "fortify")
		main._confirm_aim()
		await _frames(3)
		_check("forts on the roof when the door is hidden", view.orders.roof_state(mine[0].block_id).size() == 2)
	pane.open({"kind": "idle"})
	view.look_at_units(view.lot_centre_units(mine[0], mine[1]), 1.6)
	await _frames(5)
	_check("no lines with nothing picked", view.orders._lines.is_empty())
	await _shot("orders-6-fortify")

	## Take a building across the city, and put a racket in it the same week.
	me.crews[0].actions_left = 9
	me.cash = 9000
	var far := _lot(func(b, s): return main._lot_problem("takeover", b, s) == "" and main._lot_problem("extort", b, s) != "" and not b.businesses[s].is_front() and not b.businesses[s].is_residence() and not TurnManager.pending_orders.any(func(o): return o["block_id"] == b.block_id))
	pane.open({"kind": "lot", "block": far[0], "slot": far[1]})
	view.look_at_units(view.lot_centre_units(far[0], far[1]), 1.2)
	await _frames(5)
	_check("a far building offers a takeover but no racket yet", main.action_menu._tiles.has("takeover") and not main.action_menu._tiles.has("open_racket"))
	await _shot("orders-7-takeover-menu")
	main._on_action_picked("takeover")
	await _frames(3)
	main._confirm_aim()
	await _frames(3)
	_check("the takeover is planned", TurnManager.pending_orders.back()["action"] == "takeover" and _planned(far[0], far[1]))
	pane.open({"kind": "lot", "block": far[0], "slot": far[1]})
	await _frames(3)
	_check("now a racket can follow", main.action_menu._tiles.has("open_racket"))
	await _shot("orders-8-takeover-planned")
	main._on_action_picked("open_racket")
	await _frames(3)
	main._on_option_chosen(main._options.get_item_id(0))
	main._options.hide()
	main._confirm_aim()
	_check("the racket is planned behind it", TurnManager.pending_orders.back()["action"] == "open_racket")
	pane.open({"kind": "crew", "index": 0})
	main._on_action_picked("takeover")
	view.look_at_units(view.block_centre_units(hq[0]), 0.4)
	await _shot("orders-9-takeover-aim")
	main._stop_aiming()
	main._start_week()
	await _wait(0.5)
	_check("the week clears the map", view.orders._beats.is_empty() and view._turf.fill_mat.get_shader_parameter("plan_on") == 0.0)
	await _camera(view, pane, hq)
	print("ORDER MAP CHECKS ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


## Picking someone or something on the panes moves the camera there; picking it
## on the map doesn't.
func _camera(view: IsoCityView, pane: DetailPane, hq: Array) -> void:
	var home := view.lot_centre_units(hq[0], hq[1])
	var id: int = GameState.get_player().crews[0].captain.person_id
	var shop := _lot(func(b, _s): return b.grid_x == 8)
	var there := view.lot_centre_units(shop[0], shop[1])
	pane.follow({"kind": "lot", "block": shop[0], "slot": shop[1]})
	await _wait(1.0)
	_check("a building named on the pane", _centre(view).distance_to(there) < 0.1)
	pane.open({"kind": "crew", "index": 0})
	var man: Dictionary = view.citizens._people[view.citizens._crew_at[id]]
	view.citizens._trips.clear()
	view.citizens.walkers = view.citizens.walkers.filter(func(w): return w["pid"] != id)
	man.merge({"busy": false, "at": {"door": hq[0].businesses[hq[1]].business_id}}, true)
	man.erase("queued")
	pane.open({"kind": "crew", "index": 0})
	await _wait(1.0)
	_check("a captain indoors is at his building", _centre(view).distance_to(home) < 0.1)
	var stroll: Dictionary = view.citizens.walkers[0].duplicate()
	stroll.merge({"uid": -1, "ci": view.citizens._crew_at[id], "pid": id, "gone": false, "state": "loiter", "t": 9.0, "pos": there}, true)
	man.merge({"busy": true, "walker": stroll}, true)
	pane.open({"kind": "person", "id": id})
	await _wait(0.6)
	_check("a gangster out walking is found", _centre(view).distance_to(there) < 1.0)
	pane.open({"kind": "lot", "block": hq[0], "slot": hq[1]}, true)
	await _wait(0.6)
	_check("picked on the map, the camera stays", _centre(view).distance_to(there) < 1.0)


## The middle of the view, in lots.
func _centre(view: IsoCityView) -> Vector2:
	return view.units_at(view.size * 0.5)


## Up to four neighbouring blocks a patrol could take.
func _route(me: GangData) -> Array:
	var best: Array = []
	for start: Block in GameState.grid.blocks.values():
		var path: Array = [start]
		if ActionSystem.path_problem([], start) != "":
			continue
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			var next := GameState.grid.get_block(path[-1].grid_x + d.x, path[-1].grid_y + d.y)
			if ActionSystem.path_problem(path.map(func(b): return b.block_id), next) == "":
				path.append(next)
		if path.size() > best.size():
			best = path
	return best


func _planned(b: Block, s: int) -> bool:
	return OrderMap.winnable(TurnManager.pending_orders).has([b.block_id, s])


func _lot(ok: Callable) -> Array:
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			if ok.call(block, i):
				return [block, i]
	return []


func _mouse(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	main._on_map_input(e)


func _drag(from: Vector2, to: Vector2) -> void:
	for k in 4:
		var e := InputEventMouseMotion.new()
		e.position = from.lerp(to, (k + 1) / 4.0)
		e.relative = (to - from) / 4.0
		main._on_map_input(e)


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	_failed = _failed or not ok


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(shot_name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, shot_name])
