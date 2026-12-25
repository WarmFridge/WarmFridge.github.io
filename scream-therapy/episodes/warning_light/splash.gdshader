shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Drops bursting on the bars in front of you.
uniform float amount = 0.0; uniform float now = 0.0; uniform float at = 0.0; uniform float flash = 0.0;
varying float a; varying flat float turn;
void vertex() {
	float s = INSTANCE_CUSTOM.w; float t = now * (6.0 + 3.0 * s) + s * 31.0; float n = floor(t); float f = t - n; vec3 r = fract(sin(vec3(n * 12.9898 + s * 78.233, n * 39.346 + s * 11.135, n * 73.156 + s * 52.235)) * 43758.5453);
	float bar = floor(at / 0.30) + floor(r.y * 7.0) + 1.0; float rung = bar * 0.30 - 1.35; float real = step(bar, 35.0) * step(0.0, bar); vec3 p = vec3(0.20 + (r.x - 0.5) * 0.36, rung + 0.017, -1.14 + (r.z - 0.5) * 0.02);
	if (r.z > 0.72) { p = vec3(r.x > 0.5 ? 0.385 : 0.015, at + r.y * 2.2 - 1.35, -1.14); real = step(p.y, 9.33); }
	mat4 inv = inverse(MODELVIEW_MATRIX); vec3 right = inv[0].xyz, up = inv[1].xyz; float size = mix(0.008, 0.034, f); turn = r.x * 6.28; a = (1.0 - f) * step(s, amount) * 0.8 * real;
	VERTEX = p + (right * VERTEX.x + up * (VERTEX.y + 0.35)) * size;
}
void fragment() { vec2 q = UV * 2.0 - 1.0; q.y = -q.y; float r = length(q - vec2(0.0, -0.6)); float g = atan(q.x, q.y + 0.6); float ray = pow(0.5 + 0.5 * cos(g * 5.0 + turn), 5.0) * (0.55 + 0.45 * sin(g * 3.0 + turn * 2.0)) * smoothstep(1.7, 0.9, abs(g)); ALBEDO = vec3(0.42, 0.47, 0.55) * (1.0 + 2.0 * flash) * a * smoothstep(1.35, 0.6, r) * smoothstep(0.15, 0.8, r) * ray; ALPHA = 1.0; }
