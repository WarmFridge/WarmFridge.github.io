shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// The living room window, when it comes in: every splinter starts where it was in the pane, and most of them come at you.
uniform float t = 0.0;
uniform float flash = 0.0;
uniform vec3 eye = vec3(0.0);            // your face
varying vec3 edge;
varying float bright;
mat3 turn(vec3 a, float r) { float c = cos(r), s = sin(r), k = 1.0 - c; return mat3(vec3(c + a.x * a.x * k, a.y * a.x * k + a.z * s, a.z * a.x * k - a.y * s), vec3(a.x * a.y * k - a.z * s, c + a.y * a.y * k, a.z * a.y * k + a.x * s), vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, c + a.z * a.z * k)); }
void vertex() {
	vec3 mid = CUSTOM0.xyz; vec4 r = COLOR; float go = max(t - 0.030 * length(mid.xy - vec2(1.42, 1.50)), 0.0);     // it gives way in the middle first
	vec3 v = normalize(eye + (r.xyz - 0.5) * vec3(2.6, 1.7, 0.5) - mid) * mix(9.0, 18.0, r.w * r.w); vec3 a = normalize(r.yzx - 0.5 + 0.001); mat3 b = turn(a, go * mix(8.0, 34.0, r.x));
	VERTEX = mid + b * (VERTEX - mid) + v * go - vec3(0.0, 4.9 * go * go, 0.0); NORMAL = b * vec3(0.0, 0.0, 1.0); edge = vec3(UV, 1.0 - UV.x - UV.y); bright = 0.6 + 0.8 * r.z;
}
void fragment() {
	// a broken edge is bright where the light runs along it, and that is never all the way round. The rest you only see because it bends what is behind it
	vec3 e = smoothstep(vec3(0.050), vec3(0.004), edge) * fract(bright * vec3(7.1, 13.7, 23.3)); float rim = max(max(e.x, e.y), e.z) * smoothstep(0.0, 0.35, fract(edge.x * 1.7 + edge.y * 2.3 + bright * 5.0));
	vec3 v = normalize(VIEW), n = normalize(NORMAL); float slant = 1.0 - abs(dot(v, n)); float glint = pow(clamp(abs(dot(n, normalize(vec3(0.35, 0.55, 0.75)))), 0.0, 1.0), 14.0) * step(1.0, bright);
	float body = 0.10 + 0.32 * slant * slant * bright + 0.05 * smoothstep(0.3, 0.7, fract(edge.x * 3.0 + edge.z * 2.0 + bright * 3.0)); ALBEDO = vec3(0.42, 0.52, 0.51); ROUGHNESS = 0.05; SPECULAR = 0.9;
	EMISSION = vec3(0.66, 0.77, 0.86) * (0.03 + flash * (0.30 * body + 0.62 * rim + 0.85 * glint)); ALPHA = clamp(body + 0.62 * rim + 0.80 * glint, 0.0, 0.97) * smoothstep(0.0, 0.02, t + 0.004);
}
