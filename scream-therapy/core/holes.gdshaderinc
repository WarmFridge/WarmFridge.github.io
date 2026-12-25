// Holes in skin. Not painted on: for every spot the look is followed down into the hole, to the wall of it or to what is sitting in there, so they are as deep as they look.
// Where they are and how wide is up to the episode; art/holes.png says which two are nearest (tools/build_holes.py). All of it is in the frame of the open right hand.
#define MANY 96
uniform sampler2D holes_map : filter_nearest, repeat_disable;
uniform vec4 holes_on = vec4(-0.056, -0.142, 0.112, 0.140);                      // what the map covers
uniform vec4 pits[MANY];                                                        // x, z, how wide (0 there is none), and how high the hand is there
uniform vec4 pits_in[MANY];                                                     // what sits in it: how far up (0 level with the skin, -1 deep down, below -2 nobody), which way it leans, and how much it bleeds
uniform float truth = 0.0;                                                      // 0 what you see, 1 what is there
struct Hole { float on; vec3 col; vec3 n; float wet; float dark; float halo; vec2 tilt; };
float grain(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
// at: this spot, from the middle of the hole, x and y across the skin and z out of it. look: from your eye to it, the same way round. px: how much one dot on the screen covers.
Hole hole(vec3 at, vec3 look, float R, vec4 who, float seed, float px) {
	Hole h; h.on = 0.0; h.col = vec3(0.0); h.n = vec3(0.0, 0.0, 1.0); h.wet = 0.0; h.dark = 1.0; h.halo = 0.0; h.tilt = vec2(0.0);
	float r = length(at.xy), a = atan(at.y, at.x); R *= 1.0 + 0.055 * sin(a * 3.0 + seed * 40.0) + 0.035 * sin(a * 5.0 + seed * 90.0);
	// the lip: it stands up a little, tight and shiny, and red further out
	float q = (r - R * 1.22) / (R * 0.30), hump = exp(-q * q); h.tilt = r > 1e-6 ? at.xy / r * (hump * q * -2.0 / 0.30 * 0.20) : vec2(0.0); h.halo = exp(-max(r - R, 0.0) / (R * 0.85)); 
	float rim = smoothstep(R + px, R - px, r);
	// down the hole: wider below than at the top, about twice as deep as wide
	vec3 k = vec3(1.0, 1.0, 1.0 / 2.1); float Rs = R * 1.16, low = sqrt(Rs * Rs - R * R); vec3 o = at * k + vec3(0.0, 0.0, low), d = look * k; float A = dot(d, d), B = dot(o, d), C = dot(o, o) - Rs * Rs; float far = (-B + sqrt(max(B * B - A * C, 0.0))) / A;
	vec3 wall = o + d * far; float deep = clamp((low - wall.z) / (low + Rs), 0.0, 1.0); vec3 wn = normalize(-wall * k);
	float ring = 0.5 + 0.5 * sin(deep * 34.0 + sin(atan(wall.y, wall.x) * 3.0 + seed * 20.0) * 1.3);
	h.col = mix(vec3(0.40, 0.085, 0.060), vec3(0.17, 0.012, 0.012), smoothstep(0.0, 0.35, deep)) * (0.82 + 0.18 * ring); h.dark = mix(1.0, 0.045, smoothstep(0.05, 0.80, deep)); h.n = wn; h.wet = 0.85; h.on = rim;
	// and who lives there
	if (who.x > -2.0) {
		float rh = R * 0.80, up = who.x > 0.0 ? who.x * R * 1.5 : who.x * R * 3.0; vec3 kk = vec3(1.0, 1.0, 0.72); vec3 m = vec3(who.yz * R * 0.45 * (1.0 + 0.6 * max(who.x, 0.0)), up - rh / 0.72); vec3 oo = (at - m) * kk, dd = look * kk; float a2 = dot(dd, dd), b2 = dot(oo, dd), c2 = dot(oo, oo) - rh * rh, s2 = b2 * b2 - a2 * c2;
		if (s2 > 0.0) {
			float t = (-b2 - sqrt(s2)) / a2; vec3 p = oo + dd * t;
			if (t < 0.0 || (r < R && t < far)) {
				vec3 n = normalize(p * kk); float f = p.z / rh, band = sin(f * 15.0), top = length(p.xy) / rh; vec3 c = mix(vec3(0.66, 0.55, 0.40), vec3(0.80, 0.74, 0.60), 0.5 + 0.5 * band);
				c = mix(c, vec3(0.42, 0.24, 0.13), smoothstep(0.60, 0.42, top) * step(0.0, f) * 0.75); float two = min(length(p.xy - vec2(0.17, 0.0) * rh), length(p.xy + vec2(0.17, 0.0) * rh)) / rh; c = mix(c, vec3(0.012, 0.006, 0.004), smoothstep(0.16, 0.10, two) * step(0.0, f));      // it has a face
				float sunk = clamp(-(at.z + look.z * t) / (R * 3.4), 0.0, 1.0); h.col = c; h.n = normalize(n + vec3(0.0, 0.0, 1.0) * band * -0.12); h.dark = mix(1.0, 0.10, smoothstep(0.0, 0.8, sunk)); h.wet = 0.75; float edge = smoothstep(0.0, 0.25, s2 / (rh * rh * a2)); h.on = t < 0.0 ? max(rim, edge) : rim;
			}
		}
	}
	return h;
}
