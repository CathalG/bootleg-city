extends Control
class_name NewspaperScreen
## The end of the week: the morning's Harbor Beacon and a page of notes on how
## the outfit did, lying on the desk, and one button, Plan next week.
##   await present(result, city_view)   photograph the news, print and show it
##   reopen()                           the same page again
## Hide everything over the city before present(): it takes the photographs
## from the map itself. Any screen that ends a week can hand over to this one.

signal closed

const DESK := preload("res://scripts/ui/desk_wood.gdshader")
const PHOTO := Vector2(960, 636)       ## what the camera takes in, in canvas px
const PROPS := [                        ## [file, place, width, turn]
	["coffee", Vector2(1716, 66), 190.0, 0.2],
	["pen", Vector2(1370, 1000), 230.0, -0.12],
]

var edition := {}
var sheet: NewspaperSheet
var note: WeekNote
var _desk: ColorRect
var _flash: ColorRect
var _go: Deco.Hit
var _go_word: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_desk = ColorRect.new()
	_desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wood := ShaderMaterial.new()
	wood.shader = DESK
	_desk.material = wood
	_desk.resized.connect(func(): wood.set_shader_parameter("rect_size", _desk.size))
	add_child(_desk)

	note = WeekNote.new()
	note.position = Vector2(1330, 84)
	note.rotation = 0.022
	add_child(note)
	for p in PROPS:
		var path := "res://assets/art/ui/props/%s.png" % p[0]
		if ResourceLoader.exists(path):
			var t := TextureRect.new()
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.texture = load(path)
			t.size = Vector2(p[2], p[2] * t.texture.get_height() / t.texture.get_width())
			t.position = p[1]
			t.rotation = p[3]
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(t)
	sheet = NewspaperSheet.new()
	sheet.position = Vector2(44, 28)
	sheet.pivot_offset = NewspaperSheet.SIZE * 0.5
	sheet.rotation = -0.006
	add_child(sheet)

	var word := Deco.label("Plan next week", 36, Deco.ON_BRASS, Deco.title())
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_go_word = word
	var g := Deco.box(Deco.BRASS, Deco.DARK, 3, 8)
	var gh := Deco.box(Deco.BRASS_HI, Deco.DARK, 3, 8)
	for s in [g, gh]:
		s.content_margin_left = 34
		s.content_margin_right = 34
		s.content_margin_top = 20
		s.content_margin_bottom = 20
	_go = Deco.Hit.new(word, g, gh)
	_go.tooltip_text = "Back to the city (Enter)"
	_go.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_go.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_go.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_go.offset_right = -24
	_go.offset_bottom = -24
	_go.offset_left = _go.offset_right
	_go.offset_top = _go.offset_bottom
	_go.pressed.connect(close)
	add_child(_go)

	_flash = ColorRect.new()
	_flash.color = Color.WHITE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.modulate.a = 0.0
	add_child(_flash)


func present(result: Dictionary, city_view: IsoCityView) -> void:
	edition = Newspaper.edition(result)
	var photos := {}
	var place: Dictionary = edition["lead"].get("place", {})
	if not place.is_empty():
		var img := await _photograph(city_view, place)
		if img != null:
			photos[0] = ImageTexture.create_from_image(img)
	elif edition["lead"]["photo"].has("face"):
		## A portrait is square and the space is wide: keep the hat, lose the buttons.
		var top := AtlasTexture.new()
		top.atlas = edition["lead"]["photo"]["face"]
		top.region = Rect2(Vector2.ZERO, top.atlas.get_size() * Vector2(1.0, PHOTO.y / PHOTO.x))
		photos[0] = top
	photos[1] = edition["stories"][0]["photo"].get("face")
	sheet.put(edition, photos)
	note.put(result)
	var over := GameState.get_player().is_eliminated
	_go_word.text = "It's over" if over else "Plan next week"
	_go.tooltip_text = "How it ended (Enter)" if over else "Back to the city (Enter)"
	visible = true
	## The photographer's flash, and the paper lands on the desk.
	_flash.modulate.a = 0.9
	sheet.scale = Vector2(1.06, 1.06)
	var t := create_tween().set_parallel(true)
	t.tween_property(_flash, "modulate:a", 0.0, 0.45)
	t.tween_property(sheet, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func reopen() -> void:
	visible = not edition.is_empty()


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func _photograph(view: IsoCityView, place: Dictionary) -> Image:
	var block: Block = GameState.grid.blocks[place["block_id"]]
	var at := view.lot_centre_units(block, place["slot"]) if place["slot"] >= 0 else view.block_centre_units(block)
	## Look a little above the lot, where the building stands. A lone house wants to be closer than a landmark.
	return await view.photograph(at - Vector2(0.35, 0.35), 0.9 if place["slot"] < 0 or block.shape != Block.Shape.STREET else 1.9, PHOTO)
