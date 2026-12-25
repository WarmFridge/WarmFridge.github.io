shader_type spatial;
render_mode cull_disabled;
// One feeler: a hundred little beads along a curve, thinner and thinner, never quite still. UV.x: how far along, UV.y: round it.
uniform vec3 p0; uniform vec3 p1; uniform vec3 p2; uniform vec3 p3;       // the curve, in the world
uniform float now = 0.0;
uniform float thick = 0.0036;
uniform float shown = 1.0;              // how much of it is out
uniform float clip = -9.0;
varying float dark;
varying float up;
vec3 at(float t) { float s = 1.0 - t; vec3 c = p0 * s * s * s + p1 * 3.0 * s * s * t + p2 * 3.0 * s * t * t + p3 * t * t * t; float l = distance(p0, p3) * t * t; return c + vec3(sin(now * 6.1 + t * 5.0), sin(now * 7.7 + t * 6.5 + 1.0), sin(now * 5.3 + t * 5.5 + 2.0)) * l * 0.045 + vec3(sin(now * 31.0 + t * 20.0), cos(now * 27.0 + t * 17.0), 0.0) * l * 0.004; }
void vertex() {
	float t = UV.x * shown; vec3 c = at(t), f = normalize(at(t + 0.01) - c + vec3(1e-6)); vec3 x = normalize(cross(f, vec3(0.31, 0.91, 0.27))), y = cross(x, f); float a = UV.y * 6.2831853; vec3 n = x * cos(a) + y * sin(a);
	float bead = 0.80 + 0.28 * sin(UV.x * 520.0); float r = thick * mix(1.0, 0.16, pow(t, 0.7)) * (t < 0.035 ? 1.9 : bead); vec3 w = c + n * r;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * n); dark = 0.55 + 0.45 * sin(UV.x * 520.0); up = w.y;
}
void fragment() { if (up < clip) discard; ALBEDO = vec3(0.20, 0.085, 0.035) * (0.45 + 0.75 * dark); ROUGHNESS = 0.32; SPECULAR = 0.6; }
