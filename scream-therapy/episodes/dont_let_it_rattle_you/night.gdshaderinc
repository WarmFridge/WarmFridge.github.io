// The night outside. Nothing out there is lit by the lights in the tent: the moon, the fire round the corner, a flashlight in the door, and later some others between the trees.
uniform float now = 0.0;
uniform float fire = 0.0;
uniform float moon = 1.0;
uniform vec3 torch = vec3(0.0);          // how much light falls out of the door
uniform vec4 search[3];                  // people with flashlights, a long way off: where, and how bright
const vec3 MIST = vec3(0.030, 0.042, 0.057);
vec3 lit_here(vec3 p, vec3 n) {
	vec3 c = vec3(0.075, 0.100, 0.140) * moon * (0.45 + 0.55 * max(dot(n, normalize(vec3(0.3, 0.75, -0.6))), 0.0));
	vec3 f = vec3(-1.10, 0.05, -3.60) - p; float d = dot(f, f); c += vec3(1.0, 0.40, 0.11) * fire * 1.5 * (0.35 + 0.65 * max(dot(n, f) / sqrt(d), 0.0)) / (1.0 + d);
	float z = -1.7 - p.z; c += torch * smoothstep(-0.1, 0.3, z) * exp(-pow(abs(p.x / (0.45 + 0.45 * max(z, 0.0))), 2.0)) / (1.0 + z * z * 0.45) * (0.4 + 0.6 * max(n.z, 0.0)); return c;
}
vec3 in_mist(vec3 c, vec3 p) {
	float r = max(-p.z - 2.0, 0.0); vec3 m = MIST * moon;
	for (int i = 0; i < 3; i++) if (search[i].w > 0.0) { vec2 q = (p.xy - search[i].xy) / max(-p.z, 1.0) * 20.0; vec2 k = p.xy / max(-p.z, 1.0) - search[i].xy / max(-search[i].z, 1.0); float d = length(k * vec2(1.0, 1.4)); m += vec3(1.0, 0.95, 0.82) * search[i].w * (0.05 * exp(-d * 9.0) + 0.012 * exp(-d * 2.6)); }
	return mix(c, m, 1.0 - exp(-r * 0.075));
}
