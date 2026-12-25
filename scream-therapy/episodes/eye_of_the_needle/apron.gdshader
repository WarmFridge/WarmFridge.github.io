shader_type spatial;
render_mode cull_disabled;
// The rubber apron, and what lands on it.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float amount = 0.0;
uniform float run = 0.0;
#include "res://core/spat.gdshaderinc"
void vertex() { VERTEX += NORMAL * 0.011; }          // over whatever is under it, however he bends
void fragment() {
	vec4 c = texture(skin, UV); if (c.a < 0.5) discard; vec3 r = texture(orm, UV).rgb; vec2 q = (UV - vec2(0.5, 0.28)) * vec2(0.56, 1.12);
	float b = amount > 0.0 ? spat(q, amount * smoothstep(0.42, 0.10, length(q * vec2(1.0, 0.7))), run * smoothstep(0.12, 0.15, UV.y)) : 0.0;          // nothing runs on the strap: its picture goes to and fro
	ALBEDO = in_blood(c.rgb * mix(0.45, 1.0, smoothstep(0.5, 0.92, c.a)), b); float wet = smoothstep(0.08, 0.35, b); NORMAL_MAP = texture(bumps, UV).xyz; ROUGHNESS = mix(r.g, 0.10, wet); SPECULAR = mix(0.5, 0.7, wet); AO = r.r; if (!FRONT_FACING) NORMAL = -NORMAL;
}
