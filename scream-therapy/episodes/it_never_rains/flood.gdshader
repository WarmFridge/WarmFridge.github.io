shader_type spatial;
render_mode cull_back;
// The water in the basement: brown, cold and never still. The same waves are in flood.gd, for what floats on it.
#include "weather.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float now = 0.0;
uniform float level = 0.0;
uniform float chop = 0.0;
uniform float puddle = 99.0;             // while it is only a puddle: how far it has come from the drain
uniform float shiver = 0.0;              // something heavy is coming
uniform float suck = 0.0;                // and draws at it from above
uniform vec4 rings[4];                   // your hands and what falls in: x, z, how strong, since when
uniform vec4 pours[2];                   // where it comes down: x, z, how wide, how hard
uniform vec3 door = vec3(0.0);           // the light in the doorway at the top of the stairs, as it lies on the water
uniform float open = 0.0;                // and the sky, once there is one
uniform vec3 above = vec3(0.2, 0.4, 0.8);
uniform vec3 mud = vec3(0.085, 0.066, 0.038);
varying vec3 at;
float wave(vec2 p) { return chop * (0.030 * sin(p.y * 3.1 - now * 3.3 + p.x * 1.3) + 0.022 * sin(p.x * 4.3 + now * 3.9 + p.y * 1.1) + 0.012 * sin(p.y * 7.7 + now * 6.1 - p.x * 4.7)) + 0.0025 * sin(p.x * 5.0 + now * 1.1) * sin(p.y * 4.0 - now * 0.9); }
float ring(vec2 p) { float s = 0.0; for (int i = 0; i < 4; i++) { float r = length(p - rings[i].xy), t = now - rings[i].w; s += rings[i].z * 0.010 * sin(r * 46.0 - t * 15.0) * exp(-abs(r - t * 0.33) * 9.0) * exp(-t * 1.3); } return s; }
float top(vec2 p) {
	float y = wave(p) + ring(p); for (int i = 0; i < 2; i++) { float r = length(p - pours[i].xy); y += pours[i].w * 0.030 * sin(r * 13.0 - now * 13.0) * exp(-r * 1.7); }
	float r = length(p - vec2(0.0, -0.9)); y += suck * (0.16 * exp(-r * r * 1.6) + 0.035 * sin(atan(p.y + 0.9, p.x) * 3.0 - now * 7.0 + r * 6.0) * smoothstep(0.0, 0.6, r)); return y + shiver * 0.0022 * sin(p.x * 60.0) * sin(p.y * 60.0) * sin(now * 70.0);
}
void vertex() { at = vec3(VERTEX.x, level + top(VERTEX.xz), VERTEX.z); VERTEX = at; }
void fragment() {
	vec2 p = at.xz; float e = 0.02; vec2 s = vec2(top(p + vec2(e, 0.0)) - top(p - vec2(e, 0.0)), top(p + vec2(0.0, e)) - top(p - vec2(0.0, e))) / (2.0 * e);
	vec4 a = texture(sea, p * 0.42 + now * vec2(0.021, 0.013)), b = texture(sea, p.yx * 1.25 - now * vec2(0.037, 0.026)), c = texture(sea, p * 3.4 + now * vec2(0.031, -0.047)); float live = 0.25 + chop * 0.8 + suck; s += ((a.rg - 0.5) * 0.18 + (b.rg - 0.5) * 0.22 + (c.rg - 0.5) * 0.14) * live;
	float rim = min(min(p.x + 2.40, 1.85 - p.x), min(p.y + 3.70, 1.50 - p.y)), post = abs(length(p - vec2(-0.42, -0.46)) - 0.046); rim = min(rim, post);
	if (puddle < 20.0) { float far = length(p - vec2(0.78, -1.32)) + 0.55 * (texture(cloud, p * 0.21).r - 0.5) + 0.12 * (texture(cloud, p * 0.9).r - 0.5); rim = min(rim, puddle - far); if (puddle < far) discard; }
	vec3 n = normalize(vec3(-s.x, 1.0, -s.y)); vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, d = normalize(at - eye), r = reflect(d, n); r.y = abs(r.y); float f = 0.03 + 0.97 * pow(1.0 - max(dot(-d, n), 0.0), 5.0);
	float web = smoothstep(0.055, 0.0, abs(a.a - 0.5 + (b.b - 0.5) * 0.5)) + 0.6 * smoothstep(0.05, 0.0, abs(b.a - 0.5 + (c.b - 0.5) * 0.4)), hit = 0.0; for (int i = 0; i < 2; i++) hit += pours[i].w * smoothstep(pours[i].z * 2.6, pours[i].z * 0.5, length(p - pours[i].xy));
	float froth = clamp(web * (0.05 + 0.45 * smoothstep(0.45, 0.75, a.b) * chop + hit) + smoothstep(0.030, 0.004, rim) * (0.25 + 0.5 * c.g) * (0.35 + chop) + hit * 0.55 * c.g + suck * web * 0.35, 0.0, 1.0);
	float t = (-3.44 - at.z) / min(r.z, -0.001); vec3 q = at + r * t; float lit = step(0.0, t) * smoothstep(-0.60, -0.50, q.x) * smoothstep(0.30, 0.20, q.x) * smoothstep(2.40, 2.52, q.y) * smoothstep(4.46, 4.34, q.y);
	vec3 u = open > 0.0 ? mix(sky(r), above, step(1.5, open)) : vec3(0.0); ALBEDO = mix(mud * (0.7 + 0.6 * a.b), vec3(0.52, 0.50, 0.43), froth * 0.8); ROUGHNESS = mix(0.055, 0.7, froth); SPECULAR = 0.5; METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); EMISSION = (door * lit + u * min(open, 1.0)) * f * (1.0 - froth) + mud * u * 0.35;
}
