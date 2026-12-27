extends Node
## The week playing out, in pictures and checks: the camera goes to each order
## and closes in, the men walk up and do it, buildings change only when their
## scene gets there, and the words hang over the place.
## Run: godot --path . --fixed-fps 60 --resolution 1920x1080 res://tests/watch_shot.tscn -- <out_dir>
## Add "film" after an action, with --write-movie, for a film: kill (the one by night) or timeline.
## Add an action (torch, trash, intimidate, kill, attack, siege, police..., week) to see only that one.

const CASES := [["torch", "done", "loud"], ["torch", "failed", "loud"], ["torch", "done", "quiet"], ["trash", "done", "loud"],
		["intimidate", "done", "loud"], ["kill", "done", "loud"], ["kill", "failed", "loud"], ["kill", "done", "quiet"],
		["attack", "destroyed", "loud"], ["attack", "failed", "loud"], ["attack", "took", "loud"], ["attack", "took", "quiet"], ["kill", "failed", "quiet"], ["assault", "done", "loud"], ["raid", "done", "loud"], ["raid", "failed", "loud"], ["raid", "police", "loud"], ["raid", "empty", "loud"], ["takeover", "took", "loud"],
		["takeover", "signed", "loud"], ["takeover", "failed", "loud"], ["neglect", "slipping", ""], ["extort", "paid", "loud"], ["siege", "took", "rival"],
		["siege", "failed", "rival"], ["squeeze", "done", "rival"], ["police", "arrested", ""], ["police", "raided", ""], ["police", "indicted", ""], ["upgrade", "done", "loud"]]

var out_dir := "/tmp/shots"
var main: Node
var view: IsoCityView
var _failed := false


func _ready() -> void:
	EventSystem.muted = true
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	main = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	view = main.city_view
	view.set_mood("Clear day", true)
	view.set_cycle(args.size() > 1 and args[1] == "timeline")
	## Nothing is drawn between pictures, which is much faster without a GPU. It
	## needs --fixed-fps, and must go if the game gets GPU particles.
	RenderingServer.render_loop_enabled = args.size() > 2 and args[2] == "film"       ## for --write-movie
	for k in 10:
		await get_tree().process_frame
	var lots := _lots(CASES.size())
	for i in CASES.size():
		if args.size() > 2 and CASES[i] != ["kill", "done", "quiet"]:
			continue                       ## the film is of the night shooting
		if args.size() < 2 or args[1] == CASES[i][0]:
			await _play(CASES[i], lots[i])
	if args.size() < 2 or args[1] == "week":
		await _whole_week()
	if args.size() < 2 or args[1] == "timeline":
		await _timeline()
	print("WATCH CHECKS ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


## One made-up result, as TurnManager would report it.
func _play(case: Array, lot: Array) -> void:
	var tag := "%s-%s-%s" % case
	var block: Block = lot[0]
	var b: Business = block.businesses[lot[1]]
	var before := WatchStage.looks_now()
	if case[0] in ["torch", "attack"] and case[1] in ["done", "destroyed"]:
		b.status = Business.Status.DESTROYED
		b.soft_respawn = case[0] == "torch"
		b.destroyed_on_turn = GameState.current_turn
	elif case[0] == "trash" or (case[0] == "torch" and case[1] == "failed"):
		b.damaged_until = GameState.current_turn + 2
	elif case[1] == "raided":
		b.status = Business.Status.DESTROYED
		b.destroyed_on_turn = GameState.current_turn
	var wrecked := WatchStage.wreck_of(b)
	var result := {"gang_id": GameState.player_gang_id, "action": case[0], "outcome": case[1], "mode": case[2], "block_id": block.block_id,
			"slot": lot[1], "person_id": GameState.get_player().crews[0].captain.person_id,
			"victim_id": GameState.population.owner_of(b.business_id).id, "text": "", "ok": case[1] not in ["failed", "police", "empty", "slipping"]}
	if case[2] == "rival":
		result.merge({"gang_id": "ai_0", "rival_id": GameState.player_gang_id, "person_id": -1, "mode": "loud"}, true)
	elif case[0] == "police":
		result.merge({"where": [block.block_id, lot[1]], "people": [result["person_id"]] if case[1] == "arrested" else [], "person_id": -1}, true)
	elif case[0] == "neglect":
		b.racket_id = "speakeasy"
		result["person_id"] = -1
	elif case[0] == "extort":
		result["targets"] = [{"block_id": block.block_id, "slot": lot[1], "person_id": result["victim_id"], "outcome": "paid"}]
	result["at"] = 22.0 if case[2] == "quiet" else 9.0
	view.set_cycle(true)
	view.stage.hold([result], before)
	main._show_week({"week": 1, "results": [result], "cash": 0, "heat": 0, "blocks": 0, "businesses": 0})
	_check(tag + ": standing until it happens", view.stage.look_of(b) == "")
	_check(tag + ": the words wait", not main.speaker.visible)
	var shot := 0
	var clock := 0.0
	while not main.speaker.visible and clock < 20.0:
		await get_tree().create_timer(0.15 if case[2] == "quiet" else 0.45).timeout
		clock += 0.15 if case[2] == "quiet" else 0.45
		shot += 1
		if shot > 2:
			await _save("%s-%02d" % [tag, shot])
	var landed := view.zoom
	print("       zoom ", landed, " centre ", view.units_at(view.size * 0.5), " lot ", view.lot_centre_units(block, lot[1]))
	_check(tag + ": the words come, over the place", main.speaker.visible and main.speaker.top_level)
	_check(tag + ": it shows what became of it", view.stage.look_of(b) == wrecked)
	await get_tree().create_timer(1.0).timeout
	await _save(tag + "-talk")
	var at := view.units_at(view.size * 0.5)
	_check(tag + ": the camera is there", at.distance_to(view.lot_centre_units(block, lot[1])) < 1.6)
	_check(tag + ": and closing in", view.zoom > landed)
	RenderingServer.render_loop_enabled = true       ## the newspaper photographs the map
	main.speaker.skip()
	while not main.paper.visible:
		await get_tree().process_frame
	main.paper.close()
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(0.3).timeout


## Real orders through the real button, skipped halfway: nothing is left behind.
func _whole_week() -> void:
	var me := GameState.get_player()
	me.crews[0].actions_left = 9
	main.pane.open({"kind": "crew", "index": 0})
	for id in ["torch", "trash", "intimidate"]:
		for lot in _lots(40):
			if main._lot_problem(id, lot[0], lot[1]) == "":
				main._aim_at(lot[0], lot[1], Vector2.ZERO, id)
				main._confirm_aim()
				break
	_check("orders planned", TurnManager.pending_orders.size() == 3)
	await get_tree().create_timer(1.0).timeout
	var from := view.units_at(view.size * 0.5)
	main._start_week()
	await get_tree().create_timer(4.0).timeout
	_check("someone is out there", not view.stage._men.is_empty())
	main.speaker.next()
	main._start_week()                     ## the big button skips
	RenderingServer.render_loop_enabled = true
	while not main.paper.visible:         ## it borrows the camera for its photographs first
		await get_tree().process_frame
	_check("skipping clears the stage", view.stage._men.is_empty() and view.stage.held.is_empty())
	_check("and gives the camera back", view.units_at(view.size * 0.5).distance_to(from) < 0.5)


## Three things days apart: the clock runs, night comes and goes, the camera
## goes up and comes down on the next one.
func _timeline() -> void:
	if main.paper.visible:                 ## left open by _whole_week
		main.paper.close()
		RenderingServer.render_loop_enabled = false
		await get_tree().create_timer(0.3).timeout
	view.set_cycle(true)
	var lots := _lots(30)
	var me := GameState.player_gang_id
	var who: int = GameState.get_player().crews[0].captain.person_id
	var results: Array = []
	for spec in [["intimidate", "loud", 0, 14.0], ["trash", "quiet", 14, 46.0], ["assault", "loud", 29, 133.0]]:
		var b: Business = lots[spec[2]][0].businesses[lots[spec[2]][1]]
		results.append({"gang_id": me, "action": spec[0], "outcome": "done", "mode": spec[1], "block_id": lots[spec[2]][0].block_id, "slot": lots[spec[2]][1],
				"person_id": who, "victim_id": GameState.population.owner_of(b.business_id).id, "text": "", "ok": true, "at": spec[3]})
	results.insert(2, {"gang_id": me, "action": "event", "outcome": "", "block_id": "", "slot": -1, "text": "", "ok": true, "at": 82.0, "event": {}})
	view.stage.hold(results, WatchStage.looks_now())
	main._show_week({"week": 1, "results": WeekClock.arrange(results, 1), "cash": 0, "heat": 0, "blocks": 0, "businesses": 0})
	var shot := 0
	var widest := 9.0
	var longest := 0
	var turns := 0
	var was_dark := false
	var seen := {}
	while main._reporting and shot < 400:
		await get_tree().create_timer(0.15).timeout
		shot += 1
		widest = minf(widest, view.zoom)
		var dark: bool = view.mood["ambient"].r < 0.6
		turns += int(dark != was_dark)
		was_dark = dark
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		longest = maxi(longest, Time.get_ticks_usec() - t0)
		if main.speaker.visible and not main._scene.is_empty():
			var r: Dictionary = main._scene[0]
			if not seen.has(r["at"]):
				seen[r["at"]] = true
				_check("%s: the clock says so" % WeekClock.text(r["at"]), absf(main._now - r["at"]) < 0.01)
				_check("%s: %s outside" % [WeekClock.text(r["at"]), "dark" if WeekClock.is_night(r["at"]) else "light"], dark == WeekClock.is_night(r["at"]))
		if view.time_flies or shot % 6 == 0:
			await _save("timeline-%03d" % shot)
	_check("three scenes seen", seen.size() == 3)
	_check("the camera went up over the city", widest < 0.6)
	_check("days and nights went by", turns >= 6)
	print("       widest ", widest, " turns ", turns, " longest frame ms ", longest / 1000.0)


## Lots with an owner and a front on a near street, one to a block.
func _lots(n: int) -> Array:
	var out: Array = []
	for block: Block in GameState.grid.blocks.values():
		for i in [5, 3, 4]:
			if out.size() < n and i < block.businesses.size() and not block.is_big():
				var b := block.businesses[i]
				if b.status == Business.Status.NEUTRAL and not b.is_residence() and GameState.population.owner_of(b.business_id) != null and view.lot_side(block, i) in ["pu", "pv"]:
					out.append([block, i])
					break
	return out


func _check(what: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	_failed = _failed or not ok


func _save(shot_name: String) -> void:
	if OS.get_cmdline_user_args().size() > 2:
		return
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	for k in 3:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.get_region(Rect2i(230, 80, 1000, 870)).save_jpg("%s/%s.jpg" % [out_dir, shot_name], 0.85)
	RenderingServer.render_loop_enabled = false
