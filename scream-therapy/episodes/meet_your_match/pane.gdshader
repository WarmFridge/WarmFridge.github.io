shader_type spatial;
render_mode unshaded, shadows_disabled;
// What there is behind the curtains: a wet pane with a street lamp in it.
uniform float street = 1.0;
varying vec3 at;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 c = floor(at.zy * 60.0), f = fract(at.zy * 60.0) - 0.5; float drop = smoothstep(0.42, 0.10, length(f + 0.4 * (h(c) - 0.5))) * step(0.55, h(c + 3.0)), run = smoothstep(0.004, 0.0, abs(fract(at.z * 7.0) - 0.5 + 0.02 * sin(at.y * 30.0)) / 7.0);
	float l = exp(-length((at.zy - vec2(-1.30, 1.75)) * vec2(1.4, 1.0)) * 2.2); ALBEDO = (vec3(0.016, 0.018, 0.026) + vec3(1.0, 0.62, 0.30) * l * (0.42 + 1.1 * drop + 0.5 * run)) * street;
}
