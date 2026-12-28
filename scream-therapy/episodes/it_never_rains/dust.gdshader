shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// What has lain between the floorboards for thirty years, coming down when the house is hit. And bits of the ceiling being drawn up.
uniform float now = 0.0;
uniform float hit = -99.0;               // when
uniform float much = 0.0;
uniform float up = 0.0;                  // upwards, all the time
varying float a; varying float grain; varying vec2 uvq;
void vertex() {
	float s = INSTANCE_CUSTOM.w; vec3 r = INSTANCE_CUSTOM.xyz; float t = max(now - hit - s * 0.9 * r.x, 0.0), life = 2.4 + 2.5 * r.y; grain = step(0.66, s); vec3 p; float size;
	if (up < 0.5) { float g = grain > 0.5 ? min(4.9 * t * t, 2.2) : 0.62 * (1.0 - exp(-t * 1.1)) + 0.13 * t; p = vec3(mix(-2.3, 1.75, r.x), 2.05 - g, mix(-3.5, 1.4, r.z)) + vec3(sin(t * 0.7 + s * 20.0), 0.0, cos(t * 0.6 + s * 31.0)) * 0.12 * (1.0 - grain) * min(t, 2.0); size = grain > 0.5 ? 0.006 : 0.10 + 0.10 * t; a = (grain > 0.5 ? 0.9 * step(g, 2.19) : 0.13 * smoothstep(0.0, 0.25, t)) * smoothstep(life, life * 0.35, t) * step(0.001, t) * step(s * 0.99, much); }
	else { float q = now * (0.35 + 0.5 * r.y) + s * 17.0, f = fract(q); float g = s * 40.0 + f * 7.0 + floor(q) * 2.4, w = mix(1.5, 0.35, f) * (0.4 + r.x); p = vec3(cos(g) * w, 0.98 + f * f * 6.0, -0.9 + sin(g) * w); size = grain > 0.5 ? 0.010 + 0.012 * r.z : 0.16; a = (grain > 0.5 ? 0.85 : 0.07) * smoothstep(0.0, 0.1, f) * smoothstep(1.0, 0.7, f) * step(s, much); }
	mat4 inv = inverse(MODELVIEW_MATRIX); float g = s * 50.0 + now * 6.0 * grain; vec2 v = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * VERTEX.xy; VERTEX = p + (inv[0].xyz * v.x + inv[1].xyz * v.y) * size; NORMAL = normalize(inv[3].xyz - p); uvq = UV * 2.0 - 1.0;
}
void fragment() { float r = length(uvq); ALBEDO = mix(vec3(0.46, 0.42, 0.35), vec3(0.20, 0.15, 0.10), grain); ROUGHNESS = 1.0; SPECULAR = 0.0; ALPHA = a * (grain > 0.5 ? 1.0 : exp(-r * r * 3.2) - 0.04); }
