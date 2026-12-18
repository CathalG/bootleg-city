extends PanelContainer
class_name ActionMenu
## The orders column down the left of the desk: a Night / Day switch, then
## the five categories from ActionCatalog stacked vertically. Clicking a
## category (or keys 1-5) folds it open to show its actions (keys Z X C V B N);
## only one category is open at a time. Phase-two orders sit greyed at the
## bottom of their category so the plan stays visible.
##
## main.gd owns targeting: it listens to action_picked and tells the menu which
## action is armed (set_active) and why any action can't be used (problem_of).

signal action_picked(id: String)
signal mode_changed(mode: String)

const WIDTH := 214.0
const ACTION_KEYS := [KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M]
const ACTION_KEY_NAMES := ["Z", "X", "C", "V", "B", "N", "M"]

var mode := "loud"
var open_category := ""
var active_action := ""
## Callable(id: String) -> String: why the action is unavailable right now ("" = ok).
var problem_of: Callable

var _cat_buttons := {}    ## category id -> Button
var _cat_boxes := {}      ## category id -> VBoxContainer of its actions
var _chevrons := {}       ## category id -> Label
var _act_buttons := {}    ## action id -> Button
var _cost_labels := {}    ## action id -> Label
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

	# Night / Day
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
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	col.add_child(scroll)

	for i in ActionCatalog.CATEGORIES.size():
		var cat: Dictionary = ActionCatalog.CATEGORIES[i]
		var id: String = cat["id"]
		var head := _button("", "%s (%d)\n%s" % [cat["name"], i + 1, cat["blurb"]])
		head.toggle_mode = true
		head.custom_minimum_size = Vector2(0, 44)
		var hb := _inner_row(head, 10)
		hb.add_child(HudBrass.Icon.new(cat["icon"], 24))
		var name := HudBrass.value(17)
		name.text = cat["name"]
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(name)
		var key := Label.new()
		key.text = "%d" % (i + 1)
		key.add_theme_font_size_override("font_size", 12)
		key.add_theme_color_override("font_color", HudBrass.CAPTION)
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(key)
		var chev := Label.new()
		chev.text = "+"
		chev.add_theme_font_size_override("font_size", 16)
		chev.add_theme_color_override("font_color", HudBrass.BRASS)
		chev.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(chev)
		_chevrons[id] = chev
		head.pressed.connect(func(): toggle_category(id))
		_cat_buttons[id] = head
		list.add_child(head)

		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 3)
		box.visible = false
		var k := 0
		for aid in ActionCatalog.actions_in(id):
			box.add_child(_action_row(aid, k))
			k += 1
		for p in ActionCatalog.PHASE_TWO:
			if p["category"] == id:
				var l := Label.new()
				l.text = "   %s  ·  phase two" % p["name"]
				l.tooltip_text = p["tip"]
				l.mouse_filter = Control.MOUSE_FILTER_PASS
				l.add_theme_font_size_override("font_size", 12)
				l.add_theme_color_override("font_color", Color(0.55, 0.5, 0.4))
				l.clip_text = true
				l.custom_minimum_size.x = 10
				box.add_child(l)
		_cat_boxes[id] = box
		list.add_child(box)
	set_mode(mode)


func _button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	return b


func _inner_row(b: Button, left: float) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = left
	hb.offset_right = -10
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 7)
	hb.alignment = BoxContainer.ALIGNMENT_BEGIN
	b.add_child(hb)
	return hb


func _action_row(aid: String, index: int) -> Button:
	var def := ActionCatalog.get_def(aid)
	var b := _button("", def["tip"])
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_stylebox_override("normal", HudBrass.frame_box("leather_dim", 6))
	var hb := _inner_row(b, 22)
	hb.add_child(HudBrass.Icon.new(def["icon"], 20))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", -2)
	var name := HudBrass.value(15)
	name.text = def["name"]
	name.clip_text = true
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name)
	var cost := Label.new()
	cost.add_theme_font_size_override("font_size", 11)
	cost.add_theme_color_override("font_color", HudBrass.CAPTION)
	cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(cost)
	hb.add_child(v)
	var key := Label.new()
	key.text = ACTION_KEY_NAMES[index] if index < ACTION_KEY_NAMES.size() else ""
	key.add_theme_font_size_override("font_size", 12)
	key.add_theme_color_override("font_color", HudBrass.CAPTION)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(key)
	_act_buttons[aid] = b
	_cost_labels[aid] = cost
	b.pressed.connect(func():
		b.set_pressed_no_signal(active_action == aid)   ## main decides via set_active
		action_picked.emit(aid))
	return b


func set_mode(m: String) -> void:
	mode = m
	for k in _mode_buttons:
		_mode_buttons[k].set_pressed_no_signal(k == m)
	_mode_note.text = "Quiet: less heat, less fear." if m == "quiet" else "Loud: more heat, scares the neighbours."
	refresh()
	mode_changed.emit(m)


func toggle_category(id: String) -> void:
	open_category = "" if open_category == id else id
	for c in _cat_boxes:
		_cat_boxes[c].visible = c == open_category
		_cat_buttons[c].set_pressed_no_signal(c == open_category)
		_chevrons[c].text = "-" if c == open_category else "+"


func set_active(id: String) -> void:
	active_action = id
	if id != "":
		var cat: String = ActionCatalog.get_def(id).get("category", "")
		if cat != open_category:
			toggle_category(cat)
	for a in _act_buttons:
		_act_buttons[a].set_pressed_no_signal(a == id)
		_act_buttons[a].self_modulate = Color(1.5, 1.3, 0.9) if a == id else Color.WHITE


## Keys: 1-5 open a category, Z X C V B N M pick from the open one.
## Returns true when the key was used.
func handle_key(keycode: int) -> bool:
	if keycode >= KEY_1 and keycode < KEY_1 + ActionCatalog.CATEGORIES.size():
		toggle_category(ActionCatalog.CATEGORIES[keycode - KEY_1]["id"])
		return true
	var i := ACTION_KEYS.find(keycode)
	if i >= 0 and open_category != "":
		var ids := ActionCatalog.actions_in(open_category)
		if i < ids.size() and not _act_buttons[ids[i]].disabled:
			action_picked.emit(ids[i])
			return true
	return false


func refresh() -> void:
	for aid in _act_buttons:
		var b: Button = _act_buttons[aid]
		var why := ""
		if problem_of.is_valid():
			why = problem_of.call(aid)
		b.disabled = why != "" and aid != active_action
		b.tooltip_text = ActionCatalog.get_def(aid)["tip"] + ("\n\n" + why if why != "" else "")
		var line := ActionCatalog.cost_line(aid, mode)
		if ActionCatalog.uses_mode(aid):
			line += "  ·  " + ("night" if mode == "quiet" else "day")
		_cost_labels[aid].text = line
