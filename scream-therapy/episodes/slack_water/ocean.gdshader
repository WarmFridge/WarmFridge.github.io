shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// A calm sea you can see to the bottom of. The sea bed is worked out per pixel, bent by the surface.
#include "water.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float now = 0.0;
uniform vec2 drift = vec2(0.0);          // where the boat is over the sea bed
uniform mat4 to_boat;
uniform vec4 line = vec4(0.0);           // x, z where the line goes in, how much is out, 1 if there is one
uniform vec4 shape = vec4(0.0);          // the thing that goes under: x, z, heading, how plain it is
uniform float gloom = 0.0;
uniform float rough = 0.0;
uniform float wave_z = -5000.0;
uniform float wave_h = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float far = length(wp.xz); wp.y += swell(wp.xz + drift, now, rough) * exp(-far * 0.004); VERTEX = wp - MODEL_MATRIX[3].xyz; }
void fragment() {
	vec3 b = (to_boat * vec4(wp, 1.0)).xyz; float u = (1.75 - b.z) / 3.7;
	if (u > 0.0 && u < 1.0) { float a = clamp((0.42 - u) / 0.42, 0.0, 1.0), e = clamp((u - 0.42) / 0.58, 0.0, 1.0); if (abs(b.x) < 0.70 * (1.0 - 0.28 * a * a) * (1.0 - pow(e, 2.6)) * 0.76) discard; }
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 v = wp - eye; float dist = length(v); vec3 d = v / dist;
	vec2 g = wp.xz + drift; float near = exp(-dist * 0.045), mid = exp(-dist * 0.010);
	vec2 s = (texture(sea, g * 0.19 + now * vec2(0.010, 0.017)).rg - 0.5) * 0.17 * near + (texture(sea, g.yx * 0.061 - now * vec2(0.007, 0.010)).rg - 0.5) * 0.20 * mid + (texture(sea, g * 0.0085 + now * 0.0015).rg - 0.5) * 0.10 * exp(-dist * 0.004);
	s = s * (1.0 + 0.28 * rough) + slope(g, now, rough) * exp(-dist * 0.010) + (texture(sea, g * 0.027 + now * vec2(0.011, 0.016)).rg - 0.5) * 0.11 * rough * exp(-dist * 0.008);
	vec3 n = normalize(vec3(-s.x, 1.0, -s.y)); float glassy = texture(sea, g * 0.0031).a; n = normalize(mix(n, vec3(0, 1, 0), 0.55 * smoothstep(0.4, 0.65, glassy) * max(1.0 - rough * 0.5, 0.0)));

	// what the surface mirrors
	vec3 r = reflect(d, n); r.y = abs(r.y) + 0.004; r = normalize(r); vec3 mirror = sky_color(r, 0.22);
	if (r.z < 0.0) { float t = (wave_z - wp.z) / r.z; if (t > 0.0) { float up = clamp(r.y * t / max(wave_h, 1.0), 0.0, 1.0); mirror = mix(mirror, mix(FOOT, vec3(0.034, 0.290, 0.260), pow(up, 1.3)), smoothstep(-6.0, 10.0, wave_h * 0.9 - r.y * t) * clamp(wave_h * 0.10, 0.0, 1.0)); } }
	float seam = smoothstep(34.0, 0.0, wp.z - wave_z - 48.0) * clamp(wave_h / 25.0, 0.0, 1.0) * smoothstep(900.0, 520.0, abs(wp.x));
	float f = 0.02 + 0.98 * pow(1.0 - max(dot(-d, n), 0.0), 5.0);

	// what lies under it
	vec3 rd = refract(d, n, 0.75); float t = (wp.y + SHELF) / max(-rd.y, 0.2); vec2 q = wp.xz + rd.xz * t + drift;
	vec4 cl = texture(sea, q * 0.021); float over = lip(q.x) - q.y + (cl.a - 0.5) * 7.0;
	float ripple = 0.5 + 0.5 * sin(q.y * 7.0 + cl.a * 26.0 + cl.b * 5.0); float w1 = texture(sea, q * 0.105 + now * 0.020).b, w2 = texture(sea, q.yx * 0.083 - now * 0.017).b;
	float caustic = pow(1.0 - clamp(abs(w1 - w2) * 3.4, 0.0, 1.0), 7.0);
	vec3 sand = mix(vec3(0.70, 0.60, 0.42), vec3(0.90, 0.81, 0.62), ripple * 0.7) * (0.82 + 0.30 * cl.b); sand = mix(sand, vec3(0.07, 0.10, 0.05), smoothstep(0.70, 0.78, texture(sea, q * 0.0093 + 0.4).a) * 0.6);
	sand = mix(sand, vec3(0.13, 0.13, 0.11), smoothstep(-5.0, 0.0, over));
	vec2 bs = (q - drift - vec2(-3.6, 13.0)) * vec2(1.0, 0.42); sand *= 1.0 - 0.55 * smoothstep(1.3, 0.2, length(bs));       // the boat's own shadow on the bottom
	float path = t + max(over, 0.0) * 3.4;
	vec3 under = sand * vec3(0.62, 1.0, 1.0) * (0.74 + 0.80 * caustic) * exp(-path * vec3(0.080, 0.0200, 0.0190)); vec3 deep = vec3(0.0020, 0.0150, 0.0400);
	under += mix(vec3(0.006, 0.090, 0.125), deep, smoothstep(0.0, 16.0, over)) * (1.0 - exp(-path * 0.045));
	if (shape.w > 0.0) {                                                              // something under the boat
		float t2 = (wp.y + 10.0) / max(-rd.y, 0.2); vec2 h = wp.xz + rd.xz * t2 - shape.xy; float ca = cos(shape.z), sa = sin(shape.z); vec2 l = vec2(h.x * ca + h.y * sa, h.y * ca - h.x * sa); l.y += 0.5 * sin(now * 1.1 + l.x * 0.20) * smoothstep(3.0, -13.0, l.x);
		float a = l.x / 12.5; float hw = 2.15 * sqrt(max(1.0 - pow(max(a, 0.0), 4.0), 0.0)) * smoothstep(-1.0, 0.20, a) + 0.22 + 2.8 * smoothstep(0.10, 0.0, abs(a + 0.90 + abs(l.y) * 0.02)) + 1.5 * smoothstep(0.075, 0.0, abs(a - 0.33 + abs(l.y) * 0.035));
		under *= 1.0 - shape.w * 0.86 * smoothstep(0.9, -0.7, abs(l.y) - hw) * smoothstep(1.03, 0.97, abs(a));
	}
	if (line.w > 0.0) {                                                               // the fishing line, straight down
		vec2 o = wp.xz - line.xy; float k = -dot(o, rd.xz) / max(dot(rd.xz, rd.xz), 1e-5); float y = wp.y + rd.y * k; float dd = length(o + rd.xz * k); float wide = 0.0022 + 0.0009 * (k + dist);
		if (k > 0.0 && y > -line.z) under = mix(under, vec3(0.42, 0.52, 0.50), smoothstep(wide * 1.6, wide * 0.4, dd) * exp(-k * 0.055) * 0.75);
		float m = length(vec3(o + rd.xz * k, y + line.z).xzy * vec3(1.0, 0.5, 1.0)); under = mix(under, vec3(0.05), step(m, 0.035) * step(0.0, k));
	}
	vec3 c = mix(mix(under, mirror, f), FOOT, seam * 0.75); c = mix(c, vec3(0.46, 0.63, 0.74), 1.0 - exp(-max(dist - 60.0, 0.0) * 0.0017));
	if (rough > 1.0) {                                                                // white where the tops of the small ones fall over
		vec4 q = texture(sea, g * 0.047 + now * vec2(0.013, 0.021)); float lace = texture(sea, g * vec2(0.42, 0.21) + now * 0.03).b, web = abs(texture(sea, g * vec2(0.17, 0.11) - now * 0.02).a - 0.5); float cap = smoothstep(0.63, 0.86, q.b + 0.10 * swell(g, now, rough)) * smoothstep(0.40, 0.75, lace + 0.55 * smoothstep(0.10, 0.0, web)) * smoothstep(0.42, 0.60, texture(sea, g * 0.0070 + now * 0.004).a);
		c = mix(c, vec3(0.62, 0.72, 0.75), cap * clamp((rough - 1.0) * 0.34, 0.0, 0.85) * exp(-dist * 0.0045));
	}
	ALBEDO = c * mix(1.0, mix(0.62, 1.0, seam), gloom);
}
