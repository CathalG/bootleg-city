extends Node
## Citizens on the streets, for a visual check: plays Main, runs the city
## clock from early morning through rush hour, midday, evening and night,
## saving a screenshot and the street counts at each.
## Run: godot --path . res://tests/citizens_shot.tscn -- <out_dir>

var out_dir := "/tmp/shots"
var view: IsoCityView


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var main: Node = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	view = main.city_view
	await _frames(5)
	var cit := view.citizens
	print("citizens: ", cit._people.size(), " doors ", cit._doors.size(), " stops ", cit._stops.size())
	cit.test_clock = 6.4
	cit._clock = 6.4
	cit._plan_day()
	Engine.time_scale = 4.0
	var junction := Vector2(view._street_mid(3), view._street_mid(3))
	for stop in [[7.0, "Clear day", "early"], [7.6, "Clear day", "rush"], [8.3, "Morning fog", "rush2"], [12.5, "Clear day", "midday"],
			[17.6, "Golden dusk", "home-time"], [21.5, "Night", "night"], [23.0, "Night", "late"]]:
		while cit.test_clock < stop[0]:
			await _frames(1)
		view.set_mood(stop[1], true)
		var focus := junction
		if stop[0] > 20.0:
			# the busiest door: where the night crowd stands
			var count := {}
			for w in cit.walkers:
				if w["state"] == "loiter":
					var id: String = w["to"]["door"]
					count[id] = count.get(id, 0) + 1
			var best := ""
			for id in count:
				if best == "" or count[id] > count[best]:
					best = id
			if best != "":
				focus = cit._doors[best]["pos"]
				print("crowd at ", cit._doors[best]["name"], ": ", count[best])
		view.look_at_units(focus, 2.0)
		view._apply_camera()
		await _frames(20)
		print("near zoom ", view.zoom, " layer ", view._ground_layer.scale, " pan ", view.pan, " size ", view.size)
		await _shot(stop[2] + "-near")
		view.look_at_units(junction + Vector2(4, 4), 0.55)
		await _frames(20)
		await _shot(stop[2])
		print(stop[2], " zoom ", view.zoom, " ", cit.stats(), " step ms ", cit.step_ms, " process ms ", view.last_process_ms)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
