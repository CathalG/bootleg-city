extends PanelContainer
class_name ActionMenu
## The orders column down the left of the desk: a Night / Day switch, then
## every action from ActionCatalog in one list. Actions are grouped by type
## (ActionCatalog.CATEGORIES order) with a thin rule between groups but no
## headings. Action rows are flat (no brass frame) with a hover highlight;
## the armed one stays lit. Phase-two orders sit greyed at the bottom.
##
## main.gd owns targeting: it listens to action_picked and tells the menu which
## action is armed (set_active) and why any action can't be used (problem_of).

signal action_picked(id: String)
signal mode_changed(mode: String)

const WIDTH := 214.0
const ROW_H := 30.0

var mode := "loud"
var active_action := ""
## Callable(id: String) -> String: why the action is unavailable right now ("" = ok).
var problem_of: Callable

var _act_buttons := {}    ## action id -> Button
var _cost_labels := {}    ## action id -> Label
var _name_labels := {}    ## action id -> Label
var _mode_buttons := {}   ## mode -> Button
var _mode_note: Label


func _init() -> void:
	custom_minimum_size.x = WIDTH
	add_theme_stylebox_override("panel", HudBrass.frame_box("leather", 10))
	mouse_filter = Control.MOUSE_FILTER_STOP

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	col.add_child(HudBrass.caption("Orders this week"))

	# Night / Day (keeps the brass buttons, like the rest of the HUD)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	for m in ["quiet", "loud"]:
		var b := _button(ActionCatalog.MODES[m]["name"], ActionCatalog.MODES[m]["tip"] + "\nApplies to orders you queue from now on.")
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		var mm: String = m
		b.pressed.connect(func(): set_mode(mm))
		_mode_buttons[m] = b
		row.add_child(b)
	col.add_child(row)
	_mode_note = Label.new()
	_mode_note.add_theme_font_size_override("font_size", 11)
	_mode_note.add_theme_color_override("font_color", HudBrass.CAPTION)
	_mode_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mode_note.custom_minimum_size.x = WIDTH - 30
	col.add_child(_mode_note)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 1)
	scroll.add_child(list)
	col.add_child(scroll)

	var first := true
	for cat in ActionCatalog.CATEGORIES:
		var ids := ActionCatalog.actions_in(cat["id"])
		if ids.is_empty():
			continue
		if not first:
			list.add_child(_rule())
		first = false
		for aid in ids:
			list.add_child(_action_row(aid))

	list.add_child(_rule())
	for p in ActionCatalog.PHASE_TWO:
		var l := Label.new()
		l.text = "%s  ·  later" % p["name"]
		l.tooltip_text = p["tip"]
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.clip_text = true
		l.custom_minimum_size = Vector2(10, 22)
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", Color(0.5, 0.46, 0.38))
		list.add_child(l)
	set_mode(mode)


func _button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	return b


func _rule() -> HSeparator:
	var sep := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = Color(HudBrass.BRASS, 0.28)
	line.thickness = 1
	sep.add_theme_stylebox_override("separator", line)
	sep.add_theme_constant_override("separation", 9)
	return sep


## Flat row style: nothing at rest, a soft wash on hover, brass bar when armed.
static func _flat(bg: Color, bar := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bar
	s.border_width_left = 3 if bar.a > 0.0 else 0
	s.set_corner_radius_all(3)
	s.content_margin_left = 8
	s.content_margin_right = 6
	return s


func _action_row(aid: String) -> Button:
	var def := ActionCatalog.get_def(aid)
	var b := _button("", def["tip"])
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, ROW_H)
	b.add_theme_stylebox_override("normal", _flat(Color(0, 0, 0, 0)))
	b.add_theme_stylebox_override("hover", _flat(Color(1, 0.92, 0.7, 0.10)))
	b.add_theme_stylebox_override("pressed", _flat(Color(0.78, 0.6, 0.32, 0.22), HudBrass.BRASS_HI))
	b.add_theme_stylebox_override("hover_pressed", _flat(Color(0.78, 0.6, 0.32, 0.28), HudBrass.BRASS_HI))
	b.add_theme_stylebox_override("disabled", _flat(Color(0, 0, 0, 0)))
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 8
	hb.offset_right = -6
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 7)
	b.add_child(hb)
	hb.add_child(HudBrass.Icon.new(def["icon"], 18))
	var name := HudBrass.value(15)
	name.text = def["name"]
	name.clip_text = true
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(name)
	var cost := Label.new()
	cost.add_theme_font_size_override("font_size", 11)
	cost.add_theme_color_override("font_color", HudBrass.CAPTION)
	cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(cost)
	_act_buttons[aid] = b
	_cost_labels[aid] = cost
	_name_labels[aid] = name
	b.mouse_entered.connect(func(): if not b.disabled: name.add_theme_color_override("font_color", Color.WHITE))
	b.mouse_exited.connect(func(): _paint(aid))
	b.pressed.connect(func():
		b.set_pressed_no_signal(active_action == aid)   ## main decides via set_active
		action_picked.emit(aid))
	return b


func _paint(aid: String) -> void:
	var col := HudBrass.CREAM
	if aid == active_action:
		col = HudBrass.BRASS_HI
	elif _act_buttons[aid].disabled:
		col = Color(0.5, 0.46, 0.38)
	_name_labels[aid].add_theme_color_override("font_color", col)


func set_mode(m: String) -> void:
	mode = m
	for k in _mode_buttons:
		_mode_buttons[k].set_pressed_no_signal(k == m)
	_mode_note.text = "Quiet: less heat, less fear." if m == "quiet" else "Loud: more heat, scares the neighbours."
	refresh()
	mode_changed.emit(m)


func set_active(id: String) -> void:
	active_action = id
	for a in _act_buttons:
		_act_buttons[a].set_pressed_no_signal(a == id)
		_paint(a)


## No per-action hotkeys while the list settles; kept so main.gd can ask.
func handle_key(_keycode: int) -> bool:
	return false


func refresh() -> void:
	for aid in _act_buttons:
		var b: Button = _act_buttons[aid]
		var why := ""
		if problem_of.is_valid():
			why = problem_of.call(aid)
		b.disabled = why != "" and aid != active_action
		b.tooltip_text = ActionCatalog.get_def(aid)["tip"] + ("\n\n" + why if why != "" else "")
		_cost_labels[aid].text = ActionCatalog.cost_line(aid, mode)
		_paint(aid)
