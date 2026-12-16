extends Control
class_name IsoCityView
## The city drawn in isometric. Reads the same CityGrid / Block / Business data
## as the old flat BlockView grid and never changes it: main.gd asks it what is
## under the mouse (pick) and tells it what to highlight.
##
## Layout: each block is 3x3 lots (8 businesses round the edge, the centre
## reserved for a racket), ringed by a pavement and a street on every side,
## streets meeting at junctions. Positions are in "units" (one lot wide):
## block bx starts at ROAD + bx * PITCH; streets fill the gaps, including a
## street round the outside of the city.
##
## Controls handled here: mouse wheel zooms, middle-drag or WASD/arrow keys pan,
## Home refits the whole city, M cycles the mood (time of day and weather).
## Left/right click and drag stay with main.gd.

const UNIT_W := 128.0              ## width of one lot diamond at zoom 1
const UNIT_H := 64.0
const ROAD := 1.4                  ## street width, in lots
const PITCH := 3.0 + ROAD          ## one block plus the street on its north-west side
const WALK := 0.16                 ## pavement round each block, in lots
const RING := [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1),
	Vector2i(2, 2), Vector2i(1, 2), Vector2i(0, 2), Vector2i(0, 1),
]
const ART := "res://assets/art/sprites/sheet-01/"
## Stand-in art by business category until each business type has its own building.
const CATEGORY_ART := {
	"office": "tenement-fire-escapes",
	"hospitality": "speakeasy-corner",
	"service": "tenement-fire-escapes",
	"construction": "warehouse-yard",
	"finance": "bank",
	"residence": "brownstone-row",
}
const BASE_DROP := 0.07
const BUILDING_SCALE := 0.86       ## buildings a little narrower than their lot, so pavement and street show            ## sprites' painted pavement sits slightly below the lot's bottom corner

const ASPHALT := Color(0.17, 0.18, 0.19)
const KERB := Color(0.55, 0.53, 0.49)
const YARD := Color(0.27, 0.25, 0.22)
const ROAD_PAINT := Color(0.92, 0.85, 0.55, 0.55)
const JUNCTION := Color(0.17, 0.18, 0.19)
const ZEBRA := Color(0.88, 0.86, 0.80, 0.35)

signal view_moved   ## zoom or pan changed: what is under the mouse may have changed

var grid: CityGrid

# --- state main.gd sets before queue_redraw()
var selected_ids := {}             ## block_id -> true
var focus_block_id := ""           ## highlighted from a list entry
var focus_slot := -1
var hot_block_id := ""             ## block under the mouse
var hot_slot := -1
var target_mode := false
var valid_slots := {}              ## block_id -> Array[int] (target mode only)
var marked_slots := {}             ## block_id -> Array[int] with queued orders
var marked_blocks := {}            ## block_id -> true (block-level order queued)

# --- camera
var zoom := 0.5
var pan := Vector2.ZERO            ## screen position of world origin
var _panning := false
var _add_mode := false
var _last_mouse := Vector2.ZERO            ## Ctrl/Shift held: show a "+" by the cursor
var _fitted := false

# --- building card (click a building to inspect it)
var inspect_block: Block = null
var inspect_slot := -1
var _card: PanelContainer
var _card_text: RichTextLabel

var _tex := {}                     ## art name -> Texture2D
var _img := {}                     ## art name -> Image (hit testing)
var _sil := {}                     ## art name -> white silhouette Texture2D
var _font: Font

# --- street network: not every gap between blocks is a street. Some are closed
## and paved over, joining two blocks, which gives longer unbroken runs.
## Key Vector3i(axis, line, seg): axis 0 = street running along u on line v = line,
## axis 1 = along v on line u = line; seg = which block it passes.
var _closed := {}
var _closed_for: CityGrid = null

# --- mood and weather (see CityMood): eased from _mood_from to _mood_to
var mood_name := "Clear day"
var mood := CityMood.get_preset("Clear day")
var _mood_from := mood
var _mood_to := mood
var _mood_t := 1.0
var _toast := ""
var _toast_left := 0.0
var _lights := {}                  ## art name -> lit-window Texture2D (optional)
var _glow: Texture2D               ## soft round light for street lamps
var _weather: ColorRect

# --- traffic: cars cruising the streets, purely for show (no game logic)
## Two sedan sprites cover all four directions: "front" faces down-left (+v),
## "rear" drives away up-right (-v); mirrored they do +u and -u.
const CARS := [["sedan-black-a", "sedan-black-b"]]
const CAR_WIDTH := 0.42            ## car sprite width, in lots
var _car_tex := {}
var _cars: Array[Dictionary] = []  ## {axis: 0 = along u / 1 = along v, line, dir, t, speed, kind}
var traffic := true

var _c: CanvasItem = self          ## the layer the draw helpers are drawing into
var _ground_layer: Control         ## world layers: drawn once in world space, the camera
var _marks_layer: Control          ## just moves and scales them (no redraw to pan or zoom)
var _traffic_layer: Control
var _ground_dirty := true          ## streets only change with mood, zoom or a new grid
var _upper_layer: Control
var _screen_layer: Control         ## markers, toast, cursor badge: screen space, cheap
var _drawn_zoom := 0.0             ## zoom the world layers' line widths were drawn for
var _zoom_target := 0.5
var _zoom_anchor := Vector2.ZERO


static func gang_color(gang_id: String) -> Color:
	match gang_id:
		"player": return Color(0.25, 0.75, 1.0)
		"ai_0": return Color(1.0, 0.25, 0.3)
		"ai_1": return Color(0.3, 1.0, 0.45)
		"ai_2": return Color(0.9, 0.35, 1.0)
	return Color(0.6, 0.6, 0.6)


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK
	_font = get_theme_default_font()
	for art_name in CATEGORY_ART.values():
		if _tex.has(art_name):
			continue
		var tex: Texture2D = load(ART + art_name + ".png")
		if tex == null:
			push_warning("Missing art: " + art_name)
			continue
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var sil := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				sil.set_pixel(x, y, Color(1, 1, 1, img.get_pixel(x, y).a))
		_tex[art_name] = tex
		_img[art_name] = img
		_sil[art_name] = ImageTexture.create_from_image(sil)
		var lit_path: String = ART + "lights/" + art_name + ".png"
		if ResourceLoader.exists(lit_path):
			_lights[art_name] = load(lit_path)
	for pair in CARS:
		for car_name in pair:
			var car_path: String = ART + car_name + ".png"
			if ResourceLoader.exists(car_path):
				_car_tex[car_name] = load(car_path)
	_build_glow()
	_ground_layer = _make_layer(_draw_ground_layer)
	_marks_layer = _make_layer(_draw_marks_layer)
	_traffic_layer = _make_layer(_draw_traffic_layer)
	_upper_layer = _make_layer(_draw_upper_layer)
	_screen_layer = _make_layer(_draw_screen_layer)
	_build_weather()
	resized.connect(_on_resized)
	_build_card()


func _make_layer(painter: Callable) -> Control:
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.draw.connect(painter)
	add_child(layer)
	return layer


## Redraw every layer (camera, selection, mood or data changed).
func redraw_all() -> void:
	queue_redraw()
	if _ground_layer != null:
		if _ground_dirty or absf(zoom - _drawn_zoom) > 0.0001:
			_ground_dirty = false
			_ground_layer.queue_redraw()
		_drawn_zoom = zoom
		_marks_layer.queue_redraw()
		_traffic_layer.queue_redraw()
		_upper_layer.queue_redraw()
		_apply_camera()


## Only the screen-space bits changed (cursor badge, toast).
func redraw_screen() -> void:
	if _screen_layer != null:
		_screen_layer.queue_redraw()


## Move the world layers to the camera. Cheap: nothing is re-recorded, unless
## the zoom has drifted far from the one line widths were drawn for.
func _apply_camera() -> void:
	if _ground_layer == null:
		return
	for layer: Control in [_ground_layer, _marks_layer, _traffic_layer, _upper_layer]:
		layer.position = pan
		layer.scale = Vector2(zoom, zoom)
	_update_weather()
	_screen_layer.queue_redraw()
	if _card != null and _card.visible:
		_place_card()


func _camera_moved() -> void:
	_apply_camera()
	var settled := absf(zoom - _zoom_target) < 0.0005
	if settled and _drawn_zoom > 0.0 and absf(log(zoom / _drawn_zoom)) > log(1.35):
		redraw_all()
	view_moved.emit()


func _build_glow() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.45))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	_glow = t


func _build_weather() -> void:
	_weather = ColorRect.new()
	_weather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weather.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/ui/city_weather.gdshader")
	_weather.material = m
	add_child(_weather)


## Switch to a CityMood preset, fading over a second and a half (or at once).
func set_mood(new_name: String, instant := false) -> void:
	mood_name = new_name
	_mood_from = mood.duplicate()
	_mood_to = CityMood.get_preset(new_name)
	_mood_t = 1.0 if instant else 0.0
	if instant:
		mood = _mood_to.duplicate()
	_toast = new_name
	_toast_left = 2.5
	_ground_dirty = true
	redraw_all()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		set_mood(CityMood.next_name(mood_name))
		get_viewport().set_input_as_handled()


func _build_card() -> void:
	_card = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.09, 0.94)
	style.border_color = Color(0.85, 0.7, 0.4)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 6
	_card.add_theme_stylebox_override("panel", style)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_text = RichTextLabel.new()
	_card_text.bbcode_enabled = true
	_card_text.fit_content = true
	_card_text.scroll_active = false
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.custom_minimum_size = Vector2(300, 0)
	_card_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_card_text)
	_card.visible = false
	add_child(_card)


## Show the card above a building. `bbcode` comes from main.gd, which knows the game state.
func inspect(block: Block, slot: int, bbcode: String) -> void:
	inspect_block = block
	inspect_slot = slot
	_card_text.text = bbcode
	_card.visible = true
	_card.reset_size()
	_place_card()
	redraw_all()


func close_card() -> void:
	inspect_block = null
	inspect_slot = -1
	_card.visible = false
	redraw_all()


func _place_card() -> void:
	if inspect_block == null:
		return
	var lot := _lot_units(inspect_block, inspect_slot)
	var b: Business = inspect_block.businesses[inspect_slot]
	var art := _art_for(b)
	var top := world(lot.x + 0.5, lot.y + 0.5)
	if b.status != Business.Status.DESTROYED and _tex.has(art):
		top = _sprite_rect(art, lot).position + Vector2(UNIT_W * 0.5, 0)
	var anchor := to_screen(top)
	var cs := _card.get_combined_minimum_size()
	var pos := anchor + Vector2(-cs.x * 0.5, -cs.y - 22)
	if pos.y < 6:
		pos.y = anchor.y + 40 + (_sprite_rect(art, lot).size.y * zoom if _tex.has(art) else 0.0)
	pos.x = clampf(pos.x, 6, maxf(6, size.x - cs.x - 6))
	pos.y = clampf(pos.y, 6, maxf(6, size.y - cs.y - 6))
	_card.position = pos
	_card.size = cs

# ---------------------------------------------------------------- geometry

static func world(u: float, v: float) -> Vector2:
	return Vector2((u - v) * UNIT_W * 0.5, (u + v) * UNIT_H * 0.5)


func to_screen(p: Vector2) -> Vector2:
	return p * zoom + pan


func to_world(s: Vector2) -> Vector2:
	return (s - pan) / zoom


## Unit coordinates (u, v) under a screen position.
func units_at(s: Vector2) -> Vector2:
	var p := to_world(s)
	var a := p.x / (UNIT_W * 0.5)
	var b := p.y / (UNIT_H * 0.5)
	return Vector2((a + b) * 0.5, (b - a) * 0.5)


func _span() -> float:
	return maxi(grid.width, grid.height) * PITCH + ROAD


func _origin(block: Block) -> Vector2:
	return Vector2(ROAD + block.grid_x * PITCH, ROAD + block.grid_y * PITCH)


func _lot_units(block: Block, slot: int) -> Vector2:
	var c: Vector2i = RING[slot]
	return _origin(block) + Vector2(c.x, c.y)


func _diamond(u: float, v: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([world(u, v), world(u + w, v), world(u + w, v + h), world(u, v + h)])


func _art_for(b: Business) -> String:
	return CATEGORY_ART.get(BusinessDefs.TABLE.get(b.econ_type, {}).get("category", "service"), "tenement-fire-escapes")


## Mirror some buildings so a street of the same stand-in art looks less repetitive.
func _flipped(block: Block, slot: int) -> bool:
	return ((block.grid_x * 7 + block.grid_y * 13 + slot * 5) % 3) == 0


func _sprite_rect(art_name: String, lot: Vector2) -> Rect2:
	var tex: Texture2D = _tex[art_name]
	var w := UNIT_W * BUILDING_SCALE
	var h := tex.get_height() * w / tex.get_width()
	var centre := world(lot.x + 0.5, lot.y + 0.5)
	var base := centre.y + UNIT_H * (0.5 + BASE_DROP) * BUILDING_SCALE
	return Rect2(Vector2(centre.x - w * 0.5, base - h), Vector2(w, h))


# ---------------------------------------------------------------- picking

## What is under a screen position: {"block": Block or null, "slot": int}.
## Buildings are hit by their painted pixels, front-most first, so clicking a
## tall building's roof picks that building and not the lot behind it.
func pick(s: Vector2) -> Dictionary:
	if grid == null:
		return {"block": null, "slot": -1}
	var p := to_world(s)
	var best_depth := -1.0
	var hit := {"block": null, "slot": -1}
	for block: Block in grid.blocks.values():
		for i in range(mini(RING.size(), block.businesses.size())):
			var b: Business = block.businesses[i]
			if b.status == Business.Status.DESTROYED:
				continue
			var art := _art_for(b)
			if not _tex.has(art):
				continue
			var lot := _lot_units(block, i)
			var r := _sprite_rect(art, lot)
			if not r.has_point(p) or lot.x + lot.y <= best_depth:
				continue
			var img: Image = _img[art]
			var fx := (p.x - r.position.x) / r.size.x
			if _flipped(block, i):
				fx = 1.0 - fx
			var px := clampi(int(fx * img.get_width()), 0, img.get_width() - 1)
			var py := clampi(int((p.y - r.position.y) / r.size.y * img.get_height()), 0, img.get_height() - 1)
			if img.get_pixel(px, py).a > 0.5:
				best_depth = lot.x + lot.y
				hit = {"block": block, "slot": i}
	if hit["block"] != null:
		return hit
	# Ground: which lot or street is under the mouse.
	var uv := units_at(s)
	if uv.x < 0.0 or uv.y < 0.0 or uv.x > _span() or uv.y > _span():
		return hit
	# Each half of a street belongs to the block beside it.
	var bx := clampi(int(floor((uv.x - ROAD * 0.5) / PITCH)), 0, grid.width - 1)
	var by := clampi(int(floor((uv.y - ROAD * 0.5) / PITCH)), 0, grid.height - 1)
	var block := grid.get_block(bx, by)
	if block == null:
		return hit
	var local := uv - _origin(block)
	if local.x < 0.0 or local.y < 0.0 or local.x >= 3.0 or local.y >= 3.0:
		return {"block": block, "slot": -1}   ## street or pavement
	var slot := RING.find(Vector2i(int(local.x), int(local.y)))
	return {"block": block, "slot": slot}


## Blocks in the grid rectangle between two screen points (for drag-select).
func blocks_between(a: Vector2, b: Vector2) -> Array[Block]:
	var out: Array[Block] = []
	var pa := pick(a)
	var pb := pick(b)
	var ba: Block = pa["block"]
	var bb: Block = pb["block"]
	if ba == null and bb == null:
		return out
	if ba == null:
		ba = bb
	if bb == null:
		bb = ba
	for y in range(mini(ba.grid_y, bb.grid_y), maxi(ba.grid_y, bb.grid_y) + 1):
		for x in range(mini(ba.grid_x, bb.grid_x), maxi(ba.grid_x, bb.grid_x) + 1):
			var blk := grid.get_block(x, y)
			if blk != null:
				out.append(blk)
	return out


# ---------------------------------------------------------------- camera

func fit_city() -> void:
	if grid == null or size.x < 10.0:
		return
	var n := _span()
	var map_w := n * UNIT_W
	var map_h := n * UNIT_H
	zoom = clampf(minf((size.x - 20.0) / map_w, (size.y - 20.0) / map_h), 0.15, 2.0)
	pan = Vector2(size.x * 0.5, (size.y - map_h * zoom) * 0.5)
	_zoom_target = zoom
	_fitted = true
	redraw_all()
	view_moved.emit()


func _on_resized() -> void:
	if not _fitted:
		fit_city()
	redraw_all()


## Wheel zoom eases towards its target over a few frames, keeping the point
## under the cursor still.
func _zoom_at(s: Vector2, factor: float) -> void:
	_zoom_target = clampf(_zoom_target * factor, 0.15, 2.0)
	_zoom_anchor = s


func _step_zoom(delta: float) -> void:
	if absf(zoom - _zoom_target) < 0.0005:
		return
	var before := to_world(_zoom_anchor)
	zoom = lerpf(zoom, _zoom_target, 1.0 - exp(-16.0 * delta))
	if absf(zoom - _zoom_target) < 0.0005:
		zoom = _zoom_target
	pan = _zoom_anchor - before * zoom
	_camera_moved()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_at(event.position, 1.12)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_at(event.position, 1.0 / 1.12)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = event.pressed
			accept_event()
	elif event is InputEventMouseMotion and _panning:
		pan += event.relative
		_camera_moved()
		accept_event()


func _process(delta: float) -> void:
	_step_zoom(delta)
	if traffic and grid != null:
		if _cars.is_empty():
			_spawn_cars()
		for car in _cars:
			var t: float = car["t"] + car["dir"] * car["speed"] * delta
			if car["wrap"]:
				t = car["lo"] + fposmod(t - car["lo"], car["hi"] - car["lo"])
			elif t > car["hi"] or t < car["lo"]:
				car["dir"] = -car["dir"]           ## street ends: turn round
				t = clampf(t, car["lo"], car["hi"])
			car["t"] = t
		_traffic_layer.queue_redraw()
	if _mood_t < 1.0:
		_mood_t = minf(1.0, _mood_t + delta / 1.5)
		mood = CityMood.blend(_mood_from, _mood_to, smoothstep(0.0, 1.0, _mood_t))
		_ground_dirty = true
		redraw_all()
	if _toast_left > 0.0:
		_toast_left -= delta
		redraw_screen()
	var add := not target_mode and (Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_META))
	if add != _add_mode or (add and get_local_mouse_position() != _last_mouse):
		_add_mode = add
		_last_mouse = get_local_mouse_position()
		redraw_screen()
	var d := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		d.x += 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		d.x -= 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		d.y += 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		d.y -= 1
	if Input.is_key_pressed(KEY_HOME):
		fit_city()
	if d != Vector2.ZERO:
		pan += d * 900.0 * delta
		_camera_moved()


# ---------------------------------------------------------------- drawing

## The city is drawn in three layers so moving cars can be redrawn on their own
## every frame without redrawing thousands of static street markings and
## buildings: this node draws the ground, _traffic_layer the cars, and
## _upper_layer the buildings and everything over them. Cars only ever sit on
## streets, so the buildings that overlap them are always the ones in front.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), mood["sky"])


func _draw_ground_layer() -> void:
	_c = _ground_layer
	if grid == null:
		_ground_dirty = true
		return
	_draw_ground()
	_draw_shadows()
	_draw_lamps()


## Territory wash and block highlights: change with play, so kept off the streets layer.
func _draw_marks_layer() -> void:
	_c = _marks_layer
	if grid == null:
		return
	_draw_territory_wash()
	_draw_block_highlights()


func _draw_traffic_layer() -> void:
	_c = _traffic_layer
	if grid == null or not traffic:
		return
	_cars.sort_custom(func(a, b): return _car_depth(a) < _car_depth(b))
	for car in _cars:
		_draw_car(car)


func _draw_upper_layer() -> void:
	_c = _upper_layer
	if grid == null:
		return
	_draw_buildings()
	_draw_territory_edges()


func _draw_screen_layer() -> void:
	_c = _screen_layer
	if grid == null:
		return
	_draw_markers()
	if _toast_left > 0.0:
		var a := clampf(_toast_left, 0.0, 1.0)
		var text := _toast + "   (M: next mood)"
		var tw := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var at := Vector2((size.x - tw) * 0.5, 44)
		_c.draw_rect(Rect2(at + Vector2(-14, -28), Vector2(tw + 28, 40)), Color(0, 0, 0, 0.6 * a))
		_c.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.9, 0.7, a))
	if _add_mode and Rect2(Vector2.ZERO, size).has_point(_last_mouse):
		var c := _last_mouse + Vector2(18, 18)
		_c.draw_circle(c, 9.0, Color(0, 0, 0, 0.8))
		_c.draw_circle(c, 7.5, Color(0.3, 0.85, 0.4))
		_c.draw_line(c + Vector2(-4.5, 0), c + Vector2(4.5, 0), Color.WHITE, 2.0)
		_c.draw_line(c + Vector2(0, -4.5), c + Vector2(0, 4.5), Color.WHITE, 2.0)


func _draw_ground() -> void:
	var n := _span()
	var count := maxi(grid.width, grid.height)
	var px := 1.0 / zoom
	_c.draw_colored_polygon(_diamond(0, 0, n, n), _amb(ASPHALT))
	# Dashed centre lines along every street, between junctions.
	for k in range(count + 1):
		var c := k * PITCH + ROAD * 0.5
		for seg in range(count):
			var t := seg * PITCH + ROAD + 0.15
			var along_v := street_open(1, k, seg)
			var along_u := street_open(0, k, seg)
			while t < (seg + 1) * PITCH - 0.15:
				if along_v:
					_c.draw_line(world(c, t), world(c, t + 0.35), _amb(ROAD_PAINT), 2.0 * px)
				if along_u:
					_c.draw_line(world(t, c), world(t + 0.35, c), _amb(ROAD_PAINT), 2.0 * px)
				t += 0.7
	# Junctions: a slightly worn square with a zebra crossing on each arm.
	for ju in range(count + 1):
		for jv in range(count + 1):
			_c.draw_colored_polygon(_diamond(ju * PITCH, jv * PITCH, ROAD, ROAD), _amb(JUNCTION))
			if _arms(ju, jv) >= 3:
				_draw_crossings(ju, jv, px)
	# Closed streets: paved over as a pedestrian way joining the two blocks.
	for key: Vector3i in _closed:
		var a := key.y * PITCH
		var b := ROAD + key.z * PITCH - WALK
		var run_len := 3.0 + WALK * 2.0
		if key.x == 0:
			_c.draw_colored_polygon(_diamond(b, a, run_len, ROAD), _amb(KERB))
			_c.draw_colored_polygon(_diamond(b + 0.25, a + ROAD * 0.5 - 0.12, run_len - 0.5, 0.24), _amb(KERB.darkened(0.18)))
		else:
			_c.draw_colored_polygon(_diamond(a, b, ROAD, run_len), _amb(KERB))
			_c.draw_colored_polygon(_diamond(a + ROAD * 0.5 - 0.12, b + 0.25, 0.24, run_len - 0.5), _amb(KERB.darkened(0.18)))
	# Pavement ringing each block, then the racket yard in its centre.
	for block: Block in grid.blocks.values():
		var o := _origin(block)
		_c.draw_colored_polygon(_diamond(o.x - WALK - 0.04, o.y - WALK - 0.04, 3 + (WALK + 0.04) * 2, 3 + (WALK + 0.04) * 2), _amb(KERB.darkened(0.35)))
		_c.draw_colored_polygon(_diamond(o.x - WALK, o.y - WALK, 3 + WALK * 2, 3 + WALK * 2), _amb(KERB))
		_c.draw_colored_polygon(_diamond(o.x + 1, o.y + 1, 1, 1), _amb(YARD))   ## racket site


## Zebra stripes just outside the junction whose corner is (ju, jv), on every
## arm that leads to more street. Stripes run with the traffic, across the road.
func _draw_crossings(jx: int, jy: int, px: float) -> void:
	var ju := jx * PITCH
	var jv := jy * PITCH
	var n := _span()
	var w := 4.0 * px
	for side in [-1, 1]:
		var a: float = ju + (ROAD + 0.06 if side > 0 else -0.36)      ## arm along u
		if a > 0.0 and a + 0.3 < n and street_open(0, jy, jx if side > 0 else jx - 1):
			var s := 0.14
			while s < ROAD - 0.1:
				_c.draw_line(world(a, jv + s), world(a + 0.3, jv + s), _amb(ZEBRA), w)
				s += 0.15
		var b: float = jv + (ROAD + 0.06 if side > 0 else -0.36)      ## arm along v
		if b > 0.0 and b + 0.3 < n and street_open(1, jx, jy if side > 0 else jy - 1):
			var t := 0.14
			while t < ROAD - 0.1:
				_c.draw_line(world(ju + t, b), world(ju + t, b + 0.3), _amb(ZEBRA), w)
				t += 0.15


## Is the street on this line, beside block number seg, open to traffic?
## Off the edge of the map counts as closed.
func street_open(axis: int, line: int, seg: int) -> bool:
	_plan_streets()
	var count := maxi(grid.width, grid.height)
	if seg < 0 or seg >= count or line < 0 or line > count:
		return false
	return not _closed.has(Vector3i(axis, line, seg))


## How many streets leave junction (jx, jy).
func _arms(jx: int, jy: int) -> int:
	return int(street_open(0, jy, jx)) + int(street_open(0, jy, jx - 1)) + int(street_open(1, jx, jy)) + int(street_open(1, jx, jy - 1))


## Close about a quarter of the inner streets, never the city's outer ring, and
## never so that a junction is left a dead end (every junction keeps 2+ streets).
func _plan_streets() -> void:
	if _closed_for == grid:
		return
	_closed_for = grid
	_closed.clear()
	var count := maxi(grid.width, grid.height)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1923
	var order := []
	for axis in 2:
		for line in range(1, count):
			for seg in count:
				order.append(Vector3i(axis, line, seg))
	for i in range(order.size() - 1, 0, -1):     ## seeded shuffle
		var j := rng.randi_range(0, i)
		var tmp = order[i]
		order[i] = order[j]
		order[j] = tmp
	var target := int(order.size() * 0.26)
	for key: Vector3i in order:
		if _closed.size() >= target:
			break
		_closed[key] = true
		# The two junctions at its ends: (seg, line) and (seg + 1, line) along u, mirrored along v.
		var ends := [Vector2i(key.z, key.y), Vector2i(key.z + 1, key.y)] if key.x == 0 else [Vector2i(key.y, key.z), Vector2i(key.y, key.z + 1)]
		var ok := true
		for e: Vector2i in ends:
			if _arms(e.x, e.y) < 2:
				ok = false
		if not ok:
			_closed.erase(key)


func _block_poly(block: Block, grow: float) -> PackedVector2Array:
	var u0 := _origin(block).x - grow
	var v0 := _origin(block).y - grow
	return _diamond(u0, v0, 3 + grow * 2.0, 3 + grow * 2.0)


## Owned ground gets a faint wash of the gang's colour, reaching to the middle
## of the street so neighbouring blocks of one gang read as a single territory.
func _draw_territory_wash() -> void:
	for block: Block in grid.blocks.values():
		var owner_id := block.territory_owner_id()
		if owner_id == "":
			continue
		var c := gang_color(owner_id)
		_c.draw_colored_polygon(_block_poly(block, ROAD * 0.5), Color(c.r, c.g, c.b, 0.16))


func _draw_block_highlights() -> void:
	var px := 1.0 / zoom
	for block: Block in grid.blocks.values():
		var poly := _block_poly(block, WALK + 0.08)
		poly.append(poly[0])
		if block.block_id == focus_block_id:
			_c.draw_colored_polygon(_block_poly(block, WALK + 0.08), Color(1, 1, 0.3, 0.18))
			_c.draw_polyline(poly, Color(1, 1, 0.3), 3.0 * px)
		elif selected_ids.has(block.block_id):
			_c.draw_colored_polygon(_block_poly(block, WALK + 0.08), Color(1, 1, 1, 0.12))
			_c.draw_polyline(poly, Color.WHITE, 2.5 * px)
		elif block.block_id == hot_block_id:
			_c.draw_polyline(poly, Color(1, 1, 1, 0.45), 1.5 * px)
		if marked_blocks.has(block.block_id):
			var top := world(_origin(block).x, _origin(block).y)
			_c.draw_colored_polygon(PackedVector2Array([top, top + Vector2(0, -34), top + Vector2(22, -27), top + Vector2(0, -20)]), Color(1, 0.9, 0.2))
			_c.draw_line(top, top + Vector2(0, -34), Color(0.1, 0.1, 0.1), 2.0)


func _draw_buildings() -> void:
	var lots := []
	for block: Block in grid.blocks.values():
		for i in range(mini(RING.size(), block.businesses.size())):
			var lot := _lot_units(block, i)
			lots.append([lot.x + lot.y, block, i])
	lots.sort_custom(func(a, b): return a[0] < b[0])
	for e in lots:
		_draw_building(e[1], e[2])


## One to three cars in every lane, spread along it, each lane at its own speed.
func _spawn_cars() -> void:
	if _car_tex.size() < 2:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1927
	var count := maxi(grid.width, grid.height)
	var n := _span()
	for axis in 2:
		for k in range(count + 1):
			# Split the line into runs of open street; cars stay on their run.
			var seg := 0
			while seg < count:
				if not street_open(axis, k, seg):
					seg += 1
					continue
				var first := seg
				while seg < count and street_open(axis, k, seg):
					seg += 1
				var whole := first == 0 and seg == count
				var lo := 0.0 if whole else first * PITCH + ROAD * 0.5
				var hi := n if whole else seg * PITCH + ROAD * 0.5
				for dir in [-1, 1]:
					var speed := rng.randf_range(0.7, 1.4)   ## one speed per lane, so cars rarely meet
					for j in rng.randi_range(0, 1 + (seg - first) / 3):
						_cars.append({"axis": axis, "line": k * PITCH + ROAD * 0.5, "dir": dir,
								"t": lerpf(lo, hi, rng.randf()), "speed": speed, "kind": 0,
								"lo": lo, "hi": hi, "wrap": whole})


func _car_depth(car: Dictionary) -> float:
	var at := _car_units(car)
	return at.x + at.y


## Where a car is, in units. Traffic keeps to the right of the centre line.
func _car_units(car: Dictionary) -> Vector2:
	var side := 1.0 if car["axis"] == 0 else -1.0
	var lane: float = car["line"] + ROAD * 0.23 * car["dir"] * side
	if car["axis"] == 0:
		return Vector2(car["t"], lane)
	return Vector2(lane, car["t"])


func _draw_car(car: Dictionary) -> void:
	var at := _car_units(car)
	var pair: Array = CARS[car["kind"]]
	var heading_down: bool = car["dir"] > 0          ## +u or +v: towards the viewer
	var tex: Texture2D = _car_tex[pair[0] if heading_down else pair[1]]
	var flip: bool = car["axis"] == 0                ## the sprites run along v; mirror for u
	var w := UNIT_W * CAR_WIDTH
	var h := tex.get_height() * w / tex.get_width()
	var p := world(at.x, at.y)
	var r := Rect2(Vector2(p.x - w * 0.5, p.y - h * 0.62), Vector2(w, h))
	var lights: float = mood["lights"]
	if lights > 0.05 and heading_down:
		var ahead := world(at.x + (0.45 if car["axis"] == 0 else 0.0), at.y + (0.45 if car["axis"] == 1 else 0.0))
		var g := Vector2(UNIT_W * 0.28, UNIT_H * 0.28)
		_c.draw_texture_rect(_glow, Rect2(ahead - g, g * 2.0), false, Color(1, 0.9, 0.6, 0.5 * lights))
	_blit(tex, r, flip, _amb(Color.WHITE))


func _draw_building(block: Block, i: int) -> void:
	var b: Business = block.businesses[i]
	var lot := _lot_units(block, i)
	if b.status == Business.Status.DESTROYED:
		_draw_rubble(lot)
		return
	var art := _art_for(b)
	if not _tex.has(art):
		_c.draw_colored_polygon(_diamond(lot.x + 0.1, lot.y + 0.1, 0.8, 0.8), _amb(Color(0.5, 0.4, 0.35)))
		return
	var r := _sprite_rect(art, lot)
	var flip := _flipped(block, i)

	var outline := Color(0, 0, 0, 0)
	var tint := Color.WHITE
	var here := block.block_id
	var valid: bool = valid_slots.get(here, []).has(i)
	if target_mode:
		if not valid:
			tint = Color(0.35, 0.35, 0.42)
		if here == hot_block_id and i == hot_slot:
			outline = Color(1, 1, 0.3) if valid else Color(1, 0.3, 0.3)
		elif valid:
			outline = Color(1, 1, 1, 0.55)
	elif here == hot_block_id and i == hot_slot:
		outline = Color.WHITE
	elif here == focus_block_id and focus_slot < 0:
		outline = Color(1, 1, 0.3, 0.85)       ## whole block picked from a list
	elif selected_ids.has(here):
		outline = Color(1, 1, 1, 0.85)         ## every building in a selected block
	elif here == hot_block_id:
		outline = Color(1, 1, 1, 0.3)          ## block under the mouse
	if here == focus_block_id and i == focus_slot:
		outline = Color(1, 1, 0.3)
	if inspect_block == block and i == inspect_slot and not target_mode:
		outline = Color(0.95, 0.75, 0.35)
	if outline.a > 0.0:
		var o := 2.5 / zoom
		for off in [Vector2(-o, 0), Vector2(o, 0), Vector2(0, -o), Vector2(0, o), Vector2(-o, -o), Vector2(o, o), Vector2(-o, o), Vector2(o, -o)]:
			_blit(_sil[art], Rect2(r.position + off, r.size), flip, outline)
	_blit(_tex[art], r, flip, tint * _amb(Color.WHITE))
	if mood["lights"] > 0.01 and _lights.has(art) and _lit(block, i):
		_blit(_lights[art], r, flip, Color(1, 1, 1, mood["lights"]))


## Some buildings stay dark at night, so the lit city doesn't look uniform.
func _lit(block: Block, slot: int) -> bool:
	return ((block.grid_x * 11 + block.grid_y * 5 + slot * 3) % 5) != 0


## Colour c as seen in the current mood's light.
func _amb(c: Color) -> Color:
	var a: Color = mood["ambient"]
	return Color(c.r * a.r, c.g * a.g, c.b * a.b, c.a)


## Each building casts a soft shadow away from the light (upper left of the
## screen), so down the +u street axis. Longer at dusk, none at night.
func _draw_shadows() -> void:
	var alpha: float = mood["shadow_alpha"]
	if alpha < 0.01:
		return
	var reach: float = mood["shadow_len"]
	var inset := (1.0 - BUILDING_SCALE) * 0.5
	for block: Block in grid.blocks.values():
		for i in range(mini(RING.size(), block.businesses.size())):
			var b: Business = block.businesses[i]
			if b.status == Business.Status.DESTROYED:
				continue
			var art := _art_for(b)
			if not _tex.has(art):
				continue
			var tall: float = _tex[art].get_height() / float(_tex[art].get_width())
			var lot := _lot_units(block, i)
			var l := reach * tall
			var w := 1.0 - inset * 2.0
			_c.draw_colored_polygon(_diamond(lot.x + inset, lot.y + inset, w + l * 1.15, w + 0.06), Color(0, 0, 0.04, alpha * 0.45))
			_c.draw_colored_polygon(_diamond(lot.x + inset, lot.y + inset, w + l, w), Color(0, 0, 0.04, alpha * 0.55))


## Warm pools of street-lamp light at the corners of every block.
func _draw_lamps() -> void:
	var k: float = mood["lamps"]
	if k < 0.01:
		return
	var col := Color(1.0, 0.8, 0.5, 0.26 * k)
	var r := Vector2(UNIT_W * 0.6, UNIT_H * 0.6)
	for block: Block in grid.blocks.values():
		var o := _origin(block)
		for c in [Vector2(-WALK, -WALK), Vector2(3 + WALK, -WALK), Vector2(3 + WALK, 3 + WALK), Vector2(-WALK, 3 + WALK), Vector2(1.5, -WALK), Vector2(1.5, 3 + WALK), Vector2(-WALK, 1.5), Vector2(3 + WALK, 1.5)]:
			var p := world(o.x + c.x, o.y + c.y)
			_c.draw_texture_rect(_glow, Rect2(p - r, r * 2.0), false, col)


func _update_weather() -> void:
	if _weather == null:
		return
	var m := _weather.material as ShaderMaterial
	m.set_shader_parameter("view_size", size)
	m.set_shader_parameter("pan", pan)
	m.set_shader_parameter("zoom", zoom)
	for key in ["clouds", "cloud_dark", "fog", "rain", "storm", "vignette"]:
		m.set_shader_parameter(key, mood[key])
	m.set_shader_parameter("fog_color", mood["fog_color"])


func _blit(tex: Texture2D, r: Rect2, flip: bool, modulate_color: Color) -> void:
	if not flip:
		_c.draw_texture_rect(tex, r, false, modulate_color)
		return
	# Mirror about the sprite's own centre line. (A negative-width rect does not
	# mirror in place: Godot draws it one sprite-width off to the side.)
	var base := Transform2D.IDENTITY     ## world layers are moved by the camera, not by a draw transform
	var mirror := Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(2.0 * r.get_center().x, 0))
	_c.draw_set_transform_matrix(base * mirror)
	_c.draw_texture_rect(tex, r, false, modulate_color)
	_c.draw_set_transform_matrix(base)


func _draw_rubble(lot: Vector2) -> void:
	_c.draw_colored_polygon(_diamond(lot.x + 0.08, lot.y + 0.08, 0.84, 0.84), _amb(Color(0.16, 0.13, 0.12)))
	var c := world(lot.x + 0.5, lot.y + 0.5)
	for k in 6:
		var off := Vector2(((k * 37) % 50) - 25, ((k * 23) % 24) - 12)
		_c.draw_rect(Rect2(c + off, Vector2(10 + (k % 3) * 4, 5)), _amb(Color(0.33, 0.24, 0.20)))
	_c.draw_circle(c + Vector2(4, -6), 7.0, Color(0.9, 0.35, 0.1, 0.55))


## The neon border: a glowing line on each side of a block where its owner's
## territory ends, drawn over the buildings so it is never hidden.
func _draw_territory_edges() -> void:
	var px := 1.0 / zoom
	for block: Block in grid.blocks.values():
		var owner_id := block.territory_owner_id()
		if owner_id == "":
			continue
		var c := gang_color(owner_id)
		var inset := 0.12
		var o := _origin(block)
		var u0 := o.x - ROAD * 0.5 + inset
		var v0 := o.y - ROAD * 0.5 + inset
		var u1 := o.x + 3.0 + ROAD * 0.5 - inset
		var v1 := o.y + 3.0 + ROAD * 0.5 - inset
		var sides := []
		if _neighbour_owner(block, 0, -1) != owner_id:
			sides.append([world(u0, v0), world(u1, v0)])
		if _neighbour_owner(block, 0, 1) != owner_id:
			sides.append([world(u0, v1), world(u1, v1)])
		if _neighbour_owner(block, -1, 0) != owner_id:
			sides.append([world(u0, v0), world(u0, v1)])
		if _neighbour_owner(block, 1, 0) != owner_id:
			sides.append([world(u1, v0), world(u1, v1)])
		for s in sides:
			_c.draw_line(s[0], s[1], Color(c.r, c.g, c.b, 0.12), 14.0 * px)
			_c.draw_line(s[0], s[1], Color(c.r, c.g, c.b, 0.30), 7.0 * px)
			_c.draw_line(s[0], s[1], c.lightened(0.45), 2.5 * px)


func _neighbour_owner(block: Block, dx: int, dy: int) -> String:
	var other := grid.get_block(block.grid_x + dx, block.grid_y + dy)
	return other.territory_owner_id() if other != null else ""


## Status pins above each building, drawn at a fixed screen size.
func _draw_markers() -> void:
	var r_px := clampf(5.0 * zoom / 0.5, 3.0, 7.0)
	for block: Block in grid.blocks.values():
		var marks: Array = marked_slots.get(block.block_id, [])
		for i in range(mini(RING.size(), block.businesses.size())):
			var b: Business = block.businesses[i]
			var lot := _lot_units(block, i)
			var anchor := world(lot.x + 0.5, lot.y + 0.5)
			var art := _art_for(b)
			if b.status != Business.Status.DESTROYED and _tex.has(art):
				anchor = _sprite_rect(art, lot).position + Vector2(UNIT_W * 0.5, 0)
			var s := to_screen(anchor) + Vector2(0, -r_px - 2)
			match b.status:
				Business.Status.PAYING:
					_c.draw_circle(s, r_px + 1.5, Color(0, 0, 0, 0.75))
					_c.draw_circle(s, r_px, gang_color(b.owner_gang_id))
				Business.Status.FRONT:
					var d := r_px + 3.0
					var dia := PackedVector2Array([s + Vector2(0, -d), s + Vector2(d, 0), s + Vector2(0, d), s + Vector2(-d, 0)])
					_c.draw_colored_polygon(dia, Color.WHITE)
					dia = PackedVector2Array([s + Vector2(0, -d + 2), s + Vector2(d - 2, 0), s + Vector2(0, d - 2), s + Vector2(-d + 2, 0)])
					_c.draw_colored_polygon(dia, gang_color(b.owner_gang_id))
				Business.Status.RESISTING:
					_c.draw_circle(s, r_px + 1.5, Color(0, 0, 0, 0.75))
					_c.draw_circle(s, r_px, Color(1.0, 0.55, 0.1))
					_c.draw_string(_font, s + Vector2(-r_px * 0.3, r_px * 0.6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r_px * 1.7), Color.BLACK)
				Business.Status.DESTROYED:
					var x := r_px * 0.8
					_c.draw_line(s + Vector2(-x, -x), s + Vector2(x, x), Color(0.9, 0.15, 0.15), 3.0)
					_c.draw_line(s + Vector2(-x, x), s + Vector2(x, -x), Color(0.9, 0.15, 0.15), 3.0)
			if marks.has(i):
				var m := s + Vector2(r_px + 6, -r_px)
				_c.draw_circle(m, 5.0, Color(0, 0, 0, 0.8))
				_c.draw_circle(m, 3.5, Color(1.0, 0.9, 0.2))
