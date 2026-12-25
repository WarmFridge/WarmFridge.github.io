shader_type spatial;
// A thin cord through twenty-four points, end to end in a ring. UV.x goes round the cord, UV.y along it.
uniform vec3 pts[24]; uniform float thick = 0.0042; uniform vec3 tint : source_color = vec3(0.62, 0.55, 0.42);
varying vec2 q;
vec3 at(float t) { float f = fract(t) * 24.0; int i = int(f) % 24; f = fract(f); vec3 a = pts[(i + 23) % 24], b = pts[i], c = pts[(i + 1) % 24], d = pts[(i + 2) % 24]; return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f); }
void vertex() {
	vec3 p = at(UV.y), f = normalize(at(UV.y + 0.006) - at(UV.y - 0.006) + vec3(1e-6)); vec3 x = normalize(cross(f, abs(f.z) < 0.8 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0))), y = cross(f, x); float a = UV.x * 6.2831853; vec3 n = x * cos(a) + y * sin(a);
	VERTEX = p + n * thick; NORMAL = n; TANGENT = f; BINORMAL = cross(n, f); q = vec2(UV.x, UV.y);
}
void fragment() {
	float lay = fract(q.x * 3.0 + q.y * 46.0); float up = sin(lay * 3.14159); ALBEDO = tint * (0.42 + 0.66 * sqrt(up)); ROUGHNESS = 0.92; SPECULAR = 0.15; NORMAL = normalize(NORMAL + normalize(TANGENT) * cos(lay * 3.14159) * 0.45);
}
