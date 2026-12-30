shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Out of the breaker box, all at once.
uniform float now = 0.0; uniform float hit = -99.0; uniform float much = 0.0; uniform vec3 from = vec3(-1.18, 1.42, -3.55); uniform float low_ = 0.02;          // what they land on: the floor, or the water
varying float a;
void vertex() {
	float s = INSTANCE_CUSTOM.w, t = (now - hit) / (0.45 + 0.8 * s), f = clamp(t, 0.0, 1.0), k = f * (0.45 + 0.8 * s); vec3 r = INSTANCE_CUSTOM.xyz - 0.5; vec3 v = vec3(r.x * 4.0 + 0.8, 1.6 + r.y * 4.4, 1.5 + abs(r.z) * 5.0) * (0.4 + 0.6 * s), p = from + vec3(r.y, r.z, 0.0) * 0.18 + v * k + vec3(0.0, -4.9 * k * k, 0.0); v.y -= 9.8 * k; float low = step(p.y, low_); p.y = max(p.y, low_);
	vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz, y = normalize(mix(v, vec3(v.x, 0.0, v.z), low)), x = normalize(cross(p - cam, y)); a = (1.0 - f) * step(0.0, t) * step(t, 1.0) * step(s, much); VERTEX = p + x * VERTEX.x * 0.008 + y * VERTEX.y * (0.02 + 0.016 * length(v));
}
void fragment() { ALBEDO = mix(vec3(1.0, 0.28, 0.04), vec3(1.0, 0.90, 0.70), a) * a * 3.0 * (1.0 - abs(UV.x - 0.5) * 2.0); ALPHA = 1.0; }
