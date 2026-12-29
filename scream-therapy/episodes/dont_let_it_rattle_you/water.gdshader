shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "night.gdshaderinc"
// Black water. It holds what is above it upside down: the mist, the trunks, the moon in pieces, and any light there is.
varying vec3 w;
uniform vec4 swim[6]; uniform int swims = 0;   // what swims in it: where its nose is, and which way it goes
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(float x) { return fract(sin(x * 91.7) * 43758.5); }
void fragment() {
	vec2 p = w.xz; float t = now; float far = max(-w.z, 1.0);
	vec2 g = vec2(cos(p.x * 3.1 + p.y * 1.3 + t * 0.7) + 0.7 * cos(p.x * 7.3 - p.y * 2.1 - t * 1.1) + 0.5 * cos(p.y * 11.0 + p.x * 4.0 + t * 1.6), cos(p.y * 5.3 + t * 0.9) + 0.8 * cos(p.y * 9.7 - p.x * 3.0 - t * 1.3)) * 0.016;
	for (int i = 0; i < swims; i++) {          // two lines that run out behind it, and a little water pushed up before its chin
		vec2 q = p - swim[i].xy, d = swim[i].zw; float back = -dot(q, d), s = q.x * d.y - q.y * d.x, o = (abs(s) - max(back, 0.0) * 0.36) / 0.016; if (back < -0.06 || back > 1.4) continue;
		float e = exp(-o * o) * smoothstep(-0.03, 0.05, back) * exp(-back * 1.7); g += vec2(d.y, -d.x) * sign(s) * o * e * 0.55 + d * exp(-dot(q, q) / 0.0009) * 0.25;
	}
	vec3 v = normalize(w - CAMERA_POSITION_WORLD); vec3 n = normalize(vec3(g.x, 1.0, g.y)); vec3 r = reflect(v, n); r.y = abs(r.y); float f = 0.06 + 0.94 * pow(1.0 - max(dot(-v, n), 0.0), 4.0);
	vec3 c = mix(MIST * 0.8, vec3(0.085, 0.118, 0.160), smoothstep(0.10, 0.34, r.y)) * moon; vec3 m = normalize(vec3(0.10, 0.30, -1.0)); float s = max(dot(r, m), 0.0); c += vec3(0.80, 0.90, 1.0) * moon * (pow(s, 900.0) * 1.5 + pow(s, 60.0) * 0.045);
	for (int i = 0; i < 3; i++) if (search[i].w > 0.0) { vec2 a = w.xz + r.xz * (search[i].z - w.z) / min(r.z, -0.01); float hx = a.x - search[i].x; c += vec3(1.0, 0.95, 0.82) * search[i].w * (exp(-hx * hx * 1.6) * 0.30 * exp(-abs(r.y * 9.0 - 0.5)) ); }
	vec3 fl = vec3(-1.10, 0.05, -3.60) - w; c += vec3(1.0, 0.42, 0.12) * fire * pow(max(dot(r, normalize(fl)), 0.0), 24.0) * 0.5; c += torch * pow(max(dot(-v, n), 0.0), 1.0) * 0.02 * exp(-pow(abs(p.x / (0.6 + 0.4 * far)), 2.0)) / (1.0 + far * 0.2);
	ALBEDO = in_mist(vec3(0.003, 0.005, 0.005) + c * f, w);
}
