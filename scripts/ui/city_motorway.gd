extends RefCounted
class_name CityMotorway
## The elevated motorway: a concrete deck on piers running the length of the
## city along the street line grid.motorway_line, with traffic in four lanes
## (two each way) on top. The street underneath stays open.
##
## The deck is cut into short pieces and the cars on it are sorted into the
## same per-depth gap layers as street traffic, so buildings in front of the
## motorway cover it and buildings behind it are covered by it. Deck and piers
## are Gemini sprites when present: the deck as DECK_PIECES slices of one
## section (sprites/motorway/deck-N.png + deck.json, cut by
## cut_placeholder_sheets.py) repeated along the road, piers from pier.png;
## else painted in code (CityPlaceholders).

var view: IsoCityView
var cars: Array[Dictionary] = []     ## {u, lane (v offset), dir, speed, kind}
var _items: Array = []               ## [gap, depth, item, world rect]: deck pieces and piers
var _items_for: CityGrid = null
var _deck: Array = []                ## [texture, image px of the piece's (0,0,0), k]
var _pillar: Array = []
var _deck_art: Array = []            ## [[texture, image px of the slice's start on the road's middle line]] in order
var _deck_k := 1.0                   ## deck art image px per world px
var _deck_len := CityPlaceholders.DECK_PIECE
var fascia := CityPlaceholders.DECK_FASCIA   ## world px from the road surface to the bottom of the deck

const ART_PIER := "res://assets/art/sprites/motorway/pier.png"
const ART_DECK := "res://assets/art/sprites/motorway/"
const LANES := [-0.64, -0.21, 0.21, 0.64]    ## across the deck from its middle, on the painted lanes (road half-width ~0.85); +v lanes drive +u
const LANE_SPEED := [1.7, 1.25, 1.25, 1.7]   ## lots per second: fast lanes on the outside
const CAR_SPACING := 3.2                      ## lots between cars in a lane, on average
const DECK_AFTER := 50.0                      ## deck pieces sort after everything else in their gap
const CARS_AFTER := 60.0                      ## and the cars on them after the deck


func build_sprites() -> void:
	var d := CityPlaceholders.deck_piece()
	_deck = [view._sprite_from(d[0]), d[1], d[2]]
	var f := FileAccess.open(ART_DECK + "deck.json", FileAccess.READ)
	var meta = JSON.parse_string(f.get_as_text()) if f != null else null
	if meta is Dictionary:
		for i in meta["pieces"].size():
			var path := "%sdeck-%d.png" % [ART_DECK, i + 1]
			if not ResourceLoader.exists(path):
				_deck_art.clear()
				break
			var o: Array = meta["pieces"][i]
			_deck_art.append([view._sprite(path), Vector2(o[0], o[1])])
		if not _deck_art.is_empty():
			_deck_k = meta["k"]
			_deck_len = meta["piece"]
			fascia = meta["fascia"]
	var p := CityPlaceholders.deck_pillar(IsoCityView.MOTOR_H - fascia)
	if ResourceLoader.exists(ART_PIER):
		var t: Texture2D = load(ART_PIER)
		var img := t.get_image()
		## drop-in pier: foot at the bottom middle, its cap just under the deck's beam
		var k := img.get_height() * 0.97 / (IsoCityView.MOTOR_H - fascia + 2.0)
		_pillar = [view._sprite_from(img), Vector2(img.get_width() * 0.5, img.get_height() * 0.97), k]
	else:
		_pillar = [view._sprite_from(p[0]), p[1], p[2]]


func line() -> int:
	return view.grid.motorway_line if view.grid != null else -1


func mid() -> float:
	return view._street_mid(line())


## Static pieces (deck and piers) for _sort_movers.
func items() -> Array:
	var grid := view.grid
	if _items_for == grid or _deck.is_empty():
		return _items
	_items_for = grid
	_items.clear()
	var k := line()
	if k < 0:
		return _items
	var m := mid()
	var span := view._span()
	# deck pieces: the Gemini section's slices in turn, else the painted piece
	if not _deck_art.is_empty():
		var j := 0
		var reach := view.out_reach()   ## on past the map both ways, into the dark
		var at := -reach
		while at < span + reach - 0.001:
			var art: Array = _deck_art[j % _deck_art.size()]
			var t: Texture2D = art[0]
			var p := IsoCityView.world(at, m) - Vector2(0, IsoCityView.MOTOR_H)
			var r := Rect2(p - art[1] / _deck_k, t.get_size() / _deck_k)
			var centre := Vector2(at + _deck_len * 0.5, m)
			var light := view.edge_light(centre)
			if light > 0.01:
				_items.append([view._mover_gap(centre), centre.x + centre.y + DECK_AFTER, {"tex": t, "rect": r, "flip": false, "light": light}, r])
			at += _deck_len
			j += 1
	var tex: Texture2D = _deck[0]
	var o: Vector2 = _deck[1]
	var sc: float = _deck[2]
	var size := tex.get_size() / sc
	var piece := CityPlaceholders.DECK_PIECE
	# on past the map both ways, into the dark (IsoCityView.edge_light dims each piece)
	var reach := view.out_reach()
	var u := -reach if _deck_art.is_empty() else span + reach
	while u < span + reach - 0.001:
		var p := IsoCityView.world(u, m) - Vector2(0, IsoCityView.MOTOR_H)
		var r := Rect2(p - o / sc, size)
		var centre := Vector2(u + piece * 0.5, m)
		var light := view.edge_light(centre)
		if light > 0.01:
			_items.append([view._mover_gap(centre), centre.x + centre.y + DECK_AFTER, {"tex": tex, "rect": r, "flip": false, "light": light}, r])
		u += piece
	# piers on both kerbs, three to a block
	var ptex: Texture2D = _pillar[0]
	var po: Vector2 = _pillar[1]
	var ps: float = _pillar[2]
	var psize := ptex.get_size() / ps
	var w: float = view._lw[k]
	var rings := IsoCityView.OUT_RINGS
	for seg in range(-rings, maxi(grid.width, grid.height) + rings):
		for f in [0.5, 1.5, 2.5]:
			for c in [view._ls[k] + 0.2, view._ls[k] + w - 0.2]:
				var at := Vector2(view.cell_start(seg) + f, c)
				var light := view.edge_light(at)
				if light <= 0.01:
					continue
				var r := Rect2(IsoCityView.world(at.x, at.y) - po / ps, psize)
				## sorted with the deck's middle line (just before the deck), so the deck's beam hides their caps
				var under := Vector2(at.x, m)
				_items.append([view._mover_gap(under), under.x + under.y, {"tex": ptex, "rect": r, "flip": false, "light": light}, r])
	return _items


func spawn() -> void:
	cars.clear()
	if line() < 0:
		return
	var reach := view.out_reach()
	var span := view._span() + reach
	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	var length := view._span() + reach * 2.0
	for li in LANES.size():
		var first := rng.randf_range(-reach, -reach + CAR_SPACING)
		var u := first
		# stop a spacing short of the first car, so the lane never laps onto it
		while u < span and u < first + length - CAR_SPACING * 0.7:
			var kind: String = IsoCityView.VEHICLE_KINDS[rng.randi() % IsoCityView.VEHICLE_KINDS.size()]
			cars.append({"u": u, "lane": LANES[li], "dir": 1 if LANES[li] > 0.0 else -1, "speed": LANE_SPEED[li], "kind": kind})
			u += CAR_SPACING * rng.randf_range(0.7, 1.4)


func step(delta: float) -> void:
	if cars.is_empty():
		return
	# round and round, out of sight in the dark beyond each end of the map
	var reach := view.out_reach()
	var length := view._span() + reach * 2.0
	for car in cars:
		car["u"] = fposmod(car["u"] + reach + car["dir"] * car["speed"] * delta, length) - reach


func car_units(car: Dictionary) -> Vector2:
	return Vector2(car["u"], mid() + car["lane"])


## [gap, depth] to sort a deck car by: the gap of its +u end, whichever way
## it drives, so no deck piece it overlaps is drawn after it. (By its front end,
## cars driving -u lost their back half under the next piece of deck.)
func car_sort(car: Dictionary) -> Array:
	var at := car_units(car)
	var end := Vector2(at.x + 0.3 + _deck_len * 0.5, mid())   ## the middle of the last piece under it
	return [view._mover_gap(end), at.x + at.y + CARS_AFTER]


func draw_car(car: Dictionary) -> void:
	var at := car_units(car)
	var a := view.edge_light(at)
	if a <= 0.01:
		return                            ## out in the dark
	var heading := IsoCityView.world(car["dir"], 0).normalized()
	var kind: String = car["kind"]
	var tex: Texture2D = view._car_tex.get(kind + "/" + view._facing(heading))
	var ref: Texture2D = view._car_tex.get(kind + "/sw")
	if tex == null or ref == null:
		return
	var p := IsoCityView.world(at.x, at.y) - Vector2(0, IsoCityView.MOTOR_H)
	var w := IsoCityView.UNIT_W * IsoCityView.CAR_WIDTH * tex.get_width() / ref.get_width()
	var h := tex.get_height() * w / tex.get_width()
	var lights: float = view.mood["lights"]
	if lights > 0.05 and heading.y > 0.0:
		var ahead := p + heading * IsoCityView.UNIT_W * 0.3
		var g := Vector2(IsoCityView.UNIT_W * 0.28, IsoCityView.UNIT_H * 0.28)
		view._c.draw_texture_rect(view._glow, Rect2(ahead - g, g * 2.0), false, Color(1, 0.9, 0.6, 0.5 * lights * a))
	var col := view._amb(IsoCityView.shade(a))
	view._blit(tex, Rect2(Vector2(p.x - w * 0.5, p.y - h * 0.62), Vector2(w, h)), false, col)
