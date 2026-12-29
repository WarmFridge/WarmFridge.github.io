shader_type spatial;
render_mode unshaded, cull_disabled;
// The ninth window: a fine afternoon over a field. Until you look at it for a while.
#include "res://episodes/it_never_rains/weather.gdshaderinc"
#include "res://episodes/it_never_rains/beast.gdshaderinc"
uniform float room_up = 1.0;
uniform mat4 to_window;                 // world to window: x along the sill, y up from the sill, z out through the glass
uniform float awake = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float tree(vec2 p, float w) {
	float t = smoothstep(0.02, -0.02, abs(p.x + 0.05 * sin(p.y * 2.0)) - 0.13 * (1.3 - 0.4 * p.y)) * step(p.y, 1.5); p.x -= w * p.y * p.y * 0.035;
	float n = textureLod(cloud, p * 0.21 + 0.3, 0.0).r * 0.6 + textureLod(cloud, p * 0.9, 0.0).r * 0.4, r = length((p - vec2(0.1, 2.5)) / vec2(1.75, 1.35)); return max(t, smoothstep(0.95, 0.85, r + (n - 0.5) * 1.5));
}
// Water on the glass: drops of all sizes that hang where they landed, and streaks that find their own way down. No two in a row.
float hs(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float hanging(vec2 g, float n, float some) { vec2 u = g * n, i = floor(u), f = fract(u) - 0.5; float h = hs(i), r = 0.10 + 0.22 * hs(i + 7.0) * hs(i + 3.0); vec2 at = (vec2(hs(i + 1.7), hs(i + 5.3)) - 0.5) * (0.9 - 2.0 * r); return step(1.0 - some, h) * smoothstep(r, r * 0.45, length((f - at) * vec2(1.0, 0.8))); }
float running(vec2 g, float n) { g.x += 0.006 * sin(g.y * 23.0 + g.x * 40.0) + 0.003 * sin(g.y * 71.0); float i = floor(g.x * n), f = fract(g.x * n) - 0.5, h = hs(vec2(i, 2.0)), y = fract(g.y * (0.6 + 0.5 * h) + h * 9.0 + TIME * (0.05 + 0.22 * h * h)), wide = 0.10 + 0.14 * hs(vec2(i, 9.0)); return step(0.45, hs(vec2(i, 5.0))) * smoothstep(wide, wide * 0.3, abs(f - 0.3 * (hs(vec2(i, 7.0)) - 0.5))) * smoothstep(0.0, 0.015, y) * smoothstep(0.55, 0.05, y); }
void fragment() {
	vec3 eye = (to_window * vec4(CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, 1.0)).xyz, q = (to_window * vec4(wp, 1.0)).xyz, d = normalize(q - eye), c; float gust = sin(TIME * 1.7) + 0.5 * sin(TIME * 3.9), dim_ = mix(0.62, 1.0, smoothstep(0.3, 1.2, gloom));
	if (d.y > 0.0) { c = sky(d); c += strike(d) * step(0.9, gloom) + bolt.y * vec3(0.5, 0.58, 0.75) * 0.10; }
	else {
		float t = (-1.7 - q.y) / min(d.y, -1e-4); vec3 p = q + d * t; float n = texture(cloud, p.xz * 0.045 + vec2(0.0, 0.02 * gust * gloom)).r, m = texture(cloud, p.xz * vec2(0.9, 0.22) + vec2(0.03 * gust * gloom, 0.0)).r;
		c = mix(vec3(0.115, 0.165, 0.030), vec3(0.330, 0.290, 0.085), n * 0.7 + m * 0.5) * (0.55 + 0.8 * m); float lane = smoothstep(0.30, 0.18, abs(abs(p.x - 0.35 - 0.6 * sin(p.z * 0.11)) - 0.72)); c = mix(c, vec3(0.30, 0.225, 0.135) * (0.7 + 0.5 * m), lane * 0.85);
		c = mix(c * daylight(vec3(0.0, 1.0, 0.0), 1.0), sky(vec3(d.x, 0.03, d.z)), 1.0 - exp(-t * 0.012 * (1.0 + gloom)));
	}
	vec3 dark = vec3(0.085, 0.125, 0.045) * daylight(normalize(vec3(-0.3, 0.6, -0.5)), 0.8);
	{ float t = (34.0 - q.z) / max(d.z, 0.02); vec2 p = (q + d * t).xy; float hill = -1.55 + 1.3 * texture(cloud, vec2(p.x * 0.011, 0.3)).r + 0.5 * texture(cloud, vec2(p.x * 0.06, 0.7)).r; c = mix(c, mix(dark * 0.8, sky(vec3(d.x, 0.03, d.z)), 0.45), smoothstep(0.06, -0.06, p.y - hill) * step(-1.75, p.y)); }
	{ float t = (13.0 - q.z) / max(d.z, 0.02); vec2 p = (q + d * t).xy - vec2(-1.9, -1.72); float a = tree(p, gust * gloom); c = mix(c, dark * (0.5 + 0.9 * texture(cloud, p * 0.5).r) + bolt.y * vec3(0.05), a); }
	{ float t = (5.2 - q.z) / max(d.z, 0.02); vec2 p = (q + d * t).xy - vec2(0.0, -1.72); float post = abs(fract(p.x / 1.7 + 0.31) - 0.5) * 1.7, a = smoothstep(0.045, 0.035, post) * step(p.y, 1.02 + 0.06 * sin(floor(p.x / 1.7 + 0.31) * 5.0)); a = max(a, step(p.y, 1.1) * max(smoothstep(0.010, 0.004, abs(p.y - 0.42 - 0.03 * post)), smoothstep(0.010, 0.004, abs(p.y - 0.82 - 0.04 * post)))); c = mix(c, vec3(0.20, 0.17, 0.13) * daylight(normalize(vec3(-0.3, 0.3, -0.8)), 0.8), a * step(0.0, p.y)); }
	// rain, when it comes: in the air, and down the glass
	float wet = smoothstep(1.05, 1.7, gloom); vec2 g = q.xy; float air = 0.0; for (int i = 0; i < 2; i++) { float k = float(i), z = 2.0 + 3.0 * k; vec2 u = (q + d * (z / max(d.z, 0.1))).xy; u.x += u.y * 0.16; air += smoothstep(0.80, 0.95, texture(cloud, vec2(u.x * 2.6 + k * 0.4, u.y * 0.13 + TIME * (1.7 - 0.5 * k))).r) * 0.5; }
	c += wet * air * (vec3(0.045, 0.05, 0.05) + flash * vec3(0.20, 0.24, 0.30)); float run = running(g, 31.0) + running(g + 3.7, 47.0) * 0.7, bead = hanging(g, 90.0, 0.45) * 0.7 + hanging(g + 1.3, 48.0, 0.30); c *= 1.0 + wet * (0.45 * min(bead, 1.0) + 0.34 * min(run, 1.0) - 0.12);
	ALBEDO = c * dim_ * room_up;
}
