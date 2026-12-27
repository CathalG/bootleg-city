extends PanelContainer
class_name SpeakerPane
## One person saying one thing: portrait, name, who they are, and the line.
## Takes lines from Dialogue and knows nothing about where they came from, so
## any screen can own one:
##   say(line)     show it until something else is said ({} hides the pane)
##   play(lines)   run through a scene, a few seconds each; click for the next
##   clear()       stop and hide
## A played line with "silent" set shows nothing: it only takes its turn
## (line_started), and stays until next().
## While a scene plays the pane can hang over a spot like a tooltip: set `spot`
## to a Callable returning the point (this pane's canvas) and the Rect2 to stay
## inside, or [] for its usual place.

signal line_started(line: Dictionary)
signal words_out                      ## a line held back by wait() has come up (or never had to wait)
signal finished                       ## a played scene ran out or was skipped

const WIDTH := 520.0
const TIP_WIDTH := 430.0              ## while it hangs over a building
const TIP_GAP := 30.0                 ## from the spot up to the pane, bridged by its tail
const FACE := 112.0
const HOLD := 1.8                     ## seconds a played line stays up, plus...
const HOLD_PER_LETTER := 0.045
const MOOD_INK := {"afraid": Deco.FEAR_INK, "aggressive": Deco.RED_INK, "respectful": Deco.BLUE_INK}

var line := {}
var spot := Callable()
var _tip: Variant = null              ## where the tail points, in this pane's own coordinates
var _wait := 0.0                      ## the line is held back this long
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


## Hold the line that just started back for a while: something has to happen first.
func wait(secs: float) -> void:
	_wait = secs
	visible = visible and secs <= 0.0


## How long the scene stays with lines like this one, from here on.
func time_left(like: Callable) -> float:
	var secs := 0.0
	for i in range(_at, _queue.size()):
		if not like.call(_queue[i]):
			break
		secs += _hold(_queue[i])
	return secs


static func _hold(l: Dictionary) -> float:
	return HOLD + HOLD_PER_LETTER * l["text"].length()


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
	if is_playing() and get_parent_control().is_visible_in_tree():
		if _wait > 0.0:
			_wait -= delta
			if _wait <= 0.0:
				visible = true
				words_out.emit()
		else:
			_left -= delta
			if _left <= 0.0:
				next()
	_hang()


## Over the spot, tail down to it; or back in the usual place.
func _hang() -> void:
	var at: Array = spot.call() if is_playing() and visible and spot.is_valid() else []
	if at.is_empty():
		if top_level:
			top_level = false
			_tip = null
			custom_minimum_size.x = WIDTH
			reset_size()
			queue_redraw()
			(get_parent() as Container).queue_sort()
		return
	if not top_level:
		top_level = true
		custom_minimum_size.x = TIP_WIDTH
	reset_size()                          ## the words wrap to the new width a frame later
	var tip: Vector2 = at[0]
	var room: Rect2 = at[1]
	var to := tip - Vector2(size.x * 0.5, size.y + TIP_GAP)
	global_position = to.clamp(room.position, (room.end - size).max(room.position)).round()
	var mine := tip - global_position
	if _tip == null or not mine.is_equal_approx(_tip):
		_tip = mine
		queue_redraw()


func _draw() -> void:
	if _tip == null or _tip.y < size.y + 6.0:
		return
	var x := clampf(_tip.x, 30.0, size.x - 30.0)
	var tail := PackedVector2Array([Vector2(x - 13, size.y - 4), Vector2(x + 13, size.y - 4), _tip])
	draw_colored_polygon(tail, Deco.PAPER)
	draw_polyline(PackedVector2Array([Vector2(x - 13, size.y - 1), _tip, Vector2(x + 13, size.y - 1)]), Deco.BRASS, 3.0, true)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		next()


func _show(l: Dictionary) -> void:
	line = l
	_wait = 0.0
	visible = not l.is_empty()
	Deco.clear(_row)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_playing() else Control.CURSOR_ARROW
	if l.is_empty():
		return
	if l.get("silent", false):
		visible = false
		_wait = INF
		line_started.emit(l)
		return
	_left = _hold(l)
	_row.add_child(Deco.Picture.new(l["face"], "portrait", FACE, 5.0))
	var words := Deco.vbox(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := Deco.hbox(10)
	top.add_child(Deco.label(l["name"], 24, Deco.DARK, Deco.bold(), true))
	if _queue.size() > 1:
		var said := _queue.filter(func(q): return not q.get("silent", false))
		top.add_child(Deco.label("%d of %d" % [said.find(l) + 1, said.size()], 20, Deco.FADED))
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
