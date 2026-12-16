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

const ORDER := ["Clear day", "Overcast", "Golden dusk", "Night", "Rainy night", "Morning fog"]

const PRESETS := {
	"Clear day": {
		"ambient": Color(1.0, 0.99, 0.96), "sky": Color(0.10, 0.13, 0.13),
		"lights": 0.0, "lamps": 0.0, "shadow_len": 0.9, "shadow_alpha": 0.30,
		"clouds": 0.40, "cloud_dark": 0.30, "fog": 0.0, "fog_color": Color(0.8, 0.82, 0.86),
		"rain": 0.0, "storm": 0.0, "vignette": 0.22,
	},
	"Overcast": {
		"ambient": Color(0.80, 0.82, 0.86), "sky": Color(0.09, 0.10, 0.11),
		"lights": 0.15, "lamps": 0.0, "shadow_len": 0.5, "shadow_alpha": 0.10,
		"clouds": 0.85, "cloud_dark": 0.22, "fog": 0.08, "fog_color": Color(0.70, 0.72, 0.76),
		"rain": 0.0, "storm": 0.0, "vignette": 0.35,
	},
	"Golden dusk": {
		"ambient": Color(1.0, 0.86, 0.72), "sky": Color(0.12, 0.08, 0.09),
		"lights": 0.65, "lamps": 0.55, "shadow_len": 2.2, "shadow_alpha": 0.34,
		"clouds": 0.30, "cloud_dark": 0.28, "fog": 0.06, "fog_color": Color(0.95, 0.62, 0.45),
		"rain": 0.0, "storm": 0.0, "vignette": 0.45,
	},
	"Night": {
		"ambient": Color(0.30, 0.34, 0.55), "sky": Color(0.03, 0.04, 0.07),
		"lights": 1.0, "lamps": 1.0, "shadow_len": 0.6, "shadow_alpha": 0.0,
		"clouds": 0.30, "cloud_dark": 0.25, "fog": 0.0, "fog_color": Color(0.10, 0.12, 0.20),
		"rain": 0.0, "storm": 0.0, "vignette": 0.60,
	},
	"Rainy night": {
		"ambient": Color(0.26, 0.30, 0.42), "sky": Color(0.03, 0.04, 0.06),
		"lights": 0.9, "lamps": 1.0, "shadow_len": 0.6, "shadow_alpha": 0.0,
		"clouds": 0.65, "cloud_dark": 0.30, "fog": 0.18, "fog_color": Color(0.14, 0.17, 0.24),
		"rain": 1.0, "storm": 1.0, "vignette": 0.60,
	},
	"Morning fog": {
		"ambient": Color(0.90, 0.92, 0.96), "sky": Color(0.55, 0.58, 0.62),
		"lights": 0.2, "lamps": 0.25, "shadow_len": 0.5, "shadow_alpha": 0.10,
		"clouds": 0.0, "cloud_dark": 0.2, "fog": 0.38, "fog_color": Color(0.80, 0.82, 0.86),
		"rain": 0.0, "storm": 0.0, "vignette": 0.30,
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
