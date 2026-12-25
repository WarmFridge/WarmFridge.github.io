shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Tufts along the slab and the walls. They move in the wind, hard once the storm is there. UV.x: where a tuft is in its sway, UV.y: how far up the blade.
#include "air.gdshaderinc"
varying vec3 wp; varying float up; varying float who;
void vertex() {
	up = UV.y; who = UV.x; vec3 p = VERTEX; float k = up * up * (0.012 + 0.075 * storm); float t = TIME * (1.7 + 3.5 * storm) + who * 6.3 + p.x * 0.9 + p.z * 0.6; p.xz += k * (vec2(0.55, 0.25) * (0.4 + storm) + vec2(sin(t), cos(t * 0.8)) * 0.6);
	VERTEX = p; wp = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
}
void fragment() {
	vec3 d = wp - CAMERA_POSITION_WORLD; float r = length(d); vec3 c = mix(vec3(0.120, 0.160, 0.050), mix(vec3(0.300, 0.350, 0.115), vec3(0.50, 0.44, 0.22), smoothstep(0.45, 0.95, who)), up);
	ALBEDO = through_air(c * (skylight() * (0.65 + 0.45 * up) + sunlight() * (0.25 + 0.60 * up)), r, d / r);
}
