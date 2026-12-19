extends Node
## The city beyond the map's edge, for a visual check: plays Main and shoots
## the whole map with its outskirts, each side's edge up close (the -u and +u
## sides, the +v side, the far shore across the harbour, the motorway running
## off into the dark), by day and by night, and once zoomed all the way out.
## Run: godot --path . res://tests/outskirts_shot.tscn -- <out_dir>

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
	await _frames(60)
	var n := view.city_span()
	var m := view._street_mid(view.grid.motorway_line)
	var spots := {
		"left": Vector2(-2.0, n * 0.55),
		"right": Vector2(n + 2.0, n * 0.45),
		"front": Vector2(n * 0.5, n + 2.0),
		"corner": Vector2(n + 1.0, n + 1.0),
		"far-shore": Vector2(n * 0.4, -8.0),
		"harbour-end": Vector2(n + 3.0, -3.0),
		"motorway-end": Vector2(-3.0, m),
	}
	for mood in ["Clear day", "Night"]:
		view.set_mood(mood, true)
		await _frames(5)
		var tag: String = mood.replace(" ", "-")
		view.fit_city()
		await _frames(4)
		await _shot(tag + "-city")
		for k: String in spots:
			view.look_at_units(spots[k], 0.9)
			await _frames(6)
			await _shot(tag + "-" + k)
	view.set_mood("Clear day", true)
	view.look_at_units(Vector2(n * 0.5, n * 0.45), 0.15)
	await _frames(6)
	await _shot("Clear-day-zoomed-out")
	var out := 0
	for car in view._cars:
		if not car.get("tram", false) and not view._in_city(car["from"]):
			out += 1
	print("cars ", view._cars.size(), " outside ", out, " process ms ", view.last_process_ms)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(shot_name + ".png"))
