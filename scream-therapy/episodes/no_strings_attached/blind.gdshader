shader_type spatial;
render_mode cull_disabled;
// The blind in the shop window: old linen. Whatever stands behind it is a shadow on it as soon as the street lamp is on.
uniform float down : hint_range(0.0, 1.0) = 0.0;
uniform float tall = 1.44;
uniform float sway = 0.0;
varying vec2 at;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	float y = UV.y * tall * down; at = vec2(VERTEX.z, tall * down - y); VERTEX.y = -y;
	float w = sin(y * 3.1 + TIME * 1.1) * 0.006 * sway * UV.y; VERTEX.x += w + 0.0025 * sin(at.x * 9.0 + 1.0) * UV.y; NORMAL = vec3(-1.0, 0.0, 0.0); TANGENT = vec3(0.0, 0.0, 1.0); BINORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float th = 0.5 + 0.5 * sin(at.x * 2600.0) * sin(at.y * 2600.0), slub = n(at * vec2(40.0, 900.0)) * 0.5 + n(at * vec2(900.0, 40.0)) * 0.5, old = n(at * 5.0) * 0.6 + n(at * 13.0) * 0.4;
	vec3 c = mix(vec3(0.50, 0.43, 0.31), vec3(0.40, 0.30, 0.18), smoothstep(0.45, 0.8, old) * 0.7) * (0.80 + 0.25 * slub + 0.05 * th); c *= 1.0 - 0.35 * smoothstep(0.035, 0.030, abs(at.y - 0.035)) * smoothstep(0.004, 0.0, abs(abs(at.y - 0.035) - 0.030));
	ALBEDO = c; ROUGHNESS = 0.95; SPECULAR = 0.1; BACKLIGHT = c * vec3(1.35, 1.12, 0.80) * (0.75 + 0.5 * slub); if (!FRONT_FACING) NORMAL = -NORMAL;
}
