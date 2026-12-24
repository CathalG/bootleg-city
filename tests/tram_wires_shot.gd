extends Node
## Overhead tram wires, for a visual check: plays Main and shoots a tram under
## its wires close up, an avenue crossing, and the city zoomed out, by day and night.
## Run: godot --path . res://tests/tram_wires_shot.tscn -- <out_dir>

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
	await _frames(10)
	print("overhead items: ", view._overhead().size())
	var tram: Dictionary = {}
	for car in view._cars:
		var edge: bool = car.get("tram", false) and (car["line"] < 2.0 or car["line"] > view.city_span() - 2.0)
		if car.get("tram", false) and not edge:
			tram = car
			break
	# a junction where two avenues cross, both open
	var count := maxi(view.grid.width, view.grid.height)
	var crossing := Vector2(view._street_mid(int(round(count * 0.3))), view._street_mid(int(round(count * 0.3))))
	for mood in ["Clear day", "Night"]:
		view.set_mood(mood, true)
		if not tram.is_empty():
			view.look_at_units(view._car_units(tram), 3.0)
			Engine.time_scale = 0.0
			await _frames(3)
			var at := view._car_units(tram)
			var tex: Texture2D = view._car_tex["tram/along-u" if tram["axis"] == 0 else "tram/along-v"]
			var sc := IsoCityView.UNIT_W * IsoCityView.TRAM_WIDTH / tex.get_width()
			var p := IsoCityView.world(at.x, at.y)
			var top := p + Vector2(-IsoCityView.UNIT_W * IsoCityView.TRAM_WIDTH * 0.5, -tex.get_height() * sc * 0.62)
			print("tram axis ", tram["axis"], " dir ", tram["dir"], " zoom ", view.zoom, " origin ", view.global_position, " centre ", view.to_screen(p), " sprite top-left ", view.to_screen(top), " px ", sc * view.zoom)
			await _shot(mood.replace(" ", "-") + "-tram")
			Engine.time_scale = 1.0
		view.look_at_units(crossing, 1.6)
		await _frames(3)
		await _shot(mood.replace(" ", "-") + "-crossing")
		view.look_at_units(crossing, 0.55)
		await _frames(3)
		await _shot(mood.replace(" ", "-") + "-far")
	print("process ms ", view.last_process_ms)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(shot_name + ".png"))
