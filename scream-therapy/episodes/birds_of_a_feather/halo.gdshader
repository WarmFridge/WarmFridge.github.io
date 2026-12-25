shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The glow round a headlamp. It is drawn a little nearer to you than the lamp, so that the wing it sits in never cuts it off.
uniform vec4 tint : source_color = vec4(1.0, 0.86, 0.62, 1.0);
uniform float power = 0.0;
void vertex() {
	vec3 o = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; float L = length(o); o *= max(L - 0.45, L * 0.5) / L;
	MODELVIEW_MATRIX = mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(o, 1.0));
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0; float d = length(q); float edge = smoothstep(1.0, 0.55, d); float a = atan(q.y, q.x);
	float rays = 0.82 + 0.18 * sin(a * 9.0 + 1.3) * sin(a * 14.0); float g = (1.1 * exp(-d * d * 42.0) + 0.22 * exp(-d * 4.2) * rays) * edge;
	ALBEDO = tint.rgb * g * power; ALPHA = 1.0;
}
