render_mode cull_disabled;
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_b : source_color, filter_linear_mipmap_anisotropic;       // the second kind that has this head
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap_anisotropic;                     // shade, roughness, and where the eyes are
uniform sampler2D skins : source_color, filter_linear_mipmap;
uniform float by_skin = 0.0;                                                    // a grey head that is coloured like the back
uniform float sheen = 0.0;
varying vec3 raw;                                                               // where it is in the model, for the way down its throat
#include "snake.gdshaderinc"
void vertex() { raw = VERTEX; int me = int(INSTANCE_CUSTOM.x + 0.5); skin_of = state(me, 0).w; stretched = state(me, 9).x; vec3 v = VERTEX, n = NORMAL, t = TANGENT; float g = dot(cross(NORMAL, TANGENT), BINORMAL) < 0.0 ? -1.0 : 1.0; bend(me, v, n, t, COLOR, 1.0); VERTEX = v; NORMAL = n; TANGENT = t; BINORMAL = cross(n, t) * g; }
void fragment() {
#ifdef GULLET
	if (down > 0.5 && in_there((gullet * INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) discard;
#endif
	if (stretched > 0.05 && raw.z > jaw_at.y + 0.10 * fang_at.z && length(raw.xy - vec2(0.0, jaw_at.x)) < 0.168 * fang_at.z) discard;       // the end of the throat opens
	vec3 r = texture(tex_r, UV).rgb, c = texture(tex_a, UV).rgb;
	if (by_skin > 0.5) { vec3 k = textureLod(skins, vec2((skin_of * 48.0 + 12.5) / 432.0, 0.03), 3.0).rgb; float red = c.r - c.b; k = mix(k, vec3(dot(k, vec3(0.33))), 0.15); c = mix(c * 1.35 * k, c, smoothstep(0.10, 0.2, red)); c = mix(c, texture(tex_a, UV).rgb * 0.6, r.b); }
	else if (skin_of > 0.5 && skin_of < 1.5) c = texture(tex_b, UV).rgb;
	ALBEDO = c; NORMAL_MAP = texture(tex_n, UV).xyz; ROUGHNESS = mix(clamp(r.g - 0.08, 0.10, 1.0), 0.04, r.b); SPECULAR = mix(0.45, 0.9, r.b); AO = r.r; AO_LIGHT_AFFECT = 0.4;
	if (sheen > 0.0) { float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); ALBEDO += sheen * (1.0 - r.b) * (0.5 + 0.5 * cos(6.283 * (f * 1.6 + vec3(0.0, 0.33, 0.67)))) * f * 0.03; }
#ifdef GULLET
	if (down > 0.5 && (!FRONT_FACING || raw.z > jaw_at.y + 0.01 * fang_at.z)) {                                            // the other side of its skin is wet flesh as well
		vec2 q = vec2(atan(raw.y - jaw_at.x, raw.x) / 6.2831853 * 5.0, raw.z / fang_at.z * 6.0); vec3 t = texture(flesh_a, q).rgb; ALBEDO = vec3(0.62, 0.20, 0.18) * (0.35 + 1.1 * dot(t, vec3(0.33))); NORMAL_MAP = texture(flesh_n, q).xyz; ROUGHNESS = 0.22; SPECULAR = 0.5; AO = 1.0; EMISSION = ALBEDO * vec3(0.030, 0.012, 0.010);
	}
#endif
}
