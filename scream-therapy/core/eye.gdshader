shader_type spatial;
// A living eye: wet, veined, looking along +z.
uniform vec3 iris : source_color = vec3(0.20, 0.27, 0.30);
uniform float pupil = 0.13;
uniform float sore = 0.0;                 // red-rimmed and yellowing
uniform float cloud = 0.0;                // milky: what is behind the pupil no longer lets light through
varying vec3 p;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { p = normalize(VERTEX); }
void fragment() {
	vec3 q = normalize(p);
	float r = acos(clamp(q.z, -1.0, 1.0)); float a = atan(q.y, q.x);
	float vein = smoothstep(0.10, 0.0, abs(n(vec2(a * 5.0, r * 9.0)) - 0.5)) * smoothstep(0.5, 1.2, r);
	vec3 c = mix(vec3(0.84, 0.80, 0.74), vec3(0.50, 0.17, 0.13), vein * 0.55 + smoothstep(0.75, 1.35, r) * 0.35);
	c = mix(c, mix(vec3(0.72, 0.60, 0.44), vec3(0.52, 0.10, 0.08), clamp(vein * 0.9 + smoothstep(0.62, 1.15, r) * 0.85 * (0.6 + 0.8 * n(vec2(a * 9.0, r * 17.0))), 0.0, 1.0)), sore);
	float streak = n(vec2(a * 14.0, r * 6.0));
	vec3 ir = iris * (0.55 + 0.9 * streak) * (1.0 - 0.55 * smoothstep(0.36, 0.49, r)) + vec3(0.10, 0.07, 0.03) * smoothstep(0.26, 0.15, r);
	c = mix(ir, c, smoothstep(0.455, 0.505, r));
	c *= mix(1.0, 0.03, smoothstep(pupil + 0.022, pupil - 0.012, r));
	vec3 milk = mix(vec3(0.50, 0.55, 0.56), vec3(0.66, 0.68, 0.64), n(q.xy * 34.0)) * (0.82 + 0.30 * n(q.xy * 90.0));
	c = mix(c, milk, cloud * (0.80 * smoothstep(pupil + 0.05, pupil - 0.05, r) + 0.42 * smoothstep(0.52, 0.36, r)) * (0.75 + 0.35 * n(q.xy * 14.0 + 3.0)));
	c *= 0.55 + 0.45 * smoothstep(0.75, -0.25, q.y);        // shade from the upper lid
	ALBEDO = c; ROUGHNESS = 0.06; SPECULAR = 0.7;
}
