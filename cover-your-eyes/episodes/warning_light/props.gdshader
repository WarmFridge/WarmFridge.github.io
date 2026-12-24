shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Trees, houses, the hut and the van. The colour comes from a list, u says which.
#include "air.gdshaderinc"
varying vec3 wp; varying vec3 n; varying flat vec3 col; varying float shade; varying float lamp;
const vec3 C[16] = {vec3(1.0), vec3(0.120, 0.155, 0.065), vec3(0.165, 0.165, 0.070), vec3(0.56, 0.50, 0.42), vec3(0.44, 0.41, 0.36), vec3(0.42, 0.24, 0.17), vec3(0.33, 0.17, 0.12), vec3(0.17, 0.175, 0.19), vec3(0.235, 0.275, 0.235), vec3(0.24, 0.24, 0.23), vec3(0.30, 0.13, 0.09), vec3(0.62, 0.61, 0.56), vec3(0.05, 0.065, 0.075), vec3(0.042), vec3(0.42, 0.30, 0.06), vec3(1.0, 0.70, 0.36)};
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); int i = int(UV.x * 16.0); col = C[i]; shade = UV.y; lamp = i == 15 ? 1.0 : 0.0; }
void fragment() {
	vec3 d = wp - CAMERA_POSITION_WORLD; float r = length(d); vec3 k = normalize(n); vec3 sun = normalize(vec3(SUN_XZ.x, 0.30, SUN_XZ.y));
	vec3 c = col * shade * (skylight() * (0.62 + 0.38 * k.y) + sunlight() * max(dot(k, sun), 0.0)); c = mix(c, col * (0.55 + 0.9 * dusk), lamp); ALBEDO = through_air(c, r, d / r);
}
