shader_type spatial;
// The needle with wings. snap: how much of its point has stayed somewhere else. grime: it has been on the floor, or in somebody.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float snap = 0.0;
uniform float grime = 0.0;
uniform float fresh = 0.0;
varying vec3 at;
float h(vec3 v) { return fract(sin(dot(v, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n(vec3 v) { vec3 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { at = VERTEX; }
void fragment() {
	if (at.z < snap) discard;
	vec3 r = texture(orm, UV).rgb, c = texture(skin, UV).rgb; float a = n(at * 420.0) * 0.6 + n(at * 1500.0) * 0.4;
	float d = grime * smoothstep(0.62 - 0.42 * grime, 0.80 - 0.42 * grime, a); c = mix(c, vec3(0.075, 0.030, 0.014) * (0.6 + a), d * 0.92); c = mix(c, vec3(0.20, 0.17, 0.13), grime * smoothstep(0.66, 0.72, n(at * vec3(2400.0, 2400.0, 160.0))) * 0.7);
	float wet = fresh * smoothstep(0.030, 0.010, at.z) * smoothstep(0.25, 0.45, a); c = mix(c, vec3(0.16, 0.006, 0.004), wet);
	ALBEDO = c; NORMAL_MAP = texture(bumps, UV).xyz; AO = r.r; AO_LIGHT_AFFECT = 0.4; ROUGHNESS = mix(mix(r.g, 0.85, d), 0.12, wet); METALLIC = r.b * 0.5 * (1.0 - max(d, wet));
}
