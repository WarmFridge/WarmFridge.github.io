shader_type spatial;
render_mode depth_draw_never, cull_disabled;
// Bright cuts in the dirt, and what your fingers leave in them.
varying flat vec4 how;                 // x blood, y seed
void vertex() { how = INSTANCE_CUSTOM; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	float y = abs(UV.y - 0.5) * 2.0;
	float n = hash(floor(vec2(UV.x * 9.0 + how.y * 91.0, UV.y * 5.0)));
	float cut = smoothstep(0.42, 0.18, y) * step(0.18, n);
	float smear = smoothstep(1.0, 0.35, y + (n - 0.5) * 0.7) * how.x;
	ALBEDO = mix(vec3(0.62, 0.58, 0.50), vec3(0.30, 0.018, 0.014), smear);
	METALLIC = 0.5 * (1.0 - smear); ROUGHNESS = mix(0.38, 0.22, smear); SPECULAR = 0.5;
	ALPHA = max(cut * 0.85, smear * 0.62);
}
