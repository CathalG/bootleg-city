class_name CityMood
## Mood and weather presets for the isometric city. Each preset is a set of
## numbers the view eases between, so switching mood fades rather than snaps.
##
##   ambient       multiplies the colour of the ground and the buildings
##   sky           the colour behind the city
##   lights        0..1, lit windows on buildings
##   lamps         0..1, pools of street-lamp light at the junctions
##   shadow_len    how far building shadows reach, in lots (long at dusk)
##   shadow_alpha  how dark they are (0 under cloud or at night)
##   clouds        0..1, how much of the city is under drifting cloud shadow
##   cloud_dark    how dark a cloud shadow is
##   fog           0..1 haze over everything, fog_color its colour
##   rain          0..1 falling rain
##   storm         0..1 occasional lightning flashes
##   vignette      0..1 darkening towards the edges of the view
##   saturation    colour left after the grade (1 = as painted); grade tints what is left
##   contrast      buildings only: above 1 deepens their darks (alleys, doorways) and keeps colour punchy

const ORDER := ["Clear day", "Overcast", "Golden dusk", "Night", "Rainy night", "Morning fog"]

## Graded for a grimy 1920s city: the sprites keep their colour and punch, and the
## grit comes from contrast and deep shade in the alleys and yards, not from a wash.
const PRESETS := {
	"Clear day": {
		"ambient": Color(1.0, 0.97, 0.92), "sky": Color(0.06, 0.07, 0.07),
		"lights": 0.0, "lamps": 0.0, "shadow_len": 0.9, "shadow_alpha": 0.42,
		"clouds": 0.50, "cloud_dark": 0.32, "fog": 0.0, "fog_color": Color(0.46, 0.42, 0.36),
		"rain": 0.0, "storm": 0.0, "vignette": 0.34,
		"saturation": 0.94, "grade": Color(1.0, 0.98, 0.94), "contrast": 1.14,
	},
	"Overcast": {
		"ambient": Color(0.80, 0.82, 0.85), "sky": Color(0.06, 0.07, 0.08),
		"lights": 0.15, "lamps": 0.0, "shadow_len": 0.5, "shadow_alpha": 0.10,
		"clouds": 0.85, "cloud_dark": 0.26, "fog": 0.06, "fog_color": Color(0.42, 0.43, 0.44),
		"rain": 0.0, "storm": 0.0, "vignette": 0.42,
		"saturation": 0.82, "grade": Color(0.98, 0.99, 1.0), "contrast": 1.12,
	},
	"Golden dusk": {
		"ambient": Color(1.0, 0.84, 0.68), "sky": Color(0.09, 0.06, 0.06),
		"lights": 0.65, "lamps": 0.55, "shadow_len": 2.2, "shadow_alpha": 0.38,
		"clouds": 0.35, "cloud_dark": 0.30, "fog": 0.04, "fog_color": Color(0.62, 0.38, 0.24),
		"rain": 0.0, "storm": 0.0, "vignette": 0.50,
		"saturation": 0.92, "grade": Color(1.0, 0.97, 0.92), "contrast": 1.16,
	},
	"Night": {
		"ambient": Color(0.26, 0.30, 0.48), "sky": Color(0.02, 0.02, 0.04),
		"lights": 1.0, "lamps": 1.0, "shadow_len": 0.6, "shadow_alpha": 0.0,
		"clouds": 0.35, "cloud_dark": 0.28, "fog": 0.04, "fog_color": Color(0.08, 0.09, 0.14),
		"rain": 0.0, "storm": 0.0, "vignette": 0.70,
		"saturation": 0.85, "grade": Color(1.0, 1.0, 1.0), "contrast": 1.12,
	},
	"Rainy night": {
		"ambient": Color(0.24, 0.27, 0.38), "sky": Color(0.02, 0.03, 0.04),
		"lights": 0.9, "lamps": 1.0, "shadow_len": 0.6, "shadow_alpha": 0.0,
		"clouds": 0.70, "cloud_dark": 0.32, "fog": 0.20, "fog_color": Color(0.11, 0.13, 0.18),
		"rain": 1.0, "storm": 1.0, "vignette": 0.70,
		"saturation": 0.80, "grade": Color(1.0, 1.0, 1.0), "contrast": 1.12,
	},
	"Morning fog": {
		"ambient": Color(0.86, 0.87, 0.88), "sky": Color(0.36, 0.37, 0.38),
		"lights": 0.2, "lamps": 0.25, "shadow_len": 0.5, "shadow_alpha": 0.10,
		"clouds": 0.0, "cloud_dark": 0.2, "fog": 0.40, "fog_color": Color(0.58, 0.58, 0.56),
		"rain": 0.0, "storm": 0.0, "vignette": 0.40,
		"saturation": 0.75, "grade": Color(1.0, 0.99, 0.97), "contrast": 1.06,
	},
}


static func get_preset(mood_name: String) -> Dictionary:
	return PRESETS.get(mood_name, PRESETS["Clear day"]).duplicate()


static func next_name(mood_name: String) -> String:
	var i := ORDER.find(mood_name)
	return ORDER[(i + 1) % ORDER.size()]


## Ease every number (and colour) of a towards b by t in 0..1.
static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in b:
		var av = a.get(k, b[k])
		out[k] = lerp(av, b[k], t)
	return out


## The light round the clock, for time running on its own: [hour, preset], eased
## between.
const ROUND_THE_CLOCK := [[0.0, "Night"], [5.0, "Night"], [7.5, "Clear day"], [16.5, "Clear day"], [18.5, "Golden dusk"], [20.5, "Night"], [24.0, "Night"]]


static func at_hour(hour: float) -> Dictionary:
	var h := fposmod(hour, 24.0)
	for i in range(1, ROUND_THE_CLOCK.size()):
		var to: Array = ROUND_THE_CLOCK[i]
		if h <= to[0]:
			var from: Array = ROUND_THE_CLOCK[i - 1]
			return blend(PRESETS[from[1]], PRESETS[to[1]], smoothstep(from[0], to[0], h))
	return get_preset("Night")


## 0 by day to 1 at night.
static func darkness(hour: float) -> float:
	var h := fposmod(hour, 24.0)
	return 1.0 - smoothstep(5.0, 7.0, h) + smoothstep(18.0, 20.5, h)
