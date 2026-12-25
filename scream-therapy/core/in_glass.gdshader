shader_type spatial;
// Anything that lies under the magnifying glass, apart from your hands. See core/lens.gdshaderinc.
#include "res://core/lens.gdshaderinc"
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap, hint_default_white;              // ambient occlusion, roughness, metal
uniform vec3 tint : source_color = vec3(1.0);
uniform vec2 tile = vec2(1.0);
uniform float rough = 0.7;
uniform float metal = 0.0;
uniform float bump = 1.0;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; really = (VIEW_MATRIX * vec4(w, 1.0)).xyz; UV *= tile;
	vec4 g = bigger(w); below = g.w; VERTEX = (inverse(MODEL_MATRIX) * vec4(g.xyz, 1.0)).xyz;
}
void fragment() {
	float off; vec3 through = crossing(VERTEX, below, EYE_OFFSET, VIEW_MATRIX, off); if (off > 1.0) discard; DEPTH = in_glass(through, PROJECTION_MATRIX, FRAGCOORD.z); LIGHT_VERTEX = really;
	vec3 r = texture(tex_r, UV).rgb; ALBEDO = texture(tex_a, UV).rgb * tint; NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = bump; AO = r.r; ROUGHNESS = r.g * rough; METALLIC = r.b * metal;
}
