extends RefCounted
class_name Deco
## The game screen's look, from the wireframe Cathal approved on 2026-12-24
## (docs/ui-wireframe): flat bottle-green panels, thin brass rules, a paper
## detail pane, poster lettering for names. Colours, fonts, style boxes and the
## small widgets every part of the screen is made of. Sizes are for 1920x1080
## (project.godot scales the whole canvas to the window).

const TOP_H := 80.0       ## top bar
const BAR_H := 126.0      ## bottom bar
const SIDE_W := 460.0     ## detail pane

const BG := Color("#0b1310")
const PANEL := Color("#14211c")
const PANEL_HI := Color("#22362e")
const LINE := Color("#3a5046")
const BRASS := Color("#d6a552")
const BRASS_HI := Color("#e6b968")
const INK := Color("#f1e6cd")          ## light text on panels
const DIM := Color("#b4bba9")
const PAPER := Color("#ead9b2")
const PAPER_LO := Color("#dcc795")
const DARK := Color("#2b2015")         ## dark text on paper
const FADED := Color("#66523a")
const ON_BRASS := Color("#1d1407")
const RED := Color("#c8432b")
const RED_INK := Color("#96301c")
const GREEN_INK := Color("#2f6b4a")
const BLUE := Color("#79b4c9")
const BLUE_INK := Color("#1f5f74")
const FEAR := Color("#e08a2e")
const FEAR_INK := Color("#b4620f")
const NIGHT := Color("#a9b0bd")        ## an order card done after dark

const FONTS := "res://assets/fonts/"

static var _fonts := {}


# ---------------------------------------------------------------- fonts

static func _font(file: String) -> Font:
	if not _fonts.has(file):
		var spare := HudBrass.serif()
		var f: Font = load(FONTS + file) if ResourceLoader.exists(FONTS + file) else null
		if f != null:
			f.fallbacks = [spare]      ## for the odd letter a face lacks
			if file.begins_with("AlegreyaSans"):      ## its word space nearly vanishes at these sizes
				var wide := FontVariation.new()
				wide.base_font = f
				wide.spacing_space = 2
				f = wide
		_fonts[file] = f if f != null else spare
	return _fonts[file]


## Poster lettering: names, the week, Start week.
static func title() -> Font:
	return _font("Limelight-Regular.ttf")


static func body() -> Font:
	return _font("AlegreyaSans-Medium.ttf")


static func bold() -> Font:
	return _font("AlegreyaSans-ExtraBold.ttf")


## Newsprint: trade adverts.
static func print_face() -> Font:
	return _font("OldStandard-Regular.ttf")


static func print_bold() -> Font:
	return _font("OldStandard-Bold.ttf")


static func print_italic() -> Font:
	return _font("OldStandard-Italic.ttf")


## Newspaper headlines: the narrow gothic of the wood-type trays.
static func headline() -> Font:
	return _font("LeagueGothic-Regular.ttf")


## The newspaper's own name.
static func blackletter() -> Font:
	return _font("UnifrakturCook-Bold.ttf")


## Somebody's pen on notepaper.
static func handwriting() -> Font:
	return _font("NothingYouCouldDo-Regular.ttf")


# ---------------------------------------------------------------- style boxes

static func box(bg: Color, border := Color.TRANSPARENT, width := 0, radius := 0, pad := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = body()
	t.default_font_size = 22
	t.set_color("font_color", "Label", INK)
	t.set_color("default_color", "RichTextLabel", DARK)
	t.set_font("normal_font", "RichTextLabel", body())
	t.set_font("bold_font", "RichTextLabel", bold())
	t.set_font("italics_font", "RichTextLabel", body())
	for k in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		t.set_font_size(k, "RichTextLabel", 21)
	t.set_font("font", "PopupMenu", bold())
	t.set_font_size("font_size", "PopupMenu", 22)
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", ON_BRASS)
	t.set_color("font_disabled_color", "PopupMenu", Color(DIM, 0.5))
	t.set_stylebox("panel", "PopupMenu", box(PANEL, BRASS, 2, 8, 10))
	t.set_stylebox("hover", "PopupMenu", box(BRASS, BRASS, 0, 4))
	t.set_constant("v_separation", "PopupMenu", 14)
	t.set_constant("item_start_padding", "PopupMenu", 10)
	t.set_constant("item_end_padding", "PopupMenu", 14)
	t.set_stylebox("panel", "TooltipPanel", box(PANEL, BRASS, 1, 4, 10))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 19)
	for bar in ["VScrollBar", "HScrollBar"]:
		var track := box(Color.TRANSPARENT)
		track.content_margin_left = 6
		track.content_margin_right = 6
		t.set_stylebox("scroll", bar, track)
		for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(st, bar, box(Color(FADED, 0.45 if st == "grabber" else 0.8), Color.TRANSPARENT, 0, 4))
	return t


# ---------------------------------------------------------------- text

static func label(text: String, px := 22, colour := INK, face: Font = null, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", face if face != null else body())
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_constant_override("line_spacing", -1)
	return l


static func hbox(gap := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func vbox(gap := 0) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


## The picture for the player himself.
static func boss_face() -> Texture2D:
	return load(Portraits.BOSS) if ResourceLoader.exists(Portraits.BOSS) else HudBrass.icon_tex("outfit")


## The icon of an order's action.
static func order_icon(order: Dictionary) -> Texture2D:
	var id: String = order.get("action", order.get("type", ""))
	return HudBrass.icon_tex(ActionCatalog.get_def(id).get("icon", "extort"))


# ---------------------------------------------------------------- clickable box

## Anything you can press: a row, a tile, a tab, a big button. It wraps its
## contents (which never take the mouse) in one of three style boxes.
class Hit extends PanelContainer:
	signal pressed
	signal hovered(on: bool)
	var rest: StyleBox
	var lit: StyleBox
	var held: StyleBox                ## while `on`
	var on := false:
		set(v):
			on = v
			_restyle()
	var disabled := false:
		set(v):
			disabled = v
			modulate.a = 0.4 if v else 1.0
			_restyle()
	var _over := false
	var _down := false

	func _init(content: Control, normal: StyleBox, hover: StyleBox, selected: StyleBox = null) -> void:
		rest = normal
		lit = hover
		held = selected if selected != null else hover
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if content != null:
			add_child(content)
			_mute(content)
		mouse_entered.connect(func(): _set_over(true))
		mouse_exited.connect(func(): _set_over(false))
		_restyle()

	func _mute(c: Node) -> void:
		if c is Control:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in c.get_children():
			_mute(k)

	func _set_over(v: bool) -> void:
		_over = v
		if not v:
			_down = false
		_restyle()
		hovered.emit(v)

	func _restyle() -> void:
		add_theme_stylebox_override("panel", held if on else (lit if _over and not disabled else rest))

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if e.pressed:
				_down = true
			elif _down:
				_down = false
				if not disabled:
					pressed.emit()


## A wide button on paper: dark, or outlined when `quiet`.
static func big(text: String, cb: Callable, tip := "", quiet := false) -> Hit:
	var l := label(text, 21, DARK if quiet else PAPER, bold())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var normal := box(Color.TRANSPARENT if quiet else DARK, DARK, 3, 7, 12)
	var hover := box(Color(DARK, 0.14) if quiet else DARK.lightened(0.18), DARK, 3, 7, 12)
	for s in [normal, hover]:
		s.content_margin_left = 20
		s.content_margin_right = 20
	var b := Hit.new(l, normal, hover)
	b.tooltip_text = tip
	b.pressed.connect(cb)
	return b


## A short button that belongs to the row above it.
static func small(text: String, cb: Callable, tip := "") -> Hit:
	var normal := box(DARK, DARK, 2, 6, 4)
	var hover := box(DARK.lightened(0.18), DARK, 2, 6, 4)
	for s in [normal, hover]:
		s.content_margin_left = 16
		s.content_margin_right = 16
	var b := Hit.new(label(text, 20, PAPER, bold()), normal, hover)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.tooltip_text = tip
	b.pressed.connect(cb)
	return b


# ---------------------------------------------------------------- drawn widgets

## A bar filled to `ratio`; `ghost` shows where this week's plan takes it.
class Meter extends Control:
	var ratio := 0.0
	var ghost := 0.0
	var fill := Deco.DARK
	var track := Color("#c3ab77")

	func _init(r: float, colour: Color, back: Color, px := Vector2(60, 13)) -> void:
		ratio = clampf(r, 0.0, 1.0)
		fill = colour
		track = back
		custom_minimum_size = px
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_ratio(r: float) -> void:
		ratio = clampf(r, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		draw_style_box(Deco.box(track, track, 0, 3), Rect2(Vector2.ZERO, size))
		if ratio > 0.0:
			draw_style_box(Deco.box(fill, fill, 0, 3), Rect2(0, 0, maxf(size.x * ratio, 4.0), size.y))


## A round gauge: the arc is the value, its pale end what this week's plan
## adds, with a number or an icon in the middle.
class Dial extends Control:
	var ratio := 0.0
	var plan := 0.0
	var colour := Deco.BRASS
	var text := ""
	var icon: Texture2D

	func _init(px := 64.0) -> void:
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func put(r: float, planned := 0.0, t := "") -> void:
		ratio = clampf(r, 0.0, 1.0)
		plan = planned
		text = t
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var w := size.x * 0.13
		var r := size.x * 0.5 - w * 0.5 - 1.0
		var top := -PI / 2
		draw_arc(c, r, 0, TAU, 48, Color("#08100d"), w, true)
		if ratio > 0.0:
			draw_arc(c, r, top, top + TAU * ratio, 48, colour, w, true)
		if absf(plan) > 0.004:
			var to := clampf(ratio + plan, 0.0, 1.0)
			var ghost := Color("#f1c9a8") if plan > 0.0 else Color(Deco.BLUE, 0.9)
			draw_arc(c, r, top + TAU * minf(ratio, to), top + TAU * maxf(ratio, to), 32, ghost, w, true)
		if icon != null:
			var s := size.x * 0.5
			draw_texture_rect(icon, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)
		elif text != "":
			var px := int(size.x * 0.38)
			var ts := Deco.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
			draw_string(Deco.bold(), c + Vector2(-ts.x * 0.5, px * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Deco.INK)


## The week's actions as a wheel: brass slices are still to spend.
class Pie extends Control:
	var left := 0
	var total := 1

	func _init(px := 92.0) -> void:
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func put(l: int, t: int) -> void:
		left = l
		total = maxi(1, t)
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.48
		draw_circle(c, r, Color("#08100d"))
		if total == 1 and left > 0:        ## one slice is the whole wheel, which can't be cut as a wedge
			draw_circle(c, r, Deco.BRASS)
			return
		for i in total:
			if i < total - left:
				continue
			var a := TAU * i / total - PI / 2
			var b := TAU * (i + 1) / total - PI / 2
			var pts := PackedVector2Array([c])
			var steps := maxi(2, int(ceil(48.0 / total)))
			for k in steps + 1:
				pts.append(c + Vector2.from_angle(lerpf(a, b, float(k) / steps)) * r)
			draw_colored_polygon(pts, Deco.BRASS)
		if total > 1:
			for i in total:
				draw_line(c, c + Vector2.from_angle(TAU * i / total - PI / 2) * r, Deco.PANEL, 2.5, true)


## A face in a circle, for the crew row and order cards.
static func draw_face(ci: CanvasItem, tex: Texture2D, c: Vector2, r: float) -> void:
	if tex == null:
		ci.draw_circle(c, r, FADED)
		return
	var ts := tex.get_size()
	var side := minf(ts.x, ts.y)
	var from := Vector2((ts.x - side) * 0.5, 0.0)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 40:
		var d := Vector2.from_angle(TAU * i / 40.0)
		pts.append(c + d * r)
		uvs.append((from + (d * 0.5 + Vector2(0.5, 0.5)) * side) / ts)
	ci.draw_circle(c, r, Color("#8d7752"))      ## behind portraits cut without a backdrop
	ci.draw_colored_polygon(pts, Color.WHITE, uvs, tex)


## A framed print: a portrait, a building in sepia, or an icon on dark.
class Picture extends Control:
	var tex: Texture2D
	var kind := "portrait"            ## "portrait" | "building" | "icon" | "scene" (fills the frame, own colours)
	var frame := 0.0

	func _init(t: Texture2D, k: String, px: float, border := 0.0) -> void:
		tex = t
		kind = k
		frame = border
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN if border > 0.0 else Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if frame > 0.0:
			draw_rect(Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.28))
			draw_rect(r, Color("#fbf3df"))
			r = r.grow(-frame)
		match kind:
			"icon":
				draw_rect(r, Deco.DARK)
				if tex != null:
					var s := r.size.x * 0.68
					draw_texture_rect(tex, Rect2(r.get_center() - Vector2(s, s) * 0.5, Vector2(s, s)), false)
			"scene":
				draw_rect(r, Deco.DARK)
				if tex != null:
					var ts := tex.get_size()
					var side := minf(ts.x, ts.y)
					draw_texture_rect_region(tex, r, Rect2((ts - Vector2(side, side)) * 0.5, Vector2(side, side)))
			"building":
				draw_rect(r, Color("#b79f73"))
				if tex != null:
					var ts := tex.get_size()
					var k := minf(r.size.x / ts.x, r.size.y / ts.y)
					var at := r.position + Vector2((r.size.x - ts.x * k) * 0.5, r.size.y - ts.y * k)
					draw_texture_rect(tex, Rect2(at, ts * k), false, Color(1.0, 0.9, 0.74))
			_:
				draw_rect(r, Color("#8d7752"))
				if tex != null:
					var ts := tex.get_size()
					var side := minf(ts.x, ts.y)
					draw_texture_rect_region(tex, r, Rect2(Vector2((ts.x - side) * 0.5, 0), Vector2(side, side)), Color(1.0, 0.94, 0.84))


## A small round number or icon at the end of a row.
class Pip extends Control:
	var text := ""
	var icon: Texture2D
	var good := false

	func _init(t: String, i: Texture2D = null, high := false) -> void:
		text = t
		icon = i
		good = high
		custom_minimum_size = Vector2(36, 36)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 18.0, Color("#8a5a10") if good else Deco.DARK)
		if icon != null:
			draw_texture_rect(icon, Rect2(c - Vector2(12, 12), Vector2(24, 24)), false)
		else:
			var w := Deco.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			draw_string(Deco.bold(), c + Vector2(-w * 0.5, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Deco.PAPER)
