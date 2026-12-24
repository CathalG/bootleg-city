class_name CityAudio
extends Node
## City soundscape, layered by zoom and by what is on screen.
##
## Zoomed out: wind, a distant city hum and a little music.
## Mid zoom:   traffic.
## Zoomed in:  street ambience plus the shops in view, each placed where it
##             stands on screen (nearest the middle of the screen win), with
##             the odd car horn and passing tram.
##
## Drop sound files into res://assets/audio/<folder>/<name>.ogg (.mp3 and .wav
## work too); see assets/audio/README.md for the full list. A file that is not
## there is silent. Variants <name>_1, <name>_2, ... are all used: beds pick one
## per part of town (crossfading as the camera moves between areas), shops and
## one-shots pick one at random each time. F9 shows what loaded and how loud each layer is playing.
##
## Add as a child of an IsoCityView. Everything here reads the view; nothing in
## the view depends on this script.

const AUDIO := "res://assets/audio/"
const EXTS := ["ogg", "mp3", "wav"]

## Beds: name -> [folder, loudness (linear), bus]
const BEDS := {
	"city_distant_hum": ["ambience", 0.75, "Ambience"],
	"wind_high": ["ambience", 0.55, "Ambience"],
	"traffic_mid": ["ambience", 0.7, "Ambience"],
	"street_ambience": ["ambience", 0.8, "Ambience"],
	"music_zoomed_out": ["music", 0.35, "Music"],
	"rain_loop": ["ambience", 0.8, "Ambience"],
}

## Business.EconType key -> shop sounds to try, first found wins.
const SHOP_SOUNDS := {
	"BAR": ["bar"], "NIGHTCLUB": ["nightclub"], "CAFE": ["cafe"], "DELI": ["deli"],
	"BARBERSHOP": ["barbershop"], "SALON": ["barbershop"], "POOL_HALL": ["pool_hall"],
	"AUTO_BODY": ["garage"], "CAR_WASH": ["garage"], "GYM": ["boxing_gym"],
	"CONVENIENCE_STORE": ["grocery"], "RESTAURANT": ["restaurant", "cafe"],
	"NAIL_TATTOO": ["tattoo_parlour"], "FINANCIAL_SERVICES": ["bank"],
}
## A bar, club, restaurant or café run as a gang front is a speakeasy.
const SPEAKEASY_TYPES := ["BAR", "NIGHTCLUB", "RESTAURANT", "CAFE"]
## Louder after dark (the rest quieten as they shut).
const NIGHT_SHOPS := ["bar", "speakeasy", "nightclub", "pool_hall"]
const SHOP_LEVEL := 0.7
const PICKED_LEVEL := 0.6         ## least a picked building is heard at
const MAX_SHOPS := 6               ## shop loops playing at once
const MAX_PER_SOUND := 2           ## of any one kind (three bars in view: the two nearest)
const SHOP_PICK_EVERY := 0.3       ## seconds between re-choosing which shops are heard

## Zoom (log scale) mapped to 0 = fully out .. 1 = fully in.
const ZOOM_OUT := 0.25
const ZOOM_IN := 1.1
const FADE_RATE := 3.0             ## how fast levels follow the camera (per second)

var view: IsoCityView
var closeness := 0.0               ## 0 zoomed out .. 1 zoomed in (read by tests and the perf overlay)
var _beds := {}                    ## name -> {players, mix, pick, level, gain}
const AREA_BLOCKS := 2             ## beds keep one variant across an area this many blocks square
const VARIANT_FADE := 0.8          ## crossfade rate between a bed's variants (per second)
var _area := Vector2i(-999, -999)
var _area_left := 0.0
var _shop_streams := {}            ## sound name -> Array[AudioStream] (variants)
var _shops := {}                   ## business_id -> {player, gain, want, sound, lot}
var _pick_left := 0.0
var _oneshots := {}                ## "tram_pass" / "car_horn" / "thunder" -> Array[AudioStream]
var _tram_left := 20.0
var _horn_left := 8.0
var _followers: Array[Dictionary] = []   ## {player, car}: one-shots that track a moving car
var _rng := RandomNumberGenerator.new()
var _missing: Array[String] = []
var _overlay: Label


func _ready() -> void:
	view = get_parent() as IsoCityView
	_rng.randomize()
	_ensure_bus("Ambience")
	_ensure_bus("Music")
	for bed_name: String in BEDS:
		var spec: Array = BEDS[bed_name]
		var streams := _load_variants(spec[0], bed_name, true)
		if streams.is_empty():
			_missing.append(bed_name)
			continue
		var players := []
		var mix := []
		for stream: AudioStream in streams:
			var p := AudioStreamPlayer.new()
			p.stream = stream
			p.bus = spec[2]
			p.volume_db = -80.0
			add_child(p)
			p.play(_rng.randf() * maxf(stream.get_length() - 0.5, 0.0))
			p.stream_paused = true
			players.append(p)
			mix.append(0.0)
		var pick := _rng.randi() % players.size()
		mix[pick] = 1.0
		_beds[bed_name] = {"players": players, "mix": mix, "pick": pick, "level": spec[1], "gain": 0.0}
	var shop_names := ["speakeasy"]
	for list: Array in SHOP_SOUNDS.values():
		for s: String in list:
			if not shop_names.has(s):
				shop_names.append(s)
	for s: String in shop_names:
		var streams := _load_variants("shops", "shop_" + s, true)
		if not streams.is_empty():
			_shop_streams[s] = streams
		else:
			_missing.append("shop_" + s)
	for s: String in ["tram_pass", "car_horn", "thunder"]:
		var streams := _load_variants("sfx", s, false)
		if not streams.is_empty():
			_oneshots[s] = streams
		else:
			_missing.append(s)
	var loaded := []
	for d: Dictionary in [_shop_streams, _oneshots]:
		for key: String in d:
			loaded.append("%s x%d" % [key, d[key].size()])
	for key: String in _beds:
		loaded.append("%s x%d" % [key, _beds[key]["players"].size()])
	print("CityAudio: loaded ", loaded, "; missing ", _missing)
	_build_overlay()


func _process(delta: float) -> void:
	if view == null or view.grid == null:
		return
	var z := clampf(view.zoom, 0.01, 10.0)
	closeness = clampf(inverse_lerp(log(ZOOM_OUT), log(ZOOM_IN), log(z)), 0.0, 1.0)
	var t := closeness
	var far := 1.0 - smoothstep(0.15, 0.5, t)
	var near := smoothstep(0.5, 0.85, t)
	var night := clampf(float(view.mood.get("lights", 0.0)), 0.0, 1.0)
	var rain := clampf(float(view.mood.get("rain", 0.0)), 0.0, 1.0)
	var want := {
		"wind_high": far,
		"city_distant_hum": maxf(0.25, 1.0 - smoothstep(0.3, 0.7, t)),   ## a little always underneath
		"music_zoomed_out": far,
		"traffic_mid": smoothstep(0.1, 0.45, t) * (1.0 - 0.55 * near),
		"street_ambience": near * (1.0 - 0.35 * night) * (1.0 - 0.4 * rain),   ## fewer people out in the rain
		"rain_loop": rain * (0.45 + 0.55 * t),   ## at every zoom, fuller close up
	}
	var k := 1.0 - exp(-FADE_RATE * delta)
	var kv := 1.0 - exp(-VARIANT_FADE * delta)
	_step_area(delta, t)
	for bed_name: String in _beds:
		var bed: Dictionary = _beds[bed_name]
		bed["gain"] = lerpf(bed["gain"], want.get(bed_name, 0.0), k)
		var mix: Array = bed["mix"]
		for i in mix.size():
			mix[i] = lerpf(mix[i], 1.0 if i == bed["pick"] else 0.0, kv)
			_set_gain(bed["players"][i], bed["gain"] * bed["level"] * mix[i])
	_step_shops(delta, near, night, k)
	_step_oneshots(delta, t)
	_step_thunder(delta)
	if _overlay.visible:
		_overlay.text = _status()


## F9: which sounds are loaded, and how loud each layer is playing right now.
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		_overlay.visible = not _overlay.visible
		get_viewport().set_input_as_handled()


func _build_overlay() -> void:
	_overlay = Label.new()
	_overlay.visible = false
	_overlay.position = Vector2(16, 120)
	_overlay.add_theme_color_override("font_color", Color(0.95, 0.92, 0.75))
	_overlay.add_theme_color_override("font_outline_color", Color.BLACK)
	_overlay.add_theme_constant_override("outline_size", 6)
	_overlay.add_theme_font_size_override("font_size", 15)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child.call_deferred(_overlay)


func _status() -> String:
	var lines := ["SOUND (F9)   zoom %.2f   closeness %.2f   master %s" % [view.zoom, closeness,
			"muted" if AudioServer.is_bus_mute(0) else "%.0f dB" % AudioServer.get_bus_volume_db(0)]]
	for bed_name: String in _beds:
		var bed: Dictionary = _beds[bed_name]
		var p: AudioStreamPlayer = bed["players"][bed["pick"]]
		var state := "paused" if p.stream_paused else ("PLAYING" if p.playing else "stopped")
		lines.append("  %-18s %3d%%  %s  take %d of %d" % [bed_name, roundi(bed["gain"] * bed["level"] * 100.0), state,
				bed["pick"] + 1, bed["players"].size()])
	for id: String in _shops:
		var e: Dictionary = _shops[id]
		lines.append("  shop_%-13s %3d%%" % [e["sound"], roundi(e["gain"] * SHOP_LEVEL * 100.0)])
	if not _missing.is_empty():
		lines.append("  no file yet: " + ", ".join(_missing))
	return "\n".join(lines)


## Each part of town keeps its own take of every bed, so panning across the
## city changes the street's character a little (zoomed out, the city is one
## place and nothing changes).
func _step_area(delta: float, t: float) -> void:
	_area_left -= delta
	if _area_left > 0.0 or t < 0.3:
		return
	_area_left = 1.0
	var count := maxi(view.grid.width, view.grid.height)
	var pitch := view._span() / float(maxi(count, 1)) * AREA_BLOCKS
	var at := view.units_at(view.size * 0.5)
	var area := Vector2i(floori(at.x / pitch), floori(at.y / pitch))
	if area == _area:
		return
	_area = area
	for bed_name: String in _beds:
		var bed: Dictionary = _beds[bed_name]
		bed["pick"] = absi(hash([bed_name, area.x, area.y])) % bed["players"].size()


# ---------------------------------------------------------------- shops

func _step_shops(delta: float, near: float, night: float, k: float) -> void:
	_pick_left -= delta
	if _pick_left <= 0.0:
		_pick_left = SHOP_PICK_EVERY
		_pick_shops(near > 0.01 or _picked_id() != "")
	var origin := view.get_global_rect().position
	for id: String in _shops.keys():
		var e: Dictionary = _shops[id]
		var time_of_day := (0.6 + 0.4 * night) if NIGHT_SHOPS.has(e["sound"]) else (1.0 - 0.75 * night)
		var target: float = near * time_of_day if e["want"] else 0.0
		if e["want"] and id == _picked_id():      ## heard from any height, whatever the hour
			target = maxf(target, PICKED_LEVEL)
		e["gain"] = lerpf(e["gain"], target, k)
		var p: AudioStreamPlayer2D = e["player"]
		p.position = origin + view.to_screen(IsoCityView.world(e["lot"].x, e["lot"].y))
		_set_gain(p, e["gain"] * SHOP_LEVEL)
		if not e["want"] and e["gain"] < 0.005:
			p.queue_free()
			_shops.erase(id)


## The building picked on the map, "" for none.
func _picked_id() -> String:
	if view.inspect_block == null or view.inspect_slot < 0 or view.inspect_slot >= view.inspect_block.businesses.size():
		return ""
	return view.inspect_block.businesses[view.inspect_slot].business_id


## Choose the shops nearest the middle of the screen, a couple of each kind.
## The picked building always comes first.
func _pick_shops(audible: bool) -> void:
	var chosen := {}
	if audible and not _shop_streams.is_empty():
		var centre := view.size * 0.5
		var seen := Rect2(Vector2.ZERO, view.size).grow(view.size.length() * 0.1)
		var found := []
		for block: Block in view.grid.blocks.values():
			for slot in range(mini(IsoCityView.RING.size(), block.businesses.size())):
				var b: Business = block.businesses[slot]
				if b == null or b.status == Business.Status.DESTROYED:
					continue
				var sound := _shop_sound(b)
				if sound == "":
					continue
				var lot := view.lot_centre_units(block, slot)
				var s := view.to_screen(IsoCityView.world(lot.x, lot.y))
				if not seen.has_point(s):
					continue
				found.append([s.distance_squared_to(centre) if b.business_id != _picked_id() else -1.0, b.business_id, sound, lot])
		found.sort_custom(func(a, b): return a[0] < b[0])
		var per := {}
		for f in found:
			if chosen.size() >= MAX_SHOPS:
				break
			if per.get(f[2], 0) >= MAX_PER_SOUND:
				continue
			per[f[2]] = per.get(f[2], 0) + 1
			chosen[f[1]] = f
	for id: String in _shops:
		_shops[id]["want"] = chosen.has(id)
	for id: String in chosen:
		if _shops.has(id):
			continue
		var f: Array = chosen[id]
		var p := _player_2d(_any(_shop_streams[f[2]]), "Ambience")
		var stream: AudioStream = p.stream
		p.play(_rng.randf() * maxf(stream.get_length() - 0.5, 0.0))
		_shops[id] = {"player": p, "gain": 0.0, "want": true, "sound": f[2], "lot": f[3]}


func _shop_sound(b: Business) -> String:
	var key: String = Business.EconType.keys()[b.econ_type]
	if b.is_front() and SPEAKEASY_TYPES.has(key) and _shop_streams.has("speakeasy"):
		return "speakeasy"
	for s: String in SHOP_SOUNDS.get(key, []):
		if _shop_streams.has(s):
			return s
	return ""


# ---------------------------------------------------------------- one-shots

func _step_oneshots(delta: float, t: float) -> void:
	var origin := view.get_global_rect().position
	for i in range(_followers.size() - 1, -1, -1):
		var f: Dictionary = _followers[i]
		var p: AudioStreamPlayer2D = f["player"]
		if not is_instance_valid(p) or not p.playing:
			if is_instance_valid(p):
				p.queue_free()
			_followers.remove_at(i)
			continue
		var at: Vector2 = view._car_units(f["car"])
		p.position = origin + view.to_screen(IsoCityView.world(at.x, at.y))
	if t < 0.3:
		return
	_tram_left -= delta
	_horn_left -= delta
	if _tram_left <= 0.0:
		_tram_left = _rng.randf_range(18.0, 40.0)
		_play_on_car("tram_pass", true, 0.8)
	if _horn_left <= 0.0:
		_horn_left = _rng.randf_range(6.0, 20.0)
		_play_on_car("car_horn", false, 0.5 * smoothstep(0.3, 0.6, t))


## Thunder follows the weather shader's lightning (same hash on the same clock),
## a second or few after the flash, as sound lags light.
var _beat := -1
var _thunder_in := -1.0
var _thunder: AudioStreamPlayer


func _step_thunder(delta: float) -> void:
	if not _oneshots.has("thunder"):
		return
	var storm := float(view.mood.get("storm", 0.0))
	var now := fmod(Time.get_ticks_msec() / 1000.0, float(ProjectSettings.get_setting("rendering/limits/time/time_rollover_secs", 3600.0)))
	var beat := int(floor(now * 6.0))
	if beat != _beat:
		_beat = beat
		if storm > 0.3 and _thunder_in < 0.0 and _shader_hash(float(beat), 7.0) >= 0.993:
			_thunder_in = _rng.randf_range(0.8, 3.5)
	if _thunder_in >= 0.0:
		_thunder_in -= delta
		if _thunder_in < 0.0:
			if _thunder == null:
				_thunder = AudioStreamPlayer.new()
				_thunder.bus = "Ambience"
				add_child(_thunder)
			_thunder.stream = _any(_oneshots["thunder"])
			_thunder.pitch_scale = _rng.randf_range(0.85, 1.1)   ## no two rolls quite alike
			_set_gain(_thunder, _rng.randf_range(0.5, 0.9) * storm)
			_thunder.stream_paused = false
			_thunder.play()


## city_weather.gdshader's hash(), for matching its lightning.
static func _shader_hash(x: float, y: float) -> float:
	var p3 := Vector3(x, y, x) * 0.1031
	p3 = Vector3(fposmod(p3.x, 1.0), fposmod(p3.y, 1.0), fposmod(p3.z, 1.0))
	p3 += Vector3.ONE * p3.dot(Vector3(p3.y, p3.z, p3.x) + Vector3.ONE * 33.33)
	return fposmod((p3.x + p3.y) * p3.z, 1.0)


## Play a one-shot on a random car (or tram) that is on screen.
func _play_on_car(sound: String, tram: bool, gain: float) -> void:
	if not _oneshots.has(sound):
		return
	var rect := Rect2(Vector2.ZERO, view.size)
	var pool := []
	for car: Dictionary in view._cars:
		if car.get("tram", false) != tram:
			continue
		var at: Vector2 = view._car_units(car)
		if rect.has_point(view.to_screen(IsoCityView.world(at.x, at.y))):
			pool.append(car)
	if pool.is_empty():
		return
	var p := _player_2d(_any(_oneshots[sound]), "Ambience")
	_set_gain(p, gain)
	p.play()
	_followers.append({"player": p, "car": pool[_rng.randi() % pool.size()]})


# ---------------------------------------------------------------- helpers

func _player_2d(stream: AudioStream, bus: String) -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.bus = bus
	p.volume_db = -80.0
	var diag := view.size.length() if view != null else 2000.0
	p.max_distance = diag * 0.75   ## the listener is the middle of the screen
	p.attenuation = 1.6
	p.panning_strength = 0.8
	add_child(p)
	return p


func _set_gain(p: Node, gain: float) -> void:
	var quiet := gain < 0.002
	p.volume_db = -80.0 if quiet else linear_to_db(gain)
	if p is AudioStreamPlayer:
		p.stream_paused = quiet   ## beds hold their place rather than running silent


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, "Master")


func _any(streams: Array) -> AudioStream:
	return streams[_rng.randi() % streams.size()]


## <name> and its variants <name>_1 .. <name>_9, whichever exist.
static func _load_variants(folder: String, file: String, loop: bool) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for suffix: String in [""] + range(1, 10).map(func(i): return "_%d" % i):
		var stream := _load(folder, file + suffix, loop)
		if stream != null:
			out.append(stream)
	return out


## res://assets/audio/<folder>/<name>.<ogg|mp3|wav>, or null. Files the editor
## has not imported yet are read straight from disk (.ogg / .mp3 only).
static func _load(folder: String, file: String, loop: bool) -> AudioStream:
	var stream: AudioStream = null
	for ext: String in EXTS:
		var path := "%s%s/%s.%s" % [AUDIO, folder, file, ext]
		if ResourceLoader.exists(path):
			stream = load(path)
		elif FileAccess.file_exists(path) and ext == "ogg":
			stream = AudioStreamOggVorbis.load_from_file(path)
		elif FileAccess.file_exists(path) and ext == "mp3":
			var mp3 := AudioStreamMP3.new()
			mp3.data = FileAccess.get_file_as_bytes(path)
			stream = mp3
		if stream != null:
			break
	if stream == null:
		return null
	if loop:
		if stream is AudioStreamWAV:
			var wav := stream as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * wav.mix_rate)
		elif "loop" in stream:
			stream.set("loop", true)
	return stream
