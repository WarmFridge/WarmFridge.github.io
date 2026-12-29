shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Your own eyelids, plus fades and glare. Drawn on a small ball around the head.
uniform float open : hint_range(0, 1) = 1.0;
uniform float dark : hint_range(0, 1) = 0.0;
uniform float cover = 0.0;               // your own hands over your eyes
uniform vec4 glare : source_color = vec4(1.0, 0.97, 0.9, 0.0);
uniform vec4 beam = vec4(0.0);           // a bright light: where it is, and how badly it blinds you
uniform vec3 beam_tint : source_color = vec3(1.0, 0.96, 0.87);
uniform vec2 lost = vec2(0.0);           // your left eye, and your right one
uniform float narrow = 0.0;                // the sides of your sight going
uniform bool one_view = false;            // no headset: half the picture each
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
	float b = 0.0;
	if (beam.w > 0.0) {
		vec3 to = normalize((VIEW_MATRIX * vec4(beam.xyz, 1.0)).xyz - EYE_OFFSET), at = normalize(VERTEX - EYE_OFFSET); float ang = acos(clamp(dot(to, at), -1.0, 1.0));
		vec3 s = at - to * dot(at, to); float t = atan(s.y, s.x); float rays = 1.0 + (0.07 * sin(t * 5.0 + 0.7) + 0.05 * sin(t * 13.0 + 2.1) + 0.05 * sin(t * 29.0 + 4.0 + 2.0 * sin(t * 3.0)) + 0.03 * sin(t * 67.0 + 3.0 * sin(t * 5.0))) * exp(-ang * 1.6);
		b = clamp(beam.w * (1.25 * exp(-ang * ang / 0.050) + 0.62 * rays * exp(-ang / 0.46)), 0.0, 1.0);
	}
	vec3 red = vec3(0.05, 0.008, 0.004) * (0.25 + max(glare.a, b) * 3.0);
	float g = (1.0 - (1.0 - glare.a) * (1.0 - b)) * (1.0 - lid), a = lid + g;
	vec3 shine = mix(glare.rgb, beam_tint, b / max(b + glare.a, 0.001)) * (1.0 + 1.8 * b * b);
	vec3 c = (shine * g + red * lid) / max(a, 0.001);
	ALBEDO = mix(c, vec3(0.0), dark);
	float gone = int(VIEW_INDEX) == 0 ? lost.x : lost.y;
	if (one_view) { float m = smoothstep(0.47, 0.53, SCREEN_UV.x); gone = max(lost.x * (1.0 - m), lost.y * m); }
	float turn = atan(d.y, d.x); float off = acos(clamp(-d.z, -1.0, 1.0)) * 57.3 + 5.0 * sin(turn * 5.0 + 1.0) + 3.0 * sin(turn * 11.0); float edge = gone * 215.0 - 25.0; float black = gone > 0.0 ? smoothstep(edge + 16.0, edge - 4.0, off) : 0.0;
	ALBEDO = mix(ALBEDO, mix(vec3(0.20, 0.004, 0.0), vec3(0.0), smoothstep(edge + 4.0, edge - 34.0, off)), black);
	if (narrow > 0.0) { float away = acos(clamp(-d.z, -1.0, 1.0)) * 57.3, rim = mix(78.0, 11.0, narrow); float n = smoothstep(rim * 0.62, rim * 1.25, away) * smoothstep(0.0, 0.25, narrow); ALBEDO = mix(ALBEDO, vec3(0.0), n); black = max(black, n); }
	ALBEDO = mix(ALBEDO, vec3(0.0), cover); ALPHA = max(max(max(a, dark), black), cover);
}
