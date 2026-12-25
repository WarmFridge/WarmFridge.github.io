shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// The sky, on a ball around your head. What is under it is real ground (ground.gdshader); only the haze past its rim is painted here.
#include "air.gdshaderinc"
uniform sampler2D land : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 foot = vec3(0.0);           // where the mast stands, in the scene
uniform float now = 0.0;
uniform vec3 flash_at = vec3(0.0, 0.3, -1.0); // the part of the cloud it lights up from inside
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 d = normalize(wp - eye); vec3 c; vec3 hz = horizon(d);
	float h = max(eye.y - foot.y, 0.05); float t = h / max(-d.y, 0.00002); vec2 g = eye.xz + d.xz * t - foot.xz;
	vec2 up = d.xz / (abs(d.y) + 0.10);
	vec4 far = texture(land, g / 3000.0 + 0.5); vec3 cl = texture(cloud, up * 0.10 + vec2(now * 0.0012, now * 0.0030)).rgb; vec3 cl2 = texture(cloud, up * 0.23 + vec2(now * 0.0020, now * 0.0062) + 0.4).rgb;
	if (d.y < 0.0) {                                             // past the rim of the ground (ground.gdshader), where only the colour of the fields is left
		c = through_air(far.rgb * (skylight() + sunlight() * mix(1.0, 0.62, 0.55 * storm + 0.25)), t, d);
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
