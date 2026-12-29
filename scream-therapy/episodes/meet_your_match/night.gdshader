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
uniform float face = 0.0;                 // his head: the neck stays where it is while the rest turns, and the jaw drops
uniform mat3 nape = mat3(1.0);
uniform float jaw = 0.0;
uniform float glint = 0.0;                // something that wants to be found: even black things get an edge of light
varying vec3 where; varying vec3 way; varying float top;
#include "night.gdshaderinc"
void vertex() {
	if (tall > 0.0) VERTEX.y = VERTEX.y < 0.0 ? VERTEX.y : VERTEX.y < 0.012 ? VERTEX.y * (0.012 + tall) / 0.012 : VERTEX.y + tall;
	if (face > 0.0) {
		vec3 q = VERTEX / vec3(1.36, 1.03, 1.16); float side = abs(q.x), lip = -0.0680 + 3.2 * min(q.x * q.x, 0.0021);
		float open = smoothstep(0.0, -mix(0.0030, 0.045, smoothstep(0.018, 0.040, side)), q.y - lip) * smoothstep(-0.02, 0.05, q.z) * smoothstep(-0.150, -0.118, q.y) * (1.0 - smoothstep(0.045, 0.072, side));
		VERTEX.y -= 0.0095 * jaw * open; VERTEX.z -= 0.0030 * jaw * open;
		vec3 c = vec3(0.0, -0.075, -0.022), d = VERTEX - c; float chin = 1.0 - smoothstep(0.012, 0.044, q.z) * smoothstep(-0.155, -0.122, q.y), into = smoothstep(0.022, -0.045, d.y) * chin;          // his collar is narrower than his neck was made, and further forward
		VERTEX.x *= mix(1.0, 0.77, into); VERTEX.z = mix(VERTEX.z, c.z + 0.0075 + (d.z + 0.022 - 0.0075) * 0.77, into);
		float w = smoothstep(-0.066, -0.120, q.y) * chin;
		VERTEX = mix(VERTEX, c + nape * (VERTEX - c), w); NORMAL = normalize(mix(NORMAL, nape * NORMAL, w)); TANGENT = normalize(mix(TANGENT, nape * TANGENT, w)); BINORMAL = normalize(mix(BINORMAL, nape * BINORMAL, w));
	}
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; way = normalize(mat3(MODEL_MATRIX) * NORMAL); top = VERTEX.y - tall;
}
void fragment() {
	vec3 r = texture(tex_r, UV).rgb, c = texture(tex_a, UV).rgb * tint; float s = texture(shade, UV2).r;
	ALBEDO = c; NORMAL_MAP = texture(tex_n, UV).xyz; NORMAL_MAP_DEPTH = depth; AO = r.r * s; AO_LIGHT_AFFECT = 0.45; ROUGHNESS = r.g; METALLIC = r.b;
	EMISSION = c * lamplight(where, way) + c * vec3(1.0, 0.72, 0.40) * through + c * vec3(1.0, 0.50, 0.18) * warm * smoothstep(-0.036, 0.022, top) + (c + 0.14) * vec3(0.75, 0.88, 1.0) * glint * (0.35 + 0.65 * pow(max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 3.0));
	SPECULAR = mix(0.5, 0.10, smoothstep(0.55, 0.85, r.g));          // wool and hair do not shine when the light is behind them
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
