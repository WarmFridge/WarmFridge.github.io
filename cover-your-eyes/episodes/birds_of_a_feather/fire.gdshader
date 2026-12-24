shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float power = 1.0;
uniform float now = 0.0;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; vec3 f = CAMERA_POSITION_WORLD - o; f.y = 0.0; f = normalize(f); vec3 x = cross(vec3(0.0, 1.0, 0.0), f); VERTEX = (inverse(MODEL_MATRIX) * vec4(o + x * VERTEX.x + vec3(0.0, VERTEX.y, 0.0) + f * 0.06, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); float n = texture(cloud, vec2(p.x * 0.22 + 0.1 * sin(now), p.y * 0.30 - now * 0.42)).r + 0.5 * texture(cloud, vec2(p.x * 0.55 + 0.3, p.y * 0.6 - now * 0.95)).b; float w = (1.0 - p.y) * 0.85; float f = smoothstep(0.0, 0.55, (w - abs(p.x + (n - 0.75) * 0.5 * p.y)) * (0.45 + n) - p.y * (1.15 - 0.45 * power)); f *= smoothstep(0.0, 0.10, p.y + 0.02); ALBEDO = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.75, 0.32), f * f) * f * 1.7 * power; ALPHA = f;
}
