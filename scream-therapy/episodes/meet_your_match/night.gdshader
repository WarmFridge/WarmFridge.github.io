shader_type spatial;
// Everything in the bedroom: a baked surface, the shade in the corners, and the strip of light from the street.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_r : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shade : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float depth = 1.0;
uniform float through = 0.0;              // a lampshade with the lamp on
uniform float warm = 0.0;                 // wax, with the flame shining down into it
uniform float tall = 0.0;                 // and how much of the candle there is, on top of its last inch
varying vec3 where; varying vec3 way; varying float top;
#include "night.gdshaderinc"
void vertex() {
	if (tall > 0.0) VERTEX.y = VERTEX.y < 0.0 ? VERTEX.y : VERTEX.y < 0.012 ? VERTEX.y * (0.012 + tall) / 0.012 : VERTEX.y + tall;
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; way = normalize(mat3(MODEL_MATRIX) * NORMAL); top = VERTEX.y - tall;
}
void fragment() {
	vec3 r = texture(tex_r, UV).rgb, c = texture(tex_a, UV).rgb * tint; float s = texture(shade, UV2).r;
	ALBEDO = c; NORMAL_MAP = texture(tex_n, UV).xyz; NORMAL_MAP_DEPTH = depth; AO = r.r * s; AO_LIGHT_AFFECT = 0.45; ROUGHNESS = r.g; METALLIC = r.b;
	EMISSION = c * lamplight(where, way) + c * vec3(1.0, 0.72, 0.40) * through + c * vec3(1.0, 0.50, 0.18) * warm * smoothstep(-0.036, 0.022, top);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
