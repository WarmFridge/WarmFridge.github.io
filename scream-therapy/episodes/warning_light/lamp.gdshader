shader_type spatial;
// The red bulb. u is 0 for glass and 1 for the brass collar.
uniform float on = 0.0; uniform float dirty = 0.0;
varying float brass; varying float h;
void vertex() { brass = UV.x; h = UV.y; }
void fragment() {
	float f = pow(abs(1.0 - max(dot(NORMAL, VIEW), 0.0)), 2.0); vec3 glass = mix(vec3(0.40, 0.012, 0.010), vec3(0.62, 0.05, 0.03), f); float soot = dirty * smoothstep(0.10, 0.17, h) * 0.8;
	ALBEDO = mix(glass * (1.0 - soot), vec3(0.62, 0.44, 0.18), brass); ROUGHNESS = mix(0.10 + 0.5 * dirty, 0.38, brass); METALLIC = brass; SPECULAR = 0.6;
	float core = pow(max(dot(NORMAL, VIEW), 0.0), 3.0); EMISSION = (1.0 - brass) * (vec3(1.0, 0.035, 0.016) * (0.35 + 1.5 * core) + vec3(1.0, 0.45, 0.25) * pow(core, 4.0) * 1.5) * on * 2.2;
}
