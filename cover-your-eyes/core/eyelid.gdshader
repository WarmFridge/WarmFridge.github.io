shader_type spatial;
render_mode cull_disabled;
// UV.x runs across the eye, UV.y from the lash line back under the brow. close shuts it.
uniform float close : hint_range(0, 1) = 0.0;
uniform float side = 1.0;               // 1 upper, -1 lower
uniform vec3 skin : source_color = vec3(0.6, 0.42, 0.34);
uniform float radius = 0.0137;
void vertex() {
	float u = UV.x * 2.0 - 1.0;
	float az = u * 1.16;
	float open_edge = side > 0.0 ? mix(-0.02, 0.40, sqrt(max(1.0 - u * u, 0.0))) : mix(-0.02, -0.36, sqrt(max(1.0 - u * u, 0.0)));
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
	c = mix(c, skin * vec3(0.75, 0.45, 0.42), smoothstep(0.22, 0.04, UV.y) * 0.6);
	c = mix(c, vec3(0.045, 0.028, 0.022), lash * (side > 0.0 ? 0.92 : 0.45));
	ALBEDO = c; ROUGHNESS = 0.5;
}
