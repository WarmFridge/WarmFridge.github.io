shader_type spatial;
render_mode depth_draw_never, specular_schlick_ggx, shadows_disabled;
// Water spreading over floorboards. It mirrors the window it came from.
uniform float reach = 0.0;              // how far it has got, metres
uniform float sill = 0.80;
uniform vec3 light : source_color = vec3(0.35, 0.68, 0.78);
varying vec3 at; varying vec3 eye_;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = VERTEX; eye_ = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
float rings(vec2 q, float t) { float d = length((q - vec2(0.0, 0.46)) * vec2(0.75, 1.0)); return sin(d * 46.0 - t * 13.0) * exp(-d * 2.4) * 0.6 + (noise(q * 9.0 + vec2(t * 0.9, -t * 1.3)) + noise(q * 19.0 - vec2(t * 1.9, t)) - 1.0) * 0.7; }
void fragment() {
	vec2 q = at.xz; vec2 o = (q - vec2(0.0, 0.42)) * vec2(0.86, q.y > 0.42 ? 0.72 : 1.35); float r = length(o) + 0.20 * (noise(q * vec2(6.5, 2.1)) - 0.5) + 0.10 * (noise(q * vec2(17.0, 5.0)) - 0.5); float in_ = reach - r; if (in_ < 0.0) { discard; }
	float t = TIME, e = 0.012, h = rings(q, t), hx = rings(q + vec2(e, 0.0), t), hz = rings(q + vec2(0.0, e), t); float rim = smoothstep(0.045, 0.0, in_); float calm = mix(0.30, 0.055, smoothstep(0.1, 0.9, length(q - vec2(0.0, 0.46)))); vec3 n = normalize(vec3((h - hx) * calm + rim * o.x * 0.5, 1.0, (h - hz) * calm + rim * o.y * 0.5));
	vec3 d = normalize(at - eye_), R = reflect(d, n); float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(-d, n), 0.0, 1.0), 4.0); vec3 glow_ = vec3(0.0);
	if (R.z < -0.02) { vec3 k = at + R * (at.z / -R.z); vec2 b = smoothstep(vec2(0.42, 0.62), vec2(0.34, 0.54), abs(vec2(k.x, k.y - sill - 0.58))); glow_ = light * b.x * b.y * mix(1.0, 0.45, smoothstep(-0.2, 0.2, k.y - sill - 0.44)); }
	ALBEDO = vec3(0.016, 0.026, 0.028); ROUGHNESS = 0.06; SPECULAR = 0.9; NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz); EMISSION = glow_ * (f * 3.2 + 0.05) + light * (rim * 0.05 + 0.006);
	ALPHA = clamp(smoothstep(0.0, 0.05, in_) * (0.44 + 0.5 * f + 0.10 * rim + 0.4 * dot(glow_, vec3(0.33)) * f), 0.0, 1.0);
}
