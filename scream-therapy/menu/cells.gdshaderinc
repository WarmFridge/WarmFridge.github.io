// Holes close together, no two the same, with something in some of them. All measures in metres on the wall, x to the right and y up. See menu/holes_window.gdshader.
vec2 jit(vec2 i) { return fract(sin(vec2(dot(i, vec2(127.1, 311.7)), dot(i, vec2(269.5, 183.3)))) * 43758.5453); }
float ruff(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(jit(i).x, jit(i + vec2(1, 0)).x, f.x), mix(jit(i + vec2(0, 1)).x, jit(i + vec2(1, 1)).x, f.x), f.y); }
vec2 seat(vec2 i, float pitch) { vec2 r = jit(i); return (i + vec2(0.5 * mod(i.y, 2.0), 0.0) + (r - 0.5) * 0.36) * vec2(pitch, pitch * 0.87); }
float mouth(vec2 i) { return 0.24 + 0.22 * jit(i + 17.0).x; }                                 // how wide, for a pitch of one
// The nearest one: which, and how far past its edge (negative inside), and the same for the next, which tells where the wall between them is.
void nearest(vec2 p, float pitch, out vec2 id, out float far, out float next) {
	vec2 g = p / vec2(pitch, pitch * 0.87); far = 9.0; next = 9.0; id = vec2(0.0); float row = floor(g.y + 0.5);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		float r = row + float(y); vec2 i = vec2(floor(g.x - 0.5 * mod(r, 2.0) + 0.5) + float(x), r); vec2 q = p - seat(i, pitch); float a = atan(q.y, q.x); vec2 w = jit(i + 5.0) * 6.28;
		float d = length(q) - pitch * mouth(i) * (1.0 + 0.09 * sin(2.0 * a + w.x) + 0.06 * sin(3.0 * a + w.y)); if (d < far) { next = far; far = d; id = i; } else if (d < next) next = d;
	}
}
// Looking into one of them. q is seen from its middle, v is the way you look (z negative, into the wall). Returns how deep you see, and x of who: 0 the wall of the hole, 1 the one who lives there.
float into(vec2 q, vec3 v, float r, float deep, float up, float t, vec2 seed, out vec3 who) {
	float a = max(dot(v.xy, v.xy), 1e-6), b = dot(q, v.xy), c = dot(q, q) - r * r * 1.35, far = min((-b + sqrt(max(b * b - a * c, 0.0))) / a, -deep / v.z); who = vec3(0.0);
	if (up > -0.5) {
		float g = r * 0.74; vec3 m = vec3(r * 0.16 * sin(t * (1.3 + seed.x) + seed.y * 6.0), r * 0.16 * cos(t * (1.1 + seed.y) + seed.x * 6.0), mix(-deep * 0.62, -g * 0.55, up)), o = vec3(q, 0.0) - m; float h = dot(o, v), k = h * h - dot(o, o) + g * g;
		if (k > 0.0) { float s = -h - sqrt(k); vec3 n = (o + v * s) / g; if (s < far && s > -g) { who = vec3(1.0, length(n.xy - 0.18 * vec2(sin(t * 0.9 + seed.x * 9.0), cos(t * 0.7 + seed.y * 9.0))), n.y); return max(-v.z * s, 0.0); } }
	}
	return -v.z * far;
}
