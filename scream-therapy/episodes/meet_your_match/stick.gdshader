shader_type spatial;
// A match, from your fingers (y = 0) to its head. It burns from the head down, and what has burned curls up.
uniform float burned = 0.0;               // 0 new, 1 down to your fingers
uniform float ember = 0.0;
uniform float curl = 0.0;
varying vec3 q;
const float LONG = 0.046;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { q = VERTEX; float a = max(VERTEX.y - LONG * (1.0 - burned), 0.0); VERTEX.x += curl * a * a * 16.0; VERTEX.y -= curl * a * a * 7.0; VERTEX.xz *= 1.0 - 0.35 * smoothstep(0.0, 0.004, a) * step(q.y, LONG - 0.004); }
void fragment() {
	float edge = LONG * (1.0 - burned) + 0.0012 * (h(floor(q.xz * 3000.0)) - 0.5), head = smoothstep(LONG - 0.0052, LONG - 0.0044, q.y);
	vec3 c = mix(vec3(0.60, 0.44, 0.25) * (0.86 + 0.20 * h(vec2(floor(q.x * 5000.0), floor(q.z * 5000.0)))), vec3(0.30, 0.045, 0.030), head);
	float black = burned > 0.0 ? smoothstep(edge - 0.0035, edge + 0.0005, q.y) : 0.0; c = mix(c, vec3(0.32, 0.17, 0.07), burned > 0.0 ? smoothstep(edge - 0.008, edge - 0.002, q.y) * (1.0 - black) : 0.0);
	ALBEDO = mix(c, vec3(0.012, 0.011, 0.012), black); ROUGHNESS = mix(0.75, 0.55, black);
	EMISSION = vec3(1.0, 0.24, 0.05) * ember * black * (0.35 + 1.4 * smoothstep(0.010, 0.0, abs(q.y - edge - 0.004)) + 0.6 * head);
}
