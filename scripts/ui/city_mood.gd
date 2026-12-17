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

const ORDER := ["Clear day", "Overcast", "Golden dusk", "Night", "Rainy night", "Morning fog"]

## Graded for a grimy 1920s industrial city: coal smoke, soot-stained brick,
## smog that browns the daylight. Nothing should look like a postcard.
const PRESETS := {
	"Clear day": {
		"ambient": Color(0.90, 0.87, 0.80), "sky": Color(0.06, 0.07, 0.07),
		"lights": 0.0, "lamps": 0.0, "shadow_len": 0.9, "shadow_alpha": 0.34,
		"clouds": 0.50, "cloud_dark": 0.32, "fog": 0.08, "fog_color": Color(0.46, 0.42, 0.36),
		"rain": 0.0, "storm": 0.0, "vignette": 0.40,
		"saturation": 0.70, "grade": Color(1.0, 0.96, 0.88),
	},
	"Overcast": {
		"ambient": Color(0.68, 0.70, 0.72), "sky": Color(0.06, 0.07, 0.08),
		"lights": 0.15, "lamps": 0.0, "shadow_len": 0.5, "shadow_alpha": 0.10,
		"clouds": 0.85, "cloud_dark": 0.26, "fog": 0.14, "fog_color": Color(0.42, 0.43, 0.44),
		"rain": 0.0, "storm": 0.0, "vignette": 0.48,
		"saturation": 0.58, "grade": Color(0.96, 0.97, 0.96),
	},
	"Golden dusk": {
		"ambient": Color(0.92, 0.74, 0.58), "sky": Color(0.09, 0.06, 0.06),
		"lights": 0.65, "lamps": 0.55, "shadow_len": 2.2, "shadow_alpha": 0.38,
		"clouds": 0.35, "cloud_dark": 0.30, "fog": 0.10, "fog_color": Color(0.62, 0.38, 0.24),
		"rain": 0.0, "storm": 0.0, "vignette": 0.55,
		"saturation": 0.78, "grade": Color(1.0, 0.94, 0.84),
	},
	"Night": {
		"ambient": Color(0.22, 0.25, 0.40), "sky": Color(0.02, 0.02, 0.04),
		"lights": 1.0, "lamps": 1.0, "shadow_len": 0.6, "shadow_alpha": 0.0,
		"clouds": 0.35, "cloud_dark": 0.28, "fog": 0.04, "fog_color": Color(0.08, 0.09, 0.14),
		"rain": 0.0, "storm": 0.0, "vignette": 0.70,
		"saturation": 0.70, "grade": Color(0.96, 0.97, 1.0),
	},
	"Rainy night": {
		"ambient": Color(0.20, 0.23, 0.32), "sky": Color(0.02, 0.03, 0.04),
		"lights": 0.9, "lamps": 1.0, "shadow_len": 0.6, "shadow_alpha": 0.0,
		"clouds": 0.70, "cloud_dark": 0.32, "fog": 0.20, "fog_color": Color(0.11, 0.13, 0.18),
		"rain": 1.0, "storm": 1.0, "vignette": 0.70,
		"saturation": 0.60, "grade": Color(0.94, 0.97, 1.0),
	},
	"Morning fog": {
		"ambient": Color(0.78, 0.79, 0.80), "sky": Color(0.36, 0.37, 0.38),
		"lights": 0.2, "lamps": 0.25, "shadow_len": 0.5, "shadow_alpha": 0.10,
		"clouds": 0.0, "cloud_dark": 0.2, "fog": 0.40, "fog_color": Color(0.58, 0.58, 0.56),
		"rain": 0.0, "storm": 0.0, "vignette": 0.40,
		"saturation": 0.55, "grade": Color(0.98, 0.97, 0.94),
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
