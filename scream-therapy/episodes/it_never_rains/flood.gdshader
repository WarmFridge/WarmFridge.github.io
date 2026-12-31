shader_type spatial;
render_mode cull_back;
// The water in the basement: brown, cold and never still. The same waves are in flood.gd, for what floats on it.
#include "weather.gdshaderinc"
uniform sampler2D sea : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float now = 0.0;
uniform float level = 0.0;
uniform float chop = 0.0;
uniform float puddle = 99.0;             // how much of the floor has been reached by what comes up the drain and in at the joints: 0 to 1, and more than that once it is no longer the floor
uniform float surge = 0.0;               // the same for what comes down the stairs
uniform float well = 0.0;                // how hard it comes up out of the drain
uniform sampler2D flow : repeat_disable, filter_linear;      // when each gets where, how high the floor is there, how far it is to something solid
uniform sampler2D slab : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float shiver = 0.0;              // something heavy is coming
uniform float suck = 0.0;                // and draws at it from above
uniform vec4 rings[4];                   // your hands and what falls in: x, z, how strong, since when
uniform vec4 pours[2];                   // where it comes down: x, z, how wide, how hard
uniform vec3 door = vec3(0.0);           // the light in the doorway at the top of the stairs, as it lies on the water
uniform float lamp = 1.0;                // how much light there is for the foam
uniform float gone = 0.0;                // what stood in it has gone, and the walls that held it
uniform vec4 burst = vec4(0.0);          // how far each side is open (right, end, left, back), 0 to 1
uniform float earth = -0.23;             // where it runs to
uniform float open = 0.0;                // and the sky, once there is one
uniform vec3 above = vec3(0.2, 0.4, 0.8);
uniform vec3 mud = vec3(0.085, 0.066, 0.038);
varying vec3 at;
varying vec2 o;                          // where on the sheet this is, before any of it ran out
varying vec2 lean;                       // how it slopes towards an open side
varying vec3 runs;                       // which way it runs there, and how much
const vec2 SINK = vec2(0.78, -1.32);
float wave(vec2 p) { return chop * clamp(level / 0.14, 0.0, 1.0) * (0.030 * sin(p.y * 3.1 - now * 3.3 + p.x * 1.3) + 0.022 * sin(p.x * 4.3 + now * 3.9 + p.y * 1.1) + 0.012 * sin(p.y * 7.7 + now * 6.1 - p.x * 4.7)) + 0.0025 * clamp(level / 0.05, 0.0, 1.0) * sin(p.x * 5.0 + now * 1.1) * sin(p.y * 4.0 - now * 0.9); }
vec4 floor_(vec2 p) { return textureLod(flow, (p - vec2(-2.40, -3.70)) / vec2(4.25, 5.20), 0.0); }
// how far inside the edge of the water this is: 0 at the edge, 1 where it is as deep as a film of water gets
float inside(vec4 q) { return max(max((puddle - q.r) * 55.0, (surge - q.g) * 45.0), (level - q.b) / 0.0035); }
float ring(vec2 p) { float s = 0.0; for (int i = 0; i < 4; i++) { float r = length(p - rings[i].xy), t = now - rings[i].w; s += rings[i].z * 0.010 * sin(r * 46.0 - t * 15.0) * exp(-abs(r - t * 0.33) * 9.0) * exp(-t * 1.3); } return s; }
float top(vec2 p) {
	float deep = clamp(level / 0.14, 0.0, 1.0), y = wave(p) + ring(p) * mix(0.35, 1.0, deep); for (int i = 0; i < 2; i++) { float r = length(p - pours[i].xy); y += pours[i].w * 0.030 * sin(r * 13.0 - now * 13.0) * exp(-r * 1.7) * mix(0.15, 1.0, deep); }
	if (suck > 0.0) { float r = length(p - vec2(0.0, -0.9)); y += suck * clamp(level * 1.6, 0.0, 1.0) * (0.16 * exp(-r * r * 1.6) + 0.035 * sin(atan(p.y + 0.9, p.x) * 3.0 - now * 7.0 + r * 6.0) * smoothstep(0.0, 0.6, r)); }
	if (well > 0.0) { float r = length(p - SINK); y += well * (0.030 * exp(-r * r / 0.0060) * (1.0 + 0.28 * sin(now * 11.0 + p.x * 40.0) + 0.17 * sin(now * 17.3 - p.y * 55.0)) + 0.0034 * sin(r * 62.0 - now * 15.0) * exp(-r * 7.0)); }
	if (surge > 0.0 && surge < 1.3) { float k = surge - floor_(p).g; y += 0.046 * exp(-pow(abs((k - 0.035) * 19.0), 2.0)) * smoothstep(1.15, 0.5, surge) + 0.005 * step(0.0, k) * sin(k * 80.0 - now * 6.0) * exp(-k * 9.0); }
	return y + shiver * 0.0022 * sin(p.x * 60.0) * sin(p.y * 60.0) * sin(now * 70.0);
}
// A wall goes, and what it held back runs out: towards that side the surface falls away in the curve water takes behind a dam that has burst, and out there it spreads over the earth.
vec4 opens(vec2 p) { vec4 f = clamp(1.0 - vec4(1.85 - p.x, p.y + 3.70, p.x + 2.40, 1.50 - p.y) / (0.35 + 2.1 * burst), 0.0, 1.0) * step(0.001, burst); return f * f; }
vec3 spill(vec2 p, float y) { vec4 f = opens(p); float d = 1.0 - (1.0 - f.x) * (1.0 - f.y) * (1.0 - f.z) * (1.0 - f.w); return vec3(p.x + (f.x - f.z) * 0.95 * min(burst.x + burst.z, 1.0), mix(y, earth, d * (0.25 + 0.75 * max(max(burst.x, burst.y), max(burst.z, burst.w)))), p.y + (f.w - f.y) * 0.95 * min(burst.y + burst.w, 1.0)); }
void vertex() {
	o = VERTEX.xz; float still = max(level, 0.003); at = vec3(o.x, still + max(top(o), -max(level, 0.001)), o.y); lean = vec2(0.0); runs = vec3(0.0);
	if (burst.x + burst.y + burst.z + burst.w > 0.0) {
		const float e = 0.05; vec3 n = cross(spill(o + vec2(0.0, e), still) - spill(o - vec2(0.0, e), still), spill(o + vec2(e, 0.0), still) - spill(o - vec2(e, 0.0), still)); n /= max(abs(n.y), 1e-5); lean = clamp(-n.xz, -4.0, 4.0);
		vec4 f = opens(o); runs = vec3(f.x - f.z, f.w - f.y, clamp(length(lean) * 0.7, 0.0, 1.0)); at = spill(o, at.y);
	}
	VERTEX = at;
}
void fragment() {
	vec2 p = at.xz; float e = 0.02; vec2 s = vec2(top(p + vec2(e, 0.0)) - top(p - vec2(e, 0.0)), top(p + vec2(0.0, e)) - top(p - vec2(0.0, e))) / (2.0 * e);
	vec4 a = texture(sea, p * 0.42 + now * vec2(0.021, 0.013)), b = texture(sea, p.yx * 1.25 - now * vec2(0.037, 0.026)), c = texture(sea, p * 3.4 + now * vec2(0.031, -0.047)); float live = 0.25 + chop * 0.8 + suck; s += ((a.rg - 0.5) * 0.18 + (b.rg - 0.5) * 0.22 + (c.rg - 0.5) * 0.14) * live;
	s += lean; float rim = min(min(o.x + 2.40, 1.85 - o.x), min(o.y + 3.70, 1.50 - o.y)), post = abs(length(p - vec2(-0.42, -0.46)) - 0.046); rim = min(rim, post);
	vec4 fl = floor_(o); rim = mix(rim, 9.0, step(0.5, gone)); float depth = 9.0, damp = 0.0, scum = 0.0;
	if (puddle < 20.0) {
		// a film of it, finding its way: a rounded edge that creeps over the dry concrete, ripples that run where it runs, and what it picked up on the way in front of it
		float k = inside(fl); if (k < -0.10) discard;
		vec2 h = vec2(0.012, 0.0), up = vec2(inside(floor_(p + h.xy)), inside(floor_(p + h.yx))) - k; up /= max(length(up), 0.02); depth = max(level - fl.b, 0.0045 * clamp(k, 0.0, 1.0)); damp = step(k, 0.0); float film = smoothstep(0.050, 0.012, depth), ph = fract(now * 0.55), pi = fract(ph + 0.5);
		vec4 run = mix(texture(sea, p * 2.3 + up * ph * 0.55), texture(sea, p * 2.3 + 0.37 + up * pi * 0.55), abs(ph * 2.0 - 1.0)); s = s * mix(1.0, 0.45, film) + (run.rg - 0.5) * 0.55 * film + up * 0.75 * smoothstep(0.9, 0.0, k); s *= 1.0 - damp;
		scum = smoothstep(0.0, 0.15, k) * smoothstep(1.5, 0.3, k) * smoothstep(0.46, 0.66, run.b * 0.6 + c.g * 0.4) * 0.55 + film * smoothstep(0.66, 0.80, run.b) * 0.25; rim = max(rim, 0.03 * film);
	}
	if (gone > 0.0) { float b = min(min(o.x + 2.40, 1.85 - o.x), min(o.y + 3.70, 1.50 - o.y)) - gone * (1.0 - 0.75 * runs.z) * (0.19 + 0.11 * sin(p.x * 2.3 + p.y * 1.7 + 0.4) + 0.07 * sin(p.y * 4.9 - p.x * 3.1 + 1.3) + 0.035 * sin(p.x * 9.7 + p.y * 7.3) + 0.12 * (c.b - 0.5)); if (b < 0.0) discard; rim = b * 0.6; }          // it runs out over the earth
	vec3 n = normalize(vec3(-s.x, 1.0, -s.y)); vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, d = normalize(at - eye), r = reflect(d, n); r.y = abs(r.y); float up_ = 1.0 - max(dot(-d, n), 0.0), sunny_ = clamp(open - 1.0, 0.0, 1.0), f = mix(0.03 + 0.97 * pow(up_, 5.0), 0.15 + 0.85 * pow(up_, 3.0), sunny_ * 0.9);
	// foam: churned up where it lands, carried outwards from there, in patches that thin out
	float hit = 0.0, boil = 0.0; for (int i = 0; i < 2; i++) { vec2 q = p - pours[i].xy; float r = length(q), g = atan(q.y, q.x) * 0.31831; boil += pours[i].w * smoothstep(pours[i].z * 2.0, pours[i].z * 0.4, r); hit += pours[i].w * exp(-r * 1.25) * smoothstep(0.36, 0.66, texture(sea, vec2(g, r * 0.75 - now * 0.42)).b * 0.6 + texture(sea, vec2(g * 3.0, r * 1.9 - now * 0.75)).a * 0.4); }
	if (well > 0.0) boil += well * 0.8 * smoothstep(0.13, 0.03, length(p - SINK));
	float grain = texture(sea, p * 7.5 + now * vec2(0.05, -0.03)).g, patch_ = smoothstep(0.54, 0.76, a.b * 0.55 + b.b * 0.45) * smoothstep(0.38, 0.62, c.b * 0.6 + grain * 0.4);
	float near = smoothstep(0.11, 0.0, abs(fl.a)) * smoothstep(0.52, 0.74, c.b * 0.5 + grain * 0.5) * 0.16 * step(gone, 0.5);          // what stands in it gathers scum, in flecks and not in a line
	float froth = clamp(near + patch_ * (0.10 + 0.55 * chop + 0.4 * suck) + scum + hit * (0.35 + 0.9 * smoothstep(0.35, 0.65, grain)) + boil * (0.45 + 0.6 * grain) + smoothstep(0.030, 0.004, rim) * (0.20 + 0.5 * c.g) * (0.35 + chop), 0.0, 1.0);
	if (runs.z > 0.0) { vec2 way = abs(runs.x) > abs(runs.y) ? vec2(sign(runs.x), 0.0) : vec2(0.0, sign(runs.y)); float along = dot(o, way), over = dot(o, way.yx); float st = texture(sea, vec2(over * 1.7, along * 0.45 - now * 0.95)).b * 0.6 + texture(sea, vec2(over * 4.1 + 0.3, along * 0.9 - now * 1.7)).a * 0.4; froth = clamp(froth + runs.z * (0.10 + 1.25 * smoothstep(0.40, 0.64, st)), 0.0, 1.0); }          // white streaks, the way it runs
	float t = (-3.44 - at.z) / min(r.z, -0.001); vec3 q = at + r * t; float lit = step(0.0, t) * smoothstep(-0.60, -0.50, q.x) * smoothstep(0.30, 0.20, q.x) * smoothstep(2.40, 2.52, q.y) * smoothstep(4.46, 4.34, q.y);
	vec3 u = open > 0.0 ? mix(sky(r), mix(vec3(0.27, 0.29, 0.31), above, smoothstep(0.45, 0.97, r.y)), smoothstep(0.1, 0.9, sunny_)) : vec3(0.0); float thick = smoothstep(0.002, 0.045, depth); vec3 body = mud * (0.7 + 0.6 * mix(a.b, 0.5, sunny_)) * mix(vec3(1.0), vec3(0.50, 0.62, 0.72), sunny_); if (depth < 1.0) body = mix(texture(slab, p * 0.5).rgb * vec3(0.74, 0.65, 0.53), body, thick);
	ALBEDO = mix(body, vec3(0.40, 0.36, 0.28), froth * 0.75); ROUGHNESS = mix(mix(0.055, 0.7, froth), 0.42, damp); SPECULAR = 0.5; METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); EMISSION = (door * lit + u * min(open, 1.0)) * f * (1.0 - froth) + mud * u * 0.35 + ALBEDO * 0.17 * thick + vec3(0.40, 0.36, 0.28) * froth * (0.10 + 0.30 * min(hit, 1.0) + 0.45 * min(boil, 1.0)) * lamp;
}
