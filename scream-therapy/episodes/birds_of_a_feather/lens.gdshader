shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
// The glass of a headlamp: ribs in it, the bowl to be seen behind it, and brighter the more it points at you.
uniform float power = 0.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float ribs = 0.5 + 0.5 * cos(at.x * 520.0); vec2 c = vec2(abs(at.x) - 0.655, at.y - 0.895); float d = length(c) / 0.09;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float hot = exp(-d * d * 3.5);
	NORMAL = normalize(NORMAL + vec3(0.22 * sin(at.x * 520.0), 0.0, 0.0)); ALBEDO = vec3(0.50, 0.53, 0.52); ROUGHNESS = 0.08; METALLIC = 0.0; SPECULAR = 0.7;
	float glare = pow(1.0 - face, 3.0); EMISSION = vec3(1.0, 0.88, 0.66) * power * (0.55 + 0.35 * ribs + 2.6 * hot) * (0.30 + 0.90 * face);
	ALPHA = clamp(0.16 + 0.12 * ribs + 0.5 * glare + power * (0.45 + 0.5 * hot), 0.0, 1.0);
}
