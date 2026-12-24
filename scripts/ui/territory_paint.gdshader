shader_type canvas_item;
// Painted territory. Each gang's hold on the city is a smooth influence field
// (built by territory_paint.gd: a soft blob round every business or home it
// extorts, owns or runs a racket from, one RGBA channel per gang). Where a
// field rises past THRESHOLD the ground is that gang's: the contour gives
// rounded borders that wrap the buildings, merge across narrow streets and
// fill a block in as more of it falls. Two gangs close in strength = hatched
// contested ground; holdouts (resisting) = a brown patch of their own that bites out of the
// turf round them.
//
// mode 0: the fill, drawn on the ground under the buildings.
// mode 1: just the border lines, drawn over the buildings so they never hide.

uniform sampler2D field_new : filter_linear, repeat_disable;
uniform sampler2D field_old : filter_linear, repeat_disable;
uniform sampler2D unrest : filter_linear, repeat_disable;
uniform sampler2D planned : filter_linear, repeat_disable, hint_default_black;   // what the week's orders would add to yours
uniform float plan_on = 0.0;
uniform vec2 tex_size = vec2(128.0);
uniform float blend = 1.0;      // 0 = last territory, 1 = this one (eases after a change)
uniform float flash = 0.0;      // fades 1 -> 0 after a change: freshly taken ground glows
uniform float mode = 0.0;
uniform vec4 col0 : source_color = vec4(0.25, 0.75, 1.0, 1.0);
uniform vec4 col1 : source_color = vec4(1.0, 0.25, 0.3, 1.0);
uniform vec4 col2 : source_color = vec4(0.3, 1.0, 0.45, 1.0);
uniform vec4 col3 : source_color = vec4(0.9, 0.35, 1.0, 1.0);
uniform float fill_alpha = 1.0; // dims the fill (e.g. by mood)

const float THRESHOLD = 0.5;
const float BITE = 6.0;
const vec3 UNREST = vec3(0.62, 0.40, 0.20);   // holdouts: a brown turf of their own

varying vec2 wpos;

void vertex() {
	wpos = VERTEX;   // world position: hatching stays put on the ground as the camera moves
}

vec3 gang_col(int i) {
	if (i == 0) return col0.rgb;
	if (i == 1) return col1.rgb;
	if (i == 2) return col2.rgb;
	return col3.rgb;
}

// Cubic B-spline weights; four bilinear taps give a smooth bicubic sample, so
// the contour curves instead of showing the field's texels.
vec4 cubic(float v) {
	vec4 n = vec4(1.0, 2.0, 3.0, 4.0) - v;
	vec4 s = n * n * n;
	float x = s.x;
	float y = s.y - 4.0 * s.x;
	float z = s.z - 4.0 * s.y + 6.0 * s.x;
	float w = 6.0 - x - y - z;
	return vec4(x, y, z, w) * (1.0 / 6.0);
}

vec4 smooth_sample(sampler2D tex, vec2 uv) {
	vec2 inv = 1.0 / tex_size;
	uv = uv * tex_size - 0.5;
	vec2 f = fract(uv);
	uv -= f;
	vec4 xc = cubic(f.x);
	vec4 yc = cubic(f.y);
	vec4 c = uv.xxyy + vec2(-0.5, 1.5).xyxy;
	vec4 s = vec4(xc.xz + xc.yw, yc.xz + yc.yw);
	vec4 off = (c + vec4(xc.yw, yc.yw) / s) * inv.xxyy;
	vec4 s0 = texture(tex, off.xz);
	vec4 s1 = texture(tex, off.yz);
	vec4 s2 = texture(tex, off.xw);
	vec4 s3 = texture(tex, off.yw);
	float sx = s.x / (s.x + s.y);
	float sy = s.z / (s.z + s.w);
	return mix(mix(s3, s2, sx), mix(s1, s0, sx), sy);
}

void fragment() {
	vec4 fn = smooth_sample(field_new, UV);
	// Settled (the usual case): skip the old field, a third fewer samples.
	vec4 fo = (blend < 1.0 || flash > 0.0) ? smooth_sample(field_old, UV) : fn;
	vec4 f = mix(fo, fn, blend);
	// Holdouts: a field of their own, carved out of every gang's turf so the
	// gang's border runs round the outside of the brown patch.
	float r = smooth_sample(unrest, UV).r;
	float yours = f.r;
	vec4 bite = vec4(max(r - 0.2, 0.0) * BITE);
	f = max(f - bite, vec4(0.0));
	fn = max(fn - bite, vec4(0.0));
	fo = max(fo - bite, vec4(0.0));

	// Strongest and second-strongest gang here.
	int i1 = 0;
	float m1 = f[0];
	for (int i = 1; i < 4; i++) {
		if (f[i] > m1) { m1 = f[i]; i1 = i; }
	}
	int i2 = i1 == 0 ? 1 : 0;
	float m2 = f[i2];
	for (int i = 0; i < 4; i++) {
		if (i != i1 && f[i] > m2) { m2 = f[i]; i2 = i; }
	}
	vec3 c1 = gang_col(i1);
	vec3 c2 = gang_col(i2);

	// Distance to the outer border in pixels (field slope from fwidth), so
	// lines keep their width at every zoom.
	float slope = max(fwidth(m1), 1e-5);
	float d_out = (m1 - THRESHOLD) / slope;          // > 0 inside
	float inside = clamp(d_out + 0.5, 0.0, 1.0);
	// Where two gangs meet, the seam between them.
	float diff = m1 - m2;
	float d_seam = diff / max(fwidth(diff), 1e-5);
	bool rival = m2 > THRESHOLD;
	float d_edge = rival ? min(d_out, d_seam) : d_out;

	float line = 1.0 - smoothstep(1.0, 2.2, abs(d_edge - 1.6));   // crisp ~3 px line just inside
	float glow = exp(-max(d_edge, 0.0) / 9.0);                    // soft inner glow off the edge
	float depth = smoothstep(THRESHOLD, THRESHOLD + 1.6, m1);     // deep turf reads richer

	// Contested: a second gang nearly as strong. Diagonal stripes of both colours.
	float contest = rival ? 1.0 : smoothstep(0.25, 0.7, m2 / max(m1, 1e-4)) * smoothstep(0.15, 0.35, m2);
	contest *= inside;
	float stripe_u = (wpos.x + 2.0 * wpos.y) / 26.0;
	float stripe = smoothstep(0.42, 0.58, abs(fract(stripe_u) - 0.5) * 2.0);

	// Fresh ground: what this gang gained since the last change glows briefly.
	float gained = clamp((fn[i1] - fo[i1]) * 1.5, 0.0, 1.0) * flash;

	float r_slope = max(fwidth(r), 1e-5);
	float d_r = (r - THRESHOLD) / r_slope;
	float in_r = clamp(d_r + 0.5, 0.0, 1.0);
	float pulse = 0.5 + 0.5 * sin(TIME * 3.0);
	float r_line = 1.0 - smoothstep(1.0, 2.2, abs(d_r - 1.6));
	float r_glow = exp(-max(d_r, 0.0) / 9.0);

	vec4 outc = vec4(0.0);
	if (mode < 0.5) {
		float a = (0.20 + 0.12 * depth + 0.30 * glow) * fill_alpha;
		vec3 c = c1;
		if (contest > 0.0) {
			c = mix(c1, c2, stripe * contest);
			a += 0.16 * contest * stripe;
		}
		c = mix(c, vec3(1.0), gained * 0.45);
		a += 0.35 * gained;
		outc = vec4(c, a * inside);
		outc = mix(outc, vec4(c1 * 1.25, 0.9), line * inside);
		// Holdout patch on top.
		// Holdout: its own brown turf, cut out of everyone's (the field has
		// a bite taken round it), with a slow pulse so it nags.
		float ra = (0.24 + 0.30 * r_glow + 0.08 * pulse) * fill_alpha;
		outc = mix(outc, vec4(UNREST, ra), in_r);
		outc = mix(outc, vec4(UNREST * 1.3, 0.95), r_line * in_r);
	} else {
		// Over the buildings: a thin, slightly faded copy of the border.
		float thin = 1.0 - smoothstep(0.6, 1.4, abs(d_edge - 1.2));
		outc = vec4(c1 * 1.3 + 0.1, 0.55 * thin * inside);
		outc.a = max(outc.a, 0.5 * gained * thin);
		float r_thin = 1.0 - smoothstep(0.6, 1.4, abs(d_r - 1.2));
		outc = mix(outc, vec4(UNREST * 1.4 + 0.08, 0.7), r_thin * in_r);
	}
	// Provisional: ground you'd gain if every order came off. Hatched in your
	// colour inside a dashed border, until the week is played.
	if (plan_on > 0.5) {
		float p = smooth_sample(planned, UV).r;
		float would = yours + p;
		float d_w = (would - THRESHOLD) / max(fwidth(would), 1e-5);
		float held = i1 == 0 ? inside : 0.0;
		float gain = clamp(d_w + 0.5, 0.0, 1.0) * (1.0 - held) * smoothstep(0.02, 0.08, p);
		float hatch = smoothstep(0.35, 0.55, abs(fract((wpos.x - 2.0 * wpos.y) / 22.0) - 0.5) * 2.0);
		float dash = step(0.4, fract((wpos.x + 0.7 * wpos.y) / 20.0));
		float rim = (1.0 - smoothstep(1.0, 2.2, abs(d_w - 1.6))) * dash;
		vec3 pc = mix(col0.rgb, vec3(1.0), 0.25);
		if (mode < 0.5) {
			outc = mix(outc, vec4(pc, 0.16 + 0.42 * hatch), gain);
			outc = mix(outc, vec4(pc, 0.95), rim * gain);
		} else {
			outc = mix(outc, vec4(pc, 0.6), rim * gain);
		}
	}
	COLOR = outc;
}
