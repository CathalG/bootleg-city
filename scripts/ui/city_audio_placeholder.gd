class_name CityAudioPlaceholder
extends RefCounted
## Soft generated noise standing in for the three zoom beds until real loops
## (ElevenLabs) are dropped into assets/audio/ambience/. Only there so the
## zoom crossfade can be heard; everything else is silent until its file exists.

const RATE := 22050
const SECONDS := 6.0
const BLEND := 0.5     ## seconds of the end blended into the start, so the loop has no click


static func make(bed_name: String) -> AudioStreamWAV:
	match bed_name:
		"city_distant_hum":
			return _render(0.012, 0.0, 0.0, 0.30)   ## deep, steady rumble
		"wind_high":
			return _render(0.08, 0.06, 0.35, 0.16)  ## breathier, gusting
		"traffic_mid":
			return _render(0.035, 0.0, 0.6, 0.22)   ## swells as if cars pass
	return null


## Low-passed noise. cutoff: one-pole filter coefficient; sweep: how far the
## cutoff wanders; swell: depth of a slow loudness wobble; amp: overall level.
static func _render(cutoff: float, sweep: float, swell: float, amp: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([cutoff, sweep, swell])
	var n := int(RATE * SECONDS)
	var extra := int(RATE * BLEND)
	var raw := PackedFloat32Array()
	raw.resize(n + extra)
	var y := 0.0
	var peak := 0.0001
	for i in n + extra:
		var ph := TAU * float(i) / float(n)            ## one cycle per loop: wobble wraps cleanly
		var a := clampf(cutoff + sweep * sin(ph * 2.0), 0.002, 0.9)
		y += a * (rng.randf_range(-1.0, 1.0) - y)
		var env := 1.0 - swell * (0.5 + 0.5 * sin(ph * 3.0 + 1.3) * sin(ph * 5.0))
		raw[i] = y * env
		peak = maxf(peak, absf(raw[i]))
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := raw[i]
		if i < extra:                                   ## fade the tail into the head
			var f := float(i) / float(extra)
			v = v * f + raw[n + i] * (1.0 - f)
		data.encode_s16(i * 2, int(clampf(v / peak * amp, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav
