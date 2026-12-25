shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
// The thread of smoke from a match that has just gone out.
uniform float age = 1.0;
uniform float seed = 0.0;
uniform float seen = 0.35;
void vertex() { vec3 at = MODEL_MATRIX[3].xyz, up = vec3(0.0, 1.0, 0.0), x = normalize(cross(up, CAMERA_POSITION_WORLD - at)); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x, 0.0), vec4(up, 0.0), vec4(cross(x, up), 0.0), MODEL_MATRIX[3]); }
void fragment() {
	float y = 1.0 - UV.y, x = UV.x * 2.0 - 1.0, t = TIME + seed; float s = (sin(y * 9.0 - t * 3.0) * 0.20 + sin(y * 21.0 - t * 4.3) * 0.08) * y; float w = 0.05 + 0.22 * y;
	ALBEDO = vec3(0.16, 0.16, 0.18); ALPHA = smoothstep(w, 0.0, abs(x - s)) * smoothstep(0.0, 0.05, y) * smoothstep(min(age * 5.0, 1.0), min(age * 5.0, 1.0) - 0.3, y) * (1.0 - age) * smoothstep(1.0, 0.5, y) * seen * smoothstep(age * 1.4 - 0.4, age * 1.4, y + 0.2);
}
