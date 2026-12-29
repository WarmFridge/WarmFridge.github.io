shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A bar printed the way the title is: a thin frame that has lost a little ink, and red that soaks along inside it.
uniform float up = 0.0;
uniform float much = 0.0;               // 0 to 1
const vec2 SIZE = vec2(0.92, 0.046);
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = (UV - 0.5) * SIZE, h = SIZE * 0.5 - vec2(0.004); float px = max(fwidth(p.x), 0.0004) * 0.9;
	float bite = 0.0011 * (noise(p * 420.0) - 0.5) + 0.0008 * (noise(p * 1300.0) - 0.5);
	float box = max(abs(p.x) - h.x, abs(p.y) - h.y) + bite, line = smoothstep(px, -px, abs(box + 0.0016) - 0.0014) * (0.55 + 0.45 * smoothstep(0.25, 0.5, noise(p * 180.0 + 7.0)));
	float in_box = max(abs(p.x) - h.x + 0.0062, abs(p.y) - h.y + 0.0062) + bite;
	float end = mix(-h.x + 0.0062, h.x - 0.0062, much) + (0.010 * (noise(vec2(p.y * 150.0, TIME * 0.7)) - 0.5) + 0.006 * (noise(vec2(p.y * 480.0, 3.0)) - 0.5)) * smoothstep(0.0, 0.02, much) * smoothstep(1.0, 0.97, much);
	float ink = smoothstep(px, -px, in_box) * smoothstep(px, -px, p.x - end) * step(0.0005, much) * (0.80 + 0.20 * smoothstep(0.2, 0.55, noise(p * vec2(60.0, 260.0))));
	float wet = smoothstep(0.018, 0.0, end - p.x) * step(p.x, end);
	vec3 red = mix(vec3(0.40, 0.010, 0.014), vec3(0.72, 0.030, 0.030), wet);
	ALBEDO = mix(vec3(0.46, 0.42, 0.35), red, ink); ALPHA = max(line * 0.75, ink) * up;
}
