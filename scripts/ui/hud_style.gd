extends RefCounted
class_name HudStyle
## Look of the HUD: one dark, brass-trimmed theme and the few small custom
## widgets (heat meter, action pips) the bars use.

const INK := Color(0.07, 0.065, 0.06, 0.92)        ## panel background
const INK_SOFT := Color(0.12, 0.11, 0.10, 0.95)
const BRASS := Color(0.86, 0.68, 0.36)
const BRASS_DIM := Color(0.55, 0.44, 0.26)
const PAPER := Color(0.93, 0.89, 0.80)             ## main text
const MUTED := Color(0.62, 0.59, 0.53)
const GOOD := Color(0.50, 0.85, 0.50)
const BAD := Color(0.95, 0.45, 0.40)
const HEAT_LOW := Color(0.95, 0.80, 0.30)
const HEAT_MID := Color(0.98, 0.55, 0.20)
const HEAT_HIGH := Color(0.95, 0.25, 0.20)


static func panel(bg := INK, border_bottom := 0, border_top := 0, border_left := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = BRASS_DIM
	s.border_width_bottom = border_bottom
	s.border_width_top = border_top
	s.border_width_left = border_left
	s.set_content_margin_all(8)
	s.content_margin_left = 14
	s.content_margin_right = 14
	return s


static func _button_box(bg: Color, border: Color, width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(4)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.set_color("font_color", "Label", PAPER)
	t.set_color("default_color", "RichTextLabel", PAPER)
	t.set_font_size("font_size", "Label", 15)
	t.set_font_size("normal_font_size", "RichTextLabel", 15)
	t.set_font_size("bold_font_size", "RichTextLabel", 15)

	t.set_stylebox("normal", "Button", _button_box(Color(0.15, 0.135, 0.12), BRASS_DIM))
	t.set_stylebox("hover", "Button", _button_box(Color(0.22, 0.19, 0.15), BRASS))
	t.set_stylebox("pressed", "Button", _button_box(Color(0.36, 0.27, 0.13), BRASS, 2))
	t.set_stylebox("hover_pressed", "Button", _button_box(Color(0.40, 0.30, 0.15), BRASS, 2))
	t.set_stylebox("disabled", "Button", _button_box(Color(0.10, 0.10, 0.09), Color(0.25, 0.23, 0.20)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", PAPER)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color(1, 0.92, 0.7))
	t.set_color("font_hover_pressed_color", "Button", Color(1, 0.92, 0.7))
	t.set_color("font_disabled_color", "Button", Color(0.4, 0.38, 0.35))
	t.set_font_size("font_size", "Button", 15)

	var item_bg := StyleBoxFlat.new()
	item_bg.bg_color = Color(0, 0, 0, 0.0)
	item_bg.set_content_margin_all(4)
	t.set_stylebox("panel", "ItemList", item_bg)
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_color("font_color", "ItemList", PAPER)
	t.set_font_size("font_size", "ItemList", 14)

	t.set_stylebox("panel", "TabContainer", panel(INK_SOFT))
	var tab := _button_box(Color(0.10, 0.09, 0.08), Color(0, 0, 0, 0), 0)
	var tab_sel := _button_box(INK_SOFT, BRASS, 0)
	tab_sel.border_width_top = 2
	t.set_stylebox("tab_unselected", "TabContainer", tab)
	t.set_stylebox("tab_hovered", "TabContainer", tab)
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_color("font_selected_color", "TabContainer", BRASS)
	t.set_color("font_unselected_color", "TabContainer", MUTED)
	t.set_color("font_hovered_color", "TabContainer", PAPER)

	var tip := _button_box(Color(0.05, 0.05, 0.05, 0.96), BRASS_DIM)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", PAPER)
	return t


## "$12,345" style money.
static func money(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + "$" + s + out


static func signed_money(n: int) -> String:
	return ("+" if n >= 0 else "-") + money(absi(n))


## Small caps-ish caption above a value in the top bar.
static func caption(text: String) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", MUTED)
	return l


## The in-game date for a turn: week 1 starts Monday 7 January 1929.
static func date_for_turn(turn: int) -> String:
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var days := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var year := 1929
	var month := 0
	var day := 7 + turn * 7
	while true:
		var dim: int = days[month]
		if month == 1 and year % 4 == 0 and (year % 100 != 0 or year % 400 == 0):
			dim = 29
		if day <= dim:
			break
		day -= dim
		month += 1
		if month == 12:
			month = 0
			year += 1
	return "%s %d, %d" % [MONTHS[month], day, year]


## Heat meter: a bar with the three police thresholds marked, coloured by
## how close the gang is to each.
class HeatMeter extends Control:
	var value := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(150, 14)
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func set_value(v: float) -> void:
		value = v
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0, 0, 0, 0.6))
		var f := clampf(value / 100.0, 0.0, 1.0)
		var c := GOOD
		if value >= ActionDefs.HEAT_HIGH_THRESHOLD:
			c = HEAT_HIGH
		elif value >= ActionDefs.HEAT_MID_THRESHOLD:
			c = HEAT_MID
		elif value >= ActionDefs.HEAT_LOW_THRESHOLD:
			c = HEAT_LOW
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * f, size.y)), c)
		for t in [ActionDefs.HEAT_LOW_THRESHOLD, ActionDefs.HEAT_MID_THRESHOLD, ActionDefs.HEAT_HIGH_THRESHOLD]:
			var x: float = size.x * t / 100.0
			draw_line(Vector2(x, -2), Vector2(x, size.y + 2), Color(1, 1, 1, 0.55), 1.0)
		draw_rect(r, BRASS_DIM, false, 1.0)


## One pip per action: filled = still to spend this week.
class ActionPips extends Control:
	var left := 0
	var total := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func set_actions(l: int, t: int) -> void:
		left = l
		total = t
		custom_minimum_size = Vector2(maxi(t, 1) * 13, 14)
		queue_redraw()

	func _draw() -> void:
		for i in total:
			var c := Vector2(6 + i * 13, size.y * 0.5)
			if i < left:
				draw_circle(c, 5.0, BRASS)
			else:
				draw_arc(c, 4.5, 0, TAU, 16, BRASS_DIM, 1.2)
