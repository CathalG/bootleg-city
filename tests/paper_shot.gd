extends Node
## Pictures of the end of the week: a quiet one, a violent one, one with
## arrests, and a night edition.
## Run: godot --path . --resolution 1920x1080 res://tests/paper_shot.tscn -- <out_dir>

var out_dir := "/tmp/shots"
var main: Node


func _ready() -> void:
	EventSystem.muted = true
	if OS.get_cmdline_user_args().size() > 0:
		out_dir = OS.get_cmdline_user_args()[0]
	main = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	main.city_view.set_mood("Clear day", true)
	main.city_view.set_cycle(false)
	var me := GameState.get_player()
	me.cash = 5000
	await _week("paper-quiet")
	await _week("paper-prohibition")
	_act("torch", 0)
	_act("kill", 1)
	_act("assault", 2)
	_act("trash", 3)
	_act("open_business", 4)
	_act("donate", 5, "church")
	main._start_week()
	await _shot("paper-reporting")
	await _week("paper-violent", false)
	main.city_view.set_mood("Night", true)
	me.heat = 85.0
	await _week("paper-arrests")
	main.pane.open({"kind": "week"})
	await _shot("paper-pane")
	get_tree().quit()


## Order straight into the plan, on the nth shop that will take it.
func _act(action: String, n: int, option := "") -> void:
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			var b: Business = block.businesses[i]
			if b.is_residence() or main._lot_problem(action, block, i) != "" or GameState.population.owner_of(b.business_id) == null:
				continue
			if n == 0:
				TurnManager.pending_orders.append({"type": "act", "action": action, "block_id": block.block_id, "slot": i, "cost": 0, "crew_id": "", "option": option})
				return
			n -= 1


func _week(shot_name: String, start := true) -> void:
	if start:
		main._start_week()
		if main.pane.page["kind"] == "danger":   ## it asks once when the week could finish you
			main._start_week()
	if main._reporting:
		main.speaker.skip()
	while not main.paper.visible:
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	await _shot(shot_name)
	main.paper.close()
	await _frames(2)


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, shot_name])
