extends RefCounted
class_name HudBrass
## High-fidelity HUD look (after Cathal's ChatGPT mockup, 2026-12-17): bottle
## green leather panels in riveted brass frames, an aged parchment ledger,
## a wood-and-brass bezel round the map with a compass rose, brass icons.
##
## Everything has a code-drawn version so the game runs without art. When a
## sprite exists it is used instead (see ART below): drop final art from the
## asset thread into assets/art/ui/ with the same names and it takes over.

const ART := "res://assets/art/ui/"
##   icons/<name>.png          64x64, transparent: see ICONS
##   frame-leather.png         9-slice, 96x96, margins 14 (leather panel in brass frame)
##   frame-parchment.png       9-slice, 128x128, margins 24 (ledger page)
##   frame-bezel.png           9-slice, 96x96, margins 18 (map frame)
##   compass.png               transparent, about 160x160
##   props/coffee.png, props/pen.png   desk dressing (optional)
const ICONS := ["outfit", "cash", "heat", "actions", "territory", "muscle", "rivals",
		"extort", "attack", "intimidate", "assault", "torch", "bribe", "ledger", "end-week"]

const LEATHER := Color(0.075, 0.125, 0.09)
const LEATHER_HI := Color(0.11, 0.17, 0.12)
const BRASS := Color(0.78, 0.60, 0.32)
const BRASS_HI := Color(0.98, 0.86, 0.56)
const BRASS_DK := Color(0.36, 0.26, 0.12)
const CREAM := Color(0.94, 0.88, 0.74)
const CAPTION := Color(0.86, 0.74, 0.50)
const PARCH := Color(0.88, 0.80, 0.63)
const PARCH_INK := Color(0.20, 0.13, 0.08)
const PARCH_MUTED := Color(0.42, 0.32, 0.22)
const UP := Color(0.42, 0.82, 0.38)
const DOWN := Color(0.88, 0.26, 0.20)
const LOCKED := Color(0.70, 0.12, 0.08)
const WOOD := Color(0.20, 0.11, 0.06)

static var _cache := {}


# ---------------------------------------------------------------- textures

static func art(path: String) -> Texture2D:
	var full := ART + path
	if _cache.has(full):
		return _cache[full]
	var tex: Texture2D = load(full) if ResourceLoader.exists(full) else null
	_cache[full] = tex
	return tex


## Icons that have no sprite of their own yet borrow the nearest one we
## have. Each is listed in assets/art/PLACEHOLDERS.md until it gets its own.
const STANDIN := {
	"fortify": "muscle", "upgrade": "stats", "zoom": "territory", "racket": "safe",
	"garrison": "muscle", "resistance": "rivals", "wage": "cash", "income": "cash",
	"captain": "outfit", "crew": "people", "orders": "ledger", "history": "news",
	"racket-gambling": "safe", "racket-vice": "safe",
}


## icons/<name>.png, else its stand-in's sprite, else null (Icon then draws it in code).
static func icon_tex(name: String) -> Texture2D:
	var tex := art("icons/%s.png" % name)
	if tex == null and STANDIN.has(name):
		tex = art("icons/%s.png" % STANDIN[name])
	return tex


static func _hash(x: int, y: int, seed: int) -> float:
	var h := (x * 374761393 + y * 668265263 + seed * 2147483647) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 10000) / 10000.0


## A riveted brass frame round a fill, as a 9-slice texture.
##   kind: "leather", "leather_hi", "leather_lit", "leather_dim", "bezel", "parchment"
static func frame_texture(kind: String) -> Texture2D:
	var key := "frame/" + kind
	if _cache.has(key):
		return _cache[key]
	var sprite := {"leather": "frame-leather.png", "parchment": "frame-parchment.png", "bezel": "frame-bezel.png"}
	if sprite.has(kind) and art(sprite[kind]) != null:
		_cache[key] = art(sprite[kind])
		return _cache[key]
	var parchment := kind == "parchment"
	var s := 128 if parchment else 96
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var fill := LEATHER
	var brass := BRASS
	match kind:
		"leather_hi": fill = LEATHER_HI; brass = BRASS_HI
		"leather_lit": fill = Color(0.16, 0.22, 0.13); brass = BRASS_HI
		"leather_dim": fill = Color(0.07, 0.08, 0.07); brass = BRASS_DK
		"bezel": fill = Color(0.06, 0.07, 0.065)   ## dark ground showing round the city
		"parchment": fill = PARCH
	for y in s:
		for x in s:
			var d := mini(mini(x, y), mini(s - 1 - x, s - 1 - y))
			var n := _hash(x, y, 7) - 0.5
			var c: Color
			if parchment:
				var blot := 0.5 + 0.5 * sin(x * 0.11 + sin(y * 0.07) * 2.0) * cos(y * 0.09)
				c = Color(fill.r + n * 0.05 - blot * 0.035, fill.g + n * 0.05 - blot * 0.04, fill.b + n * 0.04 - blot * 0.05)
				if d < 24:
					c = c.darkened((24 - d) / 24.0 * 0.32)
				if d == 0:
					c = Color(0, 0, 0, 0)
				elif d == 1 and _hash(x, y, 3) < 0.5:
					c = Color(c, 0.6)
			else:
				var speck := 0.02 if _hash(x / 2, y / 2, 11) > 0.82 else 0.0
				c = Color(fill.r + n * 0.025 + speck, fill.g + n * 0.03 + speck, fill.b + n * 0.025 + speck)
				var shade := 1.0
				if x + y < s:   ## light from the top left
					shade = 1.12
				else:
					shade = 0.82
				if d == 0:
					c = Color(0.03, 0.025, 0.015)
				elif d <= 3:
					c = brass * (shade * (1.08 - 0.06 * d))
				elif d == 4:
					c = Color(0.04, 0.03, 0.02)
				elif d == 8:
					c = c.lerp(brass, 0.45)
				if kind == "bezel" and d > 4 and d < 15:
					var grain := 0.5 + 0.5 * sin((x if (y < 15 or y > s - 16) else y) * 0.9 + n * 3.0)
					c = WOOD.lerp(WOOD.lightened(0.18), grain) * (1.0 + n * 0.1)
					if d == 14:
						c = brass * shade
			img.set_pixel(x, y, c)
	if not parchment:
		for corner in [Vector2(7, 7), Vector2(s - 8, 7), Vector2(7, s - 8), Vector2(s - 8, s - 8)]:
			for y in range(int(corner.y) - 4, int(corner.y) + 5):
				for x in range(int(corner.x) - 4, int(corner.x) + 5):
					var r := Vector2(x, y).distance_to(corner)
					if r <= 3.3:
						var hl := 1.0 - Vector2(x, y).distance_to(corner + Vector2(-1.2, -1.2)) / 4.5
						img.set_pixel(x, y, BRASS_DK.lerp(BRASS_HI, clampf(hl, 0.0, 1.0)))
					elif r <= 4.1:
						img.set_pixel(x, y, Color(0.03, 0.02, 0.01))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 9-slice margins of the sprite frames (tools/make_ui_sprites.py).
const SPRITE_MARGIN := {"leather": 12.0, "parchment": 26.0, "bezel": 40.0}
## Button states share the leather sprite, lit or dimmed.
const LEATHER_TINT := {"leather_hi": Color(1.18, 1.14, 1.05), "leather_lit": Color(1.35, 1.22, 0.95), "leather_dim": Color(0.5, 0.5, 0.5)}


static func has_sprite(kind: String) -> bool:
	var base := "leather" if LEATHER_TINT.has(kind) else kind
	return SPRITE_MARGIN.has(base) and art("frame-%s.png" % base) != null


## How far inside the map frame the city starts.
static func bezel_inset() -> float:
	return 30.0 if has_sprite("bezel") else 17.0


static func frame_box(kind: String, pad := 10.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	if has_sprite(kind):
		var base := "leather" if LEATHER_TINT.has(kind) else kind
		s.texture = art("frame-%s.png" % base)
		s.modulate_color = LEATHER_TINT.get(kind, Color.WHITE)
		s.set_texture_margin_all(SPRITE_MARGIN[base])
		## Paper tiles (stretching smears its grain); leather and wood stretch.
		var mode := StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT if base == "parchment" else StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		s.axis_stretch_horizontal = mode
		s.axis_stretch_vertical = mode
		s.set_content_margin_all(pad)
		if base != "parchment":
			s.set_content_margin_all(maxf(pad, 14.0))
		return s
	s.texture = frame_texture(kind)
	var m := 24.0 if kind == "parchment" else (18.0 if kind == "bezel" else 14.0)
	s.texture_margin_left = m
	s.texture_margin_right = m
	s.texture_margin_top = m
	s.texture_margin_bottom = m
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.set_content_margin_all(pad)
	return s


# ---------------------------------------------------------------- fonts and theme

static func serif(bold := false) -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Georgia", "Book Antiqua", "Palatino Linotype", "Times New Roman", "DejaVu Serif", "Liberation Serif", "serif"])
	f.font_weight = 700 if bold else 400
	return f


static func make_theme() -> Theme:
	var t := HudStyle.make_theme()   ## start from the desk theme, then re-skin
	t.default_font = serif()
	t.set_color("font_color", "Label", CREAM)
	t.set_font("font", "Button", serif(true))
	t.set_font_size("font_size", "Button", 16)
	t.set_stylebox("normal", "Button", frame_box("leather", 8))
	t.set_stylebox("hover", "Button", frame_box("leather_hi", 8))
	t.set_stylebox("pressed", "Button", frame_box("leather_lit", 8))
	t.set_stylebox("hover_pressed", "Button", frame_box("leather_lit", 8))
	t.set_stylebox("disabled", "Button", frame_box("leather_dim", 8))
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", BRASS_HI)
	t.set_color("font_hover_pressed_color", "Button", BRASS_HI)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.42, 0.35))
	t.set_color("default_color", "RichTextLabel", PARCH_INK)

	var page := frame_box("parchment", 16)
	page.content_margin_left = 26
	page.content_margin_right = 26
	t.set_stylebox("panel", "TabContainer", page)
	var tab := HudStyle.card_box(Color(0.62, 0.50, 0.32), Color(0.30, 0.20, 0.10), 1, 2)
	tab.set_corner_radius_all(0)
	tab.corner_radius_top_left = 5
	tab.corner_radius_top_right = 5
	tab.content_margin_left = 16
	tab.content_margin_right = 16
	var tab_sel := tab.duplicate() as StyleBoxFlat
	tab_sel.bg_color = PARCH
	tab_sel.shadow_size = 0
	t.set_stylebox("tab_unselected", "TabContainer", tab)
	t.set_stylebox("tab_hovered", "TabContainer", tab)
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_font("font", "TabContainer", serif(true))
	t.set_color("font_selected_color", "TabContainer", PARCH_INK)
	t.set_color("font_unselected_color", "TabContainer", Color(0.18, 0.12, 0.06))
	t.set_color("font_hovered_color", "TabContainer", Color(0.05, 0.03, 0.0))

	# ChatGPT's folder: a stack of ruled pages with manila tabs (sprites cut
	# by tools/make_ui_sprites.py). The page tiles down so its lines keep
	# their spacing however tall the ledger is.
	var folder := art("folder-page.png")
	if folder != null:
		var fp := StyleBoxTexture.new()
		fp.texture = folder
		fp.texture_margin_left = 26
		fp.texture_margin_right = 46
		fp.texture_margin_top = 34
		fp.texture_margin_bottom = 44
		fp.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		fp.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		fp.content_margin_left = 34
		fp.content_margin_right = 52
		fp.content_margin_top = 22
		fp.content_margin_bottom = 46
		t.set_stylebox("panel", "TabContainer", fp)
	for pair in [["tab_selected", "tab-selected.png"], ["tab_unselected", "tab.png"], ["tab_hovered", "tab.png"]]:
		var tex := art(pair[1])
		if tex == null:
			continue
		var tb := StyleBoxTexture.new()
		tb.texture = tex
		tb.texture_margin_left = 12
		tb.texture_margin_right = 12
		tb.texture_margin_top = 10
		tb.texture_margin_bottom = 4
		tb.content_margin_left = 18
		tb.content_margin_right = 18
		tb.content_margin_top = 10
		tb.content_margin_bottom = 8
		if pair[0] == "tab_hovered":
			tb.modulate_color = Color(1.08, 1.05, 1.0)
		t.set_stylebox(pair[0], "TabContainer", tb)
	t.set_constant("side_margin", "TabContainer", 16)

	t.set_stylebox("panel", "TooltipPanel", frame_box("leather", 10))
	t.set_color("font_color", "TooltipLabel", CREAM)
	return t


static func caption(text: String) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_override("font", serif(true))
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", CAPTION)
	return l


static func value(size := 20) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", serif(true))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", CREAM)
	return l


# ---------------------------------------------------------------- widgets

## A brass icon: the sprite icons/<name>.png when there is one, else drawn.
class Icon extends Control:
	var icon := ""
	var tint := BRASS

	func _init(n := "", px := 28.0) -> void:
		icon = n
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var tex := HudBrass.icon_tex(icon)
		if tex != null:
			draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
			return
		var s := size.x / 32.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
		var shadow := Color(0, 0, 0, 0.55)
		draw_set_transform(Vector2(1.2, 1.4), 0.0, Vector2(s, s))
		_shape(shadow, shadow)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
		_shape(tint, BRASS_HI)

	func _poly(pts: Array, c: Color) -> void:
		draw_colored_polygon(PackedVector2Array(pts), c)

	func _shape(c: Color, hi: Color) -> void:
		match icon:
			"outfit":   ## fedora
				_poly([Vector2(3, 22), Vector2(29, 22), Vector2(26, 25), Vector2(6, 25)], c)
				_poly([Vector2(8, 22), Vector2(9, 11), Vector2(13, 8), Vector2(16, 11), Vector2(19, 8), Vector2(23, 11), Vector2(24, 22)], c)
				draw_rect(Rect2(8.5, 18, 15.5, 3), Color(0.05, 0.04, 0.02))
			"cash":     ## stacked coins
				for i in 4:
					var y := 25.0 - i * 4.5
					draw_rect(Rect2(6, y - 3, 20, 4), c)
					draw_line(Vector2(6, y - 3), Vector2(26, y - 3), hi, 1.0)
				draw_circle(Vector2(25, 9), 5, c)
				draw_arc(Vector2(25, 9), 3.2, 0, TAU, 12, Color(0.05, 0.04, 0.02), 1.0)
			"heat":     ## police badge (star)
				var pts := []
				for i in 10:
					var a := -PI / 2 + i * PI / 5
					var r := 13.0 if i % 2 == 0 else 6.0
					pts.append(Vector2(16, 17) + Vector2(cos(a), sin(a)) * r)
				_poly(pts, c)
				draw_circle(Vector2(16, 17), 3.5, Color(0.05, 0.04, 0.02))
			"actions":  ## calendar
				draw_rect(Rect2(5, 8, 22, 19), c)
				draw_rect(Rect2(5, 8, 22, 5), hi)
				for i in 3:
					for j in 2:
						draw_rect(Rect2(8 + i * 6, 16 + j * 5, 4, 3), Color(0.05, 0.04, 0.02))
				draw_rect(Rect2(10, 5, 2, 6), c)
				draw_rect(Rect2(20, 5, 2, 6), c)
			"territory":  ## map pin
				draw_circle(Vector2(16, 12), 8, c)
				_poly([Vector2(9, 15), Vector2(23, 15), Vector2(16, 29)], c)
				draw_circle(Vector2(16, 12), 3.2, Color(0.05, 0.04, 0.02))
			"muscle":   ## knuckle-duster
				draw_rect(Rect2(5, 12, 22, 9), c)
				for i in 4:
					draw_circle(Vector2(8 + i * 5.3, 16.5), 2.0, Color(0.05, 0.04, 0.02))
				_poly([Vector2(8, 21), Vector2(24, 21), Vector2(20, 27), Vector2(12, 27)], c)
			"rivals":   ## crosshair
				draw_arc(Vector2(16, 16), 10, 0, TAU, 24, c, 2.2)
				draw_line(Vector2(16, 2), Vector2(16, 30), c, 2.0)
				draw_line(Vector2(2, 16), Vector2(30, 16), c, 2.0)
			"extort":   ## money bag
				draw_circle(Vector2(16, 20), 9.5, c)
				_poly([Vector2(11, 7), Vector2(21, 7), Vector2(18, 12), Vector2(14, 12)], c)
				draw_string(ThemeDB.fallback_font, Vector2(12, 25), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.05, 0.04, 0.02))
			"attack":   ## pistol
				_poly([Vector2(3, 10), Vector2(28, 10), Vector2(28, 15), Vector2(14, 15), Vector2(12, 26), Vector2(6, 26), Vector2(8, 15), Vector2(3, 15)], c)
				draw_arc(Vector2(15, 17), 3.5, 0, PI, 8, c, 1.5)
			"intimidate":  ## eye
				var top := []
				var bottom := []
				for i in 13:
					var x := 3.0 + i * 26.0 / 12.0
					var h := sin(i / 12.0 * PI) * 9.0
					top.append(Vector2(x, 16 - h))
					bottom.push_front(Vector2(x, 16 + h))
				_poly(top + bottom, c)
				draw_circle(Vector2(16, 16), 5.5, Color(0.05, 0.04, 0.02))
				draw_circle(Vector2(14.5, 14.5), 1.6, hi)
			"assault":  ## baseball bat
				_poly([Vector2(6, 28), Vector2(4, 26), Vector2(22, 6), Vector2(27, 4), Vector2(28, 9), Vector2(10, 28)], c)
				draw_circle(Vector2(5, 27), 2.5, c)
			"torch":    ## flame
				_poly([Vector2(16, 3), Vector2(22, 12), Vector2(25, 20), Vector2(21, 28), Vector2(11, 28), Vector2(7, 20), Vector2(10, 13), Vector2(13, 16)], c)
				_poly([Vector2(16, 14), Vector2(20, 22), Vector2(17, 27), Vector2(13, 26), Vector2(12, 21)], Color(0.05, 0.04, 0.02))
			"bribe":    ## envelope
				draw_rect(Rect2(4, 9, 24, 16), c)
				draw_polyline(PackedVector2Array([Vector2(4, 9), Vector2(16, 19), Vector2(28, 9)]), Color(0.05, 0.04, 0.02), 1.6)
			"ledger":   ## book
				draw_rect(Rect2(7, 5, 19, 23), c)
				draw_rect(Rect2(10, 5, 2, 23), Color(0.05, 0.04, 0.02))
				draw_rect(Rect2(14, 10, 9, 2), Color(0.05, 0.04, 0.02))
			_:
				draw_circle(Vector2(16, 16), 9, c)


## Compass rose for the map corner (or compass.png).
class Compass extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(64, 64)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var tex := HudBrass.art("compass.png")
		if tex != null:
			draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
			return
		var c := size * 0.5
		var r := size.x * 0.46
		draw_circle(c + Vector2(1.5, 2), r, Color(0, 0, 0, 0.45))
		draw_circle(c, r, Color(0.05, 0.07, 0.05, 0.92))
		draw_arc(c, r, 0, TAU, 40, BRASS, 3.0)
		draw_arc(c, r - 4.5, 0, TAU, 40, BRASS_DK, 1.2)
		for i in 8:
			var a := i * PI / 4 - PI / 2
			var len := r - 8.0 if i % 2 == 0 else r - 16.0
			var tip := c + Vector2(cos(a), sin(a)) * len
			var side := Vector2(cos(a + PI / 2), sin(a + PI / 2)) * (4.0 if i % 2 == 0 else 2.5)
			draw_colored_polygon(PackedVector2Array([c + side, tip, c - side]), BRASS_HI if i == 0 else BRASS)
		draw_circle(c, 3.0, BRASS_HI)
		var f := HudBrass.serif(true)
		draw_string(f, c + Vector2(-5, 6), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.06, 0.05, 0.03))
		draw_string(f, c + Vector2(-6, 5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, BRASS_HI)


## Small arrow after a figure: up (green) or down (red).
class Trend extends Control:
	var dir := 0
	var good_when_up := true

	func _init() -> void:
		custom_minimum_size = Vector2(14, 14)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_dir(d: int) -> void:
		dir = d
		queue_redraw()

	func _draw() -> void:
		if dir == 0:
			return
		var good := (dir > 0) == good_when_up
		var c := UP if good else DOWN
		## the brass arrows are green going up and red going down: use them when that's the right colour
		var arrow: Texture2D = HudBrass.art("arrow-up.png" if dir > 0 else "arrow-down.png")
		if arrow != null and good == (dir > 0):
			var s: Vector2 = arrow.get_size() * (size.y / arrow.get_height())
			draw_texture_rect(arrow, Rect2((size - s) * 0.5, s), false)
			return
		if dir > 0:
			draw_colored_polygon(PackedVector2Array([Vector2(1, 12), Vector2(13, 12), Vector2(7, 2)]), c)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(1, 2), Vector2(13, 2), Vector2(7, 12)]), c)


## A sepia photograph pinned to the ledger page: the block's first building.
class Photo extends Control:
	var tex: Texture2D
	var tilt := 0.06
	static var _mat: ShaderMaterial

	func _init() -> void:
		custom_minimum_size = Vector2(118, 96)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _mat == null:
			var sh := Shader.new()
			sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tfloat g = dot(c.rgb, vec3(0.3, 0.59, 0.11));\n\tCOLOR = vec4(vec3(g * 1.07, g * 0.92, g * 0.72) * COLOR.rgb, c.a * COLOR.a);\n}"
			_mat = ShaderMaterial.new()
			_mat.shader = sh

	func set_texture(t: Texture2D) -> void:
		tex = t
		if HudBrass.art("photo-frame.png") != null:
			custom_minimum_size = Vector2(123, 125)
			material = _mat     ## the whole print in sepia, frame included
		queue_redraw()

	## The print from ChatGPT's folder (photo-frame.png, 123x125), with the
	## block's building in the picture and the paper clip back on top.
	func _draw_sprite_photo(frame: Texture2D) -> void:
		draw_texture(frame, Vector2.ZERO)
		var centre := Vector2(61, 62)
		draw_set_transform(centre, 0.163, Vector2.ONE)
		var inner := Rect2(Vector2(-40, -38), Vector2(80, 76))
		draw_rect(inner, Color(0.42, 0.36, 0.28))
		if tex != null:
			var ts := tex.get_size()
			var k := maxf(inner.size.x / ts.x, inner.size.y / ts.y)
			var src_size := inner.size / k
			draw_texture_rect_region(tex, inner, Rect2((ts - src_size) * Vector2(0.5, 0.3), src_size))
		draw_rect(inner, Color(0, 0, 0, 0.3), false, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var clip := HudBrass.art("photo-clip.png")
		if clip != null:
			draw_texture(clip, Vector2.ZERO)

	func _draw() -> void:
		var frame := HudBrass.art("photo-frame.png")
		if frame != null:
			_draw_sprite_photo(frame)
			return
		draw_set_transform(size * 0.5, tilt, Vector2.ONE)
		var r := Rect2(-size * 0.5, size)
		draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.35))
		draw_rect(r, Color(0.95, 0.92, 0.84))
		var inner := r.grow(-6)
		inner.size.y -= 6
		draw_rect(inner, Color(0.36, 0.30, 0.22))
		if tex != null:
			var ts := tex.get_size()
			var k := maxf(inner.size.x / ts.x, inner.size.y / ts.y)
			var src_size := inner.size / k
			var src := Rect2((ts - src_size) * Vector2(0.5, 0.35), src_size)
			# Sepia via a child canvas item would need a node; tint is close enough here.
			draw_texture_rect_region(tex, inner, src, Color(1.0, 0.86, 0.66))
		draw_rect(inner, Color(0, 0, 0, 0.25), false, 1.0)
		# paper clip
		draw_set_transform(size * 0.5, tilt, Vector2.ONE)
		var clip := r.position + Vector2(r.size.x - 22, -8)
		draw_rect(Rect2(clip, Vector2(8, 22)), Color(0.65, 0.65, 0.68), false, 1.6)
