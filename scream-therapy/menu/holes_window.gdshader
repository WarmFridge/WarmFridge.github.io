shader_type spatial;
render_mode unshaded, cull_disabled;
// The seventh window. Something has filled it from the outside with paper, and there is a low sun behind it. While you look they come to the front.
#include "res://menu/cells.gdshaderinc"
uniform float room_up = 1.0;
uniform float awake = 0.0;
uniform float age = -1.0;                                 // seconds since the window went up: they leave
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 eye = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(EYE_OFFSET, 1.0)).xyz, v = normalize(at - eye); vec2 p = at.xy; p += 0.006 * vec2(ruff(p * 21.0) - 0.5, ruff(p * 19.0 + 7.0) - 0.5);
	const float PITCH = 0.052; vec2 id; float far, next; nearest(p, PITCH, id, far, next); vec2 s = jit(id + 40.0); float r = PITCH * mouth(id);
	// layers of chewed paper round and round every hole
	float ring = 0.5 + 0.5 * sin(far * 1500.0 + 5.0 * ruff(p * 60.0)), grain = ruff(p * vec2(260.0, 420.0)), thin = smoothstep(0.012, 0.0, abs(far - next)) , low = smoothstep(1.96, 0.8, at.y); vec2 sun = (at.xy - vec2(0.10, 1.30)) / vec2(0.34, 0.42); float glow = 0.30 + 0.95 * exp(-dot(sun, sun));
	vec3 paper = mix(vec3(0.34, 0.215, 0.105), vec3(0.62, 0.44, 0.25), 0.55 * grain + 0.35 * ring); float lip = smoothstep(0.0045, 0.0, far) , up_lit = clamp(0.5 + 45.0 * dFdy(far) * 0.02, 0.0, 1.0);
	vec3 c = paper * (0.10 + glow * (0.34 + 0.55 * thin)) * (1.0 - 0.25 * lip * ring); c += vec3(0.95, 0.52, 0.17) * glow * lip * 0.26;
	float px = max(length(fwidth(at.xy)) * 0.6, 1e-5);
	if (far < px) {
		float born = step(0.42, s.x), t = TIME, come = born > 0.5 ? smoothstep(s.y * 0.7, s.y * 0.7 + 0.3, awake) * (0.80 + 0.20 * sin(t * (0.6 + s.x) + s.y * 20.0)) : -1.0; if (age > 0.15 + 2.6 * s.y) come = -1.0;
		vec3 who; float deep = into(p - seat(id, PITCH), v, r, 0.052, come, t, s, who); float down = exp(-deep / 0.013);
		vec3 wall = mix(vec3(0.50, 0.235, 0.070), paper, 0.35) * (0.05 + 0.75 * down) * glow * (0.75 + 0.25 * sin(deep * 900.0)); vec3 it = mix(vec3(0.70, 0.60, 0.42), vec3(0.40, 0.23, 0.10), smoothstep(0.42, 0.30, who.y) * 0.85); it *= (0.55 + 0.35 * who.z) * (0.86 + 0.14 * sin(who.y * 26.0)); it = mix(it, vec3(0.02, 0.008, 0.004), smoothstep(0.15, 0.09, who.y));
		c = mix(c, mix(wall, it * (0.10 + 0.85 * down) * (0.35 + 0.55 * glow), who.x), smoothstep(px, -px, far));
	}
	ALBEDO = c * (0.62 + 0.55 * awake) * room_up * (0.72 + 0.28 * low);
}
