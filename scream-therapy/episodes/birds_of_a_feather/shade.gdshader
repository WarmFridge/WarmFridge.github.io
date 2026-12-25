shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// The long shadow of a bird on the ground, from a low sun or from a pair of headlights.
uniform vec3 sun = vec3(0.0, 0.2, 1.0);
uniform float day = 0.0;
uniform vec3 lamp = vec3(0.0, -99.0, 0.0);
uniform vec3 beam = vec3(0.0, 0.0, 1.0);
uniform float power = 0.0;
uniform float pitch = 0.76;
varying float t; varying float x; varying float k;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float on = length(MODEL_MATRIX[0].xyz); vec3 r = o - lamp; float d = length(r); float lit = power * smoothstep(0.80, 0.93, dot(r / max(d, 0.01), beam)) * smoothstep(75.0, 12.0, d);
	vec2 to = normalize(r.xz + 0.0001); float L = clamp(d * 0.37, 0.4, 4.5); k = lit * 0.85; if (day > lit) { to = -normalize(sun.xz); L = min(0.27 * length(sun.xz) / max(sun.y, 0.02), 3.6); k = day * 0.62 * smoothstep(7.8, 8.4, length(o.xz)); }
	t = 0.5 - VERTEX.z; x = VERTEX.x * 2.0; vec2 q = o.xz + to * (t * L - 0.05) + vec2(-to.y, to.x) * x * mix(0.13, 0.13 + 0.030 * L, t); float furrow = step(-20.0, q.y) * step(q.x, 6.0); float y = o.y + 0.062 * (cos(6.28318 * q.x / pitch) - cos(6.28318 * o.x / pitch)) * furrow + 0.022;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(q.x, y, q.y, 1.0)).xyz; if (on < 0.5 || k < 0.01) { VERTEX = vec3(0.0, 90000.0, 0.0); }
}
void fragment() {
	float w = mix(0.14, 0.72, smoothstep(0.10, 0.30, t)) * mix(1.0, 0.45, smoothstep(0.62, 0.78, t)); float soft = 0.10 + 0.32 * t; ALBEDO = vec3(0.004, 0.004, 0.006); ALPHA = k * smoothstep(w + soft, w - soft * 0.5, abs(x)) * smoothstep(1.0, 0.80, t);
}
