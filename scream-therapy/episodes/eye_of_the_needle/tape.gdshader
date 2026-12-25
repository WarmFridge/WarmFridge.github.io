shader_type spatial;
// Cloth plaster over the needle, and what soaks through it.
uniform float soak = 0.0;
varying vec3 at; varying float strip;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = VERTEX; strip = UV2.x; }
void fragment() {
	vec2 q = at.xz * 1000.0; float rag = n(vec2(q.y * 2.2, strip * 7.0)) * 0.008; if (UV.x < rag || UV.x > 1.0 - rag) discard;           // torn off, not cut
	float far = max(fwidth(q.x), fwidth(q.y)); float weave = (sin(q.x * 9.0) * 0.5 + sin(q.y * 9.0) * 0.5) * smoothstep(0.35, 0.12, far), grain = n(q * 0.55) * 0.6 + n(q * 1.9) * 0.4;
	vec3 c = vec3(0.60, 0.555, 0.465) * (0.86 + 0.22 * grain) * (1.0 + 0.07 * weave); c *= mix(0.80, 1.0, smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.90, UV.y));
	float r = length((q - vec2(-14.2, strip > 0.5 ? -83.0 : -69.0)) * vec2(1.0, 1.25)) + 6.0 * (n(q * 0.35 + 3.0) - 0.5) + 1.6 * (n(q * 1.4) - 0.5); float to = (strip > 0.5 ? 9.0 * max(soak - 0.35, 0.0) : 14.5 * soak);
	float wet = smoothstep(to + 0.8, to - 0.8, r) * step(0.01, soak), rim = smoothstep(to - 3.2, to - 0.2, r) * wet;                      // darkest at its edge, where it is drying
	c = mix(c, vec3(0.235, 0.014, 0.010) * (0.75 + 0.35 * grain), wet * (0.72 + 0.28 * rim)); c = mix(c, vec3(0.110, 0.008, 0.006), rim * 0.45);
	ALBEDO = c; ROUGHNESS = mix(0.88, 0.50, wet); SPECULAR = 0.3;
}
