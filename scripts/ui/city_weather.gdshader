shader_type canvas_item;
// Weather laid over the isometric city: drifting cloud shadows that move with
// the map, haze/fog, rain, lightning and a vignette. Ground grading and window
// lights are drawn by IsoCityView itself; this only adds what floats above.

uniform vec2 origin = vec2(0.0);    // screen position of this rectangle's top left
uniform vec2 view_size = vec2(1280.0, 720.0);
uniform vec2 pan = vec2(0.0);       // screen position of the world origin
uniform float zoom = 1.0;
uniform float clouds = 0.0;
uniform float cloud_dark = 0.3;
uniform vec2 wind = vec2(38.0, 14.0);   // world px per second
uniform float fog = 0.0;
uniform vec4 fog_color : source_color = vec4(0.8, 0.82, 0.86, 1.0);
uniform float rain = 0.0;
uniform float storm = 0.0;
uniform float vignette = 0.0;
// When the city lies on a planner page (> 0): its size in lots. Clouds, fog
// and rain then stay over the city and leave the paper round it clean.
uniform float city_span = 0.0;

// Sin-free hash (stable on every GPU; the sin() kind goes blocky on some).
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Cloud and fog noise comes from a small tileable texture (assets/art/fx/cloud-noise.png,
// made by tools/make_ground.py): a few texture reads per pixel instead of dozens of
// hash calls, so the weather costs almost nothing even on modest graphics cards.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

// Three channels at three scales, each layer rotated so the tiles never line up.
float fbm(vec2 p) {
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float v = texture(noise_tex, p * 0.25).r * 0.6;
	p = rot * p * 2.03 + vec2(0.37, 0.11);
	v += texture(noise_tex, p * 0.25).g * 0.28;
	p = rot * p * 2.01 + vec2(0.71, 0.53);
	v += texture(noise_tex, p * 0.25).b * 0.12;
	return v;
}

// Porter-Duff "over": paint top onto bottom (both straight alpha).
vec4 over(vec4 top, vec4 bottom) {
	float a = top.a + bottom.a * (1.0 - top.a);
	if (a <= 0.0001) return vec4(0.0);
	vec3 c = (top.rgb * top.a + bottom.rgb * bottom.a * (1.0 - top.a)) / a;
	return vec4(c, a);
}

float rain_layer(vec2 s, float scale, float speed, float t) {
	vec2 q = vec2(s.x + s.y * 0.22, s.y) / scale;
	float col = floor(q.x / 5.0);
	float y = q.y - t * speed - hash(vec2(col, 3.1)) * 600.0;
	float seg = floor(y / 34.0);
	float on = step(0.86, hash(vec2(col, seg)));
	float fy = fract(y / 34.0);
	float fx = abs(fract(q.x / 5.0) - 0.5);
	return on * step(fy, 0.4) * (fy / 0.4) * (1.0 - smoothstep(0.06, 0.14, fx));
}

void fragment() {
	vec2 s = origin + UV * view_size;
	vec2 w = (s - pan) / zoom;              // world pixels
	vec2 g = vec2(w.x, w.y * 2.0);          // flattened to the ground plane, so clouds are round on the ground
	vec4 col = vec4(0.0);
	float inside = 1.0;
	if (city_span > 0.0) {
		float a = w.y / 32.0;           // u + v (lot diamonds are 128 x 64 px)
		float b = w.x / 64.0;           // u - v
		vec2 uv = vec2(a + b, a - b) * 0.5;
		vec2 edge = min(uv, vec2(city_span) - uv);
		inside = smoothstep(-0.2, 0.6, min(edge.x, edge.y));
	}

	if (clouds > 0.0) {
		vec2 q = (g - wind * TIME) / 1300.0;
		vec2 warp = texture(noise_tex, q * 0.12 + vec2(0.31, 0.17)).rg - 0.5;
		q += 0.9 * warp;   // domain warp: billowy, not blocky
		float n = fbm(q);
		float th = mix(0.72, 0.36, clamp(clouds, 0.0, 1.0));
		float c = smoothstep(th - 0.08, th + 0.22, n) * cloud_dark;
		col = over(vec4(0.02, 0.03, 0.07, c * inside), col);
	}
	if (fog > 0.0) {
		float drift = fbm(g / 1600.0 + vec2(TIME * 0.015, TIME * 0.006));
		float f = clamp(fog * (0.55 + 0.6 * drift), 0.0, 0.92) * inside;
		col = over(vec4(fog_color.rgb, f), col);
	}
	if (rain > 0.0) {
		float r = rain_layer(s, 1.0, 900.0, TIME) * 0.32 + rain_layer(s + 37.0, 1.7, 650.0, TIME) * 0.22;
		col = over(vec4(0.72, 0.78, 0.9, r * rain * inside), col);
	}
	if (storm > 0.0) {
		float beat = floor(TIME * 6.0);
		float flash = step(0.993, hash(vec2(beat, 7.0))) + 0.5 * step(0.993, hash(vec2(beat - 1.0, 7.0)));
		col = over(vec4(0.85, 0.9, 1.0, clamp(flash, 0.0, 1.0) * 0.35 * storm), col);
	}
	if (vignette > 0.0) {
		float d = length((UV - 0.5) * vec2(1.0, view_size.y / view_size.x) * 1.6);
		col = over(vec4(0.0, 0.0, 0.02, vignette * smoothstep(0.35, 1.05, d)), col);
	}
	COLOR = col;
}
