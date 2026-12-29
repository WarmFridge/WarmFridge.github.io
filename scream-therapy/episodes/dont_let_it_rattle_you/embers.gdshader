shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix;
#include "night.gdshaderinc"
// Where the fire was: ash, and what still glows in it when the wind goes over.
varying vec3 w; varying vec2 k;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float nz(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { k = UV - 0.5; VERTEX.y += 0.030 * exp(-dot(k, k) * 22.0) - 0.06 * smoothstep(0.34, 0.5, length(k)); w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = length(k) * 2.0, a = nz(w.xz * 34.0), b = nz(w.xz * 88.0 + 7.0); float hot = smoothstep(0.52, 0.85, a * 0.65 + b * 0.5) * smoothstep(0.95, 0.25, r) * (0.55 + 0.45 * sin(now * 1.3 + a * 20.0));
	vec3 c = mix(vec3(0.030, 0.028, 0.027), vec3(0.17, 0.16, 0.15), b * a) * lit_here(w, vec3(0.0, 1.0, 0.0)) + vec3(1.0, 0.24, 0.035) * hot * (0.35 + 1.4 * fire); ALBEDO = in_mist(c, w); ALPHA = smoothstep(1.0, 0.72, r + 0.22 * a);
}
