shader_type spatial;
// Everything in the house: a baked surface, the shade in the corners, and how high the water has been.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_r : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shade : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float depth = 1.0;
uniform float through = 0.0;             // a lampshade with the lamp on, or the bulb itself
uniform vec3 warm = vec3(1.0, 0.70, 0.38);
uniform vec3 lift = vec3(0.0);           // light from round the corner, for a room that is only seen from another one
uniform float wet = -9.0;                // everything below this has been under water
varying vec3 where;
void vertex() { where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 r = texture(tex_r, UV).rgb, c = texture(tex_a, UV).rgb * tint; float s = texture(shade, UV2).r;
	float w = smoothstep(wet + 0.035, wet - 0.02, where.y + 0.012 * sin(where.x * 7.0 + where.z * 5.0));
	c *= mix(vec3(1.0), vec3(0.50, 0.46, 0.40), w);
	ALBEDO = c; NORMAL_MAP = texture(tex_n, UV).xyz; NORMAL_MAP_DEPTH = depth * mix(1.0, 0.6, w); AO = r.r * s; AO_LIGHT_AFFECT = 0.45; ROUGHNESS = mix(r.g, 0.16, w * 0.85); METALLIC = r.b;
	EMISSION = c * warm * through + c * s * lift;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
