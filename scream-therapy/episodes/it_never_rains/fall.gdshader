shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Water on its way down: over the stairs, in through the window, out of a crack. UV.x across, UV.y along it in metres.
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;
uniform float amount = 0.0;
uniform float front = 99.0;              // how far it has come
uniform float speed = 2.0;
uniform float sweep = 0.0;               // a jet: how hard it comes out, in m/s
uniform vec3 aim = vec3(-1.0, 0.0, 0.0);
uniform float bright = 0.0;
varying float way;
void vertex() { way = UV.y; if (sweep > 0.0) { float t = UV.y; VERTEX += aim * sweep * t * COLOR.r - vec3(0.0, 4.9 * t * t, 0.0) + vec3(0.03, 0.02, 0.05) * sin(now * vec3(17.0, 23.0, 13.0) + UV.xyx * 9.0) * t * COLOR.g; way = t * 2.6; } }
void fragment() {
	vec2 q = vec2(UV2.x, way); float a = texture(sea, vec2(q.x * 1.9, q.y * 0.42 - now * speed * 0.42)).b, b = texture(sea, vec2(q.x * 5.3 + 0.3, q.y * 0.95 - now * speed * 0.95 * 1.15)).a, c = texture(sea, vec2(q.x * 0.9, q.y * 0.2 - now * speed * 0.2 * 0.9)).g;
	float s = a * 0.55 + b * 0.45, body = smoothstep(0.62 - 0.52 * amount, 0.80 - 0.42 * amount, s + 0.15 * (c - 0.5)); float foam = smoothstep(0.50, 0.78, s) * (0.4 + 0.6 * COLOR.b), side = smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.95, UV.x);
	float lead = smoothstep(0.0, 0.25, front - way + 0.35 * (b - 0.5)); vec3 n = normalize(NORMAL + 0.5 * (TANGENT * (a - 0.5) + BINORMAL * (b - 0.5)) * 2.0); NORMAL = FRONT_FACING ? n : -n;
	ALBEDO = mix(vec3(0.110, 0.086, 0.052), vec3(0.56, 0.54, 0.47), foam); ROUGHNESS = mix(0.08, 0.6, foam); SPECULAR = 0.6; EMISSION = ALBEDO * bright; ALPHA = clamp(body * (0.55 + 0.45 * foam), 0.0, 0.95) * side * lead * step(0.001, amount);
}
