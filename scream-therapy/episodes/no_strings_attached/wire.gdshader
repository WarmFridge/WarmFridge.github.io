shader_type spatial;
// The cord of an old telephone, wound with cloth, through sixteen points.
uniform vec3 pts[16];
vec3 at(float t) { float f = clamp(t, 0.0, 0.9999) * 15.0; int i = int(f); f -= float(i); vec3 a = pts[max(i - 1, 0)], b = pts[i], c = pts[min(i + 1, 15)], d = pts[min(i + 2, 15)]; return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f); }
void vertex() { float t = UV.y; vec3 f = normalize(at(t + 0.01) - at(t - 0.01) + vec3(1e-6)), x = normalize(cross(f, vec3(0.13, 0.31, 0.94))), y = cross(f, x); float a = UV.x * 6.2832; NORMAL = x * cos(a) + y * sin(a); VERTEX = at(t) + NORMAL * 0.0027; }
void fragment() { float s = 0.5 + 0.5 * sin(UV.y * 900.0 + UV.x * 12.5664); ALBEDO = mix(vec3(0.075, 0.045, 0.028), vec3(0.145, 0.095, 0.055), s); ROUGHNESS = 0.9; SPECULAR = 0.2; }
