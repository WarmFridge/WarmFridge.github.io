shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A sea coming over the side: a sheet of it that is thrown up at the rim, tears, and falls into the boat. UV.x: along the rim, UV.y: from the last of it to the first.
#include "hull.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float age = 9.0;                 // seconds since it came over
uniform float side = 1.0;
uniform float from = 0.45;               // the middle of it, stern to bow
uniform float reach = 0.24;
uniform float hard = 1.0;
uniform float level = -0.2;
uniform float day = 1.0;
varying vec2 q;
varying float thin;
varying float high;                       // over the boards, or over the water that stands on them: there it goes into it
varying vec3 here;
varying float late;                       // seconds in the air: it tears into rags, and the rags into drops
varying float front;
const float LASTS = 0.42;
float rough(float a) { return 0.5 + 0.30 * sin(a * 5.3) + 0.11 * sin(a * 11.7 + 1.0); }
void vertex() {
	float s = UV.x * 2.0 - 1.0; float u = clamp(from + s * reach, 0.03, 0.93); float m = 1.0 - s * s; float k = rough(UV.x * 3.0 + from * 40.0);
	float f = mix(max(age - LASTS, 0.0), age, UV.y); vec3 rim = vec3(side * (hull_wide(u) + 0.05), hull_top(u) - 0.05, 1.75 - 3.7 * u);
	vec3 v = vec3(-side * (1.05 + 0.75 * k), (1.20 + 1.25 * k) * sqrt(m), 0.55 * s + 0.35) * mix(0.75, 1.0, hard); vec3 p = rim + v * f + vec3(0.0, -4.9 * f * f, 0.0); p.x += 0.035 * sin(f * 22.0 + UV.x * 25.0) * f * 3.0;
	float low = max(level, hull_floor(u, min(abs(p.x), hull_wide(u)))) + 0.004; float dv = max(p.y - low, 0.0), dh = max(hull_in(u, p.y) - abs(p.x), 0.0); high = mix(0.2, dv * dh / max(length(vec2(dv, dh)), 0.001), smoothstep(0.08, 0.20, f)); p.y = max(p.y, low - 0.10); here = p; late = f; VERTEX = p; q = vec2(UV.x * reach * 7.4 + 0.25 * sin(f * 9.0 + UV.x * 14.0) * f, (age - f) * 2.4); front = age - f; thin = smoothstep(0.05, 0.75, f) + 0.55 * smoothstep(0.55, 1.0, abs(s)) + 0.5 * smoothstep(LASTS * 0.4, LASTS, age - f);
}
void fragment() {
	vec4 a = texture(sea, q * vec2(1.25, 0.42) + from), b = texture(sea, q * vec2(3.9, 1.30) + 0.37), c = texture(sea, q * vec2(9.0, 3.4) + 0.71); float body = 0.50 * a.b + 0.32 * b.b + 0.18 * c.b;
	float edge = smoothstep(0.0, 0.10, front - 0.05 * a.r) * smoothstep(0.0, 0.16, min(UV.x, 1.0 - UV.x) - 0.10 * a.g + 0.03); float wall = min(high, length(max(abs(here.yz - vec2(0.28, -0.45)) - vec2(0.013, 0.135), vec2(0.0))));      // nor is it cut off straight where it meets the bench
	float drops = smoothstep(0.26, 0.52, late); body = mix(body, 0.30 * a.b + 0.34 * b.b + 0.36 * c.b, drops); float gone = clamp(thin * 0.70 + drops * 0.50 + (1.0 - edge) * 0.75 + smoothstep(0.11, 0.0, wall) * 0.9, 0.0, 1.4); vec3 nv = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); float turned = smoothstep(0.04, 0.34, abs(dot(nv, VIEW)));      // where it folds away from you it thins out instead of ending in an edge
	float hole = smoothstep(gone, gone + mix(0.10, 0.20, drops), body + 0.14);
	float rim = 1.0 - smoothstep(0.06, 0.30, body + 0.14 - gone); float lace = smoothstep(0.09, 0.0, abs(a.a - 0.5 + (b.b - 0.5) * 0.4)); float lit = 0.62 + 0.75 * (b.r - 0.42) + 0.55 * (c.g - 0.45) + 0.30 * (a.g - 0.45);
	float white = clamp(0.10 + 0.60 * lace + 0.75 * rim + 0.45 * thin * c.b * 1.6, 0.0, 1.0); vec3 col = mix(vec3(0.045, 0.235, 0.215) * (0.5 + lit), vec3(0.74, 0.86, 0.87) * lit, white);
	ALBEDO = max(col, vec3(0.0)) * day; ALPHA = clamp(hole * mix(0.42, 0.95, white), 0.0, 1.0) * turned * smoothstep(0.0, 0.05, wall) * smoothstep(0.80, 0.50, late);
}
