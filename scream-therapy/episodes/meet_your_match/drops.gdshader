shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Drops on the inside of nothing: each one shows a little of the lights across the road, upside down.
uniform float lit = 0.0; uniform vec3 home = vec3(0.0);
varying vec3 at;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - home; }
void fragment() {
	float a = 0.0; vec2 p = at.xy * 46.0;
	for (int i = 0; i < 2; i++) { vec2 g = p * (1.0 + 0.7 * float(i)), c = floor(g), f = fract(g) - 0.5 - 0.5 * (vec2(h(c + 1.0), h(c + 2.0)) - 0.5); float s = 0.10 + 0.20 * h(c + 4.0), r = length(f) / s; a += step(0.60, h(c + 9.0)) * (smoothstep(1.0, 0.8, r) * 0.10 + smoothstep(0.35, 0.0, length(f / s + vec2(-0.2, 0.45))) * 0.9); }
	float k = floor(at.x * 13.0), l = h(vec2(k, 3.0)); float x = at.x * 13.0 - k - 0.5 + 0.05 * sin(at.y * 13.0 + l * 40.0) + 0.02 * sin(at.y * 47.0); float y = fract(at.y * 0.45 + TIME * (0.05 + 0.10 * l) + l * 9.0); a += step(0.45, l) * smoothstep(0.055, 0.0, abs(x)) * (smoothstep(0.55, 0.0, y) * 0.07 + smoothstep(0.03, 0.0, abs(y - 0.02)) * 0.8);
	vec3 d = normalize(at - (CAMERA_POSITION_WORLD - home)), e = normalize(vec3(3.35, 3.6, -6.15) - at), f = normalize(vec3(-0.55, 1.4, -7.3) - at);
	ALBEDO = a * (vec3(1.0, 0.78, 0.50) * (0.03 + 0.30 * pow(max(dot(d, e), 0.0), 14.0)) + vec3(1.0, 0.66, 0.34) * lit * 0.22 * pow(max(dot(d, f), 0.0), 9.0) + vec3(0.010, 0.012, 0.018));
}
