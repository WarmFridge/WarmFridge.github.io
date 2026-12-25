shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Chain link. Drawn line by line, and melts into an even haze further off instead of flickering.
#include "air.gdshaderinc"
varying vec3 wp; varying vec2 at;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 n = abs(NORMAL); at = vec2(n.x > n.z ? VERTEX.z : VERTEX.x, VERTEX.y); }
float line(float x, float w) { float f = fwidth(x); float d = abs(fract(x) - 0.5); float sharp = clamp((w * 0.5 - d) / max(f, 1e-4) + 0.5, 0.0, 1.0) * min(1.0, w / max(f, 1e-4) + 0.5); return mix(sharp, w, smoothstep(0.35, 0.9, f)); }
void fragment() {
	vec2 q = at + vec2(0.004 * sin(at.y * 125.0), 0.004 * sin(at.x * 125.0)); float a = max(line((q.x + q.y) / 0.072, 0.075), line((q.x - q.y) / 0.072, 0.075));
	vec3 d = wp - CAMERA_POSITION_WORLD; float r = length(d); ALBEDO = through_air(vec3(0.30, 0.30, 0.295) * (skylight() * 0.8 + sunlight() * 0.45), r, d / r); ALPHA = a * 0.95;
}
