extends Node
## Pictures of the heat warning and the endings.
## Run: godot --path . --resolution 1920x1080 res://tests/ending_shot.tscn -- <out_dir>

var out_dir := "/tmp/shots"


func _ready() -> void:
	EventSystem.muted = true
	if OS.get_cmdline_user_args().size() > 0:
		out_dir = OS.get_cmdline_user_args()[0]
	var main: Node = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	var me := GameState.get_player()
	me.heat = 88.0
	main._start_week()
	await _shot("ending-warning")
	main.pane.open({"kind": "heat"})
	await _shot("ending-heat")
	me.heat = 95.0
	main._start_week()
	main._start_week()
	if main._reporting:
		main.speaker.skip()
	while not main.paper.visible:
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	await _shot("ending-paper")
	main.paper.close()
	await _shot("ending-indicted")
	me.downfall = "rivals"
	me.downfall_by = "ai_0"
	main.ending.present()
	await _shot("ending-rivals")
	get_tree().quit()


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, shot_name])
