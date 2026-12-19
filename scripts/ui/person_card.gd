extends PanelContainer
class_name PersonCard
## A gangster or recruit on a parchment card: placeholder portrait, name,
## age, background, best role, attribute bars, wage, and whatever buttons
## the caller adds to `actions`. Pictures come from Portraits (a painted
## portrait when there is one, else cut from the person's walk sheet).

const WIDTH := 360.0
const SHOWN_ATTRS := ["fists", "firearms", "blades", "driving", "explosives", "nerve", "menace", "brains", "charm", "business", "loyalty"]

var actions: HBoxContainer


func _init(p: Person, wage: int, captain := false, note := "", gangster := false) -> void:
	custom_minimum_size.x = WIDTH
	var box := HudBrass.frame_box("parchment", 8)
	add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var portrait := Portrait.new(p, captain, gangster or captain)
	row.add_child(portrait)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	var name_l := Label.new()
	name_l.text = ("Capt. " if captain else "") + p.full_name()
	name_l.add_theme_font_override("font", HudBrass.serif(true))
	name_l.add_theme_font_size_override("font_size", 17)
	name_l.add_theme_color_override("font_color", HudBrass.PARCH_INK)
	name_l.clip_text = true
	info.add_child(name_l)
	info.add_child(_small("%d  ·  %s  ·  %s" % [p.age, PopulationDefs.label(p.ethnicity), p.occupation]))
	var role := p.best_role()
	info.add_child(_small("Best as %s  ·  quality %.1f" % [role, Gangster.quality_of(p)], true))
	info.add_child(_small("%s a week" % HudStyle.money(wage) + ("  ·  " + note if note != "" else "")))
	var bars := AttrBars.new(p)
	info.add_child(bars)

	actions = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	col.add_child(actions)


static func _small(text: String, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", HudBrass.serif(bold))
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", HudBrass.PARCH_MUTED)
	l.clip_text = true
	return l


## A small card button (parchment-friendly).
static func card_button(text: String, tip: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(cb)
	return b


## Attributes in two columns: short name, a bar out of 10, the number.
class AttrBars extends GridContainer:
	func _init(p: Person) -> void:
		columns = 6
		add_theme_constant_override("h_separation", 6)
		add_theme_constant_override("v_separation", 0)
		var half := int(ceil(PersonCard.SHOWN_ATTRS.size() / 2.0))
		for row in half:
			for c in 2:
				var i: int = row + c * half
				if i >= PersonCard.SHOWN_ATTRS.size():
					for k in 3:
						add_child(Control.new())
					continue
				var a: String = PersonCard.SHOWN_ATTRS[i]
				var l := Label.new()
				l.text = a.capitalize()
				l.custom_minimum_size.x = 62
				l.add_theme_font_override("font", HudBrass.serif())
				l.add_theme_font_size_override("font_size", 12)
				l.add_theme_color_override("font_color", HudBrass.PARCH_MUTED)
				add_child(l)
				var v := p.attr(a)
				add_child(Bar.new(v))
				var n := Label.new()
				n.text = str(v)
				n.custom_minimum_size.x = 16
				n.add_theme_font_override("font", HudBrass.serif(true))
				n.add_theme_font_size_override("font_size", 12)
				n.add_theme_color_override("font_color", Bar.colour(v))
				add_child(n)


	class Bar extends Control:
		var v := 0

		func _init(value: int) -> void:
			v = value
			custom_minimum_size = Vector2(56, 14)
			tooltip_text = "%d / 10" % v
			mouse_filter = Control.MOUSE_FILTER_PASS

		static func colour(value: int) -> Color:
			if value >= 7:
				return Color(0.13, 0.42, 0.16)
			if value <= 2:
				return Color(0.62, 0.18, 0.12)
			return HudBrass.PARCH_INK

		func _draw() -> void:
			var empty := HudBrass.art("bar-empty.png")
			var fill := HudBrass.art("bar-fill.png")
			if empty != null and fill != null:
				## ledger-paper groove and its ink wash (ui/bar-*.png)
				var r := Rect2(0, size.y * 0.5 - 5, size.x, 10)
				draw_texture_rect(empty, r, false)
				var f := v / 10.0
				if f > 0.0:
					var ts := fill.get_size()
					draw_texture_rect_region(fill, Rect2(r.position, Vector2(r.size.x * f, r.size.y)), Rect2(Vector2.ZERO, Vector2(ts.x * f, ts.y)),
							colour(v).lightened(0.35))
				return
			var y := size.y * 0.5 - 3
			draw_rect(Rect2(0, y, size.x, 6), Color(HudBrass.PARCH_MUTED, 0.25))
			draw_rect(Rect2(0, y, size.x * v / 10.0, 6), colour(v))


## A sepia studio photo: Portraits.of() (painted portrait, else a crop of the
## person's walk sheet). The code-drawn silhouette below is only a fallback
## for when no sheet loads at all (PLACEHOLDERS.md).
class Portrait extends Control:
	var person: Person
	var captain := false
	var tex: Texture2D

	func _init(p: Person, is_captain := false, gangster := false) -> void:
		person = p
		captain = is_captain
		custom_minimum_size = Vector2(84, 104)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex = Portraits.of(p, gangster)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.3))
		draw_rect(r, Color(0.95, 0.92, 0.84))
		var inner := r.grow(-5)
		inner.size.y -= 5
		if tex != null:
			draw_rect(inner, Color(0.55, 0.47, 0.36))
			var ts := tex.get_size()
			var k := maxf(inner.size.x / ts.x, inner.size.y / ts.y)
			var src := Rect2(Vector2((ts.x - inner.size.x / k) * 0.5, 0), inner.size / k)
			draw_texture_rect_region(tex, inner, src, Color(1.0, 0.9, 0.74))
		else:
			_draw_silhouette(inner)
		draw_rect(inner, Color(0, 0, 0, 0.3), false, 1.0)
		if captain:
			draw_rect(r, HudBrass.BRASS, false, 2.0)
			var crown := HudBrass.icon_tex("captain")
			if crown != null:
				draw_texture_rect(crown, Rect2(size.x - 24, 2, 22, 22), false)
			else:
				_star(Vector2(size.x - 11, 11), 7.0)

	func _draw_silhouette(inner: Rect2) -> void:
		var h := absi(hash(person.id * 7919))
		var bg := Color(0.55, 0.47, 0.36).lerp(Color(0.42, 0.36, 0.28), (h % 7) / 7.0)
		draw_rect(inner, bg)
		# studio backdrop glow
		var c := inner.get_center() + Vector2(0, -inner.size.y * 0.1)
		for i in 6:
			draw_circle(c, inner.size.x * (0.55 - i * 0.07), Color(1, 0.95, 0.85, 0.05))
		var ink := Color(0.16, 0.12, 0.09).lerp(Color(0.26, 0.2, 0.15), ((h >> 3) % 5) / 5.0)
		var cx := inner.get_center().x + ((h >> 5) % 5 - 2)
		var top := inner.position.y
		var w := inner.size.x
		var head_r := w * (0.2 + ((h >> 7) % 3) * 0.01)
		var head_c := Vector2(cx, top + inner.size.y * 0.46)
		# shoulders / jacket
		var sh_y := top + inner.size.y * 0.7
		var broad := w * (0.44 + ((h >> 9) % 4) * 0.02) if person.gender == "M" else w * 0.36
		var body := PackedVector2Array([
			Vector2(cx - broad, inner.end.y), Vector2(cx - broad * 0.9, sh_y + 10), Vector2(cx - head_r * 0.9, sh_y - 2),
			Vector2(cx + head_r * 0.9, sh_y - 2), Vector2(cx + broad * 0.9, sh_y + 10), Vector2(cx + broad, inner.end.y)])
		draw_colored_polygon(body, ink)
		# shirt collar and tie (men) / collar (women)
		var collar := Color(0.82, 0.76, 0.64)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - head_r * 0.6, sh_y - 1), Vector2(cx, sh_y + 16), Vector2(cx + head_r * 0.6, sh_y - 1)]), collar)
		if person.gender == "M":
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 3, sh_y + 3), Vector2(cx + 3, sh_y + 3), Vector2(cx + 4, sh_y + 22), Vector2(cx, sh_y + 26), Vector2(cx - 4, sh_y + 22)]), ink.darkened(0.3))
		# neck and head
		var skin := Color(0.62, 0.5, 0.38).lerp(Color(0.48, 0.37, 0.27), ((h >> 11) % 5) / 5.0)
		draw_rect(Rect2(cx - head_r * 0.45, head_c.y + head_r * 0.5, head_r * 0.9, sh_y - head_c.y - head_r * 0.4), skin.darkened(0.25))
		draw_set_transform(head_c, 0.0, Vector2(0.86, 1.0))
		draw_circle(Vector2.ZERO, head_r, skin)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# a hint of a face: brow shadow, nose, mouth
		var feat := skin.darkened(0.35)
		draw_line(head_c + Vector2(-head_r * 0.45, -head_r * 0.05), head_c + Vector2(-head_r * 0.12, -head_r * 0.05), feat, 2.0)
		draw_line(head_c + Vector2(head_r * 0.12, -head_r * 0.05), head_c + Vector2(head_r * 0.45, -head_r * 0.05), feat, 2.0)
		draw_line(head_c + Vector2(0, 0), head_c + Vector2(-head_r * 0.08, head_r * 0.3), feat, 1.5)
		draw_line(head_c + Vector2(-head_r * 0.25, head_r * 0.55), head_c + Vector2(head_r * 0.25, head_r * 0.55), feat, 1.5)
		# hat
		var hat := ink.darkened(0.25)
		if person.gender == "M":
			var brim_y := head_c.y - head_r * 0.4
			draw_colored_polygon(PackedVector2Array([Vector2(cx - head_r * 1.7, brim_y + 2), Vector2(cx + head_r * 1.7, brim_y + 2), Vector2(cx + head_r * 1.5, brim_y - 3), Vector2(cx - head_r * 1.5, brim_y - 3)]), hat)
			draw_colored_polygon(PackedVector2Array([Vector2(cx - head_r * 0.95, brim_y - 2), Vector2(cx - head_r * 0.85, brim_y - head_r * 1.05), Vector2(cx, brim_y - head_r * 0.85), Vector2(cx + head_r * 0.85, brim_y - head_r * 1.05), Vector2(cx + head_r * 0.95, brim_y - 2)]), hat)
			draw_rect(Rect2(cx - head_r * 0.95, brim_y - 7, head_r * 1.9, 4), Color(0.08, 0.06, 0.05))   ## band
		else:
			## cloche: a dome pulled down to the brow, with a narrow brim
			var brow := head_c.y - head_r * 0.2
			var dome := PackedVector2Array()
			for i in 13:
				var a := PI + i * PI / 12.0
				dome.append(Vector2(cx, brow) + Vector2(cos(a) * head_r * 1.12, sin(a) * head_r * 1.05))
			draw_colored_polygon(dome, hat)
			draw_rect(Rect2(cx - head_r * 1.3, brow - 2, head_r * 2.6, 4), hat)

	func _star(c: Vector2, r: float) -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var a := -PI / 2 + i * PI / 5
			pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
		draw_colored_polygon(pts, HudBrass.BRASS_HI)


## Actions as a segmented brass meter: lit = still to spend this week.
class ActionMeter extends Control:
	var left := 0
	var total := 0

	func _init() -> void:
		custom_minimum_size = Vector2(90, 12)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func set_actions(l: int, t: int) -> void:
		left = l
		total = t
		custom_minimum_size.x = clampf(t * 14.0, 42.0, 160.0)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(Vector2.ZERO, size), HudBrass.BRASS_DK, false, 1.0)
		if total <= 0:
			return
		var gap := 2.0
		var w := (size.x - gap * (total + 1)) / total
		var on := HudBrass.art("meter-on.png")
		var off := HudBrass.art("meter-off.png")
		if on != null and off != null:
			## a brass cartridge per action: polished while it's left, spent once used
			for i in total:
				var t := on if i < left else off
				var h := size.y - 2.0
				var cw := minf(w, h * t.get_width() / t.get_height())
				draw_texture_rect(t, Rect2(gap + i * (w + gap) + (w - cw) * 0.5, 1.0, cw, h), false)
			return
		for i in total:
			var r := Rect2(gap + i * (w + gap), gap, w, size.y - gap * 2)
			draw_rect(r, HudBrass.BRASS_HI if i < left else Color(HudBrass.BRASS_DK, 0.6))
