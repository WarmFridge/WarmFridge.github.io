shader_type spatial;
render_mode unshaded, cull_disabled;
// The third window: open country just after sunset, and one small red light a long way up.
uniform float room_up = 1.0;                 // 0 before the room comes to life
uniform mat4 to_window;                 // world to window: x along the sill, y up from the sill, z out through the glass
uniform float awake = 0.0;              // 1 while you look at it
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * noise(p); p = p * 2.03 + 17.1; a *= 0.5; } return s; }
void fragment() {
	vec3 eye = (to_window * vec4(CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, 1.0)).xyz;
	vec3 q = (to_window * vec4(wp, 1.0)).xyz; vec3 d = normalize(q - eye); float t = TIME; vec2 a = vec2(d.x, d.y) / max(d.z, 0.2);
	vec3 c = mix(vec3(0.86, 0.40, 0.17), vec3(0.30, 0.25, 0.34), smoothstep(-0.02, 0.22, a.y)); c = mix(c, vec3(0.055, 0.085, 0.17), smoothstep(0.12, 0.75, a.y));
	float cl = fbm(vec2(a.x * 1.6 + t * 0.010, a.y * 6.5)); c = mix(c, mix(vec3(0.42, 0.17, 0.13), vec3(0.045, 0.055, 0.10), smoothstep(0.02, 0.45, a.y)), smoothstep(0.50, 0.78, cl) * smoothstep(0.02, 0.14, a.y) * 0.85);
	// hills, one behind the other, and hedges on the near one
	for (int i = 0; i < 3; i++) {
		float f = float(i); float h = -0.030 - 0.055 * f + 0.045 * noise(vec2(a.x * (1.6 + f) + f * 9.0, f)) + (i == 2 ? 0.020 * noise(vec2(a.x * 38.0, 3.0)) * step(0.45, noise(vec2(a.x * 5.0, 8.0))) : 0.0);
		vec3 hill = mix(vec3(0.20, 0.13, 0.15), vec3(0.020, 0.024, 0.030), f / 2.0); c = mix(c, hill, smoothstep(0.004, -0.004, a.y - h));
	}
	float win = smoothstep(0.0040, 0.0015, length((a - vec2(-0.21, -0.098)) * vec2(1.0, 1.0))); c += vec3(1.0, 0.65, 0.25) * win * 0.9;
	// the light. It comes and goes slowly, and it is far higher than anything ought to be
	vec2 r = a - vec2(0.082, 0.205); float on = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(t * 1.9)); float e = length(r);
	c += vec3(1.0, 0.09, 0.05) * on * (smoothstep(0.0055, 0.0025, e) * 1.6 + exp(-e * 60.0) * 0.55 + exp(-e * 14.0) * 0.13) * (0.75 + 0.55 * awake);
	float haze = smoothstep(0.42, 0.62, fbm(a * 3.0 + vec2(t * 0.05, 0.0))); c = mix(c, vec3(0.085, 0.085, 0.13), haze * awake * 0.45 * smoothstep(0.10, 0.40, a.y));
	ALBEDO = (c * (0.80 + 0.30 * awake)) * room_up;
}
