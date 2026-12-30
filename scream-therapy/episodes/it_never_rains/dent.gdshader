shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A dent in the lid of a washer. The light comes from the window, so the side towards it is in the shade and the far side catches it; in the middle the enamel is off.
uniform float dim = 0.2;
varying float seed;
void vertex() { seed = INSTANCE_CUSTOM.x; }
void fragment() {
	vec2 q = (UV - 0.5) * 2.0; float a = atan(q.y, q.x), r = length(q) * (1.0 + 0.10 * sin(a * 3.0 + seed * 20.0) + 0.06 * sin(a * 7.0 + seed * 50.0)), bowl = smoothstep(1.0, 0.72, r) * smoothstep(0.12, 0.62, r), side = q.x / max(length(q), 0.01);
	float chip = smoothstep(0.30, 0.25, length(q - vec2(0.10 * sin(seed * 31.0), 0.10 * cos(seed * 17.0))) * (1.0 + 0.30 * sin(a * 2.0 + seed * 90.0) + 0.14 * sin(a * 5.0 + seed * 37.0) + 0.08 * sin(a * 9.0 - seed * 61.0))); vec3 c = mix(vec3(0.02), vec3(0.95, 0.98, 1.0) * dim, step(side, 0.0)); c = mix(c, vec3(0.030, 0.026, 0.024), chip); ALBEDO = c; ALPHA = max(bowl * abs(side) * 0.62, chip * 0.9);
}
