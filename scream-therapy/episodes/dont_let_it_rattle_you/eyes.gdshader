shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Two small lights close together in the grass. And then two more.
uniform float much = 0.0;                // how many of them are open
varying flat float open_;
void vertex() {
	float me = INSTANCE_CUSTOM.y, t = TIME * (0.12 + 0.1 * INSTANCE_CUSTOM.x) + INSTANCE_CUSTOM.x * 9.0; open_ = smoothstep(me, me + 0.12, much) * smoothstep(0.0, 0.015, abs(fract(t) - 0.5));
	mat4 m = VIEW_MATRIX * MODEL_MATRIX; vec3 c = m[3].xyz; float a = (INSTANCE_CUSTOM.z - 0.5) * 0.5; vec2 v = vec2(VERTEX.x * cos(a) - VERTEX.y * sin(a), VERTEX.x * sin(a) + VERTEX.y * cos(a)); c.x += 0.02 * sin(TIME * 0.5 + INSTANCE_CUSTOM.x * 30.0); MODELVIEW_MATRIX = mat4(1.0); VERTEX = c + vec3(v, 0.0); MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}
void fragment() { vec2 p = (UV - 0.5) * vec2(2.0, 1.0); p.x = abs(p.x) - 0.55; float d = length(p); ALBEDO = vec3(0.55, 0.80, 0.34) * open_ * (exp(-d * d * 90.0) * 0.9 + exp(-d * 11.0) * 0.10); }
