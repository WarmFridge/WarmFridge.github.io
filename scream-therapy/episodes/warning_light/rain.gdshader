shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;
// Rain in a room that is always around you. It comes in sheets: every so often a denser band goes through. The drops fade in and out by how far off they are,
// so the room itself never shows.
uniform float amount = 0.0; uniform vec3 flow = vec3(0.0); uniform vec3 rush = vec3(0.0, -8.0, 0.0); uniform vec3 tint = vec3(0.5); uniform float now = 0.0; uniform float flash = 0.0; uniform float room = 6.0;
varying float a; varying flat float pick;
void vertex() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz; vec3 k = INSTANCE_CUSTOM.xyz; float s = INSTANCE_CUSTOM.w; float B = room; vec3 q = mod(k * B + flow * (0.9 + 0.2 * s) - cam, B) - B * 0.5; float r = length(q); vec3 to = q / max(r, 0.01); vec3 up = rush - to * dot(rush, to); float L = length(up); up = normalize(up + vec3(0.0, 0.0001, 0.0)); vec3 side = normalize(cross(to, up));
	float sheet = 0.72 + 0.28 * sin(dot(q.xz + flow.xz, vec2(0.55, 0.38)) - now * 5.0); pick = s; a = (B > 10.0 ? 0.42 : 1.0) * step(s, amount * sheet) * smoothstep(0.5, 3.0, L) * smoothstep(B * 0.5, B * 0.3, r) * smoothstep(B * 0.037, B * 0.117, r) * (0.50 + 0.75 * amount) * (0.6 + 0.8 * fract(s * 37.0));
	vec3 wp = q + cam + side * VERTEX.x * (0.050 + 0.060 * fract(s * 91.0)) * max(1.0, r) * (B > 10.0 ? 0.75 : 1.0) * clamp(L * 0.11, 0.12, 1.0) + up * VERTEX.y * min(L * 0.075, 1.5) * (B > 10.0 ? 1.7 : 1.0); VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
}
void fragment() { // three drops to a quad, none of them level with the others
	float k = floor(UV.x * 3.0); vec2 r = fract(sin(vec2(k * 17.3 + pick * 311.7, k * 53.1 + pick * 74.7)) * 43758.5453); float x = abs(fract(UV.x * 3.0) - 0.25 - 0.5 * r.x); float wide = 0.030 + 0.030 * r.y; float px = fwidth(UV.x * 3.0); float line = smoothstep(wide + px, 0.0, x) * min(1.0, 2.2 * wide / (wide + px)); float y0 = 0.62 * r.y; float y = (UV.y - y0) / 0.38;
	ALBEDO = (tint + 1.6 * flash) * a * line * smoothstep(0.0, 0.35, y) * smoothstep(1.0, 0.75, y) * (0.55 + 0.7 * r.x); ALPHA = 1.0; }
