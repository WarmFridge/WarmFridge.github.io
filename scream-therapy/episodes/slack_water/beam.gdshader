shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// The torch beam showing in murky water. The cone is only where to look: from where a line of sight enters it to where it leaves, seven looks at how much light there is and how much dirt drifts through it.
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform float power = 0.0;
uniform float now = 0.0;
uniform vec3 torch_pos;
uniform vec3 torch_dir = vec3(0, 0, -1);
const float C2 = 0.8557;                 // the cone in slack_water.gd: .4106 out for every 1 along, its point .037 in front of the middle of the torch
const float FAR = 7.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, d = wp - eye; float t0 = length(d); d /= t0; vec3 w = eye - (torch_pos + torch_dir * 0.037);
	float b = dot(d, torch_dir), aw = dot(w, torch_dir), dw = dot(w, d), A = b * b - C2, C = aw * aw - C2 * dot(w, w); float t1 = A < -0.0005 ? C / (A * t0) : t0 + FAR; if (b > 0.01) t1 = min(t1, (FAR - aw) / b); t1 = clamp(t1, t0, t0 + FAR);
	float tc = -dw, D = max(length(w + d * tc), 0.012), h0 = atan((t0 - tc) / D), h1 = atan((t1 - tc) / D), sum = 0.0; float j = 0.5;
	for (int i = 0; i < 7; i++) {                                                      // even steps in angle as seen from the lamp: that is where the light is
		vec3 q = w + d * (tc + D * tan(mix(h0, h1, (float(i) + j) / 7.0))); float s = length(q), a = dot(q, torch_dir) / s, r2 = max(1.0 / (a * a) - 1.0, 0.0); vec3 p = eye - w + q;
		float dirt = 0.35 + 1.5 * textureLod(sea, vec2(p.x * 0.62 + p.z * 0.35 - now * 0.012, p.y * 0.55 + p.z * 0.2 + now * 0.02), 1.5).b * textureLod(sea, p.zy * 0.27 + now * 0.009, 2.0).a * 1.6;
		sum += (exp(-r2 / 0.032) + 1.1 * exp(-r2 / 0.004)) * exp(-s * 0.26) * dirt * smoothstep(0.075, 0.14, s) * smoothstep(FAR, FAR * 0.45, s);
	}
	ALBEDO = vec3(0.60, 0.82, 0.79) * min(power * 0.0105 * sum / 7.0 * (h1 - h0) / D, 0.55) * smoothstep(0.10, 0.30, t0); ALPHA = 1.0;
}
