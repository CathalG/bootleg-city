extends RefCounted
class_name HudStyle
## Look of the HUD: a 1920s office desk. Cream ledger paper with ruled lines
## and a red margin, manila index cards for the actions, a rubber stamp for
## End Week, ink for the figures. Everything is drawn in code (no sprites):
## paper grain and rules are generated once into small tiling textures.

# --- paper and ink
const PAPER := Color(0.93, 0.90, 0.80)             ## ledger paper
const PAPER_LIGHT := Color(0.97, 0.95, 0.88)       ## order slips, planner page
const MANILA := Color(0.86, 0.76, 0.55)            ## index cards, folder tabs
const MANILA_DARK := Color(0.74, 0.63, 0.42)
const INK := Color(0.15, 0.13, 0.11)               ## black ink, main text
const INK_BLUE := Color(0.12, 0.20, 0.42)
const INK_RED := Color(0.68, 0.14, 0.11)
const MUTED := Color(0.42, 0.36, 0.28)             ## pencil / faded ink
const RULE := Color(0.45, 0.60, 0.78, 0.45)        ## blue ruled lines
const MARGIN := Color(0.82, 0.30, 0.28, 0.65)      ## red margin line
const GOOD := Color(0.13, 0.42, 0.16)              ## green ink
const BAD := INK_RED
const BRASS := Color(0.80, 0.63, 0.32)
const LEATHER := Color(0.23, 0.12, 0.07)
const ON_WOOD := Color(0.93, 0.86, 0.70)           ## captions written straight on the desk
const HEAT_LOW := Color(0.85, 0.62, 0.10)
const HEAT_MID := Color(0.85, 0.38, 0.08)
const HEAT_HIGH := INK_RED

const RULE_GAP := 24
const MARGIN_X := 30

static var _tex_cache := {}


# ---------------------------------------------------------------- fonts

static func serif() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Georgia", "Book Antiqua", "Palatino Linotype", "Times New Roman", "DejaVu Serif", "Liberation Serif", "serif"])
	return f


static func typewriter(bold := false) -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Courier Prime", "Courier New", "Courier", "Liberation Mono", "DejaVu Sans Mono", "monospace"])
	f.font_weight = 700 if bold else 400
	return f


static func heading() -> Font:
	var f := serif()
	f.font_weight = 700
	return f


# ---------------------------------------------------------------- paper

## Cream paper grain, optionally with blue rules every RULE_GAP px and a red
## margin line. Tiles; the left MARGIN_X+10 px are kept whole by the style box.
static func paper_texture(base: Color, ruled: bool, margin: bool) -> Texture2D:
	var key := "%s/%s/%s" % [base.to_html(), ruled, margin]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var w := 256
	var h := RULE_GAP * 10
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1929
	for y in h:
		for x in w:
			var n := rng.randf_range(-0.025, 0.025)
			var fibre := 0.012 * sin(float(x) * 0.21 + float(y) * 1.7 + rng.randf() * 0.5)
			var c := Color(base.r + n + fibre, base.g + n + fibre, base.b + n * 1.2, 1.0)
			if ruled and y % RULE_GAP == RULE_GAP - 1:
				c = c.lerp(Color(RULE, 1.0), RULE.a)
			if margin and (x == MARGIN_X or x == MARGIN_X + 3):
				c = c.lerp(Color(MARGIN, 1.0), MARGIN.a)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func paper_box(base := PAPER, ruled := false, margin := false, pad := 10.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = paper_texture(base, ruled, margin)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	if margin:
		s.texture_margin_left = MARGIN_X + 10
	s.set_content_margin_all(pad)
	s.content_margin_left = (MARGIN_X + 14) if margin else pad + 4
	s.content_margin_right = pad + 4
	return s


## A card or slip: flat paper with a soft drop shadow onto the desk.
static func card_box(bg: Color, border: Color, width := 1, shadow := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(2)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = shadow
	s.shadow_offset = Vector2(1, 2)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


## The End Week button: a red rubber-stamp impression, double ruled border.
static func stamp_box(ink: Color, hover := false) -> StyleBoxFlat:
	var s := card_box(PAPER_LIGHT if not hover else Color(1.0, 0.96, 0.88), ink, 3, 5)
	s.set_corner_radius_all(3)
	s.expand_margin_left = 2
	s.expand_margin_right = 2
	s.content_margin_left = 18
	s.content_margin_right = 18
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = serif()
	t.default_font_size = 15
	t.set_color("font_color", "Label", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_font("normal_font", "RichTextLabel", serif())
	t.set_font("bold_font", "RichTextLabel", heading())
	t.set_font("mono_font", "RichTextLabel", typewriter())
	t.set_font_size("normal_font_size", "RichTextLabel", 15)
	t.set_font_size("bold_font_size", "RichTextLabel", 15)

	# Action buttons are manila index cards; pressed = picked up, ringed in red.
	t.set_stylebox("normal", "Button", card_box(MANILA, MANILA_DARK))
	t.set_stylebox("hover", "Button", card_box(MANILA.lightened(0.12), INK.lightened(0.3), 1, 6))
	t.set_stylebox("pressed", "Button", card_box(PAPER_LIGHT, INK_RED, 2, 7))
	t.set_stylebox("hover_pressed", "Button", card_box(PAPER_LIGHT, INK_RED, 2, 8))
	var spent := card_box(MANILA.darkened(0.35), MANILA.darkened(0.45), 1, 2)
	t.set_stylebox("disabled", "Button", spent)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", typewriter(true))
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK_RED)
	t.set_color("font_hover_pressed_color", "Button", INK_RED)
	t.set_color("font_disabled_color", "Button", Color(0.30, 0.25, 0.18))
	t.set_font_size("font_size", "Button", 15)

	var item_bg := StyleBoxEmpty.new()
	item_bg.set_content_margin_all(2)
	t.set_stylebox("panel", "ItemList", item_bg)
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_stylebox("hovered", "ItemList", StyleBoxEmpty.new())
	t.set_color("font_color", "ItemList", INK)
	t.set_color("font_hovered_color", "ItemList", INK_BLUE)
	t.set_color("guide_color", "ItemList", Color(0, 0, 0, 0))
	t.set_font("font", "ItemList", typewriter())
	t.set_font_size("font_size", "ItemList", 14)
	t.set_constant("v_separation", "ItemList", RULE_GAP - 17)

	# The drawer is a ledger: ruled page with a red margin, manila folder tabs.
	t.set_stylebox("panel", "TabContainer", paper_box(PAPER, true, true, 12))
	var tab := card_box(MANILA_DARK, MANILA_DARK.darkened(0.2), 1, 2)
	tab.content_margin_left = 16
	tab.content_margin_right = 16
	tab.set_corner_radius_all(0)
	tab.corner_radius_top_left = 6
	tab.corner_radius_top_right = 6
	var tab_sel := tab.duplicate() as StyleBoxFlat
	tab_sel.bg_color = PAPER
	tab_sel.border_color = PAPER.darkened(0.2)
	tab_sel.shadow_size = 0
	t.set_stylebox("tab_unselected", "TabContainer", tab)
	t.set_stylebox("tab_hovered", "TabContainer", tab)
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tabbar_background", "TabContainer", StyleBoxEmpty.new())
	t.set_font("font", "TabContainer", heading())
	t.set_color("font_selected_color", "TabContainer", INK)
	t.set_color("font_unselected_color", "TabContainer", INK.lightened(0.15))
	t.set_color("font_hovered_color", "TabContainer", INK_BLUE)

	t.set_stylebox("panel", "TooltipPanel", card_box(PAPER_LIGHT, MUTED, 1, 3))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font("font", "TooltipLabel", typewriter())
	t.set_font_size("font_size", "TooltipLabel", 14)

	var thin := StyleBoxEmpty.new()
	t.set_stylebox("scroll", "HScrollBar", thin)
	t.set_stylebox("scroll", "VScrollBar", thin)
	return t


# ---------------------------------------------------------------- text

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


## A ledger column heading: small red-ink capitals.
static func caption(text: String, on_wood := false) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_override("font", heading())
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", ON_WOOD if on_wood else INK_RED)
	return l


## A figure entered in the ledger, typewritten.
static func figure(size := 17, bold := true) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", typewriter(bold))
	l.add_theme_font_size_override("font_size", size)
	return l


## The in-game date for a turn: week 1 starts Monday 5 January 1920,
## the week the brothers meet at the docks, days before Prohibition.
## `later`: days after the Monday it starts on.
static func date_for_turn(turn: int, later := 0) -> String:
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var days := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var year := 1920
	var month := 0
	var day := 5 + turn * 7 + later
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
	return "%d %s %d" % [day, MONTHS[month], year]


# ---------------------------------------------------------------- widgets

## Heat as a hand-drawn thermometer scale: an ink outline, a coloured fill,
## and tick marks at the three police thresholds.
class HeatMeter extends Control:
	var value := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(150, 16)
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func set_value(v: float) -> void:
		value = v
		queue_redraw()

	func _draw() -> void:
		var bulb := Vector2(7, size.y * 0.5)
		var tube := Rect2(Vector2(10, size.y * 0.5 - 3.5), Vector2(size.x - 12, 7))
		var f := clampf(value / 100.0, 0.0, 1.0)
		var c := GOOD
		if value >= ActionDefs.HEAT_HIGH_THRESHOLD:
			c = HEAT_HIGH
		elif value >= ActionDefs.HEAT_MID_THRESHOLD:
			c = HEAT_MID
		elif value >= ActionDefs.HEAT_LOW_THRESHOLD:
			c = HEAT_LOW
		draw_rect(Rect2(tube.position, Vector2(tube.size.x * f, tube.size.y)), Color(c, 0.85))
		draw_circle(bulb, 6.5, Color(c, 0.85))
		draw_rect(tube, INK, false, 1.2)
		draw_arc(bulb, 6.5, 0, TAU, 20, INK, 1.2)
		for th in [ActionDefs.HEAT_LOW_THRESHOLD, ActionDefs.HEAT_MID_THRESHOLD, ActionDefs.HEAT_HIGH_THRESHOLD]:
			var x: float = tube.position.x + tube.size.x * th / 100.0
			draw_line(Vector2(x, tube.position.y - 4), Vector2(x, tube.end.y + 4), INK_RED, 1.2)


## Actions as tally marks: one stroke per action, bundled in fives; spent
## ones are struck through in red, like crossed-off ledger entries.
class ActionPips extends Control:
	var left := 0
	var total := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func set_actions(l: int, t: int) -> void:
		left = l
		total = t
		custom_minimum_size = Vector2(_x_of(maxi(t, 1)) + 4, 20)
		queue_redraw()

	func _x_of(i: int) -> float:
		return 3.0 + (i - int(i / 5)) * 6.0 + int(i / 5) * 10.0

	func _draw() -> void:
		## Spent actions fade to pencil; each full five gets its stroke across.
		for i in total:
			var x := _x_of(i)
			var wob := 0.6 * sin(i * 2.3)
			var c := INK if i < left else Color(MUTED, 0.35)
			if i % 5 == 4:
				draw_line(Vector2(_x_of(i - 4) - 3, size.y - 5), Vector2(x - 3, 5), c, 1.8)
			else:
				draw_line(Vector2(x + wob, 3), Vector2(x - wob, size.y - 3), c, 1.6)


## The leather-bound planner the city map lies in: shadow on the desk, a
## stitched leather border, binder rings across the top, a cream page.
class PlannerFrame extends Control:
	const BORDER := 12.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		for i in 6:
			var g := float(i + 1) * 2.0
			draw_rect(r.grow(g).grow_individual(0, 0, 2, 4), Color(0, 0, 0, 0.07), true)
		draw_rect(r, LEATHER)
		var stitch := r.grow(-BORDER * 0.45)
		_dashed_rect(stitch, Color(0.78, 0.66, 0.45, 0.8))
		var page := r.grow(-BORDER)
		draw_texture_rect(HudStyle.paper_texture(PAPER_LIGHT, false, false), page, true)
		draw_rect(page, Color(0, 0, 0, 0.25), false, 1.0)
		# Binder rings over the top edge.
		var n := int(size.x / 110.0)
		for i in n:
			var x := (i + 0.5) * size.x / n
			var c := Vector2(x, 2)
			draw_rect(Rect2(c + Vector2(-5, 6), Vector2(10, 7)), Color(0.08, 0.05, 0.03))
			draw_arc(c, 9.0, PI * 0.95, PI * 2.05, 18, Color(0.55, 0.55, 0.58), 3.5)
			draw_arc(c, 9.0, PI * 1.1, PI * 1.6, 10, Color(0.92, 0.92, 0.95), 1.2)

	func _dashed_rect(r: Rect2, c: Color) -> void:
		var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
		for i in 4:
			draw_dashed_line(pts[i], pts[i + 1], c, 1.2, 5.0)


## The planner page itself, drawn behind the city inside the view: paper
## with a faint pencilled planning grid, fixed in place while the map moves.
static func draw_planner_page(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_texture_rect(paper_texture(PAPER_LIGHT, false, false), rect, true)
	var step := 32.0
	var x := rect.position.x + step
	var i := 1
	while x < rect.end.x:
		ci.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color(RULE, 0.25 if i % 5 else 0.5), 1.0)
		x += step
		i += 1
	var y := rect.position.y + step
	i = 1
	while y < rect.end.y:
		ci.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(RULE, 0.25 if i % 5 else 0.5), 1.0)
		y += step
		i += 1
