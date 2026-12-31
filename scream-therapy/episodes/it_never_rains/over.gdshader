shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
// What is over you once the house is gone: the inside of it, then the hole in the middle of it, then the other side of it, and then all of it.
#include "weather.gdshaderinc"
#include "beast.gdshaderinc"
uniform float now = 0.0;
uniform float eye = 0.0;                 // 0 the inside of the twister, 1 blue sky with a wall of cloud all round
uniform float close = 0.0;               // the other side comes over: 0 to 1
uniform float pale = 0.0;                // it is still the middle of the day outside
uniform float open = 0.0;                // 0 inside it, 1 out in front of it
uniform float inside = 0.0;              // up in the pipe itself, with the wall of it all round you
uniform float high = 0.0;                // how far up in it, in times its own width
uniform vec3 sunny = vec3(-0.42, 0.80, 0.43);
varying vec3 wp;
// As far off as anything can be: from high up you see the ground through what would otherwise be a ball round your head.
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec4 c = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); POSITION = vec4(c.xy, c.w * -0.99999, c.w); }
float at(float turns_, float a, float h, float v, float lod) { return textureLod(cloud, vec2(a * 0.1591549 * turns_ + h * 0.21 * turns_ + now * 0.055, h * v - now * 0.03), lod).r; }
// The wall of it from the inside. Below you it goes down to the ground, above you it goes up into the cloud
vec3 pipe(vec3 d, float light) {
	float l = max(length(d.xz), 1e-3), e = d.y / l, a = atan(d.z, d.x), h = high + e, lod = clamp(log2(e * e + 1.0) - 0.4, 0.0, 7.0), far = abs(e);
	float n = at(1.0, a, h, 0.34, lod), m = at(3.0, a + now * 0.13, h, 1.05, lod), k = at(9.0, a + now * 0.24, h, 2.9, lod + 0.4), g = n * 0.46 + m * 0.32 + k * 0.22;
	vec3 c = mix(vec3(0.004, 0.005, 0.005), vec3(0.120, 0.118, 0.092), smoothstep(0.36, 0.66, g)) * light; float near_ = 0.5 + 0.5 * cos(toward(a, bolt.x));
	c += bolt.y * vec3(0.55, 0.62, 0.80) * (0.05 + 1.5 * g * g) * (0.25 + 1.1 * pow(near_, 4.0)); vec3 deep = d.y > 0.0 ? vec3(0.060, 0.066, 0.058) * light + bolt.y * vec3(0.30, 0.35, 0.45) : vec3(0.012, 0.010, 0.008) * light;
	c = mix(deep, c, exp(-far * 0.42)); float rags = smoothstep(0.56, 0.74, textureLod(cloud, vec2(a * 0.1591549 * 2.0 + h * 0.6 + now * 0.34, h * 0.5 - now * 0.08), lod).r); return c * (1.0 - 0.75 * rags * exp(-far * 0.5));
}
void fragment() {
	vec3 d = normalize(wp - (CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET)); vec3 true_ = d; float low = d.y; d.y = max(d.y, 0.012); float light = mix(0.55, 2.2, pale);
	vec3 dark = vec3(0.0);
	if (open < 1.0) {
		// a pipe a mile high, seen from the bottom. Everything on it gets smaller towards the top
		float far = min(length(d.xz) / d.y, 60.0); vec2 q = d.xz / d.y + vec2(sin(now * 0.21), cos(now * 0.26)) * 0.14 * exp(-far * 1.2); float r = max(length(q), 0.012), a = atan(q.y, q.x), h = 1.0 / r, lod = clamp(log2(h * h + 1.0) - 1.6, 0.0, 7.0);
		float n = at(1.0, a, h, 0.23, lod), m = at(3.0, a + now * 0.10, h, 0.80, lod + 1.0), k = at(8.0, a + now * 0.16, h, 2.3, lod + 1.6), g = n * 0.50 + m * 0.32 + k * 0.18, up = exp(-h * 0.20);
		vec3 c = mix(vec3(0.006, 0.008, 0.008), vec3(0.135, 0.140, 0.108), smoothstep(0.34, 0.68, g)) * light; float near_ = 0.5 + 0.5 * cos(toward(a, bolt.x)), band = exp(-pow(abs((h - 1.4 - 3.0 * hash1(bolt.z)) * 0.55), 2.0));
		c += bolt.y * vec3(0.55, 0.62, 0.80) * (0.04 + 1.3 * g * g) * (0.20 + 1.3 * pow(near_, 5.0) * band + 0.5 * exp(-h)); c = mix(vec3(0.150, 0.165, 0.140) * light + bolt.y * vec3(0.10, 0.12, 0.16), c, up);
		float veil = smoothstep(0.54, 0.76, textureLod(cloud, vec2(a * 0.1591549 * 2.0 + h * 0.5 + now * 0.19, h * 0.35), lod).r); c *= 1.0 - 0.55 * veil * exp(-h * 0.5); dark = c;
	}
	if (open > 0.0) { vec3 c = under(d, light); vec3 dd = alt > 0.0 ? true_ : d; vec4 f = funnel(dd, light); c += strike(d); if (pack > 0.0) c = others(c + burning(d), dd, light, sky(vec3(d.x, 0.03, d.z))); if (alt > 0.0) { c = mix(sky(vec3(d.x, 0.03, d.z)), c, smoothstep(-0.02, 0.10, low)); } c = mix(c, f.rgb, f.a * beast.w); dark = mix(dark, c, open); }
	vec3 c = dark; float front = 0.0;
	if (eye > 0.0) {
		float a = atan(d.z, d.x), l = log(length(d.xz) / d.y + 0.02), el = d.y, w = textureLod(cloud, vec2(a * 0.31831 + l * 0.38 + now * 0.004, l * 0.50), 0.0).r, w2 = textureLod(cloud, vec2(a * 0.31831 * 3.0 + l * 0.9 + now * 0.007, l * 1.9), 0.0).r, w3 = textureLod(cloud, vec2(a * 0.31831 * 8.0 + l * 1.6 + now * 0.010, l * 5.5), 0.0).r, edge = 0.80 + 0.10 * (w - 0.5) + 0.05 * (w2 - 0.5);
		vec3 blue = mix(vec3(0.30, 0.52, 0.82), vec3(0.10, 0.27, 0.62), smoothstep(0.76, 1.0, el)); float sun = max(dot(d, normalize(sunny)), 0.0); blue += vec3(1.0, 0.92, 0.72) * (pow(sun, 900.0) * 14.0 + pow(sun, 24.0) * 0.28);
		float face = max(dot(normalize(vec3(-d.x, 0.35, -d.z)), normalize(sunny)), 0.0), fold = w * 0.50 + w2 * 0.30 + w3 * 0.20, tall = smoothstep(0.15, 0.82, el); vec3 wall = mix(vec3(0.085, 0.105, 0.135), vec3(0.98, 0.95, 0.88), clamp(face * 0.70 * tall + 0.95 * (fold - 0.46) + 0.36 * tall * tall, 0.0, 1.0)) * (0.55 + 0.75 * fold); wall = mix(vec3(0.120, 0.135, 0.150), wall, smoothstep(0.0, 0.35, el));
		vec3 fair = mix(wall, blue, smoothstep(edge - 0.012, edge + 0.05, el)); vec2 flat_ = d.xz / max(d.y, 0.3); float thin = textureLod(cloud, flat_ * 0.16 + now * 0.003, 0.0).r * 0.6 + textureLod(cloud, flat_.yx * 0.43 - now * 0.005, 0.0).r * 0.4; fair = mix(fair, vec3(0.93, 0.95, 0.98), smoothstep(0.50, 0.80, thin) * smoothstep(edge, edge + 0.12, el) * 0.42);
		c = mix(dark, fair, eye); if (close > 0.0) { float over = dot(d, normalize(vec3(0.35, 0.55, -0.76))) + 0.16 * (w - 0.5) + 0.10 * (w2 - 0.5) + 0.05 * (w3 - 0.5), line = mix(1.10, -0.35, close); front = smoothstep(line - 0.05, line + 0.03, over); c = mix(c, dark, front); c = mix(c, vec3(0.34, 0.34, 0.31), smoothstep(0.06, 0.0, abs(over - line)) * 0.45 * eye); }
	}
	vec3 haze = sky(vec3(d.x, 0.03, d.z)); ALBEDO = alt > 0.0 ? c : mix(c, haze, smoothstep(0.075, 0.0, low) * mix(max(open, 0.6 * (1.0 - eye)), 1.0, step(low, 0.0)));
	if (inside > 0.0) ALBEDO = mix(ALBEDO, pipe(true_, light), inside);
}
