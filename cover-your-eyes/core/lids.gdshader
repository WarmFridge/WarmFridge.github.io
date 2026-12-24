shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Your own eyelids, plus fades and glare. Drawn on a small ball around the head.
uniform float open : hint_range(0, 1) = 1.0;
uniform float dark : hint_range(0, 1) = 0.0;
uniform vec4 glare : source_color = vec4(1.0, 0.97, 0.9, 0.0);
varying vec3 dir;
// The depth is set by hand, so an episode can move the near clipping plane without cutting holes in your eyelids.
void vertex() { dir = VERTEX; vec4 c = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); POSITION = vec4(c.xy, c.w * 0.5, c.w); }
void fragment() {
	vec3 d = normalize(dir);
	float el = atan(d.y, length(d.xz)) * 57.3;
	float arc = 1.0 - pow(abs(d.x), 2.0) * 0.55;
	float up = mix(-9.0, 74.0, open) * arc, lo = mix(-11.0, -66.0, open) * arc;
	float soft = mix(5.0, 13.0, open);
	float lid = max(smoothstep(up - soft, up + soft, el), smoothstep(lo + soft, lo - soft, el));
	lid *= step(open, 0.995);
	// Light still glows red through closed lids.
	vec3 red = vec3(0.05, 0.008, 0.004) * (0.25 + glare.a * 3.0);
	float g = glare.a * (1.0 - lid), a = lid + g;
	vec3 c = (glare.rgb * g + red * lid) / max(a, 0.001);
	ALBEDO = mix(c, vec3(0.0), dark);
	ALPHA = max(a, dark);
}
