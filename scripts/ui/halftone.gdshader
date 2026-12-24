shader_type canvas_item;
// A photograph as a 1920s press prints it: grey, stretched to full contrast,
// broken into a slanted screen of ink dots on the paper it lies on.

uniform vec2 rect_size = vec2(500.0, 300.0);
uniform float black = 0.0;              // brightness that prints solid...
uniform float white = 1.0;              // ...and that leaves bare paper
uniform float dot_px = 3.4;             // screen pitch
uniform vec3 ink = vec3(0.13, 0.11, 0.09);
uniform vec3 paper = vec3(0.89, 0.84, 0.72);

void fragment() {
	float grey = dot(texture(TEXTURE, UV).rgb, vec3(0.3, 0.59, 0.11));
	grey = clamp((grey - black) / max(white - black, 0.01), 0.0, 1.0);
	grey = pow(grey, 0.85);
	vec2 p = UV * rect_size;
	p = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p * 6.2832 / dot_px;
	float screen = 0.5 + 0.25 * (cos(p.x) + cos(p.y));
	float dots = smoothstep(-0.22, 0.22, grey - screen);
	// The dots carry half the tone, so faces stay readable at this size.
	float tone = mix(grey, dots, 0.42);
	COLOR = vec4(mix(ink, paper, 0.06 + 0.94 * tone), 1.0);
}
