shader_type spatial;
// Ploughed soil, with the lane across it and rough grass round the school.
uniform sampler2D soil_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wp.xz; float d = length(g); vec3 a = texture(soil_a, g * 0.8).rgb, b = texture(soil_a, g.yx * 0.137 + 0.3).rgb; vec3 q = texture(cloud, g * 0.021).rgb; float k = texture(cloud, g * 0.23).b;
	vec3 c = mix(a, a * b * 5.2, 0.45) * (0.70 + 0.55 * q.b); c = mix(vec3(dot(c, vec3(0.333))), c, 0.72) * 0.60; vec3 n = texture(soil_n, g * 0.8).rgb; float deep = 1.0 - smoothstep(10.0, 60.0, d);
	float wob = (q.r - 0.5) * 1.2; float lane = smoothstep(1.75, 1.35, abs(g.y + 24.0 + wob * 0.5)); float rut = smoothstep(0.32, 0.12, abs(abs(g.y + 24.0 + wob * 0.5) - 0.80)); vec3 track = mix(vec3(0.255, 0.215, 0.165), vec3(0.20, 0.165, 0.12), rut) * (0.7 + 0.6 * k); c = mix(c, track, lane * 0.9);
	float yard = max(smoothstep(6.3, 6.9, g.x) * smoothstep(-21.9, -21.3, g.y), smoothstep(-25.6, -26.4, g.y)); yard = max(yard, smoothstep(41.0, 42.5, g.y)); yard = max(yard, smoothstep(-20.2, -20.9, g.y) * (1.0 - lane)); vec3 grass = mix(vec3(0.115, 0.135, 0.062), vec3(0.190, 0.178, 0.096), q.g) * (0.55 + 0.9 * k); c = mix(c, grass, yard * 0.95);
	ALBEDO = c; NORMAL_MAP = n; NORMAL_MAP_DEPTH = 0.85 * deep * (1.0 - 0.5 * lane) + 0.12; ROUGHNESS = 0.93; SPECULAR = 0.18; AO = mix(1.0, texture(soil_r, g * 0.8).r, deep);
}
