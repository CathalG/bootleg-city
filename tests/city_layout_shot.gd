extends Node
## Neighbourhood layout, for a visual check: plays Main and shoots the whole
## city, the docks (water, piers, boats, pier warehouse), the motorway, a
## park, a church and the factory, by day and by night.
## Run: godot --path . res://tests/city_layout_shot.tscn -- <out_dir>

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
	await _frames(30)
	var grid := view.grid
	var spots := {}
	for b: Block in grid.blocks.values():
		var c := view.block_centre_units(b)
		match b.shape:
			Block.Shape.DOUBLE: spots["docks"] = c + Vector2(-2.0, -2.5)
			Block.Shape.PARK: spots["park"] = c
			Block.Shape.LANDMARK:
				if b.businesses[0].econ_type == Business.EconType.CHURCH:
					spots["church"] = c
				else:
					spots["factory"] = c
	for b in view.harbour.boats:
		if b["mode"] == "moored" and b["kind"] != "steamer":
			spots["pier"] = b["pos"]
	spots["motorway"] = Vector2(view.city_span() * 0.45, view._street_mid(grid.motorway_line))
	print("spots ", spots)
	for b in view.harbour.boats:
		print("boat ", b["kind"], " ", b["mode"], " ", b["pos"], " hidden ", b["hidden"])
	for mood in ["Clear day", "Night"]:
		view.set_mood(mood, true)
		await _frames(5)
		var tag: String = mood.replace(" ", "-")
		view.fit_city()
		await _frames(4)
		await _shot(tag + "-city")
		for k: String in spots:
			view.look_at_units(spots[k], 1.3)
			await _frames(6)
			await _shot(tag + "-" + k)
	view.look_at_units(spots["docks"], 0.7)
	await _frames(6)
	await _shot("Night-docks-wide")
	print("process ms ", view.last_process_ms)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(shot_name + ".png"))
