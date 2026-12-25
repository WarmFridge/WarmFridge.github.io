shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A trawl that caught on the wreck: twine, slime on the twine, and holes. UV counts meshes.
#include "water.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform float now = 0.0;
varying vec3 wp;
varying vec3 nw;
varying vec4 far;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = now + COLOR.g * 9.0; wp += vec3(sin(t * 0.62), -0.2, 0.8 * cos(t * 0.47)) * COLOR.r * 0.8; nw = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = wp - (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float dist = length(v); far = vec4(water(v / dist, -(wp.y - v.y)), clear_to(dist)); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
}
void fragment() {
	vec2 q = vec2(UV.x + UV.y, UV.x - UV.y) * 0.70; vec2 g = abs(fract(q) - 0.5); vec2 px = fwidth(q); float slime = texture(sea, UV * 0.045).a; vec2 wide = vec2(0.055 + 0.16 * smoothstep(0.50, 0.72, slime));
	vec2 l = smoothstep(wide + px * 0.7, wide - px * 0.7, 0.5 - g); float knot = smoothstep(0.16, 0.10, length(0.5 - g)); float a = max(max(l.x, l.y), knot); a = mix(a, dot(wide, vec2(1.0)) * 1.0, smoothstep(0.35, 0.9, max(px.x, px.y)));
	a *= smoothstep(0.335, 0.365, texture(sea, UV * 0.021 + 0.3).b);                         // torn
	vec3 n = normalize(nw); if (!FRONT_FACING) n = -n; vec3 c = mix(vec3(0.16, 0.20, 0.17), vec3(0.46, 0.46, 0.38), slime) * tint * daylight(-wp.y) * (max(dot(n, SUN_IN), 0.0) * 0.8 + 0.46 * (n.y * 0.5 + 0.5) + 0.30);
	ALBEDO = mix(far.rgb, c, far.a); ALPHA = a;
}
