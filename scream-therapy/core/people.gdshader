shader_type spatial;
render_mode cull_disabled;
// Somebody. The sheets say what every spot is made of: cloth, leather and metal, or skin. hurt brings in the second colour sheet, darkest wounds first.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_b : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap_anisotropic;
uniform float hurt : hint_range(0, 1) = 0.0;
uniform float open : hint_range(0, 1) = 0.0;      // the jaw. Only for a head
uniform float fear : hint_range(0, 1) = 0.0;      // brows up and together
uniform bool head = false;
uniform vec3 rim : source_color = vec3(0.30, 0.36, 0.46);
uniform float edge = 0.55;
uniform float tone = 0.74;
varying float stuff;
const float MOUTH = -0.0680;
float jaw(vec3 p) {
	float x = abs(p.x), line = MOUTH - 1.3 * x * x + 0.0010 * cos(p.x * 240.0) + 0.04 * p.x, half_ = mix(0.0007, 0.026, smoothstep(0.012, 0.050, x)); float inside = smoothstep(0.036, 0.060, p.z);
	half_ = mix(0.020, half_, inside); float w = smoothstep(line + half_, line - half_, p.y); return w * smoothstep(-0.035, 0.030, p.z) * smoothstep(-0.190, -0.118, p.y + 0.35 * max(p.z - 0.03, 0.0));
}
void vertex() {
	if (head) {
		vec3 p = VERTEX; float w = jaw(p) * open * 0.46; vec2 h = vec2(-0.010, 0.002), q = p.yz - h; float c = cos(w), s = sin(w); vec2 r = vec2(q.x * c - q.y * s, q.x * s + q.y * c); p.yz = h + r; vec3 n = NORMAL; n.yz = vec2(n.y * c - n.z * s, n.y * s + n.z * c);
		float lip = step(VERTEX.y, 0.0) * (1.0 - jaw(VERTEX)) * exp(-pow(abs((VERTEX.y + 0.0655) / 0.0085), 2.0)) * smoothstep(0.030, 0.010, abs(VERTEX.x)) * smoothstep(0.0865, 0.0925, VERTEX.z); p.y += open * lip * 0.0115; p.z += open * lip * 0.0020;
		float up = exp(-pow(abs((p.y - 0.036) / 0.016), 2.0)) * smoothstep(0.03, 0.07, p.z); float inner = exp(-pow(abs(abs(p.x) / 0.020), 2.0)); p.y += fear * up * (0.0015 + 0.0060 * inner); p.x -= fear * up * sign(p.x) * 0.0020 * inner; p.x *= 1.0 - 0.10 * open * jaw(p) * smoothstep(0.05, 0.09, p.z);
		VERTEX = p; NORMAL = n;
	}
}
void fragment() {
	vec3 a = texture(tex_a, UV).rgb, b = texture(tex_b, UV).rgb, r = texture(tex_r, UV).rgb; float d = clamp(dot(a - b, vec3(1.6)), 0.0, 1.0); float k = smoothstep(1.0 - d * 0.65, 1.12 - d * 0.65, hurt * 1.15);
	float wet = k * smoothstep(0.02, 0.10, b.r - max(b.g, b.b) * 2.0); vec3 c = mix(a, b, k); stuff = r.b;
	ALBEDO = c * tone; ROUGHNESS = mix(r.g, 0.16, wet); SPECULAR = mix(r.b > 0.75 ? 0.42 : 0.32, 0.65, wet); NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 1.15; AO = r.r; AO_LIGHT_AFFECT = 0.55;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); EMISSION = rim * edge * (pow(f, 3.2) * 0.9 + (r.b < 0.25 ? 0.30 * pow(f, 1.6) : 0.0)) * (0.30 + 0.70 * r.r) * (0.35 + 2.0 * c);
}
void light() {
	float nl = dot(NORMAL, LIGHT); vec3 w = stuff > 0.75 ? vec3(0.42, 0.16, 0.09) : vec3(0.06); vec3 l = clamp((vec3(nl) + w) / (1.0 + w), 0.0, 1.0); l = stuff > 0.75 ? l * l * (1.4 - 0.4 * l) : l; DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT); float a = ROUGHNESS * ROUGHNESS, nh = max(dot(NORMAL, h), 0.0), t = nh * nh * (a * a - 1.0) + 1.0; float g = a * a / (PI * t * t); float fr = 0.04 + 0.96 * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0); SPECULAR_LIGHT += min(g * fr * 0.25 / max(0.12, max(dot(NORMAL, VIEW), 0.0)), 4.0) * max(nl, 0.0) * ATTENUATION * LIGHT_COLOR * 1.0;
}
