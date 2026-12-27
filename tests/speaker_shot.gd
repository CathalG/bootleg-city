extends Node
## Pictures of the speaker pane on the game screen: a captain, a building's
## owner, a frightened one, an order taken on, and the week being talked through,
## arrests and all.
## Run: godot --path . --resolution 1920x1080 res://tests/speaker_shot.tscn -- <out_dir>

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
	main.pane.open({"kind": "crew", "index": 0})
	await _shot("captain")
	var spot := []
	for block: Block in GameState.grid.blocks.values():
		for i in block.businesses.size():
			if spot.is_empty() and main._lot_problem("assault", block, i) == "" and not block.businesses[i].is_residence() and GameState.population.owner_of(block.businesses[i].business_id) != null:
				spot = [block, i]
	main.pane.open({"kind": "lot", "block": spot[0], "slot": spot[1]})
	await _shot("owner")
	spot[0].fear[me.gang_id] = 0.8
	main.pane.open({"kind": "person", "id": GameState.population.owner_of(spot[0].businesses[spot[1]].business_id).id})
	await _shot("owner-feared")
	main.pane.open({"kind": "lot", "block": spot[0], "slot": spot[1]})
	main._on_action_picked("assault")
	main._confirm_aim()
	await _shot("accepted")
	main._on_action_picked("donate")
	main._on_option_chosen(0)
	main._options.hide()
	main._confirm_aim()
	me.heat = 85.0          ## enough for arrests
	main._start_week()
	await _shot("week-1")
	var n: int = main.speaker._queue.size()
	for i in n - 1:
		main.speaker.next()
		await _shot("week-%d" % (i + 2))
	get_tree().quit()


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, shot_name])
