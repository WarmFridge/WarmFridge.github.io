shader_type spatial;
render_mode cull_disabled;
// UV.x runs across the eye, UV.y from the lash line back under the brow. close shuts it.
uniform float close : hint_range(0, 1) = 0.0;
uniform float side = 1.0;               // 1 upper, -1 lower
uniform vec3 skin : source_color = vec3(0.6, 0.42, 0.34);
uniform float radius = 0.0137;
uniform float wide = 0.0;               // startled
uniform float worn = 0.0;               // tired, thin, bruised-looking skin
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	float u = UV.x * 2.0 - 1.0;
	float az = u * 1.16;
	float open_edge = side > 0.0 ? mix(-0.02, 0.40 + 0.34 * wide, sqrt(max(1.0 - u * u, 0.0))) : mix(-0.02, -0.36 - 0.14 * wide, sqrt(max(1.0 - u * u, 0.0)));
	float shut = -0.20 * (1.0 - u * u) - 0.02;
	float edge = mix(open_edge, shut, close * (side > 0.0 ? 1.0 : 0.35));
	float el = mix(edge, side * 1.35, UV.y);
	float r = radius * (1.0 + 0.035 * smoothstep(0.0, 0.10, UV.y));
	vec3 d = vec3(sin(az) * cos(el), sin(el), cos(az) * cos(el));
	VERTEX = d * r; NORMAL = d;
}
void fragment() {
	float lash = smoothstep(0.09, 0.0, UV.y);
	float crease = smoothstep(0.35, 0.75, UV.y);
	vec3 c = skin * (1.0 - 0.35 * crease);
	c = mix(c, skin * vec3(0.75, 0.45, 0.42), smoothstep(0.22, 0.04, UV.y) * mix(0.6, 0.35, worn));
	c = mix(c, vec3(0.045, 0.028, 0.022), lash * (side > 0.0 ? 0.92 : 0.45));
	vec2 q = UV * vec2(26.0, 12.0); float m = n(q) * 0.6 + n(q * 2.7) * 0.4; float line = smoothstep(0.10, 0.0, abs(fract(UV.y * 3.2 + 0.10 * m) - 0.5)) * smoothstep(0.12, 0.3, UV.y);
	c = mix(c, c * (0.45 + 0.95 * m) * mix(vec3(1.0), vec3(0.96, 0.84, 0.86), m), worn); c *= 1.0 - worn * 0.55 * line;
	ALBEDO = c; ROUGHNESS = mix(0.5, 0.42, worn); if (!FRONT_FACING) NORMAL = -NORMAL;
}
