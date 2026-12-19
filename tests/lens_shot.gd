extends Node
## Renders the lens pane for a visual check: plays Main, gives the player a
## few businesses, a racket and some orders, then shots each lens and the
## picked-thing card. Run: godot --path . res://tests/lens_shot.tscn -- <out_dir>

var out_dir := "/tmp/shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	var main: Node = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	var view: IsoCityView = main.city_view
	var grid := GameState.grid
	var me := GameState.get_player()
	me.cash = 20000
	var home := _office_block(grid)
	var office := -1
	for i in home.businesses.size():
		var b: Business = home.businesses[i]
		if b.is_front():
			office = i
		elif b.status != Business.Status.DESTROYED and not b.is_residence():
			b.status = Business.Status.PAYING
			b.owner_gang_id = me.gang_id
	home.businesses[office].racket_id = "speakeasy"
	# a second front with no racket, for the pairing tip
	for i in home.businesses.size():
		var b: Business = home.businesses[i]
		if i != office and not b.is_residence() and b.status == Business.Status.PAYING:
			b.status = Business.Status.FRONT
			b.garrison_strength = 3
			break
	view.redraw_all()
	# orders: an upgrade, a fortify, an assault next door
	main._order_from_card("fortify", home, office, Vector2(600, 400))
	main._order_from_card("upgrade", home, office, Vector2(600, 400))
	for adj: Block in grid.get_adjacent_blocks(home.grid_x, home.grid_y):
		for i in adj.businesses.size():
			if ActionSystem.business_problem("assault", adj, i, me) == "":
				main._order_from_card("assault", adj, i, Vector2(600, 400))
				break
		if TurnManager.pending_orders.size() >= 3:
			break
	main._refresh_all()
	view.set_mood("Clear day", true)
	main._zoom_to_lot(home, office)
	main.lens.show_business(home, office)
	main.lens.open_lens("businesses")
	await _frames(20)
	await _shot("lens-businesses")
	main.lens.open_lens("personnel")
	main.lens.show_person(me.crews[0].captain.person_id)
	await _frames(10)
	await _shot("lens-personnel")
	(main.lens.context_box.get_child(0) as LensCard).set_more(true)
	await _frames(10)
	await _shot("lens-personnel-more")
	main.lens.open_lens("orders")
	main.lens.show_order(0)
	await _frames(10)
	await _shot("lens-orders")
	print("orders: ", TurnManager.pending_orders.size())
	for o in TurnManager.pending_orders:
		print("  ", o.get("action"), " gangster ", o.get("gangster_id"))
	main._on_end_turn_pressed()
	await _frames(10)
	main._hide_summary()
	await _frames(30)
	await _shot("lens-last-week")
	main.lens.open_lens("personnel", "recruits")
	await _frames(10)
	await _shot("lens-recruits")
	main.lens.open_lens("personnel", "crew:" + me.crews[0].crew_id)
	main.lens.show_person(me.crews[0].captain.person_id)
	(main.lens.context_box.get_child(0) as LensCard).set_more(true)
	await _frames(10)
	await _shot("lens-after-week")
	get_tree().quit()


func _office_block(grid: CityGrid) -> Block:
	for block: Block in grid.blocks.values():
		for b: Business in block.businesses:
			if b.status == Business.Status.FRONT and b.owner_gang_id == GameState.player_gang_id:
				return block
	return grid.get_block(3, 3)


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, name])
	print("saved ", name)
