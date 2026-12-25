shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Rain, as a sheet across the road. Only seen through a window, and only where there is a light behind it.
uniform vec3 home = vec3(0.0); uniform vec3 post = vec3(3.35, 3.60, -6.15); uniform float lit = 0.0; uniform float seed = 0.0;
varying vec3 at;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - home; }
void fragment() {
	float a = 0.0;
	for (int i = 0; i < 2; i++) {
		float sc = 26.0 + 17.0 * float(i); vec2 p = vec2((at.x + at.y * 0.045) * sc, 0.0); float c = floor(p.x), r = h(vec2(c, float(i) * 7.0)); float y = at.y * 0.55 + TIME * (4.6 + 1.5 * r) + r * 37.0; float j = floor(y), on = step(0.62, h(vec2(c + 5.0, j + float(i) * 31.0)));
		float x = abs(fract(p.x) - 0.5) * 2.0; a += on * smoothstep(0.26, 0.05, x) * smoothstep(0.0, 0.10, fract(y)) * smoothstep(0.42, 0.12, fract(y));
	}
	vec3 e = post - at, f = vec3(-0.5, 1.4, -7.2) - at; ALBEDO = a * (vec3(1.0, 0.80, 0.54) * 0.75 / (0.6 + dot(e, e)) + vec3(1.0, 0.70, 0.40) * lit * 0.22 / (0.8 + dot(f, f)) + 0.006);
}
