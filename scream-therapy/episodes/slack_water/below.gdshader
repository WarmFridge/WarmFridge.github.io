shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
// Everything you see when there is nothing there: the water, the underside of the surface, and the light coming down.
#include "water.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;
uniform float churn = 0.0;
uniform float white = 0.0;               // white water, all round you
varying vec3 dir;
void vertex() { dir = VERTEX; }
void fragment() {
	vec3 d = normalize(dir); vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; float depth = -eye.y; vec3 c = water(d, depth);
	float shaft = 0.0;                                                                // shafts of sun, all leaning the same way
	if (depth < 90.0) {
		for (int i = 0; i < 3; i++) { vec3 q = eye + d * (7.0 + 13.0 * float(i)); vec2 p = q.xz - SUN_IN.xz / SUN_IN.y * q.y; shaft += smoothstep(0.52, 0.86, texture(sea, p * 0.022 + now * vec2(0.0016, 0.0021) * float(i + 1)).a) * exp(-max(-q.y, 0.0) * 0.032) * step(q.y, 0.0); }
		c += vec3(0.030, 0.150, 0.165) * shaft * smoothstep(-0.02, 0.55, d.y);
	}
	if (d.y > 0.015 && depth > 0.0) {
		float t = depth / d.y; float see = exp(-t * 0.030);
		if (see > 0.004) {
			vec2 p = eye.xz + d.xz * t; vec2 s = (texture(sea, p * 0.10 + now * 0.014).rg - 0.5) * (0.50 + churn) + (texture(sea, p.yx * 0.027 - now * 0.008).rg - 0.5) * (0.55 + 1.5 * churn);
			vec3 n = normalize(vec3(s.x, -1.0, s.y)); vec3 r = refract(d, n, 1.333); vec3 q = water(normalize(vec3(d.x, -abs(d.y), d.z)), 0.0) * 1.5 + vec3(0.0, 0.02, 0.03);
			if (dot(r, r) > 0.01) { float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(r, -n), 0.0, 1.0), 5.0); q = mix(sky_color(normalize(r), 0.5) * vec3(0.55, 0.95, 1.0) * 1.25, q, f); }
			float foam = smoothstep(0.62 - 0.30 * churn, 0.80, texture(sea, p * 0.043 + 0.2).a + 0.2 * texture(sea, p * 0.31).b - 0.1) * churn; q = mix(q, vec3(0.30, 0.50, 0.55), foam * 0.8);
			c = mix(c, q, see);
		}
	}
	if (white > 0.0) {
		vec2 s = vec2(now * 0.42, -now * 0.31); vec3 w = pow(abs(d), vec3(3.0)); w /= w.x + w.y + w.z; vec2 a = texture(sea, d.zy * 0.55 + s).ab * w.x + texture(sea, d.xz * 0.55 - s).ab * w.y + texture(sea, d.xy * 0.55 + s.yx).ab * w.z, b = texture(sea, d.zy * 2.3 - s * 1.7).ab * w.x + texture(sea, d.xz * 2.3 + s * 1.9).ab * w.y + texture(sea, d.xy * 2.3 - s.yx * 1.8).ab * w.z;
		float f = a.x * 0.62 + b.x * 0.30 + (b.y - 0.5) * 0.35; c = mix(c, mix(vec3(0.10, 0.30, 0.34), vec3(0.62, 0.80, 0.82), smoothstep(0.30, 0.75, f)) * (0.55 + 0.45 * d.y + 0.25 * b.y), smoothstep(0.80 - 0.80 * white, 0.98 - 0.55 * white, f));
	}
	ALBEDO = c;
}
