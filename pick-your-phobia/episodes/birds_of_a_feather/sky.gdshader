shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// Evening over the sea, on one ball round your head. The sun is behind you, and it goes down.
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 sun = vec3(0.25, 0.17, 0.95);
uniform vec3 moon = vec3(-0.5, 0.42, -0.75);
uniform float veil = 0.0;               // a cloud over the moon
uniform float dusk = 0.0;               // 0 a low sun, 0.5 it is gone, 1 night
uniform vec3 haze : source_color = vec3(0.7);
uniform float now = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h3(vec3 p) { p = fract(p * 0.1031 + 0.37); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
void fragment() {
	vec3 d = normalize(wp - (CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET)); float late = smoothstep(0.15, 0.60, dusk), night = smoothstep(0.50, 1.0, dusk);
	vec2 f = normalize(d.xz + 0.0001); float face = dot(f, normalize(sun.xz)) * 0.5 + 0.5; float s = max(dot(d, normalize(sun)), 0.0); float y = max(d.y, 0.0);
	vec3 low = mix(mix(vec3(0.62, 0.60, 0.62), vec3(1.10, 0.72, 0.38), pow(face, 3.0)), mix(vec3(0.20, 0.19, 0.27), vec3(0.95, 0.34, 0.12), pow(face, 4.0)), late); low = mix(low, mix(vec3(0.030, 0.038, 0.062), vec3(0.135, 0.075, 0.070), pow(face, 6.0)), night);
	vec3 top = mix(mix(vec3(0.22, 0.34, 0.54), vec3(0.075, 0.105, 0.21), late), vec3(0.010, 0.014, 0.030), night); vec3 c = mix(low, top, pow(smoothstep(-0.02, 0.62, y), 0.58));
	c += vec3(1.0, 0.56, 0.24) * (pow(s, 6.0) * 0.30 + pow(s, 80.0) * 0.7) * (1.0 - night) * mix(1.0, 0.75, late); c = mix(c, vec3(7.0, 4.2, 1.9) * mix(1.0, 0.45, late), smoothstep(0.99957, 0.99980, s) * step(0.0, d.y) * (1.0 - night));
	vec2 up = d.xz / (abs(d.y) + 0.12); vec3 k = texture(cloud, up * vec2(0.055, 0.105) + vec2(now * 0.0010, now * 0.0004)).rgb, k2 = texture(cloud, up * vec2(0.16, 0.30) + vec2(now * 0.0016, 0.3)).rgb; float edge = k.r * 0.75 + k2.r * 0.34 - k2.g * 0.12; float cover = smoothstep(0.50, 0.80, edge) * smoothstep(0.015, 0.14, y);
	vec3 lit = mix(mix(vec3(0.70, 0.62, 0.62), vec3(1.25, 0.86, 0.55), face), mix(vec3(0.20, 0.17, 0.25), vec3(1.15, 0.36, 0.18), face * face), late); lit = mix(lit, mix(vec3(0.022, 0.026, 0.040), vec3(0.085, 0.045, 0.050), pow(face, 3.0)), night); c = mix(c, lit * mix(1.0, 0.60, smoothstep(0.70, 1.0, edge)), cover * 0.85);
	vec3 cell = floor(d * 34.0), r = vec3(h3(cell), h3(cell + 17.0), h3(cell + 41.0)); float star = step(0.80, h3(cell + 71.0)) * smoothstep(0.0021, 0.0007, length(d - normalize(cell + 0.2 + 0.6 * r))) * (0.25 + r.x * r.x * 1.1); c += vec3(0.62, 0.68, 0.80) * star * night * (1.0 - cover) * smoothstep(0.03, 0.3, y);
	float m = dot(d, normalize(moon)); c += vec3(0.40, 0.50, 0.68) * night * (1.0 - 0.94 * veil) * (smoothstep(0.99984, 0.99989, m) * (1.05 + 0.75 * texture(cloud, d.xy * 9.0).b) + pow(max(m, 0.0), 220.0) * 0.22 + pow(max(m, 0.0), 14.0) * 0.05);
	if (d.y < 0.0) {                    // the sea, thirty metres down behind the far hedge, or the last of the land
		float t = 32.0 / max(-d.y, 0.0005); vec2 g = d.xz * t; float w = texture(cloud, g * vec2(0.010, 0.021) + now * vec2(0.004, 0.012)).b * 0.6 + texture(cloud, g * vec2(0.034, 0.071) - now * vec2(0.010, 0.022)).b * 0.4; float road = pow(max(dot(f, normalize(sun.xz)), 0.0), 60.0 + 200.0 * exp(-t * 0.004)); vec3 sea = mix(low * 0.55, mix(vec3(0.085, 0.125, 0.155), vec3(0.010, 0.014, 0.022), late), 0.62) * (0.75 + 0.5 * w);
		sea += vec3(1.5, 0.80, 0.36) * road * smoothstep(0.50, 0.72, w) * (1.0 - night) * 1.2; sea = mix(low * 0.8, sea, smoothstep(0.0, 0.02, -d.y)); c = mix(haze * 0.75, sea, smoothstep(0.10, 0.25, dot(f, vec2(0.0, 1.0)))); }
	ALBEDO = c;
}
