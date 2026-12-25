// The sheet over you, and the blood that falls short of him.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.17, 0.25, 0.24);
uniform float amount = 0.0;
uniform vec3 source = vec3(-0.3, 0.8, -0.2);                                   // where it comes from, and how far it gets
uniform float reach = 0.45;
varying vec3 at;
#include "res://core/spat.gdshaderinc"
void vertex() { at = VERTEX; }
void fragment() {
	vec2 q = vec2(at.x * 0.9 + at.y * 0.45, at.z * 0.9 - at.y * 0.35), k = q / 0.050; float w = texture(weave, k).r; vec3 c = texture(skin, UV).rgb * tint * (0.86 + 0.22 * w); ROUGHNESS = 0.95; SPECULAR = 0.25;
	if (amount > 0.0) {
		float near_ = 1.0 - smoothstep(reach * 0.15, reach, length(at - source)); float b = near_ > 0.0 ? spat(q + 0.07, amount * near_, 0.10) : 0.0;
		c = in_blood(c, b); ROUGHNESS = mix(ROUGHNESS, 0.42, smoothstep(0.1, 0.5, b));
	}
	ALBEDO = c; NORMAL_MAP = vec3(0.5 + (texture(weave, k + vec2(0.012, 0.0)).r - w) * 0.35, 0.5 + (texture(weave, k + vec2(0.0, 0.012)).r - w) * 0.35, 1.0); NORMAL_MAP_DEPTH = 0.5;
}
