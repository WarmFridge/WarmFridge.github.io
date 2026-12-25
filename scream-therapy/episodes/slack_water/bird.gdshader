shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A gull. Its wings move by how far out they are, in two joints. UV: how light, and what it is (see gull() in tools/build_water_props.py).
#include "water.gdshaderinc"
uniform float now = 0.0;
uniform float phase = 0.0;
uniform float hard = 0.4;
varying vec3 n;
void vertex() {
	float s = sign(VERTEX.x), out_ = abs(VERTEX.x); float w = smoothstep(0.03, 0.10, out_); float t = now * mix(3.0, 9.0, hard) + phase * 6.0; float beat = mix(smoothstep(0.35, 0.75, sin(now * 0.31 + phase * 17.0)), 1.0, smoothstep(0.4, 0.9, hard));      // a few strokes, and then it glides
	float a = 0.10 + (0.10 + 0.62 * hard) * beat * sin(t), b = a - 0.16 + (0.10 + 0.50 * hard) * beat * sin(t - 0.9); float inner = min(out_, 0.33), outer = max(out_ - 0.33, 0.0);
	vec2 at = vec2(cos(a), sin(a)) * inner + vec2(cos(b), sin(b)) * outer; float r = out_ > 0.33 ? b : a; VERTEX = mix(VERTEX, vec3(s * at.x, VERTEX.y + at.y, VERTEX.z + 0.10 * outer * beat * cos(t)), w);
	NORMAL = normalize(mix(NORMAL, vec3(NORMAL.x * cos(r) - s * NORMAL.y * sin(r), NORMAL.y * cos(r) + s * NORMAL.x * sin(r), NORMAL.z), w)); n = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 c = UV.y < 0.125 ? vec3(0.80, 0.80, 0.78) : UV.y < 0.375 ? vec3(0.30, 0.335, 0.37) : UV.y < 0.625 ? vec3(0.045) : vec3(0.75, 0.42, 0.05); vec3 q = normalize(n); if (!FRONT_FACING) q = -q;
	float under = max(-q.y, 0.0) * 0.25;                                                                        // light comes up from the sea, and through the wings
	ALBEDO = c * UV.x * (vec3(1.0, 0.93, 0.82) * max(dot(q, SUN), 0.0) * 0.95 + vec3(0.30, 0.38, 0.45) * (0.75 + 0.25 * q.y) + vec3(0.12, 0.17, 0.17) * under);
}
