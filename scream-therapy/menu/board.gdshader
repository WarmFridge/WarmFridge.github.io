shader_type spatial;
// A name painted on two old boards.
uniform sampler2D ink : filter_linear_mipmap_anisotropic;                       // red the name, green the small print, blue how worn it is
uniform sampler2D wood_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 part = vec4(0.0, 0.0, 0.5, 0.166667);
uniform float board = 0.0;
uniform float awake = 0.0;              // 1 while you look at it
uniform float ready = 1.0;              // 0 for a window that does not open yet
uniform float room_up = 1.0;
void fragment() {
	vec2 g = vec2((board + 0.06 + UV.y * 1.88) / 8.0, UV.x * 0.92 + board * 0.37); vec3 w = texture(wood_a, g).rgb, m = texture(wood_n, g).rgb; vec3 k = texture(ink, part.xy + UV * part.zw).rgb; float gap = smoothstep(0.012, 0.004, abs(UV.y - 0.5));
	float grain = smoothstep(0.10, 0.36, dot(w, vec3(0.333))); float a = k.r * (1.0 - 0.80 * k.b) * mix(0.72, 1.0, grain), b = k.g * (1.0 - 0.35 * k.b); a *= 1.0 - gap * 0.8;
	vec3 big = mix(vec3(0.30, 0.27, 0.23), vec3(0.83, 0.755, 0.60), ready), small = mix(vec3(0.46, 0.42, 0.34), vec3(0.76, 0.68, 0.53), ready); vec3 c = w * vec3(0.40, 0.345, 0.31) * (1.0 - 0.75 * gap); c = mix(mix(c, big, a), small, b);
	ALBEDO = c; ROUGHNESS = 0.82; SPECULAR = 0.25; NORMAL_MAP = vec3(m.g, m.r, m.b); NORMAL_MAP_DEPTH = 0.9; EMISSION = (big * a + small * b) * (0.045 + 0.46 * awake) * mix(0.45, 1.0, ready) * room_up;
}
