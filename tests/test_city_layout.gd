extends Node
## Headless check of the neighbourhood layout (CityGrid zones and block shapes):
##   godot --headless --path . res://tests/test_city_layout.tscn
## Exit 1 if any check fails.

var failures: Array[String] = []


func _ready() -> void:
	for s in [1925, 7, 31337]:
		_check(s)
	if failures.is_empty():
		print("\nALL LAYOUT CHECKS PASSED")
		get_tree().quit(0)
	else:
		for f in failures:
			printerr("FAIL: ", f)
		get_tree().quit(1)


func _expect(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures.append(what)


func _check(world_seed: int) -> void:
	print("seed ", world_seed)
	var gs: Node = get_node("/root/GameState")
	gs.reset_new_game(world_seed)
	var grid: CityGrid = gs.grid
	var zones := {}
	var shapes := {}
	var types := {}
	for b: Block in grid.blocks.values():
		zones[b.zone] = zones.get(b.zone, 0) + 1
		var sk: String = Block.Shape.keys()[b.shape]
		shapes[sk] = shapes.get(sk, 0) + 1
		match b.shape:
			Block.Shape.PARK, Block.Shape.ANNEX:
				_expect(b.businesses.is_empty(), "%s %s holds no businesses" % [sk, b.block_id])
			Block.Shape.LANDMARK, Block.Shape.DOUBLE:
				_expect(b.businesses.size() == 1, "%s %s is one building" % [sk, b.block_id])
			_:
				if b.businesses.size() != 8:
					_expect(false, "street block %s has 8 lots" % b.block_id)
		for biz in b.businesses:
			var k: String = Business.EconType.keys()[biz.econ_type]
			types[k] = types.get(k, 0) + 1
		if b.shape == Block.Shape.DOUBLE:
			var p: Block = grid.blocks.get(b.partner_id)
			_expect(p != null and p.shape == Block.Shape.ANNEX and p.partner_id == b.block_id, "double block %s pairs with its annex" % b.block_id)
			_expect(p != null and absi(p.grid_x - b.grid_x) + absi(p.grid_y - b.grid_y) == 1, "annex is next door")
			_expect(p != null and p.grid_x + p.grid_y < b.grid_x + b.grid_y, "the double's building lives in the front block")
	print("  zones ", zones)
	print("  shapes ", shapes)
	for z in ["tenement", "offices", "nightlife", "docks"]:
		_expect(zones.get(z, 0) > 0, "zone %s exists" % z)
	_expect(shapes.get("PARK", 0) >= 2, "at least two parks")
	_expect(shapes.get("DOUBLE", 0) == 1 and shapes.get("ANNEX", 0) == 1, "one double block")
	_expect(types.get("CHURCH", 0) >= 2, "churches placed")
	_expect(types.get("FACTORY", 0) == 1, "one factory")
	_expect(types.get("WAREHOUSE", 0) > 0, "dock warehouses rolled")
	for x in grid.width:
		if grid.get_block(x, 0).zone != "docks":
			_expect(false, "waterfront block %d,0 is docks" % x)
	# leanings: homes heavy in tenements, nightclubs heavy in nightlife
	var share := func(zone: String, pred: Callable) -> float:
		var n := 0
		var hit := 0
		for b: Block in grid.blocks.values():
			if b.zone != zone or b.shape != Block.Shape.STREET:
				continue
			for biz in b.businesses:
				n += 1
				hit += int(pred.call(biz))
		return hit / float(maxi(n, 1))
	var homes_t: float = share.call("tenement", func(biz): return biz.is_residence())
	var homes_o: float = share.call("offices", func(biz): return biz.is_residence())
	print("  homes share: tenement %.2f, offices %.2f" % [homes_t, homes_o])
	_expect(homes_t > homes_o, "tenements hold more homes than offices")
	# starting offices still land on street blocks
	for b: Block in grid.blocks.values():
		for biz in b.businesses:
			if biz.econ_type == Business.EconType.OFFICE:
				_expect(b.shape == Block.Shape.STREET, "gang office %s on a street block" % b.block_id)
	# people: nobody lives in a park, the big buildings hire staff
	var pop = gs.population
	if pop != null:
		var staffed := 0
		for b: Block in grid.blocks.values():
			if b.is_big():
				staffed += pop.staff_by_business.get(b.businesses[0].business_id, []).size()
			if b.shape == Block.Shape.PARK:
				var living := 0
				for p in pop.people:
					if p.home_block_id == b.block_id:
						living += 1
				_expect(living == 0, "nobody lives in park %s" % b.block_id)
		print("  staff in big buildings: ", staffed)
		_expect(staffed > 20, "big buildings employ people")
