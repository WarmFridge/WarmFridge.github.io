shader_type spatial;
render_mode cull_back;
// The water in the basement: brown, cold and never still. The same waves are in flood.gd, for what floats on it.
#include "weather.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float now = 0.0;
uniform float level = 0.0;
uniform float chop = 0.0;
uniform float puddle = 99.0;             // while it is only a puddle: how far it has come from the drain
uniform float surge = -1.0;              // and how far what came down the stairs has run
uniform float shiver = 0.0;              // something heavy is coming
uniform float suck = 0.0;                // and draws at it from above
uniform vec4 rings[4];                   // your hands and what falls in: x, z, how strong, since when
uniform vec4 pours[2];                   // where it comes down: x, z, how wide, how hard
uniform vec3 door = vec3(0.0);           // the light in the doorway at the top of the stairs, as it lies on the water
uniform float lamp = 1.0;                // how much light there is for the foam
uniform float open = 0.0;                // and the sky, once there is one
uniform vec3 above = vec3(0.2, 0.4, 0.8);
uniform vec3 mud = vec3(0.085, 0.066, 0.038);
varying vec3 at;
float wave(vec2 p) { return chop * (0.030 * sin(p.y * 3.1 - now * 3.3 + p.x * 1.3) + 0.022 * sin(p.x * 4.3 + now * 3.9 + p.y * 1.1) + 0.012 * sin(p.y * 7.7 + now * 6.1 - p.x * 4.7)) + 0.0025 * sin(p.x * 5.0 + now * 1.1) * sin(p.y * 4.0 - now * 0.9); }
float ring(vec2 p) { float s = 0.0; for (int i = 0; i < 4; i++) { float r = length(p - rings[i].xy), t = now - rings[i].w; s += rings[i].z * 0.010 * sin(r * 46.0 - t * 15.0) * exp(-abs(r - t * 0.33) * 9.0) * exp(-t * 1.3); } return s; }
float top(vec2 p) {
	float y = wave(p) + ring(p); for (int i = 0; i < 2; i++) { float r = length(p - pours[i].xy); y += pours[i].w * 0.030 * sin(r * 13.0 - now * 13.0) * exp(-r * 1.7); }
	float r = length(p - vec2(0.0, -0.9)); y += suck * (0.16 * exp(-r * r * 1.6) + 0.035 * sin(atan(p.y + 0.9, p.x) * 3.0 - now * 7.0 + r * 6.0) * smoothstep(0.0, 0.6, r)); if (surge > 0.0) { float q = surge - length(p - vec2(-0.15, -0.72)) - 0.35 * (textureLod(cloud, p * 0.35, 0.0).r - 0.5); y += 0.055 * exp(-q * q * 26.0) * smoothstep(5.2, 1.0, surge) + 0.012 * step(0.0, q) * sin(q * 17.0) * exp(-q * 1.4); } return y + shiver * 0.0022 * sin(p.x * 60.0) * sin(p.y * 60.0) * sin(now * 70.0);
}
void vertex() { at = vec3(VERTEX.x, level + top(VERTEX.xz), VERTEX.z); VERTEX = at; }
void fragment() {
	vec2 p = at.xz; float e = 0.02; vec2 s = vec2(top(p + vec2(e, 0.0)) - top(p - vec2(e, 0.0)), top(p + vec2(0.0, e)) - top(p - vec2(0.0, e))) / (2.0 * e);
	vec4 a = texture(sea, p * 0.42 + now * vec2(0.021, 0.013)), b = texture(sea, p.yx * 1.25 - now * vec2(0.037, 0.026)), c = texture(sea, p * 3.4 + now * vec2(0.031, -0.047)); float live = 0.25 + chop * 0.8 + suck; s += ((a.rg - 0.5) * 0.18 + (b.rg - 0.5) * 0.22 + (c.rg - 0.5) * 0.14) * live;
	float rim = min(min(p.x + 2.40, 1.85 - p.x), min(p.y + 3.70, 1.50 - p.y)), post = abs(length(p - vec2(-0.42, -0.46)) - 0.046); rim = min(rim, post);
	if (puddle < 20.0) { float far = length(p - vec2(0.78, -1.32)) + 0.55 * (texture(cloud, p * 0.21).r - 0.5) + 0.12 * (texture(cloud, p * 0.9).r - 0.5); float ran = surge - length(p - vec2(-0.15, -0.72)) - 0.35 * (texture(cloud, p * 0.35).r - 0.5) - 0.10 * (texture(cloud, p * 1.3).r - 0.5), in_ = max(puddle - far, ran); rim = min(rim, in_); if (in_ < 0.0) discard; }
	vec3 n = normalize(vec3(-s.x, 1.0, -s.y)); vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, d = normalize(at - eye), r = reflect(d, n); r.y = abs(r.y); float f = 0.03 + 0.97 * pow(1.0 - max(dot(-d, n), 0.0), 5.0);
	// foam: churned up where it lands, carried outwards from there, in patches that thin out
	float hit = 0.0, boil = 0.0; for (int i = 0; i < 2; i++) { vec2 q = p - pours[i].xy; float r = length(q), g = atan(q.y, q.x) * 0.31831; boil += pours[i].w * smoothstep(pours[i].z * 2.0, pours[i].z * 0.4, r); hit += pours[i].w * exp(-r * 1.25) * smoothstep(0.36, 0.66, texture(sea, vec2(g, r * 0.75 - now * 0.42)).b * 0.6 + texture(sea, vec2(g * 3.0, r * 1.9 - now * 0.75)).a * 0.4); }
	float grain = texture(sea, p * 7.5 + now * vec2(0.05, -0.03)).g, patch_ = smoothstep(0.54, 0.76, a.b * 0.55 + b.b * 0.45) * smoothstep(0.38, 0.62, c.b * 0.6 + grain * 0.4);
	float froth = clamp(patch_ * (0.10 + 0.55 * chop + 0.4 * suck) + hit * (0.35 + 0.9 * smoothstep(0.35, 0.65, grain)) + boil * (0.45 + 0.6 * grain) + smoothstep(0.030, 0.004, rim) * (0.20 + 0.5 * c.g) * (0.35 + chop), 0.0, 1.0);
	float t = (-3.44 - at.z) / min(r.z, -0.001); vec3 q = at + r * t; float lit = step(0.0, t) * smoothstep(-0.60, -0.50, q.x) * smoothstep(0.30, 0.20, q.x) * smoothstep(2.40, 2.52, q.y) * smoothstep(4.46, 4.34, q.y);
	vec3 u = open > 0.0 ? mix(sky(r), above, step(1.5, open)) : vec3(0.0); ALBEDO = mix(mud * (0.7 + 0.6 * a.b), vec3(0.40, 0.36, 0.28), froth * 0.75); ROUGHNESS = mix(0.055, 0.7, froth); SPECULAR = 0.5; METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); EMISSION = (door * lit + u * min(open, 1.0)) * f * (1.0 - froth) + mud * u * 0.35 + ALBEDO * 0.07 + vec3(0.40, 0.36, 0.28) * froth * (0.10 + 0.30 * min(hit, 1.0) + 0.45 * min(boil, 1.0)) * lamp;
}
