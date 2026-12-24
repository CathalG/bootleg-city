extends PanelContainer
class_name SpeakerPane
## One person saying one thing: portrait, name, who they are, and the line.
## Takes lines from Dialogue and knows nothing about where they came from, so
## any screen can own one:
##   say(line)     show it until something else is said ({} hides the pane)
##   play(lines)   run through a scene, a few seconds each; click for the next
##   clear()       stop and hide

signal line_started(line: Dictionary)
signal finished                       ## a played scene ran out or was skipped

const WIDTH := 520.0
const FACE := 112.0
const HOLD := 1.8                     ## seconds a played line stays up, plus...
const HOLD_PER_LETTER := 0.045
const MOOD_INK := {"afraid": Deco.FEAR_INK, "aggressive": Deco.RED_INK, "respectful": Deco.BLUE_INK}

var line := {}
var _queue: Array = []                ## the scene being played, [] when just saying
var _at := 0
var _left := 0.0
var _row: HBoxContainer


func _init() -> void:
	custom_minimum_size.x = WIDTH
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var paper := Deco.box(Deco.PAPER, Deco.BRASS, 3, 8, 14)
	add_theme_stylebox_override("panel", paper)
	_row = Deco.hbox(16)
	add_child(_row)


func say(l: Dictionary) -> void:
	_queue = []
	_show(l)


func play(lines: Array) -> void:
	_queue = lines.filter(func(l): return not l.is_empty())
	_at = 0
	_show(_queue[0] if not _queue.is_empty() else {})


func clear() -> void:
	say({})


func is_playing() -> bool:
	return not _queue.is_empty()


## The next line of the scene; hides the pane after the last.
func next() -> void:
	if not is_playing():
		return
	_at += 1
	if _at < _queue.size():
		_show(_queue[_at])
	else:
		skip()


func skip() -> void:
	clear()
	finished.emit()


func _process(delta: float) -> void:
	if is_playing() and is_visible_in_tree():
		_left -= delta
		if _left <= 0.0:
			next()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		next()


func _show(l: Dictionary) -> void:
	line = l
	visible = not l.is_empty()
	Deco.clear(_row)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_playing() else Control.CURSOR_ARROW
	if l.is_empty():
		return
	_left = HOLD + HOLD_PER_LETTER * l["text"].length()
	_row.add_child(Deco.Picture.new(l["face"], "portrait", FACE, 5.0))
	var words := Deco.vbox(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := Deco.hbox(10)
	top.add_child(Deco.label(l["name"], 24, Deco.DARK, Deco.bold(), true))
	if _queue.size() > 1:
		top.add_child(Deco.label("%d of %d" % [_at + 1, _queue.size()], 20, Deco.FADED))
		var stop := Deco.Hit.new(Deco.label("Skip", 20, Deco.DARK, Deco.bold()), Deco.box(Deco.PAPER_LO, Color.TRANSPARENT, 0, 4, 4), Deco.box(Deco.BRASS_HI, Color.TRANSPARENT, 0, 4, 4))
		stop.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		stop.pressed.connect(skip)
		top.add_child(stop)
	words.add_child(top)
	var feels: String = LineDefs.MOODS[l["mood"]]
	var about: Array = [l["detail"], feels].filter(func(t): return t != "")
	if not about.is_empty():
		words.add_child(Deco.label(", ".join(about), 19, MOOD_INK.get(l["mood"], Deco.FADED), null, true))
	words.add_child(Deco.label("“%s”" % l["text"], 24, Deco.DARK, Deco.print_face(), true))
	_row.add_child(words)
	reset_size()
	line_started.emit(l)
