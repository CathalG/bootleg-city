extends Node
## Renders the rackets' beams for a visual check: hands the player and a rival
## some paying shops, a few rackets big and small, and a plain front, then
## saves the city by day, far out and at night. Also checks who gets a beam.
## Run: godot --path . --resolution 1920x1080 res://tests/beams_shot.tscn -- <out_dir>

var out_dir := "/tmp/shots"
var _failed := false


func _ready() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		out_dir = OS.get_cmdline_user_args()[0]
	seed(7)
	var main: Node = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	var view: IsoCityView = main.city_view
	view.set_mood("Clear day", true)
	view.set_cycle(false)
	var grid := GameState.grid
	var hq := Goals.headquarters()
	var x: int = hq[0].grid_x
	var y: int = hq[0].grid_y
	for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		_pay(grid.get_block(x + d.x, y + d.y), "player")
	_pay(grid.get_block(x + 2, y), "ai_0")
	view.redraw_all()
	await _frames(5)
	_check("businesses that only pay get no beam", view._beams.beams.is_empty())
	await _look(view, grid, x, y, 0.62)
	await _shot("beams-0-before")

	_racket(grid.get_block(x, y), "speakeasy", "player")
	_racket(grid.get_block(x + 1, y), "casino", "player")
	_racket(grid.get_block(x, y + 1), "card_games", "player")
	var theirs := _racket(grid.get_block(x + 2, y), "brothel", "ai_0")
	view.redraw_all()
	await _frames(3)
	_check("each of your rackets has a beam, a rival's stays secret", view._beams.beams.size() == 3)
	_check("a new beam climbs", view._beams.beams[0]["grown"] < 1.0)
	theirs.scouted_until["player"] = GameState.current_turn
	view.redraw_all()
	_check("a scouted rival racket shows", view._beams.beams.size() == 4)
	_check("a richer racket's beam is taller", RacketBeams.height_for(700) > RacketBeams.height_for(120))
	await get_tree().create_timer(2.0).timeout
	await _shot("beams-1-day")
	view.paying_trim = false
	view.redraw_all()
	await _frames(5)
	await _shot("beams-1c-buttons")
	view.paying_trim = true
	view.redraw_all()
	for b in grid.get_block(x + 1, y).businesses:
		if b.racket_id == "casino":
			b.racket_seen_on = GameState.current_turn
			GameState.current_turn += 4              ## two weeks past the grace
			view.redraw_all()
			await _frames(5)
			await _shot("beams-1b-neglected")
			GameState.current_turn -= 4
			view.redraw_all()
	await _look(view, grid, x, y, 1.1)
	await _shot("beams-2-near")
	view.paying_trim = false
	view.redraw_all()
	await _frames(5)
	await _shot("beams-2b-near-buttons")
	view.paying_trim = true
	await _look(view, grid, x, y, 0.3)
	await _shot("beams-3-far")
	## Rackets a few blocks out on their own: a new one, and one grown with every upgrade.
	var spots: Array = []
	for block: Block in grid.blocks.values():
		if block.businesses.size() == 8 and absi(block.grid_x - x) + absi(block.grid_y - y) == 4 and block.businesses.all(func(b): return b.status == Business.Status.NEUTRAL):
			spots.append(block)
	for k in 2:
		var b: Business = spots[k * (spots.size() - 1)].businesses[4]
		b.status = Business.Status.PAYING
		b.owner_gang_id = "player"
		_racket(spots[k * (spots.size() - 1)], "gambling_den", "player")
		if k == 1:
			b.racket_growth = RacketCare.FULL_GROWN
			b.upgrades = ["a", "b", "c"] as Array[String]
	view.redraw_all()
	await get_tree().create_timer(2.5).timeout
	await _shot("beams-5-outposts")
	view.set_mood("Night", true)
	await _look(view, grid, x, y, 0.62)
	await _shot("beams-4-night")
	main._set_overlay("heat")
	_check("no beams under another overlay", not view._beams_layer.visible)
	print("BEAM CHECKS ", "FAILED" if _failed else "PASSED")
	get_tree().quit(1 if _failed else 0)


func _pay(block: Block, gang: String) -> void:
	if block == null:
		return
	for b: Business in block.businesses:
		if b.status == Business.Status.NEUTRAL:
			b.status = Business.Status.PAYING
			b.owner_gang_id = gang


## Open a racket behind the block's first business that isn't a front yet.
func _racket(block: Block, id: String, gang: String) -> Business:
	for b: Business in block.businesses:
		if b.status == Business.Status.PAYING and b.owner_gang_id == gang:
			b.status = Business.Status.FRONT
			b.racket_id = id
			return b
	return null


func _look(view: IsoCityView, grid: CityGrid, x: int, y: int, z: float) -> void:
	view.look_at_units(view.block_centre_units(grid.get_block(x, y)) + Vector2(1.5, 0), z)
	view.redraw_all()
	await _frames(10)


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	_failed = _failed or not ok


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, shot_name])
