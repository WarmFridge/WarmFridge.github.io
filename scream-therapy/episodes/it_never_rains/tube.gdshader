shader_type spatial;
render_mode unshaded, shadows_disabled;
// The television. The pictures come from tools/build_storm_cartoon.py.
uniform sampler2D film : source_color, filter_linear, repeat_disable;
uniform sampler2D cards : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D count : source_color, filter_linear_mipmap, repeat_disable;
uniform int show = 1;                    // 0 off, 1 cartoon, 2 forecast, 3 snow, 4 the warning, 5 go to your basement, 6 replaced
uniform float at = 0.0;                  // which picture of the film
uniform float bright = 1.0;
uniform float shrink = 0.0;              // the picture going out: 0 all there, 0.5 a line, 1 gone
uniform float torn = 0.0;                // a bad signal
const vec2 MID = vec2(-0.075, 0.300); const vec2 SIZE = vec2(0.500, 0.395);
varying vec3 v; varying vec3 wn; varying vec3 wp;
float h(vec2 q) { return fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { v = VERTEX; wn = mat3(MODEL_MATRIX) * NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 cell(int i, vec2 u) { u = clamp(u, vec2(0.012), vec2(0.988)); return textureLod(film, (vec2(float(i % 12), float(i / 12)) + u) / vec2(12.0, 17.0), 0.0).rgb; }
void fragment() {
	vec2 u = vec2((v.x - MID.x) / SIZE.x + 0.5, 0.5 - (v.y - MID.y) / SIZE.y); vec2 s = u; vec3 c = vec3(0.0); float tick = floor(TIME * 24.0);
	float sy = shrink < 0.5 ? 1.0 - 1.985 * shrink : 0.0075, sx = shrink < 0.5 ? 1.0 : max(1.0 - 2.0 * (shrink - 0.5), 0.0); u = (u - 0.5) / max(vec2(sx, sy), vec2(0.004)) + 0.5; float inside = step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0);
	float line = floor(u.y * 240.0), bad = step(1.0 - torn * 0.35, h(vec2(floor(u.y * 13.0), tick))); u.x += torn * (h(vec2(line, tick)) - 0.5) * 0.035 + bad * (h(vec2(tick, 3.0)) - 0.5) * 0.30; u.y = fract(u.y + torn * step(0.97, h(vec2(floor(TIME * 3.0), 1.0))) * 0.35);
	if (show == 1) c = cell(int(at), u);
	else if (show == 2) c = texture(cards, vec2(u.x, u.y) * 0.5).rgb;
	else if (show >= 8) { int i = show - 8; c = texture(count, (clamp(u, vec2(0.006), vec2(0.994)) + vec2(float(i % 4), float(i / 4))) * 0.25).rgb; }                 // 8 no shelter, 9 how long, 10 to 19 the count, 20 over
	else if (show >= 4) { vec2 o = show == 4 ? vec2(0.5, 0.0) : show == 5 ? vec2(0.0, 0.5) : vec2(0.5); c = texture(cards, clamp(u, vec2(0.004), vec2(0.996)) * 0.5 + o).rgb; }
	float snow = h(vec2(floor(u.x * 300.0) + tick * 7.0, line + tick * 3.0)); if (show == 3) c = vec3(snow * 0.62); c = mix(c, vec3(snow), torn * 0.35 + bad * 0.4);
	float fine = clamp(1.6 - fwidth(s.y) * 240.0 * 1.4, 0.0, 1.0); c *= 1.0 - fine * 0.30 * (0.5 + 0.5 * cos(s.y * 240.0 * 6.2832)); c *= 0.94 + 0.06 * sin(s.y * 5.0 - TIME * 9.0);
	vec2 e = abs(s - 0.5) * 2.0; float edge = smoothstep(1.0, 0.90, length(max(e - vec2(0.86, 0.84), 0.0)) / 0.14 + 0.0) ; c *= edge * (1.0 - 0.28 * dot(s - 0.5, s - 0.5) * 2.0);
	c = (c * 1.25 + vec3(0.010, 0.014, 0.016)) * inside * (1.0 + 5.0 * smoothstep(0.0, 0.5, shrink)) * bright; if (show == 0) c = vec3(0.0);
	vec3 d = normalize(wp - (CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET)); float f = 0.04 + 0.5 * pow(1.0 - max(dot(-d, normalize(wn)), 0.0), 4.0);
	ALBEDO = c + vec3(0.012, 0.014, 0.013) + vec3(0.30, 0.33, 0.30) * f * 0.35;
}
