shader_type canvas_item;
// Buildings and props: the mood's light is applied here, on the GPU, so a mood
// fade doesn't have to re-record every building. The vertex colour carries a
// flag in its red channel (see IsoCityView._unlit / _lit_window):
//   r < 2        ordinary sprite: tinted by the vertex colour and the ambient light
//   2 <= r < 4   unlit (selection outlines, fire): vertex colour minus 2, no ambient
//   r >= 4       lit windows: vertex colour minus 4, faded by the mood's lights

uniform vec3 ambient = vec3(1.0);
uniform float lights = 0.0;
uniform float saturation = 1.0;   // the mood's colour grade: below 1 drains colour (grit)
uniform vec3 grade = vec3(1.0);    // and tints what is left (soot, smog)
uniform float contrast = 1.0;      // above 1: deeper darks in doorways and alleys, brighter lit walls

varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	if (vcol.r >= 4.0) {
		COLOR = t * (vcol - vec4(4.0, 0.0, 0.0, 0.0)) * vec4(1.0, 1.0, 1.0, lights);
	} else if (vcol.r >= 2.0) {
		COLOR = t * (vcol - vec4(2.0, 0.0, 0.0, 0.0));
	} else {
		vec4 c = t * vcol;
		float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		c.rgb = mix(vec3(l), c.rgb, saturation) * grade;
		c.rgb = clamp((c.rgb - 0.45) * contrast + 0.45, 0.0, 1.0);
		COLOR = c * vec4(ambient, 1.0);
	}
}
