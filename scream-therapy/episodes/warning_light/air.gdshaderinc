// Shared by everything outdoors in Warning Light: where the sun is, how late it is, and how much air is in the way.
uniform float dusk = 0.0;                // 0 golden evening, 1 nearly dark
uniform float storm = 0.0;               // 1 when the squall is on top of you
uniform float pour = 0.0;                // how hard it rains between you and the rest
uniform float flash = 0.0;               // lightning
const vec2 SUN_XZ = vec2(-0.459, 0.888);

vec3 horizon(vec3 d) {
	vec2 h = d.xz / max(length(d.xz), 0.001); float s = mix(dot(h, SUN_XZ) * 0.5 + 0.5, 0.40, smoothstep(0.10, 0.60, -d.y)); s = min(s, 1.0 - 0.18 * storm); float s2 = s * s;
	vec3 day = mix(vec3(0.50, 0.565, 0.64), vec3(1.02, 0.70, 0.40), s2 * s);
	vec3 late = mix(vec3(0.105, 0.135, 0.205), vec3(0.58, 0.25, 0.14), s2 * s2);
	vec3 c = mix(day, late, dusk);
	return mix(c, vec3(0.300, 0.330, 0.365) * (1.0 - 0.45 * dusk), storm * smoothstep(1.02, 0.35, s) * 0.94);
}
vec3 sunlight() { return vec3(1.45, 1.02, 0.58) * (1.0 - smoothstep(0.35, 0.95, dusk)) * (1.0 - 0.88 * storm); }
vec3 skylight() { return mix(vec3(0.44, 0.52, 0.66), vec3(0.185, 0.230, 0.315), dusk) * (1.0 + 0.45 * storm) + vec3(1.05, 1.15, 1.45) * flash; }
vec3 through_air(vec3 c, float dist, vec3 d) { return mix(c, horizon(d), 1.0 - exp(-dist * (0.00020 + 0.00026 * storm + 0.00135 * pour))); }
