shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// The whole view from the mast on one ball around your head: sky above, fields below. The ground is worked out per eye, so its depth is right.
#include "air.gdshaderinc"
uniform sampler2D land : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D site : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 foot = vec3(0.0);           // where the mast stands, in the scene
uniform vec2 shade = vec2(400.0, -800.0);// where the tip of its shadow falls, from the foot
uniform float now = 0.0;
uniform vec3 flash_at = vec3(0.0, 0.3, -1.0); // the part of the cloud it lights up from inside
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 d = normalize(wp - eye); vec3 c; vec3 hz = horizon(d);
	float h = max(eye.y - foot.y, 0.05); float t = h / max(-d.y, 0.00002); vec2 g = eye.xz + d.xz * t - foot.xz;
	vec2 up = d.xz / (abs(d.y) + 0.10);
	vec4 far = texture(land, g / 3000.0 + 0.5); vec4 near = texture(site, g / 96.0 + 0.5); vec3 cl = texture(cloud, up * 0.10 + vec2(now * 0.0012, now * 0.0030)).rgb; vec3 cl2 = texture(cloud, up * 0.23 + vec2(now * 0.0020, now * 0.0062) + 0.4).rgb; float grain = texture(cloud, g * 0.55).b, grain2 = texture(cloud, g * 0.11).b;
	if (d.y < 0.0) {
		float in_site = near.a * step(max(abs(g.x), abs(g.y)), 47.5); vec3 a = mix(far.rgb, near.rgb, in_site); float close = exp(-t * 0.045); a *= mix(1.0, 0.45 + 1.1 * grain, close) * mix(1.0, 0.70 + 0.6 * grain2, exp(-t * 0.012));
		// the shadow of the mast, laid across the fields
		float len = length(shade); vec2 sd = shade / max(len, 0.01); float u = dot(g, sd); float off = abs(dot(g, vec2(-sd.y, sd.x))); float wide = 0.85 + u * 0.0022; float px = t * 0.0011; float m = smoothstep(wide + px + 0.15, max(wide - px, 0.0), off) * min(1.0, 1.6 * wide / (px + 0.5)) * step(0.0, u) * smoothstep(len + 2.0, len - 2.0, u);
		float patchy = mix(1.0, smoothstep(0.30, 0.62, texture(cloud, g * 0.00016 + now * 0.0004).r), 0.55 * storm + 0.25);
		c = a * (skylight() + sunlight() * patchy * (1.0 - 0.72 * m));
		c += vec3(1.0, 0.66, 0.30) * far.a * smoothstep(0.30, 0.85, dusk) * 1.7 * (1.0 - in_site);
		c = through_air(c, t, d);
	} else {
		float y = d.y; vec3 top = mix(vec3(0.135, 0.270, 0.500), vec3(0.030, 0.045, 0.095), dusk); top = mix(top, hz * 0.62, 0.92 * storm); c = mix(hz, top, pow(smoothstep(0.0, 0.75, y), 0.60));
		float face = dot(normalize(d.xz + 0.0001), SUN_XZ) * 0.5 + 0.5; float el = 0.16 * (1.0 - dusk * 1.25); vec3 sun = normalize(vec3(SUN_XZ.x, el, SUN_XZ.y)); float s = max(dot(d, sun), 0.0);
		float clear = 1.0 - 0.95 * storm; c += vec3(1.0, 0.58, 0.26) * (pow(s, 7.0) * 0.32 + pow(s, 60.0) * 0.5) * (1.0 - 0.55 * dusk) * clear; c += vec3(1.0, 0.78, 0.50) * smoothstep(0.99955, 0.99985, s) * 14.0 * clear;
		float edge = cl.r * 0.72 + cl2.r * 0.36 - cl2.g * 0.16; float front = smoothstep(-0.25, 0.75, storm * 1.6 - face * 0.9); float cover = mix(0.60, 0.16, front); float k = smoothstep(cover, cover + 0.26, edge) * smoothstep(0.0, 0.10, y);
		vec3 lit = mix(mix(vec3(0.74, 0.60, 0.56), vec3(1.0, 0.72, 0.46), face), mix(vec3(0.12, 0.14, 0.20), vec3(0.62, 0.26, 0.16), face * face), dusk); vec3 grey = mix(vec3(0.330, 0.360, 0.400), vec3(0.090, 0.105, 0.135), dusk) * (0.55 + 0.75 * cl2.r);
		c = mix(c, mix(mix(lit, lit * 0.66, smoothstep(0.55, 0.95, edge)), grey, front), k * mix(0.75, 0.97, front));
		// rain hanging under the front
		float rain = storm * smoothstep(0.30, 0.0, y) * smoothstep(0.75, 0.15, face) * (0.5 + 0.7 * texture(cloud, vec2(atan(d.x, -d.z) * 1.7 + y * 0.35, now * 0.004)).r); c = mix(c, hz * mix(1.0, 0.80, smoothstep(0.0, 0.07, y)), clamp(rain, 0.0, 0.9)); c = mix(hz, c, smoothstep(0.0, 0.012, y));
		float lit_up = pow(max(dot(d, flash_at), 0.0), 5.0); c += vec3(0.62, 0.70, 0.95) * flash * (0.16 + 1.5 * lit_up) * (0.35 + 1.0 * cl2.r) * smoothstep(-0.02, 0.10, y); c = mix(c, hz, 0.55 * pour * smoothstep(0.9, 0.0, y));
	}
	ALBEDO = c;
}
