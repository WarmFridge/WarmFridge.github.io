shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The ground under the mast. It is really there, so nothing below it shows. Near the mast the yard is painted over the fields, and up close
// there are stones, blades of grass and the grain of the concrete, lit by the low sun.
#include "air.gdshaderinc"
uniform sampler2D land_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D site_a : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D site_b : repeat_disable, filter_linear_mipmap_anisotropic;      // gravel, concrete, sun, puddles
uniform sampler2D pad_a : source_color, repeat_disable, filter_linear_mipmap_anisotropic;      // the same for the slab, from nearer
uniform sampler2D pad_b : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D ground_h : repeat_enable, filter_linear_mipmap_anisotropic;     // gravel, grass, concrete, dry blades
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec2 shade = vec2(400.0, -800.0);// where the tip of the mast's shadow falls, from the foot
uniform float now = 0.0;
const vec2 MID = vec2(-3.0, 4.0); const float SPAN = 48.0; const vec2 PAD = vec2(-0.32, 0.55);
varying vec3 wp; varying vec2 g; varying vec3 n;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; g = VERTEX.xz; n = NORMAL; }
void fragment() {
	vec3 d = wp - CAMERA_POSITION_WORLD; float t = length(d); d /= t; vec3 sun = normalize(vec3(SUN_XZ.x, 0.30, SUN_XZ.y));
	vec4 far = texture(land_a, g / 3000.0 + 0.5); vec2 at = (g - MID) / SPAN + 0.5; vec2 pt = (g - PAD) / 10.24 + 0.5; vec4 near = vec4(0.0); vec4 w = vec4(0.0, 0.0, 1.0, 0.0); vec2 gx = dFdx(g), gy = dFdy(g);
	if (max(abs(at.x - 0.5), abs(at.y - 0.5)) < 0.5) { near = textureGrad(site_a, at, gx / SPAN, gy / SPAN); w = mix(w, textureGrad(site_b, at, gx / SPAN, gy / SPAN), near.a); }
	if (max(abs(pt.x - 0.5), abs(pt.y - 0.5)) < 0.5) { vec4 pa = textureGrad(pad_a, pt, gx / 10.24, gy / 10.24); near.rgb = mix(near.rgb, pa.rgb, pa.a); w = mix(w, textureGrad(pad_b, pt, gx / 10.24, gy / 10.24), pa.a); }
	float here = near.a; float r2 = texture(cloud, g * 0.0105).b, r3 = texture(cloud, g * 0.055).b, r4 = texture(cloud, g * 0.31).b;
	vec3 a = mix(far.rgb * (0.62 + 0.42 * r2 + 0.34 * r3), near.rgb, here); float mid = exp(-t * 0.012); a *= mix(1.0, 0.72 + 0.56 * r4, mid * (1.0 - 0.85 * w.g));
	// up close: what it is made of, and which side of it the sun is on
	float close = exp(-t * 0.070); vec4 mix4 = vec4(w.r, (1.0 - w.r) * (1.0 - w.g), w.g, 0.0); vec4 h4 = vec4(0.5); float h = 0.5; float lit = 1.0;
	if (t < 90.0) {
		vec2 q = g / 1.6; vec2 big = g / 5.3 + 0.37; vec4 b4 = textureGrad(ground_h, big, gx / 5.3, gy / 5.3); a *= mix(1.0, 0.55 + 1.05 * b4.g, 0.75 * mix4.y * smoothstep(90.0, 40.0, t) * smoothstep(2.0, 12.0, t));
		if (close > 0.04) {
			h4 = textureGrad(ground_h, q, gx / 1.6, gy / 1.6); h = dot(h4, mix4); vec2 s = normalize(sun.xz) * 0.0026; float up = h - dot(textureGrad(ground_h, q + s, gx / 1.6, gy / 1.6), mix4);
			lit = clamp(1.0 + close * up * (2.6 * w.r + 1.5 * mix4.y + 2.4 * w.g), 0.15, 2.1); vec3 blade = mix(vec3(0.86, 1.04, 0.72), vec3(1.45, 1.18, 0.86), smoothstep(0.30, 0.85, h4.a));
			a *= mix(vec3(1.0), mix(vec3(0.60 + 0.72 * h), blade * (0.34 + 1.35 * h), mix4.y), close * (1.0 - 0.25 * w.g));
		}
	}
	// the shadow of the mast, laid across the fields
	float len = length(shade); vec2 sd = shade / max(len, 0.01); float u = dot(g, sd); float off = abs(dot(g, vec2(-sd.y, sd.x))); float wide = 0.85 + u * 0.0022; float px = t * 0.0011; float m = smoothstep(wide + px + 0.15, max(wide - px, 0.0), off) * min(1.0, 1.6 * wide / (px + 0.5)) * step(0.0, u) * smoothstep(len + 2.0, len - 2.0, u);
	float crisp = exp(-max(u, 0.0) * 0.055); if (crisp > 0.03 && m > 0.0) { float bay = u * 153.0 / max(len, 1.0); float soft = 0.05 + u * 0.0045; float zig = abs(fract(bay * 0.5) * 2.0 - 1.0) * 1.8 - 0.9; float si = dot(g, vec2(-sd.y, sd.x)); float bars = max(smoothstep(0.055 + soft, 0.055, abs(off - 0.78)), max(smoothstep(0.03 + soft, 0.03, abs(si - zig)) * 0.8, smoothstep(0.05, 0.02, abs(fract(bay) - 0.5) - 0.45) * 0.0)); m = mix(m, m * bars * 1.25, crisp); }
	m *= 0.62 + 0.25 * crisp;
	float patchy = mix(1.0, smoothstep(0.30, 0.62, texture(cloud, g * 0.00016 + now * 0.0004).r), 0.55 * storm + 0.25); float wet = clamp(storm * 0.30 + pour, 0.0, 1.0);
	vec3 light = sunlight() * patchy * (1.0 - 0.72 * m) * w.b; vec3 c = a * (1.0 - 0.30 * wet) * (skylight() * mix(1.0, 0.75 + 0.35 * h, close) + light * lit * mix(1.0, clamp(dot(n, sun) / 0.288, 0.3, 1.8), close));
	// puddles, and wet concrete once it rains
	float pool = max(w.a * mix(1.0, wet, w.g), wet * w.g * 0.42 * smoothstep(0.30, 0.65, r3));
	if (pool > 0.02) { vec3 rf = reflect(d, normalize(vec3((r4 - 0.5) * 0.02 * (1.0 + 4.0 * wet), 1.0, (h4.a - 0.5) * 0.02 * (1.0 + 4.0 * wet)))); float f = 0.05 + 0.90 * pow(1.0 - max(rf.y, 0.0), 4.0); vec3 sky = mix(horizon(rf), skylight() * 0.62, clamp(rf.y * 1.5, 0.0, 1.0)); c = mix(c, c * 0.55 + sky * f * 0.72 + light * pow(max(dot(rf, sun), 0.0), 500.0) * 6.0, smoothstep(0.25, 0.75, pool)); }
	c += vec3(1.0, 0.66, 0.30) * far.a * smoothstep(0.30, 0.85, dusk) * 1.7 * (1.0 - here);
	ALBEDO = through_air(c, t, d);
}
