shader_type spatial;
// The glass itself: nothing to see but what it throws back, and a little of the edge.
render_mode blend_mix, depth_draw_never, cull_disabled;
varying vec2 at;
void vertex() { at = VERTEX.xz / 0.0752; }
void fragment() {
	float r = length(at), f = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 4.0);
	ALBEDO = mix(vec3(0.55, 0.62, 0.62), vec3(0.06, 0.08, 0.08), smoothstep(0.90, 1.0, r)); METALLIC = 0.0; ROUGHNESS = 0.05; SPECULAR = 0.9; ALPHA = 0.018 + 0.30 * f + 0.55 * smoothstep(0.945, 1.0, r);
}
