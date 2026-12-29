shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// The light that falls on the stand, as far as you can see it in the dust: soft at its sides, and gone before it reaches the paper. The specks in it are small squares of their own.
uniform vec4 tint : source_color = vec4(1.0, 0.84, 0.62, 1.0);
uniform float power = 1.0;
varying float mote; varying float k; varying float gone;
void vertex() {
	mote = UV2.x; k = 1.0;
	if (UV2.x > 0.0) {
		float s = UV2.x * 91.7; float t = TIME * (0.010 + 0.012 * fract(s * 3.1)); float y = 1.12 + mod(fract(s * 7.3) * 1.5 - t, 1.5); float r = (3.12 - y) * 0.155 * sqrt(fract(s * 5.7)); float a = s * 6.0 + TIME * 0.05 * (fract(s) - 0.5);
		vec3 at = vec3(cos(a) * r + 0.012 * sin(TIME * 0.31 + s), y, sin(a) * r + 0.012 * cos(TIME * 0.27 + s)); vec4 v = MODELVIEW_MATRIX * vec4(at, 1.0); VERTEX = v.xyz + vec3(UV * 2.0 - 1.0, 0.0) * (0.0009 + 0.0013 * fract(s * 2.3));
		k = smoothstep(1.12, 1.35, y) * (1.0 - smoothstep(2.35, 2.62, y)) * (0.45 + 0.55 * sin(TIME * 0.8 + s * 5.0)); gone = smoothstep(0.12, 0.40, -v.z);
	} else { VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; gone = smoothstep(0.10, 0.55, length(VERTEX)); }
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	float a;
	if (mote > 0.0) { a = 0.55 * k * (1.0 - smoothstep(0.35, 1.0, length(UV * 2.0 - 1.0))); }
	else { float d = abs(dot(normalize(NORMAL), normalize(VIEW))); float y = UV.y; a = 0.17 * d * d * smoothstep(0.98, 1.70, y) * (1.0 - smoothstep(2.35, 3.05, y)) * (0.8 + 0.35 * (y - 1.0)); }
	ALBEDO = tint.rgb * a * power * gone; ALPHA = 1.0;
}
