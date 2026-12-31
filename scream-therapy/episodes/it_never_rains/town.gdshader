shader_type spatial;
render_mode unshaded, shadows_disabled;
// The whole neighbourhood, for the moment you are above it: the ground, and everything small that stands on it.
#include "weather.gdshaderinc"
#include "beast.gdshaderinc"
#include "street.gdshaderinc"
uniform float land = 0.0;                // 1 for the ground
uniform float tall = 340.0;              // the height of the cloud, in metres
varying vec3 wp; varying vec3 wn; varying vec3 lp; varying vec4 own;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; lp = VERTEX; own = vec4(COLOR.rgb, UV.x); }
void fragment() {
	vec3 n = normalize(wn), c = own.rgb, to = wp - CAMERA_POSITION_WORLD, d = normalize(to), shine = vec3(0.0); float far = length(to);
	if (land > 0.5) { float k = mix(texture(cloud, astray(wp.xz) * 0.47).r, 0.5, smoothstep(30.0, 140.0, far) * 0.8); c = street(wp.xz, k); }
	else if (own.a > 1.5) { shine = c * step(0.55, fract(TIME * 1.35 + own.a * 7.3)); c = vec3(0.02); }                       // cars nobody turns the alarm off of
	else if (own.a > 0.5) { vec2 q = abs(n.x) > 0.5 ? lp.zy : lp.xy; vec2 w = abs(fract(vec2(q.x / 2.7 + 0.5, q.y / 2.9)) - vec2(0.5, 0.55)); c = mix(c * (0.90 + 0.10 * step(0.12, fract(q.y * 5.0))), vec3(0.012, 0.015, 0.018), step(w.x, 0.17) * step(w.y, 0.23) * step(abs(n.y), 0.2)); }
	{ vec3 lit = daylight(n, 1.0); c = c * mix(vec3(dot(lit, vec3(0.333))), lit, 0.45) * 2.3 + c * firelight(wp.xz) * 2.6 + shine; }
	vec3 air = sky(vec3(d.x, 0.03, d.z)); c = mix(c, air, 1.0 - exp(-dot(to.xz, to.xz) * 0.000022 - to.y * to.y * 0.0000085));
	if (beast.w > 0.5 && alt > 0.0) {         // where it stands: the same earth, lying round its foot and turning
		vec2 v = wp.xz - CAMERA_POSITION_WORLD.xz - vec2(cos(beast.x), sin(beast.x)) * beast.y * tall; float r = length(v) / (beast.z * tall * 1.18), g = atan(v.y, v.x) * 0.1591549, k = texture(cloud, vec2(g * 2.0 + r * 0.5 - spin * 0.07, r * 0.42)).r * 0.6 + texture(cloud, vec2(g * 5.0 + r * 1.1 - spin * 0.16, r * 1.3)).r * 0.4;
		c = mix(c, dust_of(k) * 0.9, smoothstep(1.9, 0.75, r + (k - 0.5) * 1.5) * 0.93);
	}
	if (beast.w > 0.5 && alt > 0.0 && length(to.xz) > beast.y * tall) { vec4 f = funnel(d, 0.9); c = mix(c, f.rgb, f.a); }                 // the others are further off than any of this
	ALBEDO = c;
}
