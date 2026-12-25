shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
// The rain further off, where you no longer see drops but only sheets of it going past.
#include "air.gdshaderinc"
uniform sampler2D streaks : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0; uniform float slant = 0.5;
varying vec3 v;
void vertex() { v = VERTEX; }
void fragment() {
	vec3 d = normalize(v); float y = v.y / 9.0; float a = atan(d.x, -d.z) / 6.28318; vec2 u = vec2(a * 7.0 + y * slant * 0.45, y * 0.55 + now * 1.15); vec2 w = vec2(a * 4.0 + y * slant * 0.30 + 0.37, y * 0.30 + now * 0.62);
	float n = texture(streaks, u).r * 0.6 + texture(streaks, w).r * 0.6; float band = 0.55 + 0.45 * sin(a * 25.13 + now * 0.9 + 2.0 * sin(now * 0.37)); float gone = smoothstep(-0.93, -0.55, d.y) * smoothstep(0.93, 0.55, d.y); float k = pour * (0.16 + 1.05 * n * n * band) * gone;
	ALBEDO = horizon(d) * 1.25 + vec3(0.55, 0.62, 0.8) * flash; ALPHA = clamp(k * 0.85, 0.0, 0.85);
}
