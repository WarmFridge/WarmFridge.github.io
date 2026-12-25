shader_type spatial;
// A mirror that has nearly gone: the room behind you, dim, through brown spots and a black edge.
uniform sampler2D tile : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 lo = vec3(-1.25, 0.0, -1.45);
uniform vec3 hi = vec3(1.15, 2.35, -0.05);
uniform vec3 lamp = vec3(-0.10, 2.02, -0.62);
uniform float lit = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec3 r = vec3(-v.x, v.y, v.z); r += vec3(1e-5);
	vec3 k = max((lo - wp) / r, (hi - wp) / r); float t = min(k.x, min(k.y, k.z)); vec3 q = wp + r * t; vec2 u = k.x <= t ? q.zy : k.y <= t ? q.xz : q.xy;
	vec3 c = k.y <= t ? vec3(0.10, 0.075, 0.045) : textureLod(tile, vec2(u.x, -u.y) / 1.2, 3.0).rgb; float far = distance(q, lamp); c *= 0.62 / (0.25 + far * far);
	float near = length(cross(r, lamp - wp)); c += vec3(1.0, 0.80, 0.50) * smoothstep(0.075, 0.03, near) * 2.4 + vec3(0.5, 0.36, 0.18) * 0.02 / (near * near + 0.03);
	vec2 e = abs(UV - 0.5) * 2.0; vec3 d = texture(dirt, UV * 0.7 + 0.1).rgb; float m = clamp(dot(d, vec3(0.333)) * 5.9, 0.0, 1.0); float gone = smoothstep(0.72, 1.10, max(e.x, e.y) + (0.5 - m) * 0.9); gone = max(gone, smoothstep(0.30, 0.18, m) * 0.8);
	ALBEDO = vec3(0.02, 0.016, 0.011) + 0.05 * d; ROUGHNESS = 0.25; SPECULAR = 0.5; EMISSION = c * vec3(0.80, 0.84, 0.74) * lit * (1.0 - 0.93 * gone) * 0.75;
}
