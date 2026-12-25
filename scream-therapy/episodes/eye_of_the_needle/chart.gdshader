shader_type spatial;
render_mode unshaded;
// The letters in front of their tubes. on: how much light there is behind them, 0 to 1.
uniform sampler2D letters : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float on = 1.0;
void fragment() {
	vec3 c = texture(letters, UV).rgb; float tubes = 0.80 + 0.20 * pow(abs(sin((UV.x * 3.0) * 3.1416)), 0.7); float rim = smoothstep(0.0, 0.05, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)));
	ALBEDO = c * mix(vec3(0.020, 0.022, 0.024), vec3(1.0, 0.97, 0.86) * tubes * mix(0.55, 1.0, rim) * mix(0.72, 1.0, smoothstep(1.0, 0.75, UV.y)), on);
}
