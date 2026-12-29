shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, shadows_disabled;
// Water over the stairs. UV.y is how many seconds the water has been under way when it gets there, so every lump of it keeps its shape, falls faster and faster off each stair, and breaks on the next.
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;
uniform float amount = 0.0;
uniform float front = 0.0;               // the first of it has been under way for this long
uniform float level = -1.0;
uniform float bright = 0.0;
uniform vec3 door = vec3(0.0);           // the light behind it
varying float x; varying float t; varying vec3 wp;
float lump(float u, float s) { return textureLod(sea, vec2(u * 1.1 + 0.13 * sin(s * 0.9), s * 0.50), 0.0).b * 0.62 + textureLod(sea, vec2(u * 3.3 + 0.4, s * 1.45), 0.0).a * 0.38; }
void vertex() {
	x = UV2.x; t = UV.y; float s = now - t, h = lump(x, s), edge = UV.x * 2.0 - 1.0, first = exp(-pow(abs((front - t) * 4.5), 2.0));
	VERTEX += NORMAL * (amount * (0.008 + 0.050 * smoothstep(0.30, 0.75, h)) + 0.045 * first) + vec3(0.0, 0.012, 0.010) * COLOR.r * h * amount; VERTEX.x -= edge * 0.075 * textureLod(sea, vec2(sign(edge) * 0.3, s * 1.2), 0.0).a; wp = VERTEX;
}
void fragment() {
	float s = now - t; if (t > front + 0.10 * texture(sea, vec2(x * 2.0, now)).b || wp.y < level - 0.02) discard;
	const vec2 e = vec2(0.012, 0.022); float h = lump(x, s), dx = lump(x + e.x, s) - lump(x - e.x, s), ds = lump(x, s - e.y) - lump(x, s + e.y), fine = texture(sea, vec2(x * 8.0, s * 3.4)).g, grain = texture(sea, vec2(x * 19.0, s * 7.0)).b, first = exp(-pow(abs((front - t) * 3.0), 2.0));
	float broken = (0.25 + 0.75 * COLOR.b) * smoothstep(0.36, 0.64, h * 0.45 + fine * 0.55) + first * 0.8 * smoothstep(0.35, 0.6, fine), foam = clamp(broken * (0.45 + 0.9 * smoothstep(0.35, 0.65, grain)), 0.0, 1.0);
	vec3 n = normalize(NORMAL * 1.0 - TANGENT * (dx * 2.8 + (fine - 0.5) * 0.35) - BINORMAL * (ds * 1.6 + (grain - 0.5) * 0.25)); NORMAL = FRONT_FACING ? n : -n;
	float body = smoothstep(0.30 - 0.22 * amount, 0.44 - 0.22 * amount, h + 0.10 * (fine - 0.5)), side = smoothstep(0.0, 0.03, UV.x) * smoothstep(1.0, 0.97, UV.x);
	vec3 v = normalize(-VERTEX); float rim = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), 3.0); ALBEDO = mix(vec3(0.150, 0.112, 0.066) * (0.6 + 0.9 * h), vec3(0.215, 0.185, 0.135), foam * 0.85); ROUGHNESS = mix(0.16, 0.85, foam); SPECULAR = 0.45; EMISSION = ALBEDO * (bright + 0.035) + ALBEDO * door * (0.30 + 0.9 * h * h) * (1.0 - 0.55 * COLOR.b) + door * rim * (1.0 - foam) * 0.05; ALPHA = clamp(body * mix(0.62, 0.95, max(foam, smoothstep(0.40, 0.62, h))), 0.0, 1.0) * side * step(0.001, amount);
}
