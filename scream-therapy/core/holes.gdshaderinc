// Holes in skin. Not painted on: for every spot the look is followed down into the hole, to the wall of it or to what is sitting in there, so they are as deep as they look.
// Where they are and how wide is up to the episode; art/holes.png says which two are nearest (tools/build_holes.py). All of it is in the frame of the open right hand.
#define MANY 96
uniform sampler2D holes_map : filter_nearest, repeat_disable;
uniform sampler2D skin_grain : filter_linear_mipmap_anisotropic, repeat_enable;      // the furrows of skin from very near
uniform sampler2D marks : filter_linear, repeat_disable, hint_default_black;       // what has been done to it: red the pen, green fingernails
uniform vec4 holes_on = vec4(-0.056, -0.142, 0.112, 0.140);                      // what the maps cover
uniform vec4 pits[MANY];                                                        // x, z, how wide (0 there is none), and how high the hand is there
uniform vec4 pits_in[MANY];                                                     // what sits in it: how far up (0 level with the skin, -1 deep down, below -2 nobody), which way it leans, and how far it has filled with blood. Below 0 there is only a spot that is about to open
uniform float truth = 0.0;                                                      // 0 what you see, 1 what is there
struct Hole { float on; vec3 col; vec3 n; float wet; float dark; float halo; float pale; vec2 tilt; };
// at: this spot, from the middle of the hole, x and y across the skin and z out of it. look: from your eye to it, the same way round. px: how much one dot on the screen covers. blot: two uneven numbers that go with the spot.
Hole hole(vec3 at, vec3 look, float R, vec4 who, float seed, float px, vec2 blot) {
	Hole h; h.on = 0.0; h.col = vec3(0.0); h.n = vec3(0.0, 0.0, 1.0); h.wet = 0.0; h.dark = 1.0; h.halo = 0.0; h.pale = 0.0; h.tilt = vec2(0.0);
	float r = length(at.xy), a = atan(at.y, at.x); vec2 out_ = r > 1e-6 ? at.xy / r : vec2(0.0);
	if (who.w < 0.0) { float k = r / 0.0021, m = -who.w * exp(-k * k * 1.6); h.tilt = -out_ * m * k * 0.85; h.halo = m * 0.9; h.on = smoothstep(0.00042, 0.00022, r) * clamp(-who.w * 2.0 - 1.0, 0.0, 1.0); h.col = vec3(0.16, 0.010, 0.010); h.wet = 0.8; return h; }
	if (truth > 0.5) {                                                            // somebody has picked at it, with something sharp
		float R2 = R * (1.15 + 0.95 * blot.x + 0.22 * sin(a * 3.0 + seed * 40.0)), in_ = smoothstep(R2, R2 * 0.80, r), mid = smoothstep(R2 * 0.80, R2 * 0.25, r); h.on = in_; h.halo = exp(-max(r - R2, 0.0) / (R * 0.35)) * 0.8; h.pale = 0.0;
		h.col = mix(vec3(0.150, 0.040, 0.026), vec3(0.42, 0.055, 0.040), smoothstep(R2 * 0.92, R2 * 0.62, r)); h.col = mix(h.col, vec3(0.20, 0.008, 0.008), mid * (0.4 + 0.6 * blot.y)); h.wet = smoothstep(R2 * 0.85, R2 * 0.55, r) * (0.55 + 0.45 * blot.y);
		h.n = normalize(vec3(-out_ * (1.0 - mid) * 0.75 + (blot - 0.5) * 0.9, 1.0)); return h;
	}
	R *= 1.0 + 0.060 * sin(a * 3.0 + seed * 40.0) + 0.040 * sin(a * 5.0 + seed * 90.0) + 0.05 * (blot.x - 0.5);
	// the lip: it stands up a little, tight and pale, and it is sore further out
	float q = (r - R * 1.20) / (R * 0.26), hump = exp(-q * q); h.tilt = out_ * (hump * q * -2.0 / 0.26 * 0.17); h.pale = hump; h.halo = exp(-max(r - R, 0.0) / (R * 0.32 + 0.0003)) * (0.65 + 0.70 * blot.x);      // only near it: further out it is painted (marks), or it would stop where the next hole is still closed
	float rim = smoothstep(R + px, R - px, r);
	// down the hole: wider below than at the top, about twice as deep as wide
	vec3 k = vec3(1.0, 1.0, 1.0 / 1.9); float Rs = R * 1.14, low = sqrt(Rs * Rs - R * R); vec3 o = at * k + vec3(0.0, 0.0, low), d = look * k; float A = dot(d, d), B = dot(o, d), C = dot(o, o) - Rs * Rs; float far = (-B + sqrt(max(B * B - A * C, 0.0))) / A;
	vec3 wall = o + d * far; float deep = clamp((low - wall.z) / (low + Rs), 0.0, 1.0), wa = atan(wall.y, wall.x); vec3 wn = normalize(-wall * k);
	float ring = 0.5 + 0.5 * sin(deep * 30.0 + sin(wa * 3.0 + seed * 20.0) * 1.6), folds_ = 0.5 + 0.5 * sin(wa * 9.0 + seed * 50.0 + sin(deep * 9.0) * 1.5);
	h.col = mix(vec3(0.62, 0.235, 0.175), vec3(0.47, 0.060, 0.045), smoothstep(0.0, 0.16, deep)); h.col = mix(h.col, vec3(0.20, 0.012, 0.012), smoothstep(0.18, 0.80, deep)) * (0.74 + 0.16 * ring + 0.14 * folds_);
	h.dark = mix(1.0, 0.10, smoothstep(0.10, 0.92, deep)); h.n = normalize(wn + vec3(-out_ * (ring - 0.5) * 0.35, (ring - 0.5) * 0.5)); h.wet = 0.92; h.on = rim;
	if (who.w > 0.0) {                                                            // it fills up
		float lv = who.w, Rb = R * (1.0 + max(lv - 0.5, 0.0) * 1.5 * (0.7 + 0.6 * blot.x));
		if (lv > 0.5) { float e = smoothstep(Rb + px, Rb - px, r); if (e > 0.0) { float s = r / Rb; h.col = mix(vec3(0.34, 0.010, 0.008), vec3(0.15, 0.003, 0.004), smoothstep(1.0, 0.6, s)); h.n = normalize(vec3(out_ * s * s * s * 1.7 * (lv - 0.4), 1.0)); h.on = max(e, rim); h.wet = 1.0; h.dark = 1.0; h.tilt *= 1.0 - e; } }
		else { float t = (-(1.0 - lv * 2.0) * R * 2.0) / min(look.z, -0.05); if (t < far) { vec2 pp = at.xy + look.xy * t; h.col = vec3(0.19, 0.004, 0.005); h.n = normalize(vec3(pp / R * 0.25, 1.0)); h.wet = 1.0; h.dark = mix(0.35, 1.0, lv * 2.0); } }
		return h;
	}
	// and who lives there
	if (who.x > -2.0) {
		float rh = R * 0.80, up = who.x > 0.0 ? who.x * R * 1.5 : who.x * R * 2.6; vec3 kk = vec3(1.0, 1.0, 0.72); vec3 m = vec3(who.yz * R * 0.45 * (1.0 + 0.6 * max(who.x, 0.0)), up - rh / 0.72); vec3 oo = (at - m) * kk, dd = look * kk; float a2 = dot(dd, dd), b2 = dot(oo, dd), c2 = dot(oo, oo) - rh * rh, s2 = b2 * b2 - a2 * c2;
		if (s2 > 0.0) {
			float t = (-b2 - sqrt(s2)) / a2; vec3 p = oo + dd * t;
			if (t < 0.0 || (r < R && t < far)) {
				vec3 n = normalize(p * kk); float f = p.z / rh, rows = f * 15.0, band = sin(rows), top = length(p.xy) / rh, round_ = atan(p.y, p.x); vec3 c = mix(vec3(0.58, 0.41, 0.29), vec3(0.80, 0.71, 0.55), 0.5 + 0.5 * band) * mix(vec3(1.0, 0.78, 0.70), vec3(1.0), clamp(f + 0.6, 0.0, 1.0));
				float spine = smoothstep(0.25, 0.8, sin(round_ * 17.0 + floor(rows / 6.2832 + 0.25) * 2.4 + seed * 30.0)) * smoothstep(0.35, 0.95, -band) * step(0.30, top); c = mix(c, vec3(0.075, 0.032, 0.018), spine * 0.85);      // rows of little hooks, so that it does not slip out
				vec2 e = vec2(abs(p.x) - 0.19 * rh, p.y) / rh; float plate = length(e * vec2(1.15, 0.80)); c = mix(c, c * vec3(0.66, 0.50, 0.40), smoothstep(0.62, 0.36, top) * step(0.0, f)); c = mix(c, vec3(0.115, 0.048, 0.022), smoothstep(0.150, 0.115, plate) * step(0.0, f)); c = mix(c, vec3(0.012, 0.005, 0.003), smoothstep(0.034, 0.018, abs(abs(e.x + e.y * 0.25) - 0.045)) * smoothstep(0.105, 0.080, plate) * step(0.0, f));      // what it breathes with. It looks like a face
				float sunk = clamp(-(at.z + look.z * t) / (R * 3.0), 0.0, 1.0); h.col = c; h.n = normalize(n + vec3(0.0, 0.0, 1.0) * band * -0.14); h.dark = mix(1.0, 0.12, smoothstep(0.0, 0.85, sunk)); h.wet = 0.62; float edge = smoothstep(0.0, 0.25, s2 / (rh * rh * a2)); h.on = t < 0.0 ? max(rim, edge) : rim;
			}
		}
	}
	return h;
}
