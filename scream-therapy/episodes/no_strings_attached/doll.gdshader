shader_type spatial;
render_mode cull_disabled;                        // the lace is one sheet, seen from both sides
// A doll: cloth, hair and wood, and porcelain with a glaze on it. The sheets say which: tex_r is occlusion, roughness, glaze.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap_anisotropic;
uniform float tone = 0.86;
uniform vec3 pane : source_color = vec3(0.0);     // what the shop window throws back at you out of the glaze
uniform float shine = 1.0;
varying float fired;
void fragment() {
	vec3 r = texture(tex_r, UV).rgb; ALBEDO = texture(tex_a, UV).rgb * tone; fired = r.b;
	ROUGHNESS = r.g; SPECULAR = mix(0.25, 0.60, r.b); AO = r.r; AO_LIGHT_AFFECT = 0.45;
	NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 1.0;
	vec3 R = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; vec2 w = R.yz / max(abs(R.x), 0.05); vec2 g = abs(fract(w * vec2(1.7, 1.5) + vec2(0.0, 0.5)) - 0.5);
	float in_ = smoothstep(0.0, 0.25, R.x) * smoothstep(0.62, 0.50, abs(w.x - 0.20)) * smoothstep(0.78, 0.66, abs(w.y)) * smoothstep(0.02, 0.05, min(g.x, g.y)); float f = 0.05 + 0.60 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = pane * in_ * f * r.b * r.r * shine;
}
