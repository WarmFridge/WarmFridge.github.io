shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, ambient_light_disabled;
// One small flame. It always stands upright, leans away from where it is being carried, and is dark round the wick.
uniform float size = 0.0;                 // 0 out, 1 burning, more while it flares up
uniform vec2 lean = vec2(0.0);            // to the side of the picture, and how restless
uniform float seed = 0.0;
varying vec2 uv;
float h(float a) { return fract(sin(a * 91.7) * 43758.5); }
float n(float a) { float i = floor(a), f = fract(a); return mix(h(i), h(i + 1.0), f * f * (3.0 - 2.0 * f)); }
void vertex() {
	uv = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); vec3 at = MODEL_MATRIX[3].xyz, up = vec3(0.0, 1.0, 0.0), to = normalize(CAMERA_POSITION_WORLD - at), x = normalize(cross(up, to)); float s = size * length(MODEL_MATRIX[0].xyz);
	vec3 w = at + (x * uv.x * 0.0175 + normalize(up + to * max(to.y, 0.0) * -0.9) * (uv.y - 0.10) * 0.060) * s + to * 0.002;
	VERTEX = w; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float y = uv.y, t = TIME * (1.0 + 1.5 * lean.y) + seed; float sway = lean.x * y * y * 1.4 + (n(t * 5.0) - 0.5) * 0.35 * y * y + (n(t * 13.0 - y * 3.0) - 0.5) * 0.22 * y * (0.4 + lean.y);
	float high = 0.86 + 0.12 * n(t * 7.0 + 4.0) - 0.25 * lean.y * n(t * 17.0), v = clamp(y / high, 0.0, 1.0), w = 0.70 * sqrt(clamp(v + 0.015, 0.0, 1.0)) * pow(1.0 - v, 0.72) * 1.55;
	float d = abs(uv.x - sway) / max(w, 0.001), body = smoothstep(1.0, 0.45, d) * step(y, high), hot = smoothstep(0.80, 0.10, d) * smoothstep(0.16, 0.42, v) * smoothstep(1.05, 0.55, v);
	float wick = smoothstep(0.55, 0.15, d) * smoothstep(0.34, 0.08, v), blue = smoothstep(0.30, 0.04, v) * smoothstep(1.05, 0.70, d) * smoothstep(0.15, 0.75, d);
	vec3 c = vec3(1.0, 0.40, 0.07) * body * smoothstep(0.02, 0.30, v) * 0.95 + vec3(1.0, 0.80, 0.42) * hot * 2.1; c *= 1.0 - 0.80 * wick; c += vec3(0.08, 0.20, 0.85) * blue * 0.55;
	ALBEDO = c * smoothstep(0.0, 0.25, size); ALPHA = 1.0;
}
