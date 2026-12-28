shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// The glass in the living room window, once there is rain on it.
#include "weather.gdshaderinc"
uniform float rain = 0.0;
varying vec2 at;
float h1(float a) { return fract(sin(a * 12.9898) * 43758.5453); }
void vertex() { at = VERTEX.xy; }
void fragment() {
	float w = 0.0; for (int i = 0; i < 2; i++) { float k = 34.0 + 23.0 * float(i); vec2 q = vec2(at.x * k + 0.6 * sin(at.y * 7.0 + float(i)), at.y * 3.2); float c = floor(q.x), v = texture(cloud, vec2(c * 0.137 + 0.3 * float(i), q.y * 0.07 + TIME * (0.05 + 0.20 * h1(c)))).r; w += smoothstep(0.60, 0.74, v) * smoothstep(0.5, 0.15, abs(fract(q.x) - 0.5)); }
	float sheet = smoothstep(0.55, 0.8, texture(cloud, at * vec2(1.1, 0.35) + vec2(TIME * 0.35, TIME * 0.9)).r); ALBEDO = sky(vec3(0.0, 0.35, -1.0)) * 1.25 + 0.01; ALPHA = clamp(w * 0.55 + sheet * 0.35 + 0.10, 0.0, 0.8) * rain;
}
