shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Jellyfish on the way down. COLOR is not used; INSTANCE_CUSTOM: when it beats, which way it drifts.
#include "water.gdshaderinc"
uniform float now = 0.0;
varying vec4 far;
varying vec3 n;
varying vec3 d;
varying float depth;
void vertex() {
	vec4 k = INSTANCE_CUSTOM; float t = now * (1.5 + 0.8 * k.x) + k.x * 30.0; float low = clamp(-VERTEX.y * 1.6, 0.0, 1.0); float beat = sin(t - low * 3.2); float up = smoothstep(0.115, 0.0, VERTEX.y) * (1.0 - low);
	VERTEX.xz *= 1.0 + 0.17 * beat * max(up, 0.35 * low); VERTEX.y -= 0.022 * beat * up; VERTEX.x += low * 0.10 * sin(now * 0.8 + low * 4.0 + k.y * 20.0); VERTEX.z += low * 0.08 * cos(now * 0.7 + low * 3.0 + k.y * 11.0);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + vec3(sin(now * 0.21 + k.y * 6.0) * 0.4, sin(t * 0.5) * 0.10, cos(now * 0.17 + k.z * 6.0) * 0.4); n = normalize(mat3(MODEL_MATRIX) * NORMAL); vec3 v = wp - (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float dist = length(v); d = v / dist; far = vec4(water(d, -(wp.y - v.y)), clear_to(dist)); depth = -wp.y; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
}
void fragment() {
	float rim = 1.0 - abs(dot(normalize(n), normalize(d))); float bell = step(UV.x, 0.25), arm = step(0.25, UV.x) * step(UV.x, 0.75); float ring = smoothstep(0.52, 0.60, UV.y) * bell;
	float a = bell * (0.10 + 0.60 * rim * rim * rim + 0.18 * ring) + arm * (0.42 * (1.0 - UV.y)) + (1.0 - bell - arm) * 0.40 * (1.0 - UV.y);
	ALBEDO = mix(far.rgb, vec3(0.95, 1.05, 1.10) * daylight(depth) * 1.5, far.a); ALPHA = a * far.a;
}
