shader_type spatial;
render_mode blend_mix, cull_back, unshaded, shadows_disabled;
// A glass jar: only its edges, and the lamp sliding down its side.
uniform vec3 lamp = vec3(0.0, 1.8, -1.0);
uniform float strong = 1.0;
varying vec3 at; varying vec3 n;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 v = normalize(at - CAMERA_POSITION_WORLD), N = normalize(n); float e = pow(1.0 - clamp(abs(dot(N, v)), 0.0, 1.0), 2.5), k = max(dot(reflect(v, N), normalize(lamp - at)), 0.0);
	ALBEDO = mix(vec3(0.10, 0.12, 0.11), vec3(1.0, 0.86, 0.62), smoothstep(0.90, 0.98, k)) * (0.25 + 0.75 * strong); ALPHA = clamp(e * 0.45 + smoothstep(0.90, 0.99, k) * 0.7 * strong, 0.0, 0.85);
}
