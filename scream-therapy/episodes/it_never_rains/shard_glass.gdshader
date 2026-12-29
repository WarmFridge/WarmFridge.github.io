shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;
// Window glass. You see the edges of it, and what it throws back at you, and not much else.
#include "weather.gdshaderinc"
uniform float bloody = 0.0;
varying vec3 lp; varying vec3 wp; varying vec3 wn; varying float edge;
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; edge = COLOR.r; }
void fragment() {
	vec3 d = normalize(wp - CAMERA_POSITION_WORLD), n = normalize(wn); if (dot(n, d) > 0.0) n = -n; float f = pow(1.0 - clamp(-dot(n, d), 0.0, 1.0), 4.0); vec3 r = reflect(d, n), back = sky(vec3(r.x, abs(r.y) + 0.05, r.z));
	float k = texture(cloud, lp.xz * 13.0).r, red = bloody > 0.0 ? smoothstep(bloody + 0.005, bloody - 0.005, lp.z + (k - 0.5) * 0.045) : 0.0; vec3 rim = vec3(0.30, 0.52, 0.46) * (0.30 + 1.6 * flash) + back * 0.6;
	vec3 c = mix(back * 1.6 + vec3(0.012, 0.020, 0.018), rim, edge); float a = mix(0.10 + 0.75 * f + 0.10 * smoothstep(0.55, 0.75, k), 0.90, edge);
	ALBEDO = mix(vec3(0.0), vec3(0.20, 0.004, 0.003), red); EMISSION = c * (1.0 - 0.85 * red); ALPHA = mix(a, 0.88, red * 0.9); ROUGHNESS = 0.08; SPECULAR = 0.6;
}
