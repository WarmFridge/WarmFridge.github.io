shader_type spatial;
render_mode unshaded, shadows_disabled;
// Across the street. The day goes, the windows stay.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float day = 1.0;
uniform float lit = 1.0;
uniform float ground = 0.0;               // 1: the pavement in front of it, with the lamp on it
uniform float lamp = 0.0;
varying vec3 w;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 dusk = mix(vec3(0.055, 0.065, 0.12), vec3(1.15, 0.98, 0.98), day);
	if (ground > 0.5) { vec2 q = w.xz * vec2(2.2, 3.4); q.y += 0.5 * step(0.5, fract(q.x * 0.5)); vec2 e = abs(fract(q) - 0.5); vec3 c = vec3(0.16, 0.15, 0.16) * (0.7 + 0.5 * h(floor(q))) * (1.0 - 0.6 * smoothstep(0.44, 0.49, max(e.x, e.y))); float d = length(w.xz - vec2(3.6, 1.05)); ALBEDO = c * dusk + c * vec3(1.0, 0.62, 0.28) * lamp * 1.4 / (1.0 + d * d * 0.9); }
	else { vec4 t = texture(tex, UV); ALBEDO = t.rgb * dusk + t.rgb * t.a * vec3(1.0, 0.80, 0.52) * lit * mix(0.9, 0.55, day); }
}
