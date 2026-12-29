shader_type spatial;
render_mode cull_disabled;
// Things that fall: splinters of glass (0), feathers coming down afterwards (1), soot (2). Everything follows from how long ago it began.
uniform int kind = 0;
uniform bool blood = false;
uniform bool wood = false;
varying float shade;
uniform float age = -1.0;
uniform float floor_y = 0.11;
uniform vec3 way = vec3(-1.0, 0.0, 0.0);
uniform vec3 tone : source_color = vec3(0.6);
uniform sampler2D tex_a : source_color, filter_linear_mipmap;
varying float a; varying float soft;
mat3 spin(vec3 k, float w) { k = normalize(k); float c = cos(w), s = sin(w); return mat3(vec3(c + k.x * k.x * (1.0 - c), k.y * k.x * (1.0 - c) + k.z * s, k.z * k.x * (1.0 - c) - k.y * s), vec3(k.x * k.y * (1.0 - c) - k.z * s, c + k.y * k.y * (1.0 - c), k.z * k.y * (1.0 - c) + k.x * s), vec3(k.x * k.z * (1.0 - c) + k.y * s, k.y * k.z * (1.0 - c) - k.x * s, c + k.z * k.z * (1.0 - c))); }
void vertex() {
	vec4 r = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz; float t = max(age - (kind == 0 ? 0.0 : r.w * (kind == 1 ? 5.0 : 0.8)), 0.0); vec3 p = o; mat3 M = mat3(1.0); float size = 1.0; a = 1.0; soft = 0.0;
	if (kind == 0) { vec3 v = way * (0.8 + 3.2 * r.x) + vec3(r.y - 0.5, 0.4 + 1.2 * r.z, r.w - 0.5) * vec3(2.2, 1.0, 2.2); float fall = (v.y + sqrt(v.y * v.y + 19.6 * max(o.y - floor_y, 0.01))) / 9.8; float u = min(t, fall); p = o + v * u - vec3(0.0, 4.9 * u * u, 0.0); M = u >= fall ? spin(vec3(1.0, 0.0, 0.0), 1.5708) * spin(vec3(0.0, 0.0, 1.0), r.x * 6.0) : spin(r.xyz - 0.5, u * (6.0 + 16.0 * r.y)); }
	else if (kind == 1) { float fall = (o.y - floor_y) / (0.28 + 0.30 * r.x); float u = min(t, fall); p.y -= u * (0.28 + 0.30 * r.x); p.xz += vec2(sin(u * (1.4 + r.y) + r.z * 6.0), cos(u * (1.1 + r.z) + r.x * 6.0)) * 0.16; M = u >= fall ? spin(vec3(0.0, 1.0, 0.0), r.z * 6.28) : spin(vec3(r.x - 0.5, 1.0, r.y - 0.5), u * (1.0 + 2.0 * r.z) + r.x * 6.0) * spin(vec3(1.0, 0.0, 0.0), 0.6 * sin(u * 2.3 + r.y * 6.0)); size = 0.55 + 0.6 * r.y; }
	else { p += way * (1.0 - exp(-t * 2.2)) * (0.4 + 1.0 * r.x) + vec3((r.y - 0.5) * 0.8, 0.25 * r.z * t - 0.05 * t * t, (r.w - 0.5) * 0.9) * min(t, 1.0); size = 0.25 + 0.7 * (1.0 - exp(-t * 1.4)); a = smoothstep(0.0, 0.12, t) * exp(-t * 0.55) * 0.55; soft = 1.0; }
	shade = 0.55 + 0.75 * r.y; if (wood) { size = 0.40 + 1.0 * r.z * r.z; }
	if (age < 0.0 || (kind != 0 && t <= 0.0)) { size = 0.0; }
	if (kind == 2) { vec3 f = normalize(CAMERA_POSITION_WORLD - p); vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), f)); M = mat3(x, cross(f, x), f); }
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p + M * VERTEX * size, 1.0)).xyz; NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * (M * NORMAL));
}
void fragment() {
	if (kind == 0) { ALBEDO = vec3(0.55, 0.62, 0.62); ROUGHNESS = 0.05; SPECULAR = 0.9; METALLIC = 0.0; ALPHA = 0.42; if (blood) { ALBEDO = vec3(0.16, 0.006, 0.006); ALPHA = 1.0; } if (wood) { ALBEDO = vec3(0.40, 0.29, 0.18) * shade; ROUGHNESS = 0.95; SPECULAR = 0.15; ALPHA = 1.0; } }
	else if (kind == 1) { ALBEDO = texture(tex_a, UV).rgb + 0.01; ROUGHNESS = 0.6; }
	else { float d = length(UV * 2.0 - 1.0); ALBEDO = tone; ROUGHNESS = 1.0; SPECULAR = 0.0; ALPHA = a * smoothstep(1.0, 0.1, d); }
}
