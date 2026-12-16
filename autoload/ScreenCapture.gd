extends Node
## Lets Claude see the running game. Saves the game window to
## <project>/screenshots/latest.png (plus a timestamped copy):
##  - when you press F12, and
##  - whenever screenshots/request.txt is written to (Claude touches that file
##    from outside the game, then reads latest.png).
## Debug builds only; the folder is git-ignored.

const DIR := "res://screenshots/"
const REQUEST := DIR + "request.txt"

var _last_request_time := 0
var _timer := 0.0


func _ready() -> void:
	if not OS.is_debug_build():
		set_process(false)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var ignore := ProjectSettings.globalize_path(DIR + ".gdignore")   ## keep the editor from importing shots
	if not FileAccess.file_exists(ignore):
		FileAccess.open(ignore, FileAccess.WRITE).store_string("")
	_last_request_time = FileAccess.get_modified_time(REQUEST) if FileAccess.file_exists(REQUEST) else 0


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12:
		capture("f12")


func _process(delta: float) -> void:
	_timer += delta
	if _timer < 0.5:
		return
	_timer = 0.0
	if not FileAccess.file_exists(REQUEST):
		return
	var t := FileAccess.get_modified_time(REQUEST)
	if t != _last_request_time:
		_last_request_time = t
		capture("request")


func capture(reason: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var base := ProjectSettings.globalize_path(DIR)
	img.save_png(base + "latest.png")
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	img.save_png(base + "shot_%s_%s.png" % [stamp, reason])
	print("Screenshot saved: %slatest.png (%s)" % [base, reason])
