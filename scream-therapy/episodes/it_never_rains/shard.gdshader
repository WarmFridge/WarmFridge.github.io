shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Whatever has come loose and has a point: nails and splinters. A nail is worked out here, and so is the grain of a splinter: grey where the weather has been at it, pale where it broke.
uniform sampler2D cloud : filter_linear_mipmap, repeat_enable;
uniform float metal = 0.0;
uniform float bloody = 0.0;              // so far up from the point it is red, in metres
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float n = texture(cloud, lp.zy * 9.0 + lp.x * 5.0).r, m = texture(cloud, lp.xz * 31.0).r; float g = texture(cloud, vec2(lp.x * 2.3 + lp.y * 3.1 + UV.x, lp.z * 0.21 + UV.y)).r, h = texture(cloud, vec2(lp.x * 9.0 - lp.y * 7.0, lp.z * 0.55 + UV.x)).r, old = smoothstep(0.42, 0.60, g * 0.55 + h * 0.35 + n * 0.10 + 0.10 * step(0.0, lp.y)); vec3 wood = mix(vec3(0.42, 0.265, 0.135), vec3(0.130, 0.100, 0.076), old) * (0.55 + 0.95 * h); vec3 c = mix(wood, mix(vec3(0.34, 0.33, 0.32), vec3(0.23, 0.095, 0.035), smoothstep(0.38, 0.62, n * 0.6 + m * 0.4)), metal);
	float red = bloody > 0.0 ? smoothstep(bloody + 0.004, bloody - 0.004, lp.z + (n - 0.5) * 0.030 + (m - 0.5) * 0.010) : 0.0; c = mix(c, vec3(0.16, 0.004, 0.003), red * 0.92);
	ALBEDO = c; METALLIC = metal * (1.0 - red) * 0.6; ROUGHNESS = mix(mix(0.85, 0.55, metal), 0.16, red); SPECULAR = 0.5; if (!FRONT_FACING) NORMAL = -NORMAL;
}
