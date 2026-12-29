// The body: every scale is worked out here, so that they stay sharp however close it comes, and each takes its one colour from snake_skins.
uniform sampler2D skins : source_color, filter_nearest, repeat_disable;
uniform sampler2D skins_far : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tile_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tile_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tile_id : filter_nearest, repeat_enable;
uniform vec4 count = vec4(27.0, 256.0, 27.0, 0.13);          // scales across and along, columns in the picture, and how much of the way round is belly
uniform float sheen = 0.0;
uniform vec3 tint = vec3(1.0);
#include "snake.gdshaderinc"
const float WIDE = 48.0, KINDS = 9.0;
void vertex() { int me = int(INSTANCE_CUSTOM.x + 0.5); skin_of = state(me, 0).w; stretched = state(me, 9).x; vec3 v = VERTEX, n = NORMAL, t = TANGENT; float g = dot(cross(NORMAL, TANGENT), BINORMAL) < 0.0 ? -1.0 : 1.0; bend(me, v, n, t, COLOR, 1.0); VERTEX = v; NORMAL = n; TANGENT = t; BINORMAL = cross(n, t) * g; }
void fragment() {
#ifdef GULLET
	if (down > 0.5 && in_there((gullet * INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) discard;
#endif
	// where it turns its head sharply the skin faces another way than the ring it belongs to: there, go by the skin itself
	vec3 skin = cross(dFdx(VERTEX), dFdy(VERTEX)); skin *= sign(dot(skin, VIEW)) / max(length(skin), 1e-9); NORMAL = normalize(mix(NORMAL, skin, smoothstep(0.75, 0.25, dot(NORMAL, skin))));
	float b = count.w, u = UV.x, belly = step(u, b) + step(1.0 - b, u); vec2 q = vec2((u - b) / (1.0 - 2.0 * b) * count.x, UV.y * count.y); float far = smoothstep(0.35, 0.9, max(fwidth(q.x), fwidth(q.y)));
	vec2 id = floor(texture(tile_id, vec2(q.x * 0.5, q.y)).rg * vec2(4.0, 8.0) + 0.5) - vec2(1.0, 3.0), cell = vec2(floor(q.x * 0.5) * 2.0, floor(q.y)) + vec2(id.x, id.y * 0.5);
	vec2 at = vec2((clamp(cell.x, 0.0, count.x - 1.0) + 0.5) / count.x * count.z, (cell.y + 0.25) / count.y), at2 = vec2(clamp(q.x / count.x, 0.0, 1.0) * count.z, UV.y); float o = skin_of * WIDE + 2.0;
	vec3 c = mix(texture(skins, vec2((o + at.x) / (WIDE * KINDS), at.y)).rgb, texture(skins_far, vec2((o + at2.x) / (WIDE * KINDS), at2.y)).rgb, far), r = texture(tile_r, vec2(q.x * 0.5, q.y)).rgb, n = texture(tile_n, vec2(q.x * 0.5, q.y)).xyz; float gap = 1.0 - r.r;
	if (belly > 0.5) {
		float k = fract(q.y), w = u < 0.5 ? u / b : (1.0 - u) / b; c = texture(skins, vec2((o + 40.0 + 4.0 * fract(floor(q.y) * 0.618 + step(0.5, u) * 0.0)) / (WIDE * KINDS), (floor(q.y) + 0.5) / count.y)).rgb;
		float e = smoothstep(0.0, 0.12, k) * smoothstep(1.0, 0.93, k); r = vec3(mix(0.35 + 0.65 * e, 0.85, far), 0.34, 0.5); n = vec3(0.5, 0.5 + (1.0 - far) * (0.30 * smoothstep(0.80, 1.0, k) - 0.22 * smoothstep(0.16, 0.0, k)), 1.0); c *= mix(1.0, 0.72, smoothstep(0.75, 1.0, w)); gap = 0.0;
	}
	c = mix(c, vec3(0.62, 0.50, 0.44), clamp(stretched, 0.0, 0.8) * gap); ALBEDO = c * tint * mix(0.30, 1.0, r.r); NORMAL_MAP = n; NORMAL_MAP_DEPTH = 1.0; ROUGHNESS = clamp(r.g - 0.10, 0.18, 1.0); SPECULAR = 0.42; AO = mix(1.0, r.r, 0.6); AO_LIGHT_AFFECT = 0.5;
#ifdef GULLET
	EMISSION = ALBEDO * vec3(0.075, 0.068, 0.056) * mix(1.0, 0.45, belly);            // what light there is under the chin of one this size comes back up off the ground
#endif
	if (sheen > 0.0) { float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); ALBEDO += sheen * (0.5 + 0.5 * cos(6.283 * (f * 1.6 + vec3(0.0, 0.33, 0.67)))) * f * (0.4 + r.b) * 0.035; }       // like petrol on water
}
