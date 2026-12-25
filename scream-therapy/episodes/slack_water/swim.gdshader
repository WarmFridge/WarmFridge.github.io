shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// A shoal that goes round and round over the edge of the shelf. INSTANCE_CUSTOM: which one, how far out, how high, how big.
#include "water.gdshaderinc"
uniform float now = 0.0;
uniform vec3 middle = vec3(0.0);
varying vec4 far;
varying vec3 n;
varying float depth;
void vertex() {
	vec4 k = INSTANCE_CUSTOM; float t = now * (0.20 + 0.03 * k.y) + k.x * 2.6 + 0.25 * sin(now * 0.31 + k.x * 21.0); vec2 r = vec2(7.5, 4.2) * (0.72 + 0.55 * k.y); float s = 0.24 + 0.30 * k.w;
	vec3 at = middle + vec3(cos(t) * r.x, (k.z - 0.5) * 3.4 + 0.7 * sin(t * 2.0 + k.z * 3.0), sin(t) * r.y); vec3 f = normalize(vec3(-sin(t) * r.x, 0.5 * cos(t * 2.0 + k.z * 3.0), cos(t) * r.y)); vec3 x = normalize(cross(vec3(0, 1, 0), f)), y = cross(f, x);
	float z = VERTEX.z + 0.5; float beat = now * (5.0 + 3.0 * k.x) + k.z * 40.0; VERTEX.x += 0.085 * z * z * sin(beat - z * 3.4); vec3 wp = at + (x * -VERTEX.x + y * VERTEX.y - f * VERTEX.z) * s;
	n = -x * NORMAL.x + y * NORMAL.y - f * NORMAL.z; vec3 v = wp - (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float dist = length(v); far = vec4(water(v / dist, -(wp.y - v.y)), clear_to(dist)); depth = -wp.y; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
}
void fragment() {
	vec3 q = normalize(n); if (!FRONT_FACING) q = -q; vec3 a = mix(vec3(0.10, 0.12, 0.09), vec3(0.86, 0.90, 0.88), smoothstep(0.22, 0.46, UV.y)) * UV.x; float flash = pow(max(dot(q, normalize(vec3(0.3, 0.5, 0.8))), 0.0), 8.0) * smoothstep(0.3, 0.5, UV.y);
	ALBEDO = mix(far.rgb, a * daylight(depth) * (max(dot(q, SUN_IN), 0.0) * 0.9 + 0.55 * (q.y * 0.4 + 0.6) + 0.9 * flash), far.a);
}
