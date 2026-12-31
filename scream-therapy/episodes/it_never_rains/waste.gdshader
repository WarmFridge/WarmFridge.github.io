shader_type spatial;
render_mode unshaded, shadows_disabled;
// What is left of the street, seen from the hole where the basement was.
#include "weather.gdshaderinc"
#include "street.gdshaderinc"
uniform float clear = 0.0;               // from high up you see through the haze
uniform float now = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec2 p = wp.xz; float above = smoothstep(7.0, 32.0, wp.y > CAMERA_POSITION_WORLD.y ? 0.0 : CAMERA_POSITION_WORLD.y - wp.y); vec2 w = mix(p, astray(p), above); float n = texture(cloud, p * 0.043).r, m = mix(texture(cloud, p * 0.31).r, texture(cloud, w * 0.13).r, above), k = mix(texture(cloud, p * 1.7).r, texture(cloud, w * 0.41).r, above); vec2 e = vec2(0.02, 0.0); vec2 g = vec2(texture(cloud, p * 0.31 + e).r - m, texture(cloud, p * 0.31 + e.yx).r - m) * 5.0 + vec2(texture(cloud, p * 1.7 + e).r - k, texture(cloud, p * 1.7 + e.yx).r - k) * 1.6; g *= 1.0 - 0.92 * above;
	vec3 normal = normalize(normalize(wn) + vec3(-g.x, 0.0, -g.y)); float pool = smoothstep(0.40, 0.34, m) * smoothstep(0.90, 0.98, normalize(wn).y) * smoothstep(24.0, 12.0, length(p)); vec3 c = mix(vec3(0.115, 0.078, 0.046), vec3(0.205, 0.150, 0.095), k * 0.7 + n * 0.4); c = mix(c, vec3(0.10, 0.12, 0.04), smoothstep(0.62, 0.74, n) * 0.6);
	float bank = smoothstep(0.92, 0.72, normalize(wn).y); c = mix(c, mix(vec3(0.16, 0.085, 0.045), vec3(0.24, 0.17, 0.11), step(0.5, fract(wp.y * 3.1 + m * 0.7))), bank * 0.7); c = mix(c, street(p, k), smoothstep(13.0, 26.0, length(p)));
	vec3 d = normalize(wp - CAMERA_POSITION_WORLD); float far = length(wp - CAMERA_POSITION_WORLD); { vec3 lit = daylight(normal, 1.0); c = c * mix(vec3(dot(lit, vec3(0.333))), lit, 0.45) * 2.3 + c * firelight(p) * 2.6; } vec3 r = reflect(d, normalize(vec3(-g.x * 0.1, 1.0, -g.y * 0.1))); c = mix(c, sky(vec3(r.x, abs(r.y), r.z)) * 0.55, pool * 0.75);
	float gust = smoothstep(0.52, 0.80, texture(cloud, vec2(p.x * 0.02 + now * 0.9, p.y * 0.12)).r); vec3 air = sky(vec3(d.x, 0.03, d.z)); ALBEDO = mix(mix(c, air * 1.3, gust * 0.45 * (1.0 - 0.9 * clear)), air, 1.0 - exp(-far * far * mix(0.0032, 0.000014, clear)));
}
