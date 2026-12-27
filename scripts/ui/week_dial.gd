extends PanelContainer
class_name WeekDial
## The clock over the map while the week is watched: a face with hands, the day
## and the hour. put() sets it; a big step from one put() to the next spins the
## hands into a blur. The face goes dark after nightfall.

const FACE := 92.0
const MAX_TURN := 0.9                 ## radians the minute hand turns a frame at most, or it seems to stand still
const BLUR_FROM := 6.0                ## hours a second from which the minute hand smears

var _face: Face
var _day: Label
var _hour: Label
var _at := -1.0


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Deco.box(Color(Deco.PANEL, 0.94), Deco.BRASS, 2, 6, 8))
	var row := Deco.hbox(12)
	_face = Face.new()
	row.add_child(_face)
	var words := Deco.vbox(0)
	words.custom_minimum_size.x = 118
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	_day = Deco.label("", 23, Deco.INK, Deco.bold())
	_hour = Deco.label("", 21, Color(Deco.INK, 0.85))
	words.add_child(_day)
	words.add_child(_hour)
	row.add_child(words)
	add_child(row)


## at: hours since Monday midnight. delta: seconds since the last put(), 0 to jump there.
func put(at: float, delta := 0.0) -> void:
	var words := WeekClock.text(at).split(", ")
	_day.text = words[0]
	_hour.text = words[1]
	_face.turn(at, (at - _at) / delta if delta > 0.0 and _at >= 0.0 else 0.0)
	_at = at
	visible = true


func clear() -> void:
	visible = false
	_at = -1.0


class Face extends Control:
	var at := 0.0
	var speed := 0.0                  ## hours a second
	var minute := 0.0                 ## the minute hand's angle

	func _init() -> void:
		custom_minimum_size = Vector2(FACE, FACE)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func turn(to: float, fast: float) -> void:
		speed = fast
		var true_angle := fposmod(to, 1.0) * TAU
		minute = minute + MAX_TURN if (to - at) * TAU > MAX_TURN and fast > 0.0 else true_angle
		at = to
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5 - 2.0
		var dark := CityMood.darkness(at)
		var paper := Deco.PAPER.lerp(Color("#1b2742"), dark)
		var ink := Deco.DARK.lerp(Color("#e9e2c8"), dark)
		draw_circle(c, r, paper, true, -1.0, true)
		draw_arc(c, r, 0, TAU, 64, Deco.BRASS, 4.0, true)
		for k in 12:
			var out := Vector2.from_angle(k * TAU / 12.0)
			draw_line(c + out * (r - (13.0 if k % 3 == 0 else 9.0)), c + out * (r - 5.0), ink, 3.0 if k % 3 == 0 else 1.5, true)
		if speed > BLUR_FROM:
			for k in 14:              ## the smear behind the minute hand
				draw_line(c, c + Vector2.from_angle(minute - PI / 2 - k * 0.13) * (r - 12.0), Color(ink, 0.3 * (1.0 - k / 14.0)), 5.0, true)
		draw_line(c, c + Vector2.from_angle(fposmod(at, 12.0) / 12.0 * TAU - PI / 2) * r * 0.5, ink, 5.0, true)
		draw_line(c, c + Vector2.from_angle(minute - PI / 2) * (r - 12.0), ink, 3.0, true)
		draw_circle(c, 4.0, Deco.BRASS, true, -1.0, true)
