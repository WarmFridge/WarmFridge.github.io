shader_type spatial;
render_mode shadows_disabled;
// A hailstone: milky in the middle, clear at the rim, wet all over.
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform float lit = 1.0;                 // how much light there is at all: it has none of its own
varying vec3 at;
void vertex() { at = VERTEX + INSTANCE_CUSTOM.xyz; }
void fragment() {
	vec3 n = normalize(NORMAL), v = normalize(VIEW); float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0), w = texture(cloud, at.xz * 0.9 + at.y * 0.4).r * 0.6 + texture(cloud, at.yx * 2.7).r * 0.4;
	float milk = smoothstep(0.34, 0.62, w) * (1.0 - 0.7 * f); ALBEDO = mix(vec3(0.46, 0.58, 0.64), vec3(0.74, 0.84, 0.88), milk); ROUGHNESS = mix(0.07, 0.34, milk); SPECULAR = 0.6; EMISSION = vec3(0.60, 0.70, 0.74) * (0.055 + 0.075 * milk + 0.09 * f) * lit;
}
