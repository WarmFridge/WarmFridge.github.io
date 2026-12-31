shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// What has lain between the floorboards for thirty years, coming down when the house is hit. And bits of the ceiling being drawn up.
uniform float now = 0.0;
uniform float hit = -99.0;               // when
uniform float much = 0.0;
uniform float up = 0.0;                  // upwards, all the time
uniform vec4 spot = vec4(0.0);           // only from here: where, and how wide. 0 wide: out of the whole ceiling
varying float a; varying float grain; varying vec2 uvq;
void vertex() {
	float s = INSTANCE_CUSTOM.w; vec3 r = INSTANCE_CUSTOM.xyz; float t = max(now - hit - s * 0.9 * r.x, 0.0), life = 2.4 + 2.5 * r.y; grain = step(0.66, s); vec3 p; float size;
	if (spot.w > 0.0) {
		// a puff out of one joint: it is blown out, hangs, and sinks, and what is heavier in it drops
		vec2 o = (r.xz - 0.5) * 2.0; float out_ = 1.0 - exp(-t * 2.2); vec3 way = normalize(vec3(o.x, -0.35 - 0.8 * r.y, o.y)); p = spot.xyz + vec3(o.x, 0.0, o.y) * spot.w * 0.6 + way * out_ * spot.w * (0.6 + 0.8 * s) + vec3(sin(t * 0.7 + s * 20.0), 0.0, cos(t * 0.6 + s * 31.0)) * 0.05 * t;
		p.y -= grain > 0.5 ? 4.9 * t * t : 0.10 * t; size = grain > 0.5 ? 0.004 + 0.010 * r.y : 0.05 + 0.16 * out_ + 0.05 * t; a = (grain > 0.5 ? 0.9 * step(t, 0.9) : 0.20 * smoothstep(0.0, 0.08, t)) * smoothstep(life * 0.8, life * 0.2, t) * step(0.001, t) * step(s * 0.99, much);
	}
	else if (up < 0.5) { float g = grain > 0.5 ? min(4.9 * t * t, 2.2) : 0.62 * (1.0 - exp(-t * 1.1)) + 0.13 * t; p = vec3(mix(-2.3, 1.75, r.x), 2.05 - g, mix(-3.5, 1.4, r.z)) + vec3(sin(t * 0.7 + s * 20.0), 0.0, cos(t * 0.6 + s * 31.0)) * 0.12 * (1.0 - grain) * min(t, 2.0); size = grain > 0.5 ? 0.0025 + 0.0055 * r.y * r.y : 0.10 + 0.10 * t; a = (grain > 0.5 ? 0.9 * step(g, 2.19) : 0.13 * smoothstep(0.0, 0.25, t)) * smoothstep(life, life * 0.35, t) * step(0.001, t) * step(s * 0.99, much); }
	else { float q = now * (0.35 + 0.5 * r.y) + s * 17.0, f = fract(q); float g = s * 40.0 + f * 7.0 + floor(q) * 2.4, w = mix(1.5, 0.35, f) * (0.4 + r.x); p = vec3(cos(g) * w, 0.98 + f * f * 6.0, -0.9 + sin(g) * w); size = grain > 0.5 ? 0.010 + 0.012 * r.z : 0.16; a = (grain > 0.5 ? 0.85 : 0.07) * smoothstep(0.0, 0.1, f) * smoothstep(1.0, 0.7, f) * step(s, much); }
	mat4 inv = inverse(MODELVIEW_MATRIX); float g = fract(s * 91.7) * 6.28 + now * (r.z * 14.0 - 7.0) * grain; vec2 v = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * VERTEX.xy; VERTEX = p + (inv[0].xyz * v.x + inv[1].xyz * v.y) * size; NORMAL = normalize(normalize(inv[3].xyz - p) + vec3(0.0, 1.3 * grain, 0.0)); uvq = UV * 2.0 - 1.0;
}
void fragment() {
	// dust is soft, and a crumb of plaster is a broken bit with a light side: no two edges of it are the same length
	float r = length(uvq), e = atan(uvq.y, uvq.x), edge = 0.70 + 0.16 * sin(e * 3.0 + 1.0) + 0.11 * sin(e * 5.0 + 2.3); ALBEDO = mix(vec3(0.46, 0.42, 0.35), mix(vec3(0.20, 0.16, 0.12), vec3(0.50, 0.45, 0.37), step(uvq.x * 0.6 + 0.1, uvq.y)), grain); EMISSION = ALBEDO * 0.035 * grain; ROUGHNESS = 1.0; SPECULAR = 0.0; ALPHA = a * (grain > 0.5 ? smoothstep(edge, edge - 0.10, r) : exp(-r * r * 3.2) - 0.04);
}
