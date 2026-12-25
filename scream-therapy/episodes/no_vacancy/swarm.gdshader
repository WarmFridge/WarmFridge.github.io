shader_type spatial;
render_mode cull_disabled;
// Hundreds of insects in one draw. Each one works out where it is from four random numbers and the time, so nothing has to be moved by hand.
uniform int mode = 0;                   // 0 on a wall or floor, 1 out of the shower, over and over, 2 wrapped round a body, 3 placed one by one, 4 flying round a light, 5 up out of the toilet, over the rim and away across the floor
uniform float now = 0.0;                // seconds since they started coming
uniform float amount = 1.0;             // how many of them there are, 0 to 1
uniform float spread = 6.0;             // they arrive over this many seconds
uniform float pace = 1.0;
uniform vec3 origin = vec3(0.0);        // a patch: a point, two directions along it, and the way out of it
uniform vec3 ax = vec3(1.0, 0.0, 0.0);
uniform vec3 ay = vec3(0.0, 1.0, 0.0);
uniform vec3 an = vec3(0.0, 0.0, 1.0);
uniform vec2 mid = vec2(0.0);           // where they end up
uniform vec2 size = vec2(1.0);
uniform float crowd = 1.0;             // below 1 they bunch towards the middle
uniform bool round_patch = false;
uniform vec4 gate = vec4(0.0, 0.0, -1.0, 0.0);   // where they come from, and how wide it is. Negative: they were always here
uniform float flee = 1e9;              // from this moment on every one of them is leaving: up the wall, and along the ceiling
uniform float stop = 1e9;              // and from this one on no more come out
uniform bool folds = false;             // goes over the skirting on to the floor (y < 0), round the corner (x > lim.y) and along the ceiling
uniform vec3 lim = vec3(-9.0, 9.0, 9.0);
uniform vec3 shoe0 = vec3(0.0, -9.0, 0.0);
uniform vec3 shoe1 = vec3(0.0, -9.0, 0.0);
uniform float shy = 0.13;               // how far they keep from your feet
uniform float ramp = 0.0;               // 1: a few at first, then more and more
uniform float loose = 1e9;              // from this moment on the ones that were always here wander off
uniform float cover = -9.0;             // the loose width of wallpaper hides whatever is lower than this
uniform sampler2D pit : filter_linear, repeat_disable;   // the hole behind it, blurred: they go down into it and come up out of it
uniform vec4 pit_at = vec4(0.0, 0.0, 1.0, 1.0);          // its top left corner, as you see it, and its size
uniform float deep = 0.0;
uniform float wide = 0.62;              // how far a spray opens out
uniform vec3 aim = vec3(0.4, -0.6, 0.1);
uniform vec3 you = vec3(0.0, -9.0, 0.0);
uniform vec4 box = vec4(-1.0, 1.0, -1.0, 0.0);   // the bathroom floor
uniform vec3 back : source_color = vec3(0.20, 0.075, 0.025);
uniform vec3 edge : source_color = vec3(0.32, 0.16, 0.05);
uniform vec3 limb : source_color = vec3(0.16, 0.065, 0.025);
uniform bool painted = true;
uniform sampler2D skin_a : source_color, filter_linear_mipmap_anisotropic;      // left half from above, right half from below
uniform sampler2D skin_n : filter_linear_mipmap_anisotropic;                    // slope across, slope along, roughness
uniform vec3 ext = vec3(9.5, -22.0, 26.0);                                      // the millimetres the skin covers: half width, front, back
uniform float relief = 1.5;
uniform float bands = 0.0;              // striped legs
uniform float big = 1.0;
uniform float gloss = 0.32;
uniform float hum = 0.0;                // a last-resort glow so they read in the dark
varying vec3 tone;
varying vec3 own;                      // where on the insect, in millimetres
varying float part;
varying vec3 sx;                        // across and along the insect, as you see it
varying vec3 sz;
varying float wing;
float last(float t, vec4 r) { float tau = mod(max(t - spread * r.y, 0.0), spread); return smoothstep(spread, spread - 0.22, tau); }      // they shrink away before they fall again

float begun(float t, vec4 r) { float s = spread * r.y; return step(s + floor(max(t - s, 0.0) / spread) * spread, stop); }
float h(float a, float k) { return fract(a * k + 0.137 * k); }
float due(vec4 r) { return spread * mix(r.y, sqrt(r.y), ramp); }
vec2 roam(float t, vec4 r) {
	float w = mix(0.5, 1.3, h(r.x, 57.0)) * pace; float u = t * w + 0.85 * sin(t * w * 1.7 + r.y * 40.0) / 1.7; float a = r.x * 40.0, b = r.w * 40.0;
	return vec2(sin(u + a) + 0.55 * sin(u * 2.3 + b), cos(u * 1.13 + b) + 0.55 * sin(u * 1.9 + a * 1.7));
}
vec3 patch_at(float t, vec4 r, out vec3 n) {
	float v = mix(0.10, 0.34, r.z) * pace; float tau = max(t - due(r), 0.0); vec2 e = vec2(r.x, h(r.w, 31.0)) * 2.0 - 1.0;
	if (round_patch) { float a = r.x * 6.2832; e = vec2(cos(a), sin(a)) * sqrt(h(r.w, 31.0)); }
	e *= mix(crowd, 1.0, h(r.y, 63.0)); vec2 to = mid + e * size * (1.0 + 1.9 * smoothstep(0.0, 7.0, t - loose - 5.0 * r.w)); vec2 q = to; float k = 1.0;
	if (gate.z >= 0.0) { vec2 g = gate.xy + (vec2(h(r.z, 43.0), h(r.x, 77.0)) - 0.5) * gate.zw; vec2 d = to - g; float len = max(length(d), 0.01); k = clamp(tau * v / len, 0.0, 1.0); q = g + d * k + vec2(-d.y, d.x) / len * sin(k * len * 8.0 + r.w * 30.0) * 0.045 * min(k * len * 6.0, 1.0); }
	q += roam(t, r) * mix(0.025, 0.075, h(r.z, 19.0)) * smoothstep(0.15, 1.0, k);
	float gone = max(t - flee - 0.5 * r.w, 0.0) * mix(0.55, 1.15, h(r.x, 91.0)); if (folds && gone > 0.0) { q.y += gone; if (q.y > lim.z) q.y = lim.z + min(q.y - lim.z, 1.25 * h(r.z, 29.0)); }
	n = an; vec3 p = origin + ax * q.x + ay * q.y;
	if (folds) {
		if (q.y < 0.0) { n = ay; p = origin + ax * clamp(q.x, lim.x, lim.y) - an * q.y; }
		else if (q.x > lim.y) { n = -ax; p = origin + ax * lim.y + ay * q.y + an * (q.x - lim.y); }
		else if (q.x < lim.x) { n = ax; p = origin + ax * lim.x + ay * q.y - an * (q.x - lim.x); }
		else if (q.y > lim.z) { n = -ay; p = origin + ax * q.x + ay * lim.z + an * (q.y - lim.z); }
	}
	if (deep > 0.0 && n == an) { vec2 u = (pit_at.xy - p.xy) / pit_at.zw; p -= an * deep * smoothstep(0.10, 0.85, textureLod(pit, u, 0.0).r) * step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0); }
	if (n.y > 0.5) { vec2 s = p.xz - shoe0.xz; float l = max(length(s), 0.001); p.xz += s / l * max(shy - l, 0.0); s = p.xz - shoe1.xz; l = max(length(s), 0.001); p.xz += s / l * max(shy - l, 0.0); }
	return p;
}
vec3 shower_at(float t, vec4 r, out vec3 n, out float air) {
	float tau = mod(max(t - spread * r.y, 0.0), spread); float a = r.x * 6.2832; float o = sqrt(h(r.w, 31.0));
	vec3 v = aim * mix(0.55, 1.35, r.z) + vec3(cos(a), 0.0, sin(a)) * o * wide; vec3 s = origin + vec3(cos(a), 0.0, sin(a)) * o * 0.045; float down = (v.y + sqrt(v.y * v.y + 19.6 * max(s.y, 0.05))) / 9.8; n = vec3(0.0, 1.0, 0.0);
	if (tau < down) {
		air = 1.0; vec3 p = s + v * tau - vec3(0.0, 4.9 * tau * tau, 0.0); float g = mix(0.20, 0.27, smoothstep(0.0, 0.35, you.y - p.y)) * smoothstep(0.42, 0.14, p.y - you.y); vec2 d = p.xz - you.xz; float l = max(length(d), 0.001); p.xz += d / l * max(g - l, 0.0); return p;
	}
	air = 0.0; vec3 p = s + v * down; p.y = 0.0; p.x = clamp(p.x, box.x, box.y); p.z = clamp(p.z, box.z, box.w); vec2 to = vec2(mix(box.x, box.y, h(r.z, 61.0)), mix(box.z, box.w, h(r.x, 23.0))); vec2 d = to - p.xz; float len = max(length(d), 0.01); float k = clamp((tau - down) * mix(0.12, 0.40, r.z) / len, 0.0, 1.0);
	p.xz += d * k + roam(t, r) * 0.05 * min(tau - down, 1.0); vec2 c = p.xz - shoe0.xz; float l = max(length(c), 0.001); p.xz += c / l * max(shy - l, 0.0); c = p.xz - shoe1.xz; l = max(length(c), 0.001); p.xz += c / l * max(shy - l, 0.0); return p;
}
vec3 wrap_at(float t, vec4 r, out vec3 n) {
	// origin.xy: lowest and highest, size: how thick across and front to back, mid: how much thicker it is at the top
	float tau = max(t - r.y * spread, 0.0); vec2 w = roam(t, r); float a = r.x * 6.2832 + w.x * 0.16; float to = mix(origin.x, origin.y, h(r.w, 31.0)); float y = max(origin.y - tau * mix(0.12, 0.30, r.z), to); if (gate.z < 0.0) y = to; y += w.y * 0.03;
	float k = clamp((y - origin.x) / max(origin.y - origin.x, 0.001), 0.0, 1.0); vec2 s = size * mix(vec2(1.0), mid, k); s *= 1.0 - 0.30 * smoothstep(0.80, 1.0, k); vec2 c = vec2(cos(a), sin(a)); c = sign(c) * pow(abs(c), vec2(0.82)); n = normalize(vec3(c.x / s.x, 0.0, c.y / s.y)); return vec3(c.x * s.x, y, c.y * s.y);
}
// half width, half depth, height, and how far the middle has moved, from the water to the foot of the bowl
const vec4 BOWL[11] = vec4[](vec4(0.030, 0.045, 0.288, 0.0), vec4(0.084, 0.114, 0.292, 0.0), vec4(0.122, 0.166, 0.360, 0.01), vec4(0.139, 0.177, 0.426, 0.005), vec4(0.171, 0.216, 0.431, 0.005), vec4(0.196, 0.247, 0.420, 0.005), vec4(0.188, 0.237, 0.385, 0.0), vec4(0.172, 0.222, 0.330, -0.01), vec4(0.122, 0.187, 0.240, -0.04), vec4(0.096, 0.168, 0.140, -0.07), vec4(0.118, 0.202, 0.003, -0.07));
vec3 bowl_point(float s, float a, float far) {
	vec2 c = vec2(cos(a), sin(a)); vec3 was = vec3(BOWL[0].x * c.x, BOWL[0].z, BOWL[0].y * c.y + BOWL[0].w);
	for (int i = 1; i < 11; i++) { vec3 b = vec3(BOWL[i].x * c.x, BOWL[i].z, BOWL[i].y * c.y + BOWL[i].w); float l = length(b - was); if (s < l) return mix(was, b, s / l); s -= l; was = b; }
	return was + vec3(c.x, 0.0, c.y) * min(s, far);
}
vec3 bowl_at(float t, vec4 r, out vec3 n) {
	float tau = mod(max(t - spread * r.y, 0.0), spread); float s = tau * mix(0.17, 0.36, r.z) * pace; float a = mix(-1.05, 4.19, r.x) + 0.22 * sin(tau * 1.7 + r.w * 40.0); float far = mix(0.05, 0.75, h(r.w, 31.0));
	vec3 p = bowl_point(s, a, far), q = bowl_point(s + 0.012, a, far + 0.012); vec3 round_it = vec3(-sin(a), 0.0, cos(a)); n = normalize(cross(round_it, q - p)); p += origin; if (p.y < origin.y + 0.02) { p.x = clamp(p.x, box.x, box.y); p.z = clamp(p.z, box.z, box.w); vec2 w = p.xz - shoe0.xz; float l = max(length(w), 0.001); p.xz += w / l * max(shy - l, 0.0); w = p.xz - shoe1.xz; l = max(length(w), 0.001); p.xz += w / l * max(shy - l, 0.0); }
	return p;
}
vec3 fly_at(float t, vec4 r) { float a = r.x * 40.0, b = r.w * 40.0; float w = mix(2.2, 4.4, r.z); return origin + vec3(sin(t * w + a) + 0.6 * sin(t * w * 1.9 + b), 0.7 * sin(t * w * 1.37 + b) + 0.4 * sin(t * 7.7 + a), cos(t * w * 1.13 + a) + 0.5 * sin(t * w * 2.3 + b)) * size.x; }

void vertex() {
	vec4 r = INSTANCE_CUSTOM; vec3 n = vec3(0.0, 1.0, 0.0), n2; float air = 0.0, air2; vec3 p = vec3(0.0), q = p; float show = step(h(r.z, 87.0), amount - 0.0001); float e = 0.05;
	float t = now;
	if (mode == 0) { p = patch_at(t, r, n); q = patch_at(t + e, r, n2); if (gate.z >= 0.0) show *= smoothstep(0.0, 0.25, t - due(r)); if (cover > -1.0) { float in_it = smoothstep(0.0, 0.03, min(pit_at.x - p.x, p.x - pit_at.x + pit_at.z)); show *= 1.0 - in_it * smoothstep(0.02, -0.02, p.y - cover); } }
	else if (mode == 1) { p = shower_at(t, r, n, air); q = shower_at(t + e, r, n2, air2); show *= step(spread * r.y, t) * last(t, r) * begun(t, r); }
	else if (mode == 2) { p = wrap_at(t, r, n); q = wrap_at(t + e, r, n2); if (gate.z >= 0.0) show *= step(r.y * spread, t); }
	else if (mode == 5) { p = bowl_at(t, r, n); q = bowl_at(t + e, r, n2); show *= step(spread * r.y, t) * last(t, r) * begun(t, r); if (length(q - p) > 0.2) q = p + vec3(0.0, 0.001, 0.0); }
	else if (mode == 4) { p = fly_at(t, r); q = fly_at(t + e, r); }
	vec3 d = q - p; float speed = length(d) / e; float go = clamp(speed / 0.06, 0.0, 1.3);
	if (mode == 3) { go = r.z; }
	// limbs
	float u = UV.x; vec3 v = VERTEX; own = VERTEX * 1000.0; part = u; float ph = (now * mix(3.4, 4.6, r.w) * pace + r.x * 9.0) * 6.2832; wing = 0.0;
	if (u > 5.5) { wing = 1.0; float f = sin(now * 95.0 + r.x * 30.0) * 1.05 + 0.25; float x = abs(v.x); v = vec3(sign(v.x) * x * cos(f), v.y + x * sin(f), v.z); }
	else if (u > 3.5) { float s = u > 4.5 ? 1.0 : -1.0; float k = UV.y * UV.y; v.x += k * 0.010 * sin(now * 5.0 + s * 1.7 + r.x * 40.0); v.y += k * 0.007 * sin(now * 7.1 + s + r.w * 40.0); }
	else if (u > 1.5) { float a = ph + fract(u) * 6.2832; float k = UV.y; if (air > 0.5) { a = now * 40.0 + u * 20.0; } v.z += k * sin(a) * 0.0042 * max(go, air); v.y += k * max(cos(a), 0.0) * 0.0030 * max(go, air); }
	v *= mix(0.72, 1.28, r.w) * show * big;
	if (mode != 3) {
		vec3 f = d - n * dot(d, n); if (length(f) < 1e-5) f = cross(n, vec3(0.31, 0.77, 0.55)); f = normalize(f);
		if (air > 0.5) { float s = t * mix(9.0, 20.0, r.z) + r.x * 20.0; vec3 k = normalize(vec3(r.x, r.w, r.z) - 0.5); n = normalize(n * cos(s) + cross(k, n) * sin(s)); f = normalize(cross(n, k)); }
		vec3 x = cross(f, n); VERTEX = p + x * v.x + n * v.y - f * v.z; NORMAL = normalize(x * NORMAL.x + n * NORMAL.y - f * NORMAL.z); sx = normalize((MODELVIEW_MATRIX * vec4(x, 0.0)).xyz); sz = normalize((MODELVIEW_MATRIX * vec4(-f, 0.0)).xyz);
	} else { VERTEX = v; sx = normalize(MODELVIEW_MATRIX[0].xyz); sz = normalize(MODELVIEW_MATRIX[2].xyz); }
	// colour
	if (u > 5.5) tone = mix(vec3(0.34, 0.29, 0.21), vec3(0.16, 0.12, 0.08), 0.5 + 0.5 * sin(UV.y * 17.0));
	else if (u > 1.25) tone = limb * (u > 3.5 ? mix(1.1, 0.7, UV.y) : u < 1.5 ? 1.0 : mix(1.55, 0.62, smoothstep(0.15, 0.75, UV.y)));
	else tone = vec3(1.0);
	tone *= mix(0.65, 1.30, h(r.x, 13.0));
}
void fragment() {
	vec3 c = tone; float rough = mix(gloss, 0.9, wing); float spec = 0.35;
	if (part < 1.05) {
		if (painted) {
			vec2 u = vec2(clamp(own.x / (ext.x * 2.0) + 0.5, 0.01, 0.99) * 0.5 + (UV.y > 0.5 ? 0.0 : 0.5), (own.z - ext.y) / (ext.z - ext.y)); vec3 m = texture(skin_n, u).rgb; c *= texture(skin_a, u).rgb * (UV.y > 0.5 ? 0.62 : 0.44);
			vec2 b = (m.xy - 0.502) * (UV.y > 0.5 ? relief : relief * 0.8); NORMAL = normalize(NORMAL + sx * b.x + sz * b.y); rough = clamp(m.z * gloss * 3.2, 0.10, 0.9); spec = 0.62;
			float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); c += c * edge * rim * rim * 2.2;                    // the edges let some light through
		} else c *= back * (0.8 + 0.3 * sin(own.z * 2.4));
	} else if (part < 1.25) { c = vec3(0.012, 0.009, 0.010); rough = 0.07; spec = 0.8; }
	else if (part < 5.5) {
		float v = UV.y; c *= mix(1.0, 0.20 + 1.5 * smoothstep(0.35, 0.65, 0.5 + 0.5 * sin(v * 34.0)), bands); c *= 0.80 + 0.34 * h(floor(own.z * 3.0) + floor(own.x * 3.0) * 7.0, 0.317); rough = 0.34; spec = 0.45;
	}
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = spec; EMISSION = c * hum;
}
