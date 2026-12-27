extends "res://tests/screen_shot.gd"
## The faces over the player's people: over the office, over a man out walking,
## clicked with a real mouse and sent on a job. Then a whole day of the city
## clock, checking that everybody is always somewhere on the map.
## Run: godot --path . --resolution 1920x1080 res://tests/gang_map_shot.tscn -- <out_dir>


func _ready() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		out_dir = OS.get_cmdline_user_args()[0]
	seed(7)
	main = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	var view: IsoCityView = main.city_view
	var pane: DetailPane = main.pane
	var cit := view.citizens
	view.set_mood("Clear day", true)
	view.set_cycle(false)
	await _frames(20)
	var me := GameState.get_player()
	me.cash = 5000
	var crew: Crew = me.crews[0]
	var ids: Array = crew.people().map(func(g): return g.person_id)
	await _shot("gang-0-start")
	_check("Francie and the crew are over the office", _face(GangMap.BOSS)["door"] == cit._crew_base() and _face(ids[0])["ids"].size() == ids.size())

	var hq := Goals.headquarters()
	view.look_at_units(view.lot_centre_units(hq[0], hq[1]), 0.9)
	await _frames(3)
	var pan := view.pan
	await _click_face(ids[0])
	_check("clicking the captain's face picks his crew", pane.page["kind"] == "crew" and pane.page["index"] == 0)
	_check("the camera stays", view.pan == pan)
	await _shot("gang-1-office")
	await _click_face(GangMap.BOSS)
	_check("clicking Francie's face picks him", pane.page["kind"] == "boss")

	# the captain's man goes out for a walk
	var man: int = ids[1]
	var i: int = cit._crew_at[man]
	cit._start_trip(i, {"door": cit._crew_call(cit._doors[cit._crew_base()]["pos"], RandomNumberGenerator.new())}, 0.4, "paying a call")
	await get_tree().create_timer(4.0).timeout
	_check("out walking, his face is over him", _face(man)["door"] == "" and _face(ids[0])["ids"] == [ids[0]])
	var here: Array = view.gang._spot(_face(man))
	var office: Array = view.gang._spot(_face(GangMap.BOSS))
	_check("and doesn't cover the ones over the office", here[0].distance_to(office[0]) > (here[1] + office[1]) * 0.95)
	await _click_face(man)
	_check("clicking it picks him", pane.page["kind"] == "person" and pane.page["id"] == man)
	await _shot("gang-2-street")
	var tile: Control = main.action_menu._tiles["scout"]
	await _click(tile.global_position + tile.size * 0.5)
	_check("an order can be aimed from there, with the faces out of the way", main.aiming == "scout" and view.gang.modulate.a < 1.0 and view.gang.visible)
	var spot := _lot(func(b, s): return main._lot_problem("scout", b, s) == "" and view.pick(view.lot_screen(b, s)) == {"block": b, "slot": s} and Rect2(400, 100, 700, 600).has_point(view.lot_screen(b, s)))
	await _click(view.global_position + view.lot_screen(spot[0], spot[1]))
	main._confirm_aim()
	_check("and he is the one who goes", TurnManager.pending_orders.size() == 1 and TurnManager.pending_orders[0]["gangster_id"] == man)
	await get_tree().create_timer(1.0).timeout
	await _shot("gang-3-order")
	view.fit_city()
	await _frames(3)
	await _shot("gang-4-city")
	RenderingServer.render_loop_enabled = false      ## nothing more to look at

	# hired and let go
	CrewSystem.refresh_pool(me, RandomNumberGenerator.new(), true)
	var hired: int = me.recruit_pool[0]["person_id"]
	CrewSystem.hire(me, 0, crew)
	main._refresh_all()
	await _frames(3)
	_check("a new man is on the map", not _face(hired).is_empty())
	CrewSystem.dismiss(me, hired)
	main._refresh_all()
	await _frames(3)
	_check("and off it when he's let go", _face(hired).is_empty())

	# a day and a half, hurried along: nobody is ever missing
	pane.open({"kind": "idle"})
	TurnManager.cancel_order(0)
	main._refresh_all()
	await _frames(5)
	var missing := 0
	var walked := 0
	var doors := {}
	var spent := 0
	var states := {}
	cit.test_clock = 13.0
	for k in 3600:
		view._drive(0.2)                 ## or they'd wait at the kerb for ever
		cit.step(0.2)
		if cit.test_clock >= 28.0:
			cit.test_clock -= 24.0
		var from := Time.get_ticks_usec()
		view.gang.step(0.2)
		spent += Time.get_ticks_usec() - from
		for id in ids:
			var f := _face(id)
			if f.is_empty() or f["tip"] == Vector2.ZERO:
				missing += 1
			elif f["door"] == "":
				walked += 1
				var w: Dictionary = cit._people[cit._crew_at[id]]["walker"]
				var what := "%s, %s" % [w["state"], w["doing"]]
				states[what] = states.get(what, 0) + 1
			else:
				doors[f["door"]] = true
	print("  out on the street %d%% of the time, seen in %d buildings" % [walked * 100 / (3600 * ids.size()), doors.size()])
	print("  ", states)
	print("  finding everybody takes %.3f ms a frame" % (spent / 3600000.0))
	_check("always somewhere on the map", missing == 0)
	_check("they get about", walked > 0 and doors.size() > 2)
	print("GANG MAP CHECKS ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


## The face somebody is under ({} for none).
func _face(id: int) -> Dictionary:
	for f in main.city_view.gang._faces:
		if f["ids"].has(id):
			return f
	return {}


func _click_face(id: int) -> void:
	var view: IsoCityView = main.city_view
	await _click(view.global_position + view.gang._spot(_face(id))[0])
