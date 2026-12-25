shader_type spatial;
// The curly cord from the pouch on your belt to the radio. UV.x goes round it, UV.y along it.
uniform vec3 a; uniform vec3 b; uniform float whole = 1.05;
varying float shine;
vec3 mid(float t) { float slack = sqrt(max(whole * whole - dot(b - a, b - a), 0.0)); return mix(a, b, t) - vec3(0.0, 0.36 * slack * 4.0 * t * (1.0 - t) * 0.55, 0.0); }
void vertex() {
	float t = UV.y, w = 6.2831853 * 30.0; vec3 f = normalize(mid(t + 0.02) - mid(t - 0.02) + vec3(1e-6)), x = normalize(cross(f, abs(f.x) < 0.8 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0))), y = cross(f, x);
	float r = 0.0062 * smoothstep(0.0, 0.05, t) * smoothstep(1.0, 0.95, t); vec3 out_ = x * cos(w * t) + y * sin(w * t), way = normalize(f * max(length(b - a), 0.12) + (-x * sin(w * t) + y * cos(w * t)) * r * w);
	vec3 n0 = normalize(out_ - way * dot(out_, way)), n1 = cross(way, n0); float g = UV.x * 6.2831853; NORMAL = n0 * cos(g) + n1 * sin(g); VERTEX = mid(t) + out_ * r + NORMAL * 0.0019; TANGENT = way; BINORMAL = cross(NORMAL, way);
}
void fragment() { ALBEDO = vec3(0.022, 0.022, 0.020); ROUGHNESS = 0.42; }
