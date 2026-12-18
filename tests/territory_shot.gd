extends Node
## Renders the painted territory for a visual check: plays Main, hands the
## player and a rival some ground (with a contested seam and a holdout), saves
## screenshots, then takes one more block to show the paint spreading.
## Run: godot --path . res://tests/territory_shot.tscn -- <out_dir>

var out_dir := "/tmp/shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	var main: Node = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	var view: IsoCityView = main.city_view
	view.traffic = false
	var grid := GameState.grid
	var home := _office_block(grid, "player")
	var gx := home.grid_x
	var gy := home.grid_y
	var rival := "ai_0"
	# Player: four blocks round one junction (the gap there must fill in),
	# with a holdout biting into one of them and a neutral shop left in another.
	var all8 := [0, 1, 2, 3, 4, 5, 6, 7]
	_take(grid, gx, gy, all8, "player")
	_take(grid, gx + 1, gy, [0, 1, 4, 5, 6, 7], "player")
	_take(grid, gx, gy + 1, [0, 1, 2, 3, 4, 5, 6], "player")
	_take(grid, gx + 1, gy + 1, [1, 2, 3, 4, 5, 6, 7], "player")
	# Rival pushing in from further east, meeting the player in that block.
	_take(grid, gx + 1, gy, [2, 3], rival)
	_take(grid, gx + 2, gy, all8, rival)
	_take(grid, gx + 2, gy + 1, [0, 1, 7], rival)
	_resist(grid, gx + 1, gy + 1, 0, "player")
	view.redraw_all()
	view.set_mood("Clear day", true)
	await _frames(20)
	view.look_at_units(view.block_centre_units(grid.get_block(gx + 1, gy)), 0.8)
	await _frames(30)
	_shot("paint-day")
	view.look_at_units(view.block_centre_units(grid.get_block(gx + 1, gy)), 0.4)
	await _frames(30)
	_shot("paint-far")
	view.look_at_units(view.block_centre_units(grid.get_block(gx + 1, gy + 1)), 0.8)
	await _frames(30)
	_shot("paint-holdout")
	# Take the rest of the south block: watch it spread.
	_take(grid, gx, gy + 1, [7], "player")
	view.redraw_all()
	await _frames(12)
	_shot("paint-spreading")
	await get_tree().create_timer(2.5).timeout
	_shot("paint-after")
	view.set_mood("Night", true)
	await _frames(8)
	_shot("paint-night")
	print("paint build ms: ", view._turf.build_ms, " size ", view._turf.size)
	get_tree().quit()


func _office_block(grid: CityGrid, gang: String) -> Block:
	for block: Block in grid.blocks.values():
		for b: Business in block.businesses:
			if b.status == Business.Status.FRONT and b.owner_gang_id == gang:
				return block
	return grid.get_block(3, 3)


func _take(grid: CityGrid, x: int, y: int, slots: Array, gang: String) -> void:
	var block := grid.get_block(x, y)
	if block == null:
		return
	for i in slots:
		if i < block.businesses.size() and block.businesses[i].status != Business.Status.FRONT:
			block.businesses[i].status = Business.Status.PAYING
			block.businesses[i].owner_gang_id = gang


func _resist(grid: CityGrid, x: int, y: int, slot: int, against: String) -> void:
	var block := grid.get_block(x, y)
	if block != null and slot < block.businesses.size():
		block.businesses[slot].status = Business.Status.RESISTING
		block.businesses[slot].owner_gang_id = ""
		block.businesses[slot].resisting_against_gang_id = against


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, name])
	print("saved ", name)
