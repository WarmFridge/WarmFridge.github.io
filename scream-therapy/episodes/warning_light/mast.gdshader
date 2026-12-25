shader_type spatial;
// The lattice: red and white bands, and it can bow in the middle.
#include "air.gdshaderinc"
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : repeat_enable, filter_linear_mipmap;
uniform vec3 bow = vec3(0.0);
varying float up; varying vec3 wp;
void vertex() { up = VERTEX.y; VERTEX += bow * sin(clamp(up / 300.0, 0.0, 1.0) * PI); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a = texture(tex_a, UV * vec2(1.0, 0.9)).rgb; vec3 r = texture(tex_r, UV * vec2(1.0, 0.9)).rgb; float paint = smoothstep(0.24, 0.42, min(a.r, a.b * 1.25)); float band = step(0.5, fract(up / 24.0)); a = mix(a, a * mix(vec3(1.0), vec3(0.80, 0.105, 0.060), paint), band);
	float far = distance(wp, CAMERA_POSITION_WORLD); float see = exp(-far * (0.0007 + 0.0014 * storm)); ALBEDO = a * see; NORMAL_MAP = texture(tex_n, UV * vec2(1.0, 0.9)).rgb; NORMAL_MAP_DEPTH = 0.8; ROUGHNESS = mix(r.g, 0.30, 0.8 * pour); METALLIC = r.b; EMISSION = ALBEDO * vec3(0.9, 1.0, 1.25) * flash + horizon(normalize(wp - CAMERA_POSITION_WORLD)) * (1.0 - see) * 0.7;
}
