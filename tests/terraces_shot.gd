extends Node
## Terraced rows, corner buildings and their backs, for a visual check: plays
## Main and shoots a few blocks up close by day, plus the spots given on the
## command line as u,v,zoom triples.
## Run: godot --path . res://tests/terraces_shot.tscn -- <out_dir> [u,v,zoom ...]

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
	var spots := {"centre": Vector2(n * 0.5, n * 0.5), "near": Vector2(n * 0.7, n * 0.75), "far": Vector2(n * 0.3, n * 0.3)}
	for k in range(1, args.size()):
		var p: PackedStringArray = args[k].split(",")
		spots["spot%d" % k] = Vector3(float(p[0]), float(p[1]), float(p[2]))
	var terr := 0
	var backs := 0
	var ranked := []
	for block: Block in view.grid.blocks.values():
		var here := 0
		for i in mini(8, block.businesses.size()):
			var art := view._art_at(block, i)
			if art.begins_with("terraces/"):
				terr += 1
				here += 1
				if art.ends_with("_back"):
					backs += 1
		ranked.append([here, block])
	ranked.sort_custom(func(a, b): return a[0] > b[0])
	for r in 3:
		spots["terraced-%d" % r] = Vector3(view.block_centre_units(ranked[r][1]).x, view.block_centre_units(ranked[r][1]).y, 3.0)
	print("terraced lots ", terr, " of which backs ", backs)
	for k: String in spots:
		var s = spots[k]
		if s is Vector3:
			view.look_at_units(Vector2(s.x, s.y), s.z)
		else:
			view.look_at_units(s, 1.4)
		await _frames(8)
		await _shot(k)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(shot_name + ".png"))
