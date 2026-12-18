extends Node
## Lets Claude see the running game. Saves the game window to
## <project>/screenshots/latest.png (plus a timestamped copy):
##  - when you press F12, and
##  - whenever screenshots/request.txt is written to (Claude touches that file
##    from outside the game, then reads latest.png).
## Also measures smoothness: whenever screenshots/perf-request.txt is written
## to (or F11 is pressed) it records ten seconds of frame times and writes a
## report to screenshots/perf.txt, so Claude can see how the game runs on this PC.
## Debug builds only; the folder is git-ignored.

const DIR := "res://screenshots/"
const REQUEST := DIR + "request.txt"
const PERF_REQUEST := DIR + "perf-request.txt"
const PERF_SECONDS := 10.0

var _last_request_time := 0
var _timer := 0.0
var _last_perf_request := 0
var _perf_left := 0.0              ## > 0 while recording
var _frames := []                  ## one row per frame, columns as COLUMNS
const COLUMNS := ["frame", "all scripts (process)", "draw + render CPU", "waiting (vsync/GPU)",
		"  of which city view", "render GPU", "draw calls", "building rows redrawn", "hover work (pick + redraw)"]
var _t_start := 0                  ## this frame's _process began (we run first)
var _t_end := 0                    ## last node's _process finished (FrameEnd runs last)
var _t_post := 0                   ## the frame was drawn and handed to the GPU
var _end_marker: Node


class FrameEnd extends Node:
	var stamp := 0
	func _process(_d: float) -> void:
		stamp = Time.get_ticks_usec()


func _ready() -> void:
	if not OS.is_debug_build():
		set_process(false)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var ignore := ProjectSettings.globalize_path(DIR + ".gdignore")   ## keep the editor from importing shots
	if not FileAccess.file_exists(ignore):
		FileAccess.open(ignore, FileAccess.WRITE).store_string("")
	_last_request_time = FileAccess.get_modified_time(REQUEST) if FileAccess.file_exists(REQUEST) else 0
	_last_perf_request = FileAccess.get_modified_time(PERF_REQUEST) if FileAccess.file_exists(PERF_REQUEST) else 0
	process_priority = -100000         ## first, so the frame report can time everything after us
	_end_marker = FrameEnd.new()
	_end_marker.process_priority = 100000
	get_tree().root.add_child.call_deferred(_end_marker)
	RenderingServer.frame_post_draw.connect(func(): _t_post = Time.get_ticks_usec())


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12:
		capture("f12")
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		start_perf()


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _perf_left > 0.0:
		_record(delta, now)
	_t_start = now
	_timer += delta
	if _timer < 0.5:
		return
	_timer = 0.0
	if FileAccess.file_exists(PERF_REQUEST):
		var pt := FileAccess.get_modified_time(PERF_REQUEST)
		if pt != _last_perf_request:
			_last_perf_request = pt
			start_perf()
	if not FileAccess.file_exists(REQUEST):
		return
	var t := FileAccess.get_modified_time(REQUEST)
	if t != _last_request_time:
		_last_request_time = t
		capture("request")


func start_perf() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_frames.clear()
	_perf_left = PERF_SECONDS
	print("Recording frame times for %d seconds..." % PERF_SECONDS)


func _record(delta: float, now: int) -> void:
	var vp := get_viewport().get_viewport_rid()
	var view = get_parent().get("city_view") if get_parent() != null else null
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var bands: int = view.bands_drawn if view != null else 0
	var hover: float = view.hover_ms if view != null else 0.0
	if view != null:
		view.bands_drawn = 0
		view.hover_ms = 0.0
	if (gpu <= 0.0 and _frames.is_empty()) or _t_start == 0 or _t_post < _t_start:
		return                        ## the GPU timer starts a frame or two late
	var end: int = _end_marker.stamp if _end_marker != null and _end_marker.stamp >= _t_start else _t_start
	_frames.append([delta * 1000.0, (end - _t_start) / 1000.0, (_t_post - end) / 1000.0, (now - _t_post) / 1000.0,
			view.last_process_ms if view != null else 0.0, gpu,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), bands, hover])
	_perf_left -= delta
	if _perf_left <= 0.0:
		_write_perf()


func _write_perf() -> void:
	var lines := PackedStringArray()
	lines.append("Bootleg City frame report, %s" % Time.get_datetime_string_from_system())
	lines.append("GPU: %s (%s), %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(),
			RenderingServer.get_video_adapter_api_version()])
	lines.append("CPU: %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()])
	lines.append("Window %s, vsync mode %d, refresh %.0f Hz, frames %d" % [str(DisplayServer.window_get_size()),
			DisplayServer.window_get_vsync_mode(), DisplayServer.screen_get_refresh_rate(), _frames.size()])
	var view = get_parent().get("city_view") if get_parent() != null else null
	if view != null:
		lines.append("Mood %s, zoom %.2f, cars %d, walkers %d" % [view.mood_name, view.zoom, view._cars.size(), view._walkers.size()])
	var names := COLUMNS
	for c in names.size():
		var v := []
		for f in _frames:
			v.append(f[c])
		v.sort()
		if v.is_empty():
			continue
		var avg := 0.0
		for x in v:
			avg += x
		avg /= v.size()
		lines.append("%-22s avg %7.2f   median %7.2f   p95 %7.2f   p99 %7.2f   worst %7.2f" % [names[c], avg,
				v[v.size() / 2], v[int(v.size() * 0.95)], v[int(v.size() * 0.99)], v[-1]])
	var over := [0, 0]
	var spikes := PackedStringArray()
	var t := 0.0
	for f in _frames:
		t += f[0]
		if f[0] > 18.0:
			over[0] += 1
		if f[0] > 40.0:
			over[1] += 1
			if spikes.size() < 30:
				spikes.append("%5.1fs: %3.0f ms = scripts %.1f (city view %.1f) + draw/render %.1f + waiting %.1f; gpu %.1f; rows redrawn %d; hover work %.1f" % [
						t / 1000.0, f[0], f[1], f[4], f[2], f[3], f[5], f[7], f[8]])
	lines.append("Frames over 18 ms (missed 60 fps): %d of %d" % [over[0], _frames.size()])
	lines.append("Spikes over 40 ms: %d" % over[1])
	lines.append_array(spikes)
	var path := ProjectSettings.globalize_path(DIR + "perf.txt")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("Frame report saved: " + path)


func capture(reason: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var base := ProjectSettings.globalize_path(DIR)
	img.save_png(base + "latest.png")
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	img.save_png(base + "shot_%s_%s.png" % [stamp, reason])
	print("Screenshot saved: %slatest.png (%s)" % [base, reason])
