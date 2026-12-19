extends Node
## Paints an extortion order across the player's neighbourhood with simulated
## mouse drags: checks the brush stops at the crew's action limit, that a
## right-click de-paints, and saves screenshots (painting / out of actions).
## Run: godot --path . res://tests/extort_paint_shot.tscn -- <out_dir>

var out_dir := "/tmp/shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	var main: Node = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(20)
	var view: IsoCityView = main.city_view
	view.traffic = false
	main._on_extort_pressed()
	await _frames(4)
	var area: ExtortArea = main.extort_area
	print("extort open: ", area.visible, " room ", area.room, " valid blocks ", area.valid.size())
	# Paint a stroke through every valid lot, nearest the home first.
	var pts: Array[Vector2] = []
	for bid in area.valid:
		var block: Block = GameState.grid.blocks[bid]
		for slot in area.valid[bid]:
			pts.append(view.lot_screen(block, slot))
	var home := view.size * 0.5
	pts.sort_custom(func(a, b): return a.distance_to(home) < b.distance_to(home))
	_press(area, pts[0], MOUSE_BUTTON_LEFT, true)
	_move(area, pts[0] + Vector2(10, 0))
	for p in pts.slice(0, 12):
		_move(area, p)
	await _frames(3)
	_shot("extort-painting")
	_press(area, pts[min(11, pts.size() - 1)], MOUSE_BUTTON_LEFT, false)
	await _frames(3)
	print("picks ", area.picks.size(), " of room ", area.room, " full ", area.is_full())
	var ok := area.picks.size() <= area.room
	_shot("extort-full")
	# Right-click de-paints the first pick.
	var first: Dictionary = area.picks[0]
	var at := view.lot_screen(GameState.grid.blocks[first["block_id"]], first["slot"])
	_press(area, at, MOUSE_BUTTON_RIGHT, true)
	_press(area, at, MOUSE_BUTTON_RIGHT, false)
	var gone := not area.is_picked(first["block_id"], first["slot"])
	print("right-click de-painted: ", gone, " still open: ", area.visible)
	print("PAINT CHECKS ", "PASSED" if ok and gone and area.visible else "FAILED")
	get_tree().quit()


func _press(area: ExtortArea, p: Vector2, button: int, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	e.position = p
	area.handle_input(e)


func _move(area: ExtortArea, p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	area.handle_input(e)


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])
