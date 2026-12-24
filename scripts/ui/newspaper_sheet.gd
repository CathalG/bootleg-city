extends Control
class_name NewspaperSheet
## The front page of The Harbor Beacon, set in type from a Newspaper.edition().
## Four columns under a banner: the lead story and its photograph, a second
## story beside it, then two more, the police blotter and the adverts. Text
## that doesn't fit loses whole sentences from the end; a column that comes up
## short is closed with a squib, as a printer would.
## Everything is laid out once in put() and drawn from the list `_type`.

const SIZE := Vector2(1240, 1030)
const EDGE := 38.0
const GAP := 22.0
const COL := (SIZE.x - EDGE * 2 - GAP * 3) / 4.0
const PAPER := Color("#e3d7b8")
const INK := Color("#211c17")
const GREY := Color("#4b4337")
const BODY := 19

const TOP := 332.0                 ## the main stories start here
const FOLD := 742.0                ## and the lower row here
const FOOT := SIZE.y - 30.0

var _type: Array = []              ## [TextParagraph, position, colour] or [Rect2, colour, filled]
var _squibs: Array = []


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## photos: story index (0 the lead, 1.. the others) -> Texture2D.
func put(e: Dictionary, photos: Dictionary) -> void:
	_type.clear()
	Deco.clear(self)
	_squibs = e["squibs"].duplicate()
	if e["blotter"].is_empty():        ## first, while there are squibs to spare
		_notices(_x(2))
	else:
		_blotter(e["blotter"], _x(2))
	_masthead(e)
	_lead(e["lead"], photos.get(0))
	_rule(EDGE, FOLD - 12, SIZE.x - EDGE * 2, 1.5)
	for i in 3:
		_box(Rect2(_x(i + 1) - GAP * 0.5, FOLD, 1, FOOT - FOLD), INK)
	_story(e["stories"][0], _x(3), TOP, FOLD - 24, photos.get(1), 40)
	_story(e["stories"][1], _x(0), FOLD, FOOT, null, 34)
	_story(e["stories"][2], _x(1), FOLD, FOOT, null, 34)
	_adverts(e["adverts"], _x(3))
	queue_redraw()


static func _x(col: int) -> float:
	return EDGE + col * (COL + GAP)


# ---------------------------------------------------------------- parts of the page

func _masthead(e: Dictionary) -> void:
	var wide := SIZE.x - EDGE * 2
	_line(NewsDefs.PAPER, Deco.blackletter(), 82, EDGE, 16, wide)
	for ear in [[EDGE, "THE WEATHER", e["weather"]], [SIZE.x - EDGE - 190, "LAST EDITION", "%s.\nTwo cents." % NewsDefs.MOTTO]]:
		_box(Rect2(ear[0], 28, 190, 76), INK, false)
		_line(ear[1], Deco.print_bold(), 15, ear[0], 32, 190)
		_add(_para(ear[2], Deco.print_italic(), 15, 174, HORIZONTAL_ALIGNMENT_CENTER), Vector2(ear[0] + 8, 51))
	_rule(EDGE, 118, wide, 3)
	_line("No. %s" % HudStyle.money(e["number"]).trim_prefix("$"), Deco.print_face(), 18, EDGE, 121, wide, HORIZONTAL_ALIGNMENT_LEFT)
	_line(e["date"].to_upper(), Deco.print_bold(), 18, EDGE, 121, wide)
	_line("Week %d" % e["week"], Deco.print_face(), 18, EDGE, 121, wide, HORIZONTAL_ALIGNMENT_RIGHT)
	_rule(EDGE, 147, wide, 1)


func _lead(s: Dictionary, photo: Texture2D) -> void:
	var wide := SIZE.x - EDGE * 2
	var face := Deco.headline()
	var head := _curl(s["head"])
	var px := 134
	while px > 56 and face.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
		px -= 2
	## The banner's capitals sit centred in the space between the rules.
	var tall := face.get_ascent(px) * 0.5
	var p := _para(head, face, px, wide, HORIZONTAL_ALIGNMENT_CENTER)
	_add(p, Vector2(EDGE, 152 + (128 - p.get_size().y) * 0.5 + tall * 0.02))
	var deck := _curl(s["deck"])
	var small := 27
	while small > 18 and Deco.print_bold().get_string_size(deck, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > wide:
		small -= 1
	_line(deck, Deco.print_bold(), small, EDGE, 280, wide)
	_rule(EDGE, TOP - 12, wide, 1.5)
	var end := FOLD - 24
	var across := COL * 2 + GAP
	if photo == null:
		_column(s["body"], _x(0), TOP, end, SIZE.x - EDGE * 2 - COL - GAP)
		return
	_column(s["body"], _x(0), TOP, end)
	_box(Rect2(_x(1) - GAP * 0.5, TOP, 1, end - TOP), INK)
	_box(Rect2(_x(3) - GAP * 0.5, TOP, 1, end - TOP), INK)
	_print_photo(photo, Rect2(_x(1), TOP + 2, across, end - TOP - 32))
	_line(_curl(s.get("place_caption", "")), Deco.print_italic(), 17, _x(1), end - 25, across)


## A headline over a column of type, with a photograph between if there is one.
func _story(s: Dictionary, x: float, y: float, end: float, photo: Texture2D, px: int) -> void:
	var head := _para(_curl(s["head"]), Deco.headline(), px, COL, HORIZONTAL_ALIGNMENT_CENTER)
	head.line_spacing = -px * 0.12
	_add(head, Vector2(x, y - px * 0.1))
	y += head.get_size().y + 2
	_rule(x + COL * 0.36, y, COL * 0.28, 1)
	y += 8
	if photo != null:
		var side := 150.0
		_print_photo(photo, Rect2(x + (COL - side) * 0.5, y, side, side))
		y += side + 3
		if s["caption"] != "":
			_line(s["caption"], Deco.print_italic(), 16, x, y - 1, COL)
			y += 22
	_column(s["body"], x, y, end)


func _blotter(lines: Array, x: float) -> void:
	_line("POLICE BLOTTER", Deco.headline(), 34, x, FOLD - 4, COL)
	var y := FOLD + 41
	for text in lines:
		y = _item(text, x, y, FOOT)
	_close(x, y, FOOT)


## With nothing for the blotter: scraps from around town.
func _notices(x: float) -> void:
	_line("ABOUT TOWN", Deco.headline(), 34, x, FOLD - 4, COL)
	_close(x, FOLD + 41, FOOT)


func _adverts(ads: Array, x: float) -> void:
	var y := FOLD
	for ad in ads:
		var name := _para(_curl(ad[0]), Deco.print_bold(), 19, COL - 20, HORIZONTAL_ALIGNMENT_CENTER)
		var line := _para(_curl(ad[1]), Deco.print_italic(), 17, COL - 20, HORIZONTAL_ALIGNMENT_CENTER)
		var high := name.get_size().y + line.get_size().y + 14
		if y + high > FOOT + 2:
			continue
		_box(Rect2(x, y, COL, high), INK, false)
		_box(Rect2(x + 3, y + 3, COL - 6, high - 6), GREY, false)
		_add(name, Vector2(x + 10, y + 6))
		_add(line, Vector2(x + 10, y + 6 + name.get_size().y))
		y += high + 7


# ---------------------------------------------------------------- setting type

## Body text from y down to end, as many whole sentences as fit; then squibs.
func _column(text: String, x: float, y: float, end: float, wide := COL) -> void:
	var sentences := _sentences(text)
	var p: TextParagraph
	while true:
		p = _para(_curl(" ".join(sentences)), Deco.print_face(), BODY, wide, HORIZONTAL_ALIGNMENT_FILL)
		if p.get_size().y <= end - y or sentences.size() == 1:
			break
		sentences.pop_back()
	_add(p, Vector2(x, y))
	_close(x, y + p.get_size().y + 6, end, wide)


## Fill the foot of a short column with squibs, a short rule over each.
func _close(x: float, y: float, end: float, wide := COL) -> void:
	for k in _squibs.size():
		var next := _item(_squibs[0], x, y, end, wide)
		if next > y:
			y = next
			_squibs.pop_front()
		else:
			_squibs.push_back(_squibs.pop_front())      ## a shorter one may fit


## One short notice; returns where the next goes, or y if it didn't fit.
func _item(text: String, x: float, y: float, end: float, wide := COL) -> float:
	var p := _para(_curl(text), Deco.print_face(), 18, wide, HORIZONTAL_ALIGNMENT_FILL)
	if y + 6 + p.get_size().y > end:
		return y
	_rule(x + wide * 0.4, y, wide * 0.2, 1)
	_add(p, Vector2(x, y + 6))
	return y + p.get_size().y + 13


static func _para(text: String, face: Font, px: int, wide: float, align: int) -> TextParagraph:
	var p := TextParagraph.new()
	p.width = wide
	p.alignment = align as HorizontalAlignment
	p.justification_flags = TextServer.JUSTIFICATION_WORD_BOUND | TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_SKIP_LAST_LINE
	p.line_spacing = -2.0
	p.add_string(text, face, px)
	return p


func _add(p: TextParagraph, at: Vector2, colour := INK) -> void:
	_type.append([p, at, colour])


func _line(text: String, face: Font, px: int, x: float, y: float, wide: float, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	_add(_para(text, face, px, wide, align), Vector2(x, y))


func _rule(x: float, y: float, wide: float, thick: float) -> void:
	_box(Rect2(x, y, wide, thick), INK)


func _box(r: Rect2, colour: Color, filled := true) -> void:
	_type.append([r, colour, filled])


## Straight quotes to printer's quotes.
static func _curl(text: String) -> String:
	var out := ""
	for i in text.length():
		var c := text[i]
		if c == "'":
			c = "’"
		elif c == "\"":
			c = "“" if i == 0 or text[i - 1] in [" ", "(", "\n"] else "”"
		out += c
	return out


static func _sentences(text: String) -> Array:
	var out: Array = []
	var from := 0
	var cut := RegEx.create_from_string("(?<!Mr)[.!?]\"? (?=[A-Z\"])")
	for m in cut.search_all(text):
		out.append(text.substr(from, m.get_end() - 1 - from))
		from = m.get_end()
	out.append(text.substr(from))
	return out


# ---------------------------------------------------------------- photographs

func _print_photo(tex: Texture2D, r: Rect2) -> void:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE      ## before the texture, or it sets the size
	t.texture = tex
	t.position = r.position
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/ui/halftone.gdshader")
	mat.set_shader_parameter("rect_size", r.size)
	mat.set_shader_parameter("paper", Vector3(PAPER.r, PAPER.g, PAPER.b))
	var tones := _tones(tex)
	mat.set_shader_parameter("black", tones.x)
	mat.set_shader_parameter("white", tones.y)
	t.material = mat
	add_child(t)
	_box(r.grow(1), INK, false)


## The darkest and lightest greys in a picture, ignoring the odd stray pixel,
## so a night shot prints as clearly as a day one.
static func _tones(tex: Texture2D) -> Vector2:
	var img := tex.get_image()
	if img == null:
		return Vector2(0, 1)
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.resize(48, 32, Image.INTERPOLATE_BILINEAR)
	var greys: Array[float] = []
	for y in 32:
		for x in 48:
			var c := img.get_pixel(x, y)
			greys.append(c.r * 0.3 + c.g * 0.59 + c.b * 0.11)
	greys.sort()
	return Vector2(greys[int(greys.size() * 0.02)], greys[int(greys.size() * 0.985)])


func _draw() -> void:
	var page := Rect2(Vector2.ZERO, SIZE)
	draw_style_box(HudStyle.card_box(PAPER, PAPER.darkened(0.25), 1, 22), page)
	draw_texture_rect(HudStyle.paper_texture(PAPER, false, false), page.grow(-1), true)
	## Folded in four on its way here.
	for fold in [Rect2(0, SIZE.y * 0.5, SIZE.x, 1), Rect2(SIZE.x * 0.5, 0, 1, SIZE.y)]:
		draw_rect(fold.grow(2.0), Color(0, 0, 0, 0.035))
		draw_rect(fold, Color(1, 1, 1, 0.25))
	for t in _type:
		if t[0] is TextParagraph:
			t[0].draw(get_canvas_item(), t[1], t[2])
		elif t[2]:
			_ruled(t[0], t[1])
		else:
			var r: Rect2 = t[0]
			for side in [Rect2(r.position, Vector2(r.size.x, 1)), Rect2(r.position + Vector2(0, r.size.y), Vector2(r.size.x, 1)),
					Rect2(r.position, Vector2(1, r.size.y)), Rect2(r.position + Vector2(r.size.x, 0), Vector2(1, r.size.y))]:
				_ruled(side, t[1])


## A rule as a smoothed line: the sheet lies at an angle, and plain thin
## rectangles would come out in steps.
func _ruled(r: Rect2, colour: Color) -> void:
	if r.size.x > r.size.y:
		draw_line(r.position + Vector2(0, r.size.y * 0.5), r.position + Vector2(r.size.x, r.size.y * 0.5), colour, r.size.y, true)
	else:
		draw_line(r.position + Vector2(r.size.x * 0.5, 0), r.position + Vector2(r.size.x * 0.5, r.size.y), colour, r.size.x, true)
