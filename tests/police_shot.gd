extends Node
## The police, for a visual check: a station by day and night with its page in
## the pane, an officer on his beat close up, and the whole map with every
## officer on the streets ringed.
## Run: godot --fixed-fps 60 --path . --resolution 1920x1080 res://tests/police_shot.tscn -- <out_dir>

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
	view.set_cycle(false)
	view.set_mood("Clear day", true)
	var cit := view.citizens
	await _frames(60)
	var where := {}
	for s in GameState.population.police.stations:
		for block: Block in GameState.grid.blocks.values():
			for i in block.businesses.size():
				if block.businesses[i].business_id == s:
					where[s] = [block, i]
	var spot: Array = where.values()[0]
	main.pane.open({"kind": "lot", "block": spot[0], "slot": spot[1]})
	view.look_at_units(cit._doors[spot[0].businesses[spot[1]].business_id]["pos"], 1.6)
	await _frames(20)
	await _shot("station")
	var best := {}
	for tries in 60:
		best = _in_plain_view()
		if not best.is_empty():
			break
		await _frames(30)
	if not best.is_empty():
		main.pane.open({"kind": "person", "id": best["pid"]})
		view.look_at_units(best["pos"], 3.0)
		await _frames(15)
		print(cit.describe(best))
		await _shot("officer")
	view.set_mood("Night", true)
	view.look_at_units(cit._doors[spot[0].businesses[spot[1]].business_id]["pos"], 1.6)
	await _frames(15)
	await _shot("station-night")
	view.set_mood("Clear day", true)
	view.look_at_units(Vector2(21, 21), 0.35)
	await _frames(15)
	var rings := Rings.new()
	rings.view = view
	add_child(rings)
	await _frames(3)
	await _shot("everyone")
	get_tree().quit()


## An officer walking a near side of his block, where no building hides him.
func _in_plain_view() -> Dictionary:
	for w in view.citizens.walkers:
		if w.get("then", "") != "patrol" or w["state"] != "walk":
			continue
		for block: Block in GameState.grid.blocks.values():
			var at: Vector2 = w["pos"] - view._origin(block)
			if at.y > 0.4 and at.y < 2.6 and at.x > 3.0 and at.x < 3.3 and w["head"].y > 0.5:
				return w
	return {}


func _frames(n: int) -> void:
	## Only the last few frames before a picture are drawn: quicker without a
	## GPU, and right only with --fixed-fps.
	RenderingServer.render_loop_enabled = false
	for i in n:
		if i == n - 5:
			RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))


class Rings extends Node2D:
	var view: IsoCityView

	func _draw() -> void:
		var n := 0
		for w in view.citizens.walkers:
			if view.citizens._people[w["ci"]].has("lap"):
				n += 1
				var p := view.to_screen(view.world(w["pos"].x, w["pos"].y))
				draw_arc(view.global_position + p, 11.0, 0, TAU, 20, Color(0.3, 0.7, 1.0), 3.0)
		print("officers on the streets: ", n)
