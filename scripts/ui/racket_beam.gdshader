shader_type canvas_item;
render_mode blend_premul_alpha;
// One racket's beam of light (racket_beams.gd): a quad standing on the lot,
// UV.x across it, UV.y 0 at the foot and 1 at the top. COLOR.rgb is the gang's
// colour (its brightest channel is the beam's strength), COLOR.a how far up the beam the building's roof comes.
// Half additive, half paint, so it shows on a sunny street and still glows at night.

varying flat vec4 beam;
varying flat float strength;

void vertex() {
	strength = max(max(COLOR.r, COLOR.g), max(COLOR.b, 0.001));
	beam = vec4(COLOR.rgb / strength, COLOR.a);
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float up = UV.y;
	x /= mix(0.7, 1.0, up);                                  // opens a little as it climbs
	float edge = max(1.0 - x * x, 0.0);
	float halo = edge * edge;
	float core = exp(-x * x * 22.0);
	float fade = pow(1.0 - up, 1.4);
	fade *= mix(0.35, 1.0, smoothstep(0.0, beam.a, up));     // faint in front of the building, full above its roof
	fade *= smoothstep(0.0, 0.05, up);
	float breath = 0.92 + 0.08 * sin(TIME * 1.6 - up * 5.0);  // light drifting slowly upwards
	float gutter = 0.5 + 0.5 * sin(TIME * 7.0) * sin(TIME * 4.3 + 1.0);   // a weak one gutters like a lamp running dry
	breath *= 1.0 - 0.45 * (1.0 - strength) * gutter;
	float a = (0.50 * halo + 0.62 * core) * fade * breath * strength;
	vec3 c = mix(beam.rgb, vec3(1.0, 0.96, 0.84), core * 0.7);
	COLOR = vec4(c * a, a * 0.6);
}
