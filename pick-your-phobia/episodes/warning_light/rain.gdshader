shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;
// Rain in a small box that is always around you.
uniform float amount = 0.0; uniform vec3 flow = vec3(0.0); uniform vec3 rush = vec3(0.0, -8.0, 0.0); uniform vec3 tint = vec3(0.5);
varying float a;
void vertex() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz; vec3 k = INSTANCE_CUSTOM.xyz; float s = INSTANCE_CUSTOM.w; const float B = 5.0; vec3 q = mod(k * B + flow * (0.9 + 0.2 * s) - cam, B) - B * 0.5; float r = length(q); vec3 to = q / max(r, 0.01); vec3 up = rush - to * dot(rush, to); float L = length(up); up = normalize(up + vec3(0.0, 0.0001, 0.0)); vec3 side = normalize(cross(to, up));
	a = step(s, amount) * smoothstep(B * 0.5, B * 0.3, r) * smoothstep(0.25, 0.8, r); vec3 wp = q + cam + side * VERTEX.x * 0.0022 * max(1.0, r) + up * VERTEX.y * min(L * 0.020, 0.6); VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
}
void fragment() { ALBEDO = tint * a * (1.0 - abs(UV.x - 0.5) * 2.0) * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y); ALPHA = 1.0; }
