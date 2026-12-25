shader_type spatial;
render_mode cull_disabled;
// A rope or a line through sixteen points.
#include "water.gdshaderinc"
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 pts[16];
uniform float radius = 0.006;
uniform float metres = 3.0;
uniform vec3 tint = vec3(1.0);
uniform float wet = 0.0;                 // 1 under water
varying vec3 wp;
vec3 at(float t) {
	float f = clamp(t, 0.0, 0.9999) * 15.0; int i = int(f); f -= float(i); vec3 a = pts[max(i - 1, 0)], b = pts[i], c = pts[min(i + 1, 15)], d = pts[min(i + 2, 15)];
	return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
}
void vertex() {
	vec3 p = at(UV.y), f = normalize(at(min(UV.y + 0.004, 1.0)) - at(max(UV.y - 0.004, 0.0)) + vec3(1e-6)); vec3 x = normalize(cross(f, abs(f.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0))), y = cross(x, f);
	float a = UV.x * 6.28318; vec3 n = x * cos(a) + y * sin(a); wp = p + n * radius; VERTEX = wp; NORMAL = n; TANGENT = -x * sin(a) + y * cos(a); BINORMAL = f; UV.y *= metres / (radius * 14.0);
}
void fragment() {
	float dist = distance(wp, CAMERA_POSITION_WORLD); float see = mix(1.0, clear_to(dist * 1.6), wet); ALBEDO = texture(tex_a, UV).rgb * tint * see; NORMAL_MAP = texture(tex_n, UV).rgb; ROUGHNESS = mix(0.9, 0.6, wet); SPECULAR = 0.3;
	EMISSION = water(normalize(wp - CAMERA_POSITION_WORLD), -CAMERA_POSITION_WORLD.y) * (1.0 - see);
}
