extends Node
## Opens the pane on a front with each racket in turn, for a visual check of the
## back room picture and takings. Fails if a racket has no picture, or if a
## rival's racket shows before anyone has scouted it.
## Run: godot --path . --resolution 1920x1080 res://tests/racket_shot.tscn -- <out_dir>


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/shots"
	DirAccess.make_dir_recursive_absolute(out)
	var main: Node = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	RenderingServer.render_loop_enabled = false      ## nothing to see until a page is open
	for k in 30:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	var pane: DetailPane = main.pane
	var hq := Goals.headquarters()
	var block: Block = hq[0]
	var b: Business = block.businesses[hq[1]]
	var was := [b.racket_id, b.owner_gang_id]
	var failed := false
	for id in RacketDefs.TABLE:
		b.racket_id = id
		pane.open({"kind": "lot", "block": block, "slot": hq[1]})
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().get_region(Rect2i(1460, 80, 460, 874)).save_png("%s/%s.png" % [out, id])
		var ok := RacketDefs.picture(id) != null and _scenes(pane) == 1
		print("  ", "ok   " if ok else "FAIL ", id)
		failed = failed or not ok
	b.owner_gang_id = "somebody_else"
	pane.open({"kind": "lot", "block": block, "slot": hq[1]})
	await get_tree().process_frame
	var hidden := _scenes(pane) == 0
	print("  ", "ok   " if hidden else "FAIL ", "a rival's back room stays hidden")
	b.racket_id = was[0]
	b.owner_gang_id = was[1]
	failed = failed or not hidden
	print("RACKET PICTURES ", "FAILED" if failed else "PASSED")
	get_tree().quit(1 if failed else 0)


func _scenes(pane: DetailPane) -> int:
	return pane.find_children("*", "Control", true, false).filter(func(c): return c is Deco.Picture and c.kind == "scene" and not c.is_queued_for_deletion()).size()
