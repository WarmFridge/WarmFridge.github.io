// The street lamp comes in between the curtains: one strip of light across the bed and up the wall, worked out instead of drawn with a shadow.
// Whoever walks through it takes a piece out of it.
uniform vec4 slit = vec4(-1.385, 0.012, 0.86, 2.02);     // where the gap is along the wall, half as wide as it is, its foot and its top
uniform vec3 post = vec3(-6.2, 3.3, -1.05);              // the lamp outside
uniform vec4 body = vec4(0.0, -50.0, 1.75, 0.20);        // somebody: x, z, how tall, how wide
uniform float street = 1.0;
const float GAP = -1.850;
vec3 lamplight(vec3 p, vec3 n) {
	if (street <= 0.0 || p.x < GAP + 0.03) return vec3(0.0);
	vec3 d = post - p; float t = (GAP - p.x) / d.x; vec3 q = p + d * t; float soft = 0.005 + 0.0085 * (p.x - GAP);
	float wet = 0.006 * sin(q.y * 23.0 - TIME * 0.6) + 0.004 * sin(q.y * 61.0 + TIME * 1.3);
	float e = abs(q.z - slit.x - wet), a = clamp((slit.y + soft - e) / (2.0 * soft), 0.0, 1.0) * min(slit.y / soft, 1.0) * smoothstep(slit.z - 0.03, slit.z + 0.03, q.y) * smoothstep(slit.w + 0.03, slit.w - 0.03, q.y);
	if (a <= 0.0) return vec3(0.0);
	vec2 u = d.xz / dot(d.xz, d.xz); float s = clamp(dot(body.xy - p.xz, u), 0.0, 1.0); vec2 c = p.xz + d.xz * s;
	a *= max(smoothstep(body.w * 0.75, body.w * 1.15, length(c - body.xy)), smoothstep(body.z - 0.08, body.z + 0.05, p.y + d.y * s));
	return vec3(1.0, 0.66, 0.34) * a * street * max(dot(n, normalize(d)), 0.0) * (0.80 + 0.20 * sin(q.y * 9.0 + TIME * 0.35));
}
