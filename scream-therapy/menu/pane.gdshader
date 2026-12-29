shader_type spatial;
render_mode depth_draw_never, specular_schlick_ggx;
// Old glass. fog is breath on it, from the wrong side.
uniform sampler2D dirt : source_color, filter_linear_mipmap_anisotropic;
uniform float fog = 0.0;
uniform float dirty = 1.0;
uniform vec2 mouth = vec2(0.52, 0.40);
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec4 d = texture(dirt, UV); vec2 p = (UV - mouth) * vec2(1.0, 1.25);
	float f = smoothstep(0.30 * fog + 0.02, 0.0, length(p) + 0.05 * (noise(UV * 9.0) - 0.5)) * smoothstep(0.0, 0.35, fog) * (0.75 + 0.25 * noise(UV * 160.0));
	ALBEDO = mix(d.rgb, vec3(0.72, 0.76, 0.76), f); ROUGHNESS = 0.12 + 0.6 * f; SPECULAR = 0.6; METALLIC = 0.0;
	ALPHA = clamp(d.a * dirty * 0.7 + f * 0.62 + 0.03, 0.0, 1.0);
}
