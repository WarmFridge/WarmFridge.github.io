shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
// Houses on fire, a long way off: the flames, and the smoke that the wind lays flat.
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform float flash = 0.0;
uniform float much = 1.0;
uniform vec4 beast = vec4(0.0); uniform float alt = 0.0;
varying float id; varying float far; varying float lost;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float w = length(MODEL_MATRIX[0].xyz), h = length(MODEL_MATRIX[1].xyz); vec3 f = CAMERA_POSITION_WORLD - o; f.y = 0.0; f = normalize(f); vec3 x = cross(vec3(0.0, 1.0, 0.0), f); id = fract(o.x * 0.137 + o.z * 0.071) * 9.0;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(o + x * VERTEX.x * w + vec3(0.0, VERTEX.y * h, 0.0), 1.0)).xyz; far = length(CAMERA_POSITION_WORLD - o);
	lost = 1.0; if (alt > 0.0 && beast.w > 0.5) { vec2 to = o.xz - CAMERA_POSITION_WORLD.xz, foot = vec2(cos(beast.x), sin(beast.x)) * beast.y * 340.0; float wide = beast.z * 340.0; lost = smoothstep(1.1, 2.0, length(to - foot) / wide) * (length(to) > length(foot) ? smoothstep(1.0, 1.5, abs(dot(normalize(vec2(-foot.y, foot.x)), to)) / wide) : 1.0); }
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); float t = TIME + id * 7.0; vec2 q = vec2(p.x + p.y * p.y * 0.7, p.y);
	float n = texture(cloud, vec2(q.x * 0.24 + id, q.y * 0.34 - t * 0.33)).r, m = texture(cloud, vec2(q.x * 0.62 + id * 0.3, q.y * 0.80 - t * 0.71)).r, k = n * 0.6 + m * 0.4;
	float body = smoothstep(0.02, 0.30, (0.62 - abs(q.x + (n - 0.5) * 0.7 * p.y)) * (0.35 + k) - q.y * 1.35 + 0.14), core_ = smoothstep(0.18, 0.55, (0.55 - abs(q.x)) * (0.3 + k) - q.y * 1.3 + 0.18); vec3 fire = mix(vec3(1.30, 0.26, 0.035), vec3(2.2, 1.25, 0.42), core_) * body * (0.8 + 0.2 * sin(t * 13.0));
	float smoke = smoothstep(0.36, 0.70, k + 0.25 - abs(q.x) * 0.55) * smoothstep(0.10, 0.42, p.y) * smoothstep(1.0, 0.60, p.y) * smoothstep(1.0, 0.7, abs(p.x)); vec3 dark = vec3(0.030, 0.028, 0.026) + vec3(0.32, 0.10, 0.025) * smoothstep(0.75, 0.15, p.y) * m + flash * vec3(0.10, 0.12, 0.15);
	float keep = lost * smoothstep(0.0, 0.04, p.y) * mix(1.0, 0.55, smoothstep(20.0, 60.0, far)); ALBEDO = (fire * keep + dark * smoke * 0.75) * much; ALPHA = min(smoke * 0.75 + body * 0.3, 1.0) * much * keep;
}
