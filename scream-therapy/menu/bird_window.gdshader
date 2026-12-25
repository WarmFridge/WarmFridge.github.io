shader_type spatial;
render_mode unshaded, cull_disabled;
// The fifth window: a flat field, a pale evening, two wires. There are a few more on them whenever you look back.
uniform float room_up = 1.0;                 // 0 before the room comes to life
uniform mat4 to_window;                 // world to window: x along the sill, y up from the sill, z out through the glass
uniform float awake = 0.0;              // 1 while you look at it
uniform float many = 0.10;              // how full the wires are
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * noise(p); p = p * 2.03 + 17.1; a *= 0.5; } return s; }
float oval(vec2 p, vec2 c, vec2 r, float turn) { p -= c; p = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p; return length(p / r); }
void fragment() {
	vec3 eye = (to_window * vec4(CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, 1.0)).xyz;
	vec3 q = (to_window * vec4(wp, 1.0)).xyz; vec3 d = normalize(q - eye); vec2 a = vec2(d.x, d.y) / max(d.z, 0.2);
	vec3 c = mix(vec3(0.62, 0.55, 0.38), vec3(0.34, 0.37, 0.37), smoothstep(-0.05, 0.30, a.y)); c = mix(c, vec3(0.17, 0.21, 0.25), smoothstep(0.20, 0.85, a.y)); c *= 0.82 + 0.36 * fbm(vec2(a.x * 1.3 + TIME * 0.006, a.y * 4.5));
	float h = -0.075 + 0.010 * noise(vec2(a.x * 3.0, 1.0)); vec2 g = vec2(a.x / max(h - a.y, 0.004), 1.0 / max(h - a.y, 0.004)); float row = 0.5 + 0.5 * sin(g.x * 9.0); vec3 soil = mix(vec3(0.085, 0.068, 0.055), vec3(0.150, 0.120, 0.090), row * smoothstep(60.0, 8.0, g.y)); c = mix(c, soil, smoothstep(0.002, -0.002, a.y - h)); float hedge = h + 0.012 + 0.012 * noise(vec2(a.x * 60.0, 4.0)); c = mix(c, vec3(0.075, 0.072, 0.060), smoothstep(0.002, -0.002, a.y - hedge) * step(h - 0.002, a.y));
	for (int i = 0; i < 2; i++) {
		float f = float(i); float w = 0.20 + 0.105 * f + 0.045 * (a.x - 0.1 * f) * (a.x - 0.1 * f) + (0.030 - 0.055 * f) * a.x; float aa = max(fwidth(a.y), 0.0008); c = mix(c, vec3(0.035, 0.036, 0.042), smoothstep(aa * 1.6, 0.0, abs(a.y - w)) * 0.85);
		float cell = 0.036; float n = floor(a.x / cell); float r = hash(vec2(n, 3.0 + f)); vec2 p = vec2(fract(a.x / cell) - 0.5 + (hash(vec2(n, 9.0 + f)) - 0.5) * 0.3, (a.y - w) / cell);
		if (r < many) { float s = hash(vec2(n, 5.0)) > 0.5 ? 1.0 : -1.0; p.x *= s; float k = 1.0 + 0.15 * hash(vec2(n, 6.0)); p /= k; float nod = 0.03 * step(0.8, hash(vec2(n, floor(TIME * 1.4 + r * 9.0)))); float b = min(min(oval(p, vec2(0.0, 0.27), vec2(0.125, 0.25), 0.35), oval(p, vec2(-0.085 - nod, 0.56), vec2(0.082, 0.078), 0.0)), min(oval(p, vec2(-0.175 - nod, 0.545), vec2(0.075, 0.026), 0.05), oval(p, vec2(0.105, 0.02), vec2(0.045, 0.20), 0.35))); c = mix(c, vec3(0.022, 0.022, 0.028), smoothstep(1.12, 0.92, b)); }
	}
	ALBEDO = (c * (0.50 + 0.36 * awake)) * room_up;
}
