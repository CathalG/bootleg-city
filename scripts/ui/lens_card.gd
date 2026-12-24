extends PanelContainer
class_name LensCard
## One card shape for everything the player looks at: a business, a person,
## a gangster, a racket or an order. Only the contents change:
##
##   [picture]  Title                         [tag]
##              sub line
##              (stat) (stat) (stat) (stat)
##   [link][link][link]   (orders: business, target, gangster)
##   note line (a tip, e.g. a racket pairing)
##   (action)(action)(action)               More ▾
##   ...More fold-out (built only when opened)...
##
## Built from a spec Dictionary (LensCards makes them from the game state):
##   key        identity, for the selected highlight
##   kind       "business" | "person" | "gangster" | "racket" | "order"
##   pic        Texture2D; pic_kind "portrait" | "building" | "icon"; pic_badge icon name
##   title, sub, tag, tag_color
##   stats      [{icon, text, tip, color?}]           three or four
##   links      [{pic, pic_kind, tip, cb: Callable(Control)}]
##   note       one line under the stats
##   actions    [{icon, tip, cb: Callable(Control), disabled?, text?}]
##   more       Callable() -> Control, the detail fold-out
##   click      Callable() when the card itself is clicked
##   hover      Callable(bool) when the mouse enters / leaves
## Pictures and icons are sprites (HudBrass.icon_tex stand-ins included).

signal more_toggled(open: bool)

const PIC := {"compact": Vector2(58, 66), "full": Vector2(86, 100)}
const ICON := 26.0
const LINK := 34.0

var spec: Dictionary
var full := false
var selected := false:
	set(v):
		selected = v
		_restyle()
var more_open := false

var _more_box: VBoxContainer
var _more_btn: Button
var _hovered := false


func _init(s: Dictionary, full_size := false, open_more := false) -> void:
	spec = s
	full = full_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_restyle()

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	add_child(col)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	row.add_child(Picture.new(s.get("pic"), s.get("pic_kind", "icon"), PIC["full" if full else "compact"], s.get("pic_badge", "")))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	row.add_child(info)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.text = s.get("title", "")
	title.add_theme_font_override("font", HudBrass.serif(true))
	title.add_theme_font_size_override("font_size", 19 if full else 16)
	title.add_theme_color_override("font_color", HudBrass.PARCH_INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)
	if s.get("tag", "") != "":
		head.add_child(_tag(s["tag"], s.get("tag_color", HudBrass.PARCH_MUTED)))
	info.add_child(head)
	if s.get("sub", "") != "":
		info.add_child(_small(s["sub"]))

	var stats: Array = s.get("stats", [])
	if not stats.is_empty():
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override("h_separation", 10)
		chips.add_theme_constant_override("v_separation", 2)
		for st in stats:
			chips.add_child(_stat(st))
		info.add_child(chips)

	var links: Array = s.get("links", [])
	if not links.is_empty():
		var lrow := HBoxContainer.new()
		lrow.add_theme_constant_override("separation", 6)
		for l in links:
			lrow.add_child(_link(l))
		info.add_child(lrow)

	if s.get("note", "") != "":
		var note := _small(s["note"], false, true)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.clip_text = false
		note.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING   ## trimming a wrapped label trims it to nothing
		col.add_child(note)

	var actions: Array = s.get("actions", [])
	var has_more: bool = s.get("more", Callable()).is_valid()
	if not actions.is_empty() or has_more:
		var bar := HBoxContainer.new()
		bar.add_theme_constant_override("separation", 4)
		for a in actions:
			bar.add_child(_action(a))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(spacer)
		if has_more:
			_more_btn = _flat_button("More ▾", "Everything on file")
			_more_btn.pressed.connect(func(): set_more(not more_open))
			bar.add_child(_more_btn)
		col.add_child(bar)

	_more_box = VBoxContainer.new()
	_more_box.add_theme_constant_override("separation", 4)
	_more_box.visible = false
	col.add_child(_more_box)
	if open_more and has_more:
		set_more(true)

	mouse_entered.connect(func():
		_hovered = true
		_restyle()
		if s.get("hover", Callable()).is_valid():
			s["hover"].call(true))
	mouse_exited.connect(func():
		_hovered = false
		_restyle()
		if s.get("hover", Callable()).is_valid():
			s["hover"].call(false))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if spec.get("click", Callable()).is_valid():
			spec["click"].call()
			accept_event()


func set_more(open: bool) -> void:
	more_open = open
	if _more_btn != null:
		_more_btn.text = "Less ▴" if open else "More ▾"
	if open and _more_box.get_child_count() == 0:
		var rule := HSeparator.new()
		var line := StyleBoxLine.new()
		line.color = Color(HudBrass.PARCH_MUTED, 0.45)
		rule.add_theme_stylebox_override("separator", line)
		_more_box.add_child(rule)
		var detail: Control = spec["more"].call()
		if detail != null:
			_more_box.add_child(detail)
	_more_box.visible = open
	more_toggled.emit(open)


func _restyle() -> void:
	var box := HudBrass.frame_box("parchment", 7 if not full else 10)
	if selected or _hovered:
		box.modulate_color = Color(1.08, 1.04, 0.94) if not selected else Color(1.14, 1.08, 0.9)
	add_theme_stylebox_override("panel", box)


# ---------------------------------------------------------------- pieces

static func _small(text: String, bold := false, italic := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", HudBrass.serif(bold))
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", HudBrass.PARCH_MUTED if not italic else Color(0.36, 0.22, 0.12))
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return l


static func _tag(text: String, colour: Color) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_override("font", HudBrass.serif(true))
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", HudBrass.CREAM)
	var art := HudBrass.art("tag-small.png")
	if art != null:
		## the enamel tag (ui/tag.png at label size), tinted per status
		var t := StyleBoxTexture.new()
		t.texture = art
		t.set_texture_margin_all(6)
		t.modulate_color = colour.lightened(0.15)
		t.content_margin_left = 7
		t.content_margin_right = 7
		t.content_margin_top = 2
		t.content_margin_bottom = 2
		l.add_theme_stylebox_override("normal", t)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("outline_size", 2)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return l
	var bg := StyleBoxFlat.new()
	bg.bg_color = colour
	bg.set_corner_radius_all(2)
	bg.content_margin_left = 5
	bg.content_margin_right = 5
	bg.content_margin_top = 1
	bg.content_margin_bottom = 1
	l.add_theme_stylebox_override("normal", bg)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


static func _stat(st: Dictionary) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	h.tooltip_text = st.get("tip", "")
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	var ic := HudBrass.Icon.new(st.get("icon", ""), 17)
	ic.tint = HudBrass.BRASS_DK
	h.add_child(ic)
	var l := Label.new()
	l.text = st.get("text", "")
	l.add_theme_font_override("font", HudBrass.serif(true))
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", st.get("color", HudBrass.PARCH_INK))
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(l)
	return h


static func _flat_button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", HudBrass.serif(true))
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", HudBrass.PARCH_MUTED)
	b.add_theme_color_override("font_hover_color", HudBrass.PARCH_INK)
	b.add_theme_color_override("font_pressed_color", HudBrass.LOCKED)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var e := StyleBoxEmpty.new()
		e.set_content_margin_all(2)
		b.add_theme_stylebox_override(st, e)
	return b


## An order icon on a small leather button; text-only when there's no sprite
## for it at all (e.g. the cancel cross).
func _action(a: Dictionary) -> Button:
	var b := Button.new()
	b.tooltip_text = a.get("tip", "")
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = a.get("disabled", false)
	b.custom_minimum_size = Vector2(ICON + 10, ICON + 8)
	var tex: Texture2D = HudBrass.icon_tex(a.get("icon", "")) if a.get("icon", "") != "" else null
	if tex != null:
		b.icon = tex
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", int(ICON))
	if a.get("text", "") != "" or tex == null:
		b.text = a.get("text", "?")
		b.add_theme_font_size_override("font_size", 13)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var box := HudBrass.frame_box({"normal": "leather", "hover": "leather_hi", "pressed": "leather_lit", "disabled": "leather_dim"}[st], 4)
		box.set_content_margin_all(4)
		b.add_theme_stylebox_override(st, box)
	if b.disabled:
		b.modulate = Color(1, 1, 1, 0.55)
	var cb: Callable = a.get("cb", Callable())
	if cb.is_valid():
		b.pressed.connect(func(): cb.call(b))
	return b


## A small framed picture (building, person) that does something when
## clicked; the tooltip says who or what it is.
func _link(l: Dictionary) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = l.get("tip", "")
	b.custom_minimum_size = Vector2(LINK + 6, LINK + 10)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var e := StyleBoxEmpty.new()
		b.add_theme_stylebox_override(st, e)
	var pic := Picture.new(l.get("pic"), l.get("pic_kind", "icon"), Vector2(LINK + 6, LINK + 10), l.get("badge", ""))
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(pic)
	b.mouse_entered.connect(func(): pic.lit = true)
	b.mouse_exited.connect(func(): pic.lit = false)
	var cb: Callable = l.get("cb", Callable())
	if cb.is_valid():
		b.pressed.connect(func(): cb.call(b))
	else:
		b.disabled = true
	return b


## A sepia print (portrait or building) in a white border, or a brass icon on
## leather. Badges are icon sprites in the top-right corner (captain's crown).
class Picture extends Control:
	var tex: Texture2D
	var kind := "icon"
	var badge := ""
	var lit := false:
		set(v):
			lit = v
			queue_redraw()
	static var _sepia: ShaderMaterial

	func _init(t: Texture2D, k: String, px: Vector2, b := "") -> void:
		tex = t
		kind = k
		badge = b
		custom_minimum_size = px
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if kind == "icon":
			draw_style_box(HudBrass.frame_box("leather_hi" if lit else "leather", 4), r)
			if tex != null:
				var s := minf(r.size.x, r.size.y) * 0.7
				draw_texture_rect(tex, Rect2(r.get_center() - Vector2(s, s) * 0.5, Vector2(s, s)), false)
		else:
			draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.3))
			draw_rect(r, Color(0.95, 0.92, 0.84) if not lit else Color(1, 0.97, 0.86))
			var inner := r.grow(-4)
			inner.size.y -= 3
			## studio backdrop for people, a dusk sky for buildings
			var back := HudBrass.art("backdrop-studio.png" if kind == "portrait" else "backdrop-sky.png")
			if back != null:
				draw_texture_rect(back, inner, false)
			else:
				draw_rect(inner, Color(0.55, 0.47, 0.36) if kind == "portrait" else Color(0.62, 0.56, 0.46))
			if tex != null:
				var ts := tex.get_size()
				var k := maxf(inner.size.x / ts.x, inner.size.y / ts.y) if kind == "portrait" else minf(inner.size.x / ts.x, inner.size.y / ts.y) * 1.25
				var src_size := (inner.size / k).min(ts)
				var anchor := Vector2(0.5, 0.0) if kind == "portrait" else Vector2(0.5, 0.8)
				var src := Rect2((ts - src_size) * anchor, src_size)
				draw_texture_rect_region(tex, Rect2(inner.position + (inner.size - src_size * k) * Vector2(0.5, 1.0), src_size * k), src, Color(1.0, 0.9, 0.74))
			draw_rect(inner, Color(0, 0, 0, 0.3), false, 1.0)
		if badge != "":
			var bt := HudBrass.icon_tex(badge)
			if bt != null:
				var s := minf(22.0, size.x * 0.36)
				draw_texture_rect(bt, Rect2(Vector2(size.x - s - 1, 1), Vector2(s, s)), false)
