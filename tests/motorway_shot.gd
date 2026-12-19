extends Node
## Cars on the elevated motorway, for a visual check: plays Main, looks along
## the deck up close in a few places and shoots a short burst of frames at each.
## Run: godot --path . res://tests/motorway_shot.tscn -- <out_dir>

var out_dir := "/tmp/shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var main: Node = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	var view: IsoCityView = main.city_view
	view.set_cycle(false)
	view.set_mood("Clear day", true)
	await _frames(30)
	var n := view.city_span()
	var m := view._street_mid(view.grid.motorway_line)
	for f in [0.3, 0.6]:
		view.look_at_units(Vector2(n * f, m), 2.6)
		for k in 4:
			await _frames(12)
			await _shot("deck-%d-%d" % [int(f * 10), k])
	# the setts street under the deck and its junctions, and a lit junction's kerb corners
	view.look_at_units(Vector2(n * 0.45, m + 1.2), 1.6)
	await _frames(8)
	await _shot("under-deck")
	for j: Vector2i in view._signal_list():
		view.look_at_units(Vector2(view._street_mid(j.x), view._street_mid(j.y)), 3.0)
		await _frames(8)
		await _shot("signals")
		break
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(shot_name + ".png"))
