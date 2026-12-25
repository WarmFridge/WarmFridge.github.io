shader_type spatial;
// A flex, or a thin clear tube, through sixteen points. fill: how far along it the blood has come.
uniform vec3 pts[16];
uniform float r = 0.0030;
uniform vec3 skin : source_color = vec3(0.15, 0.15, 0.15);
uniform float fill = -1.0;
uniform float rough = 0.5;
vec3 at(float t) { float f = clamp(t, 0.0, 0.9999) * 15.0; int i = int(f); f -= float(i); vec3 a = pts[max(i - 1, 0)], b = pts[i], c = pts[min(i + 1, 15)], d = pts[min(i + 2, 15)]; return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f); }
void vertex() { vec3 p = at(UV.y), f = normalize(at(min(UV.y + 0.01, 1.0)) - at(max(UV.y - 0.01, 0.0)) + vec3(1e-6)); vec3 x = normalize(cross(f, vec3(0.31, 0.11, 0.94))), y = cross(f, x); float a = UV.x * 6.2832; NORMAL = x * cos(a) + y * sin(a); VERTEX = p + NORMAL * r; }
void fragment() {
	float b = smoothstep(fill + 0.004, fill - 0.004, UV.y) * step(0.0, fill); float gap = step(fract(UV.y * 9.0 - TIME * 0.35), 0.03) * step(UV.y, fill - 0.1);         // a bubble goes along now and then
	ALBEDO = mix(skin, vec3(0.095, 0.004, 0.003), b * (1.0 - 0.8 * gap)); ROUGHNESS = rough; SPECULAR = 0.6;
}
