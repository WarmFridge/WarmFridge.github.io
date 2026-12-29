shader_type spatial;
render_mode unshaded, cull_disabled;
// The eighth window. A candle stands on the sill inside, and as long as it burns there is nothing to be seen behind it. When it goes out your eyes get used to the dark:
// then there is a room, with a door in the far wall that stands open, and it is not always empty.
uniform float room_up = 1.0;                 // 0 before the room comes to life
uniform mat4 to_window;                      // world to window: x along the sill, y up from the sill, z out through the glass
uniform float used = 0.0;                    // how far your eyes have got used to it
uniform float fire = 0.0;                    // how much light the candle gives
uniform vec3 spot = vec3(0.0, 0.0, 9.0);     // where he is: along the wall, how much he stoops, how far behind the glass. Beyond 8 there is nobody
uniform float side = 0.0;                    // he holds his head to one side
uniform sampler2D man : filter_linear_mipmap, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
const float FLOOR = -0.80, TOP = 1.62, FAR = 3.3, WIDE = 1.75, HALL = 2.3; const vec2 DOOR = vec2(0.36, 0.43); const vec3 NIGHT = vec3(0.40, 0.47, 0.58);          // the middle of the door, and half as wide as it is
void fragment() {
	vec3 eye = (to_window * vec4(CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, 1.0)).xyz; vec3 q = (to_window * vec4(wp, 1.0)).xyz; vec3 d = normalize(q - eye); d.z = max(d.z, 0.02);
	// what the ray meets first: the far wall, the floor, the ceiling or a side
	float tb = (FAR - eye.z) / d.z, tf = d.y < 0.0 ? (FLOOR - eye.y) / d.y : 1e4, tc = d.y > 0.0 ? (TOP - eye.y) / d.y : 1e4, ts = (sign(d.x) * WIDE - eye.x) / (abs(d.x) < 1e-4 ? 1e-4 : d.x); float t = min(min(tb, tf), min(tc, ts)); vec3 p = eye + d * t; vec3 c;
	float dim = 0.0; vec2 e = vec2(abs(p.x - DOOR.x) - DOOR.y, p.y - 1.20); float hole = max(e.x, e.y);
	if (t == tb) {
		if (hole < 0.0) {                                                                    // a passage, and at its end a small window with a blind that is almost down
			float te = (FAR + HALL - eye.z) / d.z, tw = (DOOR.x + sign(d.x) * 0.60 - eye.x) / (abs(d.x) < 1e-4 ? 1e-4 : d.x); if (tw < tb) tw = 1e4; float u = min(min(te, tw), min(tf, tc)); vec3 h = eye + d * u; vec3 w = vec3(DOOR.x + 0.14, 0.98, FAR + HALL); float n = 0.85 + 0.30 * noise(h.xy * vec2(9.0, 2.0) + h.z * 3.0);
			if (u == te) { vec2 r = abs(h.xy - w.xy) - vec2(0.17, 0.26); float in_ = smoothstep(0.006, -0.006, max(r.x, r.y)); dim = 0.42 * exp(-0.75 * length(h.xy - w.xy)) * n + in_ * mix(0.16, 0.95, smoothstep(0.90, 0.885, h.y)) * smoothstep(0.004, 0.012, abs(h.x - w.x)); }
			else dim = 0.46 * n * exp(-0.55 * (w.z - h.z)) * (u == tf ? 1.3 * smoothstep(0.55, 0.10, abs(h.x - w.x)) + 0.25 : 1.0);
			dim *= smoothstep(0.0, -0.010, hole);
		} else { dim = 0.085 * (0.82 + 0.18 * smoothstep(0.42, 0.50, abs(fract(p.x * 6.5) - 0.5))) * (0.75 + 0.45 * noise(p.xy * 5.0)); float f = step(hole, 0.095); dim = mix(dim, 0.15 * (0.8 + 0.4 * noise(p.xy * vec2(40.0, 3.0))) * smoothstep(0.095, 0.080, hole) * (0.75 + 0.25 * step(0.012, abs(hole - 0.045))), f); }
	} else if (t == tf) {                                                                    // the light from the door on the boards
		vec2 l = vec2((p.x - DOOR.x) / (DOOR.y + 0.16 * (FAR - p.z)), (FAR - p.z)); dim = 0.060 + 0.24 * smoothstep(1.0, 0.72, abs(l.x)) * exp(-l.y * 0.95); dim *= 0.72 + 0.28 * smoothstep(0.02, 0.05, abs(fract(p.x * 6.0) - 0.5) * 2.0) * (0.7 + 0.5 * noise(p.xz * vec2(30.0, 2.0)));
	} else if (t == tc) dim = 0.045; else dim = 0.060 + 0.05 * exp(-(FAR - p.z) * 0.9);
	c = NIGHT * dim;
	if (spot.z < 8.0) {
		float k = (spot.z - eye.z) / d.z; vec3 m = eye + d * k; float lean = 0.012 * sin(TIME * 0.55); vec2 uv = vec2((m.x - spot.x - lean * (m.y + 0.8)) / 0.99 + 0.5, 1.0 - (m.y + spot.y - FLOOR) / 1.98);
		if (t > k && uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {
			vec4 s = texture(man, uv); float a = mix(s.r, s.g, side), l = mix(s.b, s.a, side); float near = smoothstep(3.0, 0.5, spot.z);
			c = mix(c, NIGHT * (0.003 + l * l * mix(0.03, 0.62, near * near)), a);
		}
	}
	vec3 glare = vec3(1.0, 0.55, 0.22) * 0.0035 * fire;                                      // with the flame in front of it all you get is black
	ALBEDO = (c * mix(0.006, 1.0, used) * (1.0 - 0.985 * clamp(fire * 2.0, 0.0, 1.0)) + glare) * room_up;
}
