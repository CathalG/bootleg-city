extends Control
class_name ChoiceCard
## Somebody wants an answer: their picture and words on a paper card, and what
## you can do about it underneath. It covers the screen, so everything waits.
## A key event comes in under a red banner with a brass frame that glows.
##   ask(event)    show one (EventSystem.inbox)
##   answered      the player has chosen and read what came of it
## Keys: 1-5 pick an option, Enter carries on.

signal answered(event: Dictionary, order: Dictionary)

const WIDTH := 900.0
const FACE := 168.0
const RED_HI := Color("#a8331d")

var event := {}
var _order := {}
var _shade: ColorRect
var _card: PanelContainer
var _frame: StyleBoxFlat
var _glow: Tween
var _picks: Array = []             ## [Deco.Hit, option id], by number key
var _on: Deco.Hit                  ## Carry on, once it's settled


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	_card = PanelContainer.new()
	_card.custom_minimum_size.x = WIDTH
	middle.add_child(_card)


func ask(e: Dictionary) -> void:
	event = e
	_order = {}
	var key: bool = e["key"]
	_shade.color = Color(0.02, 0.03, 0.03, 0.72 if key else 0.5)
	_frame = Deco.box(Deco.PAPER, Deco.BRASS, 6 if key else 3, 10, 0)
	_frame.shadow_color = Color(Deco.BRASS_HI, 0.5) if key else Color(0, 0, 0, 0.45)
	_frame.shadow_size = 14
	_card.add_theme_stylebox_override("panel", _frame)
	_lay_out(e["text"], true)
	_list_options()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	if _glow != null:
		_glow.kill()
	if key:
		_glow = create_tween().set_loops()
		_glow.tween_property(_frame, "shadow_size", 44, 0.9).set_trans(Tween.TRANS_SINE)
		_glow.tween_property(_frame, "shadow_size", 14, 0.9).set_trans(Tween.TRANS_SINE)


var _body: VBoxContainer

## The banner, the face and the words; what follows goes into _body.
func _lay_out(words: String, said: bool) -> void:
	Deco.clear(_card)
	_picks.clear()
	_on = null
	var key: bool = event["key"]
	var all := Deco.vbox(0)
	_card.add_child(all)
	if key:
		var strip := PanelContainer.new()
		strip.add_theme_stylebox_override("panel", Deco.box(RED_HI, Color.TRANSPARENT, 0, 0, 8))
		var sign := Deco.label("KEY EVENT  ·  %s" % _when(), 24, Deco.INK, Deco.bold())
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		strip.add_child(sign)
		all.add_child(strip)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 30)
	all.add_child(pad)
	_body = Deco.vbox(12)
	pad.add_child(_body)
	_body.add_child(Deco.label(event["title"], 42 if key else 36, Deco.RED_INK if key else Deco.DARK, Deco.title(), true))
	var row := Deco.hbox(24)
	row.add_child(Deco.Picture.new(EventSystem.portrait(event), "portrait", FACE, 6.0))
	var col := Deco.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(Deco.label(event["name"], 28, Deco.DARK, Deco.bold(), true))
	col.add_child(Deco.label(event["detail"], 21, Deco.FADED, null, true))
	col.add_child(Deco.label("“%s”" % words if said else words, 27, Deco.DARK, Deco.print_face(), true))
	row.add_child(col)
	_body.add_child(row)


func _list_options() -> void:
	var list := Deco.vbox(8)
	_body.add_child(list)
	for o in GameState.events.options(event):
		var line := Deco.hbox(16)
		var number := Deco.label(str(_picks.size() + 1), 26, Deco.FADED, Deco.title())
		number.custom_minimum_size.x = 26
		line.add_child(number)
		var words := Deco.vbox(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(Deco.label(o["label"], 25, Deco.DARK, Deco.bold(), true))
		var under: String = o["problem"] if o["problem"] != "" else o["hint"]
		if under != "":
			words.add_child(Deco.label(under, 20, Deco.RED_INK if o["problem"] != "" else Deco.FADED, null, true))
		line.add_child(words)
		var hit := Deco.Hit.new(line, Deco.box(Deco.PAPER_LO, Color(Deco.FADED, 0.5), 2, 7, 11), Deco.box(Deco.BRASS_HI, Deco.DARK, 2, 7, 11))
		hit.disabled = o["problem"] != ""
		if hit.disabled:
			hit.modulate.a = 0.6
		hit.pressed.connect(_pick.bind(o["id"]))
		list.add_child(hit)
		_picks.append([hit, o["id"]])


func _pick(id: String) -> void:
	var out := GameState.events.choose(event, id)
	if out.is_empty():
		return
	_order = out["order"]
	if out["say"] == "":
		_done()
		return
	_lay_out(out["say"], false)
	var foot := Deco.hbox()
	foot.add_child(Deco.spacer())
	_on = Deco.big("Carry on", _done, "Enter")
	foot.add_child(_on)
	_body.add_child(foot)


func _done() -> void:
	visible = false
	if _glow != null:
		_glow.kill()
		_glow = null
	answered.emit(event, _order)


## "Tuesday, 10 at night": when in the week it happens.
func _when() -> String:
	if event["when"] != "week":
		return "Monday morning"
	const DAYS := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
	var at := int(event["at"])
	var h := at % 24
	var part := "in the morning" if h < 12 else ("in the afternoon" if h < 18 else ("in the evening" if h < 21 else "at night"))
	if h == 12:
		return "%s, noon" % DAYS[clampi(at / 24, 0, 6)]
	return "%s, %d %s" % [DAYS[clampi(at / 24, 0, 6)], 12 if h % 12 == 0 else h % 12, part]


## Takes the keyboard while it's up, so nothing behind it hears.
func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey):
		return
	if e.keycode == KEY_F12:
		return
	get_viewport().set_input_as_handled()
	if not e.pressed or e.echo:
		return
	if _on != null:
		if e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_done()
		return
	var i: int = e.keycode - KEY_1
	if i >= 0 and i < _picks.size() and not _picks[i][0].disabled:
		_pick(_picks[i][1])
