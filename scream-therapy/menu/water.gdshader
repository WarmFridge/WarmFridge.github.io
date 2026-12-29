shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx, shadows_disabled;
// The sea coming in: a sheet that runs over the sill, falls, and fans out over the boards. UV.x goes across it, UV.y along it in metres.
uniform float front = -1.0;             // how far along it has come, metres
uniform float drop0 = 0.20;             // it falls between these two
uniform float drop1 = 1.10;
uniform float ebb = 0.0;
varying float fall;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float waves(vec2 p, float t) { return 0.55 * noise(p * vec2(11.0, 5.0) - vec2(0.0, t * 5.5)) + 0.30 * noise(p * vec2(26.0, 9.0) - vec2(1.7, t * 9.0)) + 0.15 * noise(p * vec2(60.0, 17.0) - vec2(0.0, t * 15.0)); }
void vertex() {
	fall = smoothstep(drop0 - 0.02, drop0 + 0.12, UV.y) * smoothstep(drop1 + 0.10, drop1 - 0.10, UV.y); float w = waves(vec2(UV.x - 0.5, UV.y), TIME);
	VERTEX += NORMAL * (w - 0.35) * mix(0.012, 0.050, fall); VERTEX.x *= 1.0 + 0.10 * fall * sin(UV.y * 9.0 - TIME * 7.0);
}
void fragment() {
	vec2 p = vec2(UV.x - 0.5, UV.y); float t = TIME, e = 0.012; float w = waves(p, t), wx = waves(p + vec2(e, 0.0), t), wy = waves(p + vec2(0.0, e), t);
	NORMAL = normalize(NORMAL + (TANGENT * (w - wx) + BINORMAL * (w - wy)) * mix(1.6, 3.2, fall)); float ragged = noise(vec2(UV.x * 9.0, floor(t * 14.0) * 0.13)) * 0.10 + noise(vec2(UV.x * 23.0, t * 3.0)) * 0.06; float in_ = smoothstep(0.0, 0.05, front - ragged - UV.y);
	float side = smoothstep(0.0, 0.05 + 0.05 * noise(vec2(UV.y * 8.0 - t * 5.0, 3.0)), min(UV.x, 1.0 - UV.x) - 0.05 * noise(vec2(UV.y * 5.0 - t * 4.0, UV.x > 0.5 ? 1.0 : 9.0)) * (0.4 + fall));
	float out_ = smoothstep(drop1 + 1.0, drop1 + 0.35, UV.y); float lip = smoothstep(0.22, 0.0, front - ragged - UV.y); float foam = clamp(smoothstep(0.50, 0.80, w) * mix(0.55, 1.0, fall) + lip * 0.7 * smoothstep(0.3, 0.7, w + 0.15) + 0.55 * smoothstep(0.22, 0.0, abs(UV.y - drop1)) * smoothstep(0.30, 0.65, w), 0.0, 1.0);
	float thin = 1.0 - 0.75 * fall * smoothstep(0.42, 0.24, w) ;
	ALBEDO = mix(vec3(0.045, 0.150, 0.170), vec3(0.62, 0.74, 0.75), foam); ROUGHNESS = mix(0.05, 0.45, foam); SPECULAR = 0.85; EMISSION = vec3(0.12, 0.27, 0.31) * (foam * 0.50 + 0.10 + 0.55 * pow(abs(1.0 - abs(dot(NORMAL, VIEW))), 2.0));
	ALPHA = clamp(in_ * side * out_ * thin * mix(0.56, 0.90, foam) * (1.0 - ebb), 0.0, 1.0);
}
