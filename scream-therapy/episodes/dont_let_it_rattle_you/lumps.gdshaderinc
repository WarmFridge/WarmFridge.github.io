// What lies under the cloth, and what is on its way under the floor. The same sums are in tent.gd.
uniform vec4 under[12];                  // points along the snake in the bag, and how thick it is there
uniform int unders = 0;
uniform vec4 root[14];                   // the same for the one below the floor
uniform int roots = 0;
uniform float now = 0.0;
uniform vec3 lean = vec3(0.0);           // how far the top of the tent has been pushed, and how much it shakes
uniform float zip = 1.0;                 // the slider: everything nearer to you than this is open
uniform float spread = 0.0;              // how far apart the two sides have fallen
uniform float breath = 0.0;

float over(vec2 a, vec2 b, vec2 p, out float t) { vec2 d = b - a; t = clamp(dot(p - a, d) / max(dot(d, d), 1e-6), 0.0, 1.0); return length(p - a - d * t); }
float smax(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (a - b) / k, 0.0, 1.0); return mix(b, a, h) + k * h * (1.0 - h); }
// How far the floor and everything on it is lifted here.
float lift_at(vec2 p) {
	float y = 0.0;
	for (int i = 0; i < roots - 1; i++) { float t, d = over(root[i].xz, root[i + 1].xz, p, t); vec4 q = mix(root[i], root[i + 1], t); float r = max(q.w, 0.001); y = smax(y, (q.y + r) - d * d / (2.6 * r), 0.03); }
	return max(y - 0.0075, 0.0);
}
// The cloth of the bag, where there is something in it.
float drape(vec2 p, float y) {
	for (int i = 0; i < unders - 1; i++) { float t, d = over(under[i].xz, under[i + 1].xz, p, t); vec4 q = mix(under[i], under[i + 1], t); if (q.w > 0.001) y = smax(y, q.y + q.w + 0.008 - d * d / (2.4 * q.w), 0.022); }
	return y;
}
// ... and how the two sides fall open.
float gap_at(float z) { return spread * smoothstep(0.0, 0.16, z - zip) * mix(0.55, 1.0, smoothstep(0.0, 0.40, z - zip)); }
vec3 open_at(vec3 p, float side) {
	float w = gap_at(p.z); if (w <= 0.0) return p; float x = abs(p.x), k = exp(-x / 0.10);
	p.x += side * w * k; p.y += -0.35 * w * k * k + 0.10 * w * exp(-pow(abs((x - 0.05) / 0.05), 2.0)); return p;
}
vec3 shaken(vec3 p) { float h = max(p.y, 0.0); p += vec3(lean.x, -0.18 * length(lean.xy) * h, lean.y) * h * (0.6 + 0.5 * h); p.x += lean.z * h * sin(now * 31.0 + p.z * 5.0) * 0.012; p.z += lean.z * h * sin(now * 27.0 + p.x * 4.0) * 0.010; return p; }
