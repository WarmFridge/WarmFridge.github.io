shader_type spatial;
// The gown in its own colours: the cloth, and what is the colour of rubber in the picture, which can be a glove or a bare hand. And blood on both.
uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D weave : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;      // the same cloth as the sleeves
uniform vec3 tint : source_color = vec3(1.0);
uniform float bleach = 0.0;                                                    // 1: the cloth is white before it is tinted, and not green
uniform vec3 skin : source_color = vec3(0.6, 0.45, 0.36);
uniform float gloves = 0.0;                                                    // 1: rubber, and skin is what it is tinted with
uniform float spatter = 0.0;                                                    // on the cloth
uniform float red = 0.0;                                                       // on the hands
#include "res://core/spat.gdshaderinc"
float gh(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float gn(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(gh(i), gh(i + vec2(1, 0)), f.x), mix(gh(i + vec2(0, 1)), gh(i + vec2(1, 1)), f.x), f.y); }
varying float wrist;                                                           // where there is a wrist if there is no glove (tools/build_gown_wrists.py)
void vertex() { wrist = COLOR.r * (1.0 - gloves); VERTEX -= normalize(NORMAL) * COLOR.g * 0.018 * (1.0 - gloves); }
void fragment() {
	vec3 c = texture(cloth, UV).rgb, r = texture(orm, UV).rgb; float bare = smoothstep(0.0, 0.03, c.r - c.b), lum = mix(c.r / 0.42, 0.93, wrist);
	vec3 s = gloves > 0.5 ? c * skin : skin * (0.35 + 0.65 * lum) * mix(vec3(1.0, 0.72, 0.66), vec3(1.0), smoothstep(0.45, 0.95, lum));      // redder in the creases and at the knuckles
	float woven = 1.0 - bare; vec2 u = UV * 32.0; float w = texture(weave, u).r, w2 = texture(weave, u * 0.23 + 0.4).r;
	c = mix(c, vec3(0.46 * pow(dot(c, vec3(0.2, 0.6, 0.2)) / 0.052, 0.38)), bleach * woven); c = mix(c * tint * (0.80 + 0.30 * w) * (0.82 + 0.30 * w2), s, bare); ROUGHNESS = mix(r.g, mix(0.58, r.g, gloves), bare); SPECULAR = mix(0.5, 0.35, bare * (1.0 - gloves));
	float much = mix(spatter, red, bare); if (much > 0.0) { vec2 q = UV * mix(1.57, 0.85, bare); float b = spat(q, much, 0.0); if (bare > 0.5) { float smear = 0.62 * gn(UV * 46.0) + 0.38 * gn(UV * vec2(150.0, 110.0)); b = max(b, 0.75 * red * smoothstep(0.55, 0.80, smear)); } c = in_blood(c, b); ROUGHNESS = mix(ROUGHNESS, mix(0.45, 0.14, bare), smoothstep(0.08, 0.4, b)); }
	vec2 e = texture(bumps, UV).xy + woven * 0.10 * vec2(texture(weave, u + vec2(0.012, 0.0)).r - w, texture(weave, u + vec2(0.0, 0.012)).r - w);
	ALBEDO = c; NORMAL_MAP = vec3(e, 1.0); NORMAL_MAP_DEPTH = mix(0.75, mix(0.8, 0.4, gloves), bare) * (1.0 - 0.88 * wrist); AO = mix(r.r, 1.0, wrist); AO_LIGHT_AFFECT = 0.35;
}
