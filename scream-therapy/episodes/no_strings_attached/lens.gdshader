shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Her spectacles. The lamp slides over them when she moves her head, and for a moment she has no eyes.
uniform vec3 lamp = vec3(0.0, 1.5, 0.0);
uniform vec3 colour : source_color = vec3(1.0, 0.80, 0.52);
uniform float strong = 1.0;
varying vec3 at; varying vec3 n;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec2 q = VERTEX.xz * 24.0; n = normalize(mat3(MODEL_MATRIX) * vec3(q.x * 0.36, 1.0, q.y * 0.36)); }
void fragment() {
	vec3 v = normalize(at - CAMERA_POSITION_WORLD), N = normalize(n); N *= -sign(dot(N, v)); vec3 r = reflect(v, N); float k = max(dot(r, normalize(lamp - at)), 0.0); float f = 0.05 + 0.6 * pow(1.0 - abs(dot(N, v)), 4.0);
	ALBEDO = colour; ALPHA = clamp((smoothstep(0.90, 0.985, k) * 0.85 + pow(k, 6.0) * 0.12 + f * 0.25) * strong, 0.0, 0.92);
}
