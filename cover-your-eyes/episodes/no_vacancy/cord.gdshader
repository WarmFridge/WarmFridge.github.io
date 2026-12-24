shader_type spatial;
// A coiled telephone cord through sixteen points.
uniform vec3 pts[16];
vec3 at(float t) { float f = clamp(t, 0.0, 0.9999) * 15.0; int i = int(f); f -= float(i); vec3 a = pts[max(i - 1, 0)], b = pts[i], c = pts[min(i + 1, 15)], d = pts[min(i + 2, 15)]; return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f); }
vec3 coil(float t) { vec3 p = at(t), f = normalize(at(min(t + 0.02, 1.0)) - at(max(t - 0.02, 0.0)) + vec3(1e-6)); vec3 x = normalize(cross(f, vec3(0.31, 0.11, 0.94))); vec3 y = cross(f, x); float a = t * 6.2832 * 46.0; return p + (x * cos(a) + y * sin(a)) * 0.0062 * smoothstep(0.0, 0.04, min(t, 1.0 - t)); }
void vertex() { float t = UV.y; vec3 p = coil(t), f = normalize(coil(t + 0.0008) - coil(t - 0.0008) + vec3(1e-7)); vec3 x = normalize(cross(f, vec3(0.13, 0.95, 0.27))); vec3 y = cross(f, x); float a = UV.x * 6.2832; NORMAL = x * cos(a) + y * sin(a); VERTEX = p + NORMAL * 0.0018; }
void fragment() { ALBEDO = vec3(0.30, 0.26, 0.18); ROUGHNESS = 0.55; }
