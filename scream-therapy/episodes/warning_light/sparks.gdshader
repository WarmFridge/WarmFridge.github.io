shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Steel on steel: sparks off the four rollers of the lift.
uniform float amount = 0.0; uniform float now = 0.0; uniform float speed = 0.0;
varying float a;
void vertex() {
	float s = INSTANCE_CUSTOM.w; float t = now * (1.7 + s) + s * 17.0; float n = floor(t); float f = t - n; vec3 r = fract(sin(vec3(n * 12.9898 + s * 78.233, n * 39.346 + s * 11.135, n * 73.156 + s * 52.235)) * 43758.5453) - 0.5;
	vec3 from = vec3(0.62, INSTANCE_CUSTOM.x > 0.5 ? 1.85 : 0.25, INSTANCE_CUSTOM.y > 0.5 ? 0.52 : -0.52); vec3 v = vec3(r.x * 2.6 - 0.5, 1.6 + r.y * 2.0 + min(speed, 14.0), r.z * 2.6); vec3 p = from + v * f * 0.5 + vec3(0.0, -4.9 * f * f * 0.25, 0.0);
	vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec3 y = normalize(v + vec3(0.0, -4.9 * f * 0.5, 0.0)); vec3 x = normalize(cross(p - cam, y)); a = (1.0 - f) * step(s, amount);
	VERTEX = p + x * VERTEX.x * 0.007 * max(1.0, distance(p, cam) * 0.4) + y * VERTEX.y * (0.05 + 0.010 * length(v));
}
void fragment() { ALBEDO = mix(vec3(1.0, 0.28, 0.04), vec3(1.0, 0.85, 0.5), a) * a * 2.2 * (1.0 - abs(UV.x - 0.5) * 2.0); ALPHA = 1.0; }
