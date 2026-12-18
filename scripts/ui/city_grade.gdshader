shader_type canvas_item;
// The mood's colour grade for the ground and the traffic layers (the buildings
// get the same grade in city_band.gdshader): drains some colour and tints what
// is left, so a grimy day reads as soot and smog rather than a postcard.

uniform float saturation = 1.0;
uniform vec3 grade = vec3(1.0);

void fragment() {
	vec4 c = COLOR;   // already the texture times the vertex colour
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(vec3(l), c.rgb, saturation) * grade;
	COLOR = c;
}
