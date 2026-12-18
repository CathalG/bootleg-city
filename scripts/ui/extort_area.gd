extends Control
class_name ExtortArea
## Extort mode on the map: paint the order onto businesses. Drag over the
## city and every business the brush passes over is picked, until the crew's
## actions run out (then the remaining targets go dim and the brush stops);
## right-click or right-drag de-paints. Tick queues the order, X drops it.
## Lives over the IsoCityView (same coordinates); main.gd feeds it mouse events.

signal picks_changed
signal confirmed
signal cancelled

const MIN_DRAG := 6.0
const BRUSH := 0.45         ## brush radius, in lot widths on screen

var city_view: IsoCityView
var valid := {}             ## block_id -> Array[int]: businesses this crew can extort
var picks: Array = []       ## [{block_id, slot}] in pick order
var room := 999             ## most businesses this crew can take on (actions left x EXTORT_PER_ACTION)
var _dragging := false
var _removing := false
var _moved := false         ## this press became a drag (paint), not a click (toggle)
var _start := Vector2.ZERO
var _now := Vector2.ZERO
var _last := Vector2.ZERO   ## last painted point: the stroke fills in between, so fast drags leave no gaps
var _button := 0
var _blocked := 0.0         ## > 0 just after the brush hit the action limit: flash the brush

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
	hint_label = HudBrass.caption("Paint over businesses to pick them  ·  right-click or right-drag de-paints  ·  Enter confirms  ·  Esc cancels")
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


func begin(valid_slots: Dictionary, preselect: Array = [], max_picks := 999) -> void:
	valid = valid_slots
	room = max_picks
	picks.clear()
	for t in preselect:
		if _is_valid(t["block_id"], t["slot"]) and picks.size() < room:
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


## No actions left for more: the other targets go dim and the brush stops.
func is_full() -> bool:
	return picks.size() >= room


func is_picked(block_id: String, slot: int) -> bool:
	return _index_of(block_id, slot) >= 0


func _index_of(block_id: String, slot: int) -> int:
	for i in picks.size():
		if picks[i]["block_id"] == block_id and picks[i]["slot"] == slot:
			return i
	return -1


func _is_valid(block_id: String, slot: int) -> bool:
	return valid.get(block_id, []).has(slot)


func _brush_px() -> float:
	return maxf(10.0, IsoCityView.UNIT_W * city_view.zoom * BRUSH)


## Paint (or erase) every business the brush touches between _last and p.
## Returns true if the picks changed.
func _stroke(p: Vector2) -> bool:
	var r := _brush_px()
	var steps := maxi(1, int(ceil(_last.distance_to(p) / (r * 0.5))))
	var changed := false
	for k in range(1, steps + 1):
		var at := _last.lerp(p, float(k) / steps)
		for t in _under(at, r):
			var i := _index_of(t["block_id"], t["slot"])
			if _removing:
				if i >= 0:
					picks.remove_at(i)
					changed = true
			elif i < 0:
				if is_full():
					_blocked = 0.6
				else:
					picks.append(t)
					changed = true
	_last = p
	return changed


## Valid businesses whose lot is within r pixels of `at`, or under it.
func _under(at: Vector2, r: float) -> Array:
	var out: Array = []
	var hit := city_view.pick(at)
	var hb: Block = hit.get("block")
	if hb != null and hit.get("slot", -1) >= 0 and _is_valid(hb.block_id, hit["slot"]):
		out.append({"block_id": hb.block_id, "slot": hit["slot"]})
	for block_id in valid:
		var block: Block = GameState.grid.blocks.get(block_id)
		for slot in valid[block_id]:
			if city_view.lot_screen(block, slot).distance_to(at) <= r:
				if not (hb != null and hb.block_id == block_id and hit.get("slot", -1) == slot):
					out.append({"block_id": block_id, "slot": slot})
	return out


## Returns true when the event was used.
func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT):
		if event.pressed and not _dragging:
			_dragging = true
			_moved = false
			_removing = event.button_index == MOUSE_BUTTON_RIGHT
			_button = event.button_index
			_start = event.position
			_now = event.position
			_last = event.position
			queue_redraw()
			return true
		if not event.pressed and _dragging and event.button_index == _button:
			_dragging = false
			_now = event.position
			if not _moved:
				_last = event.position
				_stroke(event.position)     ## a click paints (or, right button, de-paints) what's under it
			else:
				_stroke(event.position)
			picks_changed.emit()
			queue_redraw()
			return true
	elif event is InputEventMouseMotion:
		_now = event.position
		if _dragging:
			if not _moved and _start.distance_to(_now) >= MIN_DRAG:
				_moved = true
				_last = _start
			if _moved and _stroke(_now):
				picks_changed.emit()
		queue_redraw()
		return false    ## let the hover tag follow the mouse too
	return false


func _process(delta: float) -> void:
	if visible:
		_blocked = maxf(0.0, _blocked - delta)
		queue_redraw()    ## the camera may have moved under the rings


func _draw() -> void:
	var r := clampf(14.0 * city_view.zoom / 0.5, 7.0, 22.0)
	for t in picks:
		var block: Block = GameState.grid.blocks.get(t["block_id"])
		var p := city_view.lot_screen(block, t["slot"])
		draw_arc(p, r, 0, TAU, 24, Color(0, 0, 0, 0.6), 4.0)
		draw_arc(p, r, 0, TAU, 24, HudBrass.BRASS_HI, 2.5)
		draw_circle(p, r * 0.45, Color(HudBrass.BRASS_HI, 0.85))
	# The brush under the cursor: brass to paint, red to erase or when the
	# crew has no actions left for more.
	var full := is_full() and not _removing
	var col: Color = HudBrass.DOWN if (_removing or full) else HudBrass.BRASS_HI
	var br := _brush_px()
	var a := 0.9 if _dragging else 0.45
	if _blocked > 0.0:
		a = 0.6 + 0.4 * sin(_blocked * 30.0)
	draw_circle(_now, br, Color(col, 0.08 if not _dragging else 0.14))
	draw_arc(_now, br, 0, TAU, 32, Color(col, a), 2.0, true)
	if full and _blocked > 0.0:
		draw_string(get_theme_default_font(), _now + Vector2(br + 6, 5), "No actions left", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col, a))
