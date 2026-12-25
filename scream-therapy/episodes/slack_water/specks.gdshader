shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;
// Marine snow, or bubbles. A small box of them that always surrounds you, so the water is never empty and never runs out.
#include "water.gdshaderinc"
uniform float box = 9.0;
uniform float size = 0.004;
uniform vec3 flow = vec3(0.0);           // where they have drifted to
uniform vec3 rush = vec3(0.0);           // how fast you are going past them, for streaks
uniform float bubble = 0.0;
uniform float amount = 1.0;
uniform float air = 0.0;                // spray, above the water
uniform float now = 0.0;
uniform vec3 torch_pos;
uniform vec3 torch_dir = vec3(0, 0, -1);
uniform float torch = 0.0;
varying vec3 glow;
varying float seed;
void vertex() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz; vec3 k = INSTANCE_CUSTOM.xyz; seed = INSTANCE_CUSTOM.w; vec3 w = vec3(sin(now * 0.7 + seed * 40.0), 0.0, cos(now * 0.6 + seed * 31.0)) * (0.02 + 0.05 * bubble);
	vec3 q = mod(k * box + flow * (0.6 + 0.8 * seed) + w - cam, box) - box * 0.5; vec3 at = q + cam; float r = length(q);
	float z = size * (0.35 + 1.5 * seed * seed) * step(seed, amount); vec3 to = q / max(r, 0.001); vec3 up = INV_VIEW_MATRIX[1].xyz; float fast = length(rush); float lng = 1.0;
	if (fast > 0.2) { up = normalize(rush - to * dot(rush, to) + vec3(0.0001)); lng = 1.0 + fast * 0.018 / size * 0.35; }
	vec3 side = normalize(cross(to, up)); up = cross(side, to); vec3 wp = at + side * VERTEX.x * z + up * VERTEX.y * z * lng;
	float a = smoothstep(box * 0.5, box * 0.30, r) * smoothstep(0.10, 0.45, r);
	glow = (daylight(-at.y) * vec3(0.10, 0.20, 0.21) * (1.0 + 2.0 * bubble) + torch_on(at, -torch_dir, cam, torch_pos, torch_dir, torch, 0.0) * 6.0) * a / sqrt(lng) * step(at.y, 1000.0 * air); if (air > 0.5) glow = vec3(0.55, 0.68, 0.72) * a / sqrt(lng);
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0; float g = mix(pow(max(1.0 - d, 0.0), 1.5), smoothstep(1.0, 0.86, d) * (0.18 + 0.9 * smoothstep(0.45, 0.92, d)) + 1.6 * smoothstep(0.26, 0.0, length(UV - vec2(0.36, 0.30))), bubble);
	ALBEDO = glow * g; ALPHA = 1.0;
}
