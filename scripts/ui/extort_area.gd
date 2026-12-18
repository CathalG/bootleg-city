extends Control
class_name ExtortArea
## Extort mode on the map: drag a box over the city to pick every business
## inside it that you can lean on, click one to toggle it, right-drag to take
## some out; then tick to queue the order or X to drop it. Lives over the
## IsoCityView (same coordinates); main.gd feeds it mouse events.

signal picks_changed
signal confirmed
signal cancelled

const MIN_DRAG := 6.0

var city_view: IsoCityView
var valid := {}             ## block_id -> Array[int]: businesses this crew can extort
var picks: Array = []       ## [{block_id, slot}] in pick order
var _dragging := false
var _removing := false
var _start := Vector2.ZERO
var _now := Vector2.ZERO
var _button := 0

var bar: PanelContainer
var bar_label: Label
var hint_label: Label
var btn_ok: Button
var btn_cancel: Button


func _init(view: IsoCityView) -> void:
	city_view = view
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", HudBrass.frame_box("leather", 10))
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -64
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	bar_label = HudBrass.value(18)
	hint_label = HudBrass.caption("Drag to pick  ·  click one to toggle  ·  right-drag removes  ·  Enter confirms  ·  Esc cancels")
	col.add_child(bar_label)
	col.add_child(hint_label)
	row.add_child(col)
	btn_ok = _round_button("✔", Color(0.42, 0.82, 0.38), "Queue the extortion (Enter)")
	btn_cancel = _round_button("✖", HudBrass.DOWN, "Drop it (Esc)")
	btn_ok.pressed.connect(func(): confirmed.emit())
	btn_cancel.pressed.connect(func(): cancelled.emit())
	row.add_child(btn_ok)
	row.add_child(btn_cancel)
	add_child(bar)


func _round_button(glyph: String, col: Color, tip: String) -> Button:
	var b := Button.new()
	b.text = glyph
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(56, 48)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_hover_color", col.lightened(0.3))
	return b


func begin(valid_slots: Dictionary, preselect: Array = []) -> void:
	valid = valid_slots
	picks.clear()
	for t in preselect:
		if _is_valid(t["block_id"], t["slot"]):
			picks.append(t)
	_dragging = false
	visible = true
	picks_changed.emit()


func end() -> void:
	visible = false
	_dragging = false
	picks.clear()


func set_summary(text: String, ok: bool) -> void:
	bar_label.text = text
	btn_ok.disabled = not ok


func is_picked(block_id: String, slot: int) -> bool:
	return _index_of(block_id, slot) >= 0


func _index_of(block_id: String, slot: int) -> int:
	for i in picks.size():
		if picks[i]["block_id"] == block_id and picks[i]["slot"] == slot:
			return i
	return -1


func _is_valid(block_id: String, slot: int) -> bool:
	return valid.get(block_id, []).has(slot)


## The drag box on the ground, in lots: a square of the city's own grid
## (a diamond on screen), so it lines up with the streets and blocks.
func _unit_box() -> Rect2:
	return Rect2(city_view.units_at(_start), Vector2.ZERO).expand(city_view.units_at(_now))


func _box_points() -> PackedVector2Array:
	var b := _unit_box()
	var out := PackedVector2Array()
	for c in [b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]:
		out.append(city_view.to_screen(IsoCityView.world(c.x, c.y)))
	return out


## Every valid business whose lot lies inside the drag box.
func _in_box() -> Array:
	var box := _unit_box()
	var out: Array = []
	for block_id in valid:
		var block: Block = GameState.grid.blocks.get(block_id)
		for slot in valid[block_id]:
			if box.has_point(city_view.lot_centre_units(block, slot)):
				out.append({"block_id": block_id, "slot": slot})
	return out


## Returns true when the event was used.
func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT):
		if event.pressed and not _dragging:
			_dragging = true
			_removing = event.button_index == MOUSE_BUTTON_RIGHT
			_button = event.button_index
			_start = event.position
			_now = event.position
			queue_redraw()
			return true
		if not event.pressed and _dragging and event.button_index == _button:
			_dragging = false
			_now = event.position
			if _start.distance_to(_now) < MIN_DRAG:
				if _removing:
					cancelled.emit()        ## a right-click without a drag backs out
				else:
					_toggle_at(event.position)
			else:
				for t in _in_box():
					var i := _index_of(t["block_id"], t["slot"])
					if _removing and i >= 0:
						picks.remove_at(i)
					elif not _removing and i < 0:
						picks.append(t)
			picks_changed.emit()
			queue_redraw()
			return true
	elif event is InputEventMouseMotion and _dragging:
		_now = event.position
		queue_redraw()
		return false    ## let the hover tag follow the mouse too
	return false


func _toggle_at(pos: Vector2) -> void:
	var hit := city_view.pick(pos)
	var block: Block = hit["block"]
	if block == null or hit["slot"] < 0:
		return
	var i := _index_of(block.block_id, hit["slot"])
	if i >= 0:
		picks.remove_at(i)
	elif _is_valid(block.block_id, hit["slot"]):
		picks.append({"block_id": block.block_id, "slot": hit["slot"]})


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()    ## the camera may have moved under the rings


func _draw() -> void:
	var preview := {}
	if _dragging and _start.distance_to(_now) >= MIN_DRAG:
		var box := _box_points()
		var fill := Color(0.98, 0.86, 0.56, 0.10) if not _removing else Color(0.9, 0.3, 0.2, 0.10)
		var edge := HudBrass.BRASS_HI if not _removing else HudBrass.DOWN
		var ub := _unit_box()
		if ub.size.x > 0.02 and ub.size.y > 0.02:
			draw_colored_polygon(box, fill)
		var outline := box.duplicate()
		outline.append(box[0])
		draw_polyline(outline, edge, 2.0, true)
		for t in _in_box():
			preview["%s|%d" % [t["block_id"], t["slot"]]] = true
	var r := clampf(14.0 * city_view.zoom / 0.5, 7.0, 22.0)
	for t in picks:
		var block: Block = GameState.grid.blocks.get(t["block_id"])
		var p := city_view.lot_screen(block, t["slot"])
		var gone := _removing and preview.has("%s|%d" % [t["block_id"], t["slot"]])
		draw_arc(p, r, 0, TAU, 24, Color(0, 0, 0, 0.6), 4.0)
		draw_arc(p, r, 0, TAU, 24, HudBrass.DOWN if gone else HudBrass.BRASS_HI, 2.5)
	if not _removing:
		for key in preview:
			var parts: PackedStringArray = key.split("|")
			if is_picked(parts[0], int(parts[1])):
				continue
			var block: Block = GameState.grid.blocks.get(parts[0])
			draw_arc(city_view.lot_screen(block, int(parts[1])), r, 0, TAU, 24, Color(HudBrass.BRASS_HI, 0.55), 2.0)
