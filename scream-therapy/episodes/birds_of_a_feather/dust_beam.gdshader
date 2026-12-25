shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Light hanging in the dust in front of a headlamp. Thin at the edges, gone before it reaches the ground.
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform float power = 0.0;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float face = abs(dot(normalize(NORMAL), VIEW)); float soft = face * face; float along = UV.y;
	float dust = 0.55 + 0.9 * texture(cloud, w.xz * 0.21 + vec2(TIME * 0.013, w.y * 0.17)).r * texture(cloud, w.zy * 0.33 - vec2(TIME * 0.009, 0.0)).r * 2.0;
	float fade = pow(1.0 - along, 2.2) * smoothstep(0.0, 0.02, along) * smoothstep(0.05, 0.55, w.y); float near_it = smoothstep(0.3, 1.6, length(VERTEX));
	ALBEDO = vec3(1.0, 0.84, 0.58) * power * soft * fade * dust * near_it * 0.20; ALPHA = 1.0;
}
