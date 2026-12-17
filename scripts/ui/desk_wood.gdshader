shader_type canvas_item;
// The desk the planner and ledger sit on: dark stained planks running
// left-right, with grain, rings and a pool of lamp light. No textures.

uniform vec2 rect_size = vec2(1600.0, 900.0);
uniform float plank_h = 150.0;          // px per plank
uniform vec3 dark = vec3(0.16, 0.085, 0.045);
uniform vec3 light = vec3(0.34, 0.19, 0.095);
uniform vec2 lamp = vec2(0.42, 0.38);   // lamp-light centre, 0..1 of the rect

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 px = UV * rect_size;
	float plank = floor(px.y / plank_h);
	float within = fract(px.y / plank_h);
	float seed = hash(vec2(plank, 3.7));
	// Each plank has its own grain offset and a slightly different tone.
	vec2 g = vec2(px.x / 900.0 + seed * 17.0, px.y / 22.0);
	float warp = fbm(g * vec2(1.0, 0.35) + seed * 5.0);
	float grain = sin((px.y / 7.0) + warp * 9.0 + seed * 40.0) * 0.5 + 0.5;
	grain = pow(grain, 3.0);
	float fine = fbm(vec2(px.x / 60.0, px.y / 2.5) + seed);
	float t = clamp(0.35 + 0.35 * warp + 0.25 * grain + 0.15 * (fine - 0.5) + (seed - 0.5) * 0.25, 0.0, 1.0);
	vec3 col = mix(dark, light, t);
	// Seams between planks, and staggered butt joints.
	float seam = smoothstep(0.0, 0.012, within) * smoothstep(1.0, 0.988, within);
	float joint_x = fract((px.x + seed * 1300.0) / 1300.0);
	float joint = smoothstep(0.0, 0.0015, joint_x) * smoothstep(1.0, 0.9985, joint_x);
	col *= mix(0.45, 1.0, seam * joint);
	// Varnish sheen and lamp light falling off towards the corners.
	float d = distance(UV * vec2(rect_size.x / rect_size.y, 1.0), lamp * vec2(rect_size.x / rect_size.y, 1.0));
	col *= mix(1.25, 0.55, smoothstep(0.0, 1.1, d));
	COLOR = vec4(col, 1.0);
}
