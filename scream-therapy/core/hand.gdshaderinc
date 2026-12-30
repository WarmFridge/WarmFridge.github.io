// Your hands. raw goes from 0 to 1 as you ruin them.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap;
uniform sampler2D tex_w : source_color, filter_linear_mipmap_anisotropic;      // the wound, and in alpha how early each spot goes
uniform sampler2D tex_t : filter_linear_mipmap;                                // red the palm, green the nails, blue the knuckles
uniform float raw : hint_range(0, 1) = 0.0;
uniform float alive : hint_range(0, 1) = 1.0;                                  // 0 is how you look in the morgue
uniform vec3 back = vec3(0.42, 0.300, 0.243);                                  // whose hands they are, one person per episode
uniform vec3 front = vec3(0.45, 0.300, 0.250);
uniform vec3 nails = vec3(0.50, 0.350, 0.310);
uniform float folds = 0.25;                                                    // how much darker the knuckles are
uniform vec3 least = vec3(0.0);                                                  // the light there always is, however dark the room: what comes off the walls and your own clothes
uniform float wood = 0.0;                                                        // 1: carved, and painted to look like skin
uniform vec3 balance = vec3(1.0);                                              // takes the colour of the water back out, so they stay the hands you came with
#ifdef HURT
// The hand that is strapped to the chair. Both maps lie over the back of it (tools/build_blood.py), and everything that goes on under the skin lifts it.
#include "res://core/spat.gdshaderinc"
uniform sampler2D hurt_a : filter_linear_mipmap, repeat_disable;                // red the veins, green how thick it runs, blue when it gets there
uniform sampler2D hurt_b : filter_linear_mipmap, repeat_disable;                // red what comes down on it, green when, blue the bruise, alpha from which hole it runs
uniform float tied = 0.0;
uniform mat4 wound;                                                             // from the world to the hand: x to the little finger, y the back of the hand, -z the fingers
uniform vec3 bled = vec3(0.0);                                                 // how far it has run: from the first hole, from where the piece came out, and from the last
uniform vec4 holes = vec4(0.0);                                                // the first try, the second, where the piece came out, and the third
uniform float blue = 0.0;
uniform float swell = 0.0;
uniform float full = 0.0;                                                       // the veins, with a band round your arm
uniform float splash = 0.0;
uniform vec4 cuts[8];                                                           // where something else has gone in, and how much has come out: 0 to 1
uniform vec3 fall = vec3(0.0, -1.0, 0.0);                                       // which way is down for this hand
uniform vec4 under = vec4(0.0);                                                // something long and thin in there: from here to here
uniform float under_up = 0.0;                                                  // and how far it lifts the skin
varying vec3 hq;
const vec2 HOLE_1 = vec2(0.0040, -0.0600), HOLE_2 = vec2(-0.0130, -0.0520), HOLE_3 = vec2(0.0030, -0.0490), HOLE_4 = vec2(-0.0142, -0.0600);
vec2 on_map(vec2 p) { return (p - vec2(-0.052, -0.108)) / vec2(0.096, 0.104); }
float egg(vec2 p) { vec2 d = (p - vec2(0.0042, -0.0495)) / vec2(0.0150, 0.0185); float k = max(1.0 - dot(d, d) * 0.62, 0.0); return k * k * (0.35 + 0.65 * k); }
float lift(vec2 p, float vein) {
	vec2 d = under.zw - under.xy; float r = length(p - under.xy - d * clamp(dot(p - under.xy, d) / max(dot(d, d), 1e-8), 0.0, 1.0));
	return egg(p) * 0.0092 * swell + vein * 0.0011 * full * (1.0 - 0.8 * swell * egg(p)) + under_up * exp(-r * r / 3.4e-6);
}
// It wells up round whatever went in, then it finds the way down, in a thread or two that wander a little.
float bleeds(vec3 q) {
	float t = 0.0; for (int i = 0; i < 8; i++) {
		float w = cuts[i].w; if (w <= 0.0) continue; float k = float(i) * 2.4; vec3 d = q - cuts[i].xyz; float r = length(d), way = atan(d.z, d.x); float a = 0.5 + 0.30 * sin(way * 2.0 + k) + 0.22 * sin(way * 3.0 - k * 1.7) + 0.14 * sin(way * 7.0 + k * 3.0 + r * 500.0);
		t = max(t, smoothstep(0.0100, 0.0055, r + (a - 0.5) * 0.0056 + 0.0060 * (1.0 - min(w * 4.0, 1.0))) * (0.62 + 0.38 * smoothstep(0.0080, 0.0030, r)));
		float along = dot(d, fall), run = w * 0.085; vec3 s = d - fall * along; vec3 x = normalize(cross(fall, vec3(0.31, 0.22, 0.92))); float off = abs(dot(s, x) + 0.0022 * sin(along * 160.0 + k) + 0.0009 * sin(along * 430.0 + k * 3.0)), thin = 0.0021 * (1.0 - 0.45 * along / max(run, 1e-4)); float out_ = abs(dot(s, cross(fall, x)));
		t = max(t, smoothstep(thin, thin * 0.55, off) * step(0.0, along) * smoothstep(run, run - 0.004, along) * smoothstep(0.030, 0.020, out_) * (0.66 + 0.34 * exp(-(run - along) * (run - along) / 1.6e-5)));
	} return t;
}
float runs(vec4 a, float second) { float to = second < 0.25 ? bled.x : (second < 0.75 ? bled.y : bled.z); return a.g * smoothstep(to + 0.012, to - 0.012, a.b) * (0.86 + 0.55 * exp(-pow(abs((to - a.b) / 0.045), 2.0)) * step(to, 0.97)); }
#endif
#ifdef HOLES
#include "res://core/holes.gdshaderinc"
varying vec3 at_rest;                                                            // the same spot on the open hand
varying vec3 out_rest;
varying vec3 side_v; varying vec3 up_v; varying vec3 long_v;                     // the three directions of the open hand, as this one is bent, seen from your eyes
#endif
#ifdef LENS
#include "res://core/lens.gdshaderinc"
#endif
#ifdef WRAP
// A bandage: the same hand once more, a little thicker, and only as far as it has been wound (needs HOLES).
uniform float wound_on = 0.0;                                                    // how many times it has gone round
uniform vec4 seeps[6];                                                           // what comes through: x, z, how wide, how strong
varying float layer;
float turns(vec3 q) { return (q.z + 0.104) / 0.0165 + atan(q.x - 0.004, q.y + 0.010) / 6.2832 * 1.0; }
#endif
uniform vec4 bones[75];                                                         // three rows for each of the 25: from the open hand to this one, measured from the wrist
void share(float k, float w, vec4 p, vec3 n, vec3 t, inout vec3 op, inout vec3 on, inout vec3 ot) {
	if (w <= 0.0) return;
	int i = int(k + 0.5) * 3; vec4 a = bones[i], b = bones[i + 1], c = bones[i + 2];
	op += w * vec3(dot(a, p), dot(b, p), dot(c, p)); on += w * vec3(dot(a.xyz, n), dot(b.xyz, n), dot(c.xyz, n)); ot += w * vec3(dot(a.xyz, t), dot(b.xyz, t), dot(c.xyz, t));
}
void vertex() {
	float turn = dot(cross(NORMAL, TANGENT), BINORMAL) < 0.0 ? -1.0 : 1.0; vec4 p = vec4(VERTEX, 1.0); vec3 rest_n = NORMAL, rest_t = TANGENT, op = vec3(0.0), on = vec3(0.0), ot = vec3(0.0);
	share(CUSTOM0.x, CUSTOM1.x, p, NORMAL, TANGENT, op, on, ot); share(CUSTOM0.y, CUSTOM1.y, p, NORMAL, TANGENT, op, on, ot); share(CUSTOM0.z, CUSTOM1.z, p, NORMAL, TANGENT, op, on, ot); share(CUSTOM0.w, CUSTOM1.w, p, NORMAL, TANGENT, op, on, ot);
#ifdef WRAP
	p.xyz += NORMAL * 0.0021; op = vec3(0.0); share(CUSTOM0.x, CUSTOM1.x, p, vec3(0.0), vec3(0.0), op, on, ot); share(CUSTOM0.y, CUSTOM1.y, p, vec3(0.0), vec3(0.0), op, on, ot); share(CUSTOM0.z, CUSTOM1.z, p, vec3(0.0), vec3(0.0), op, on, ot); share(CUSTOM0.w, CUSTOM1.w, p, vec3(0.0), vec3(0.0), op, on, ot);
#endif
	VERTEX = op / max(CUSTOM1.x + CUSTOM1.y + CUSTOM1.z + CUSTOM1.w, 0.001); NORMAL = normalize(on); TANGENT = normalize(ot); BINORMAL = cross(NORMAL, TANGENT) * turn;
#ifdef HOLES
	{ at_rest = p.xyz; vec3 n0 = normalize(rest_n), t0 = normalize(rest_t - n0 * dot(rest_t, n0)), b0 = cross(n0, t0), n1 = NORMAL, t1 = normalize(TANGENT - n1 * dot(TANGENT, n1)), b1 = cross(n1, t1); out_rest = n0; mat3 m = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);
	side_v = m * (n1 * n0.x + t1 * t0.x + b1 * b0.x); up_v = m * (n1 * n0.y + t1 * t0.y + b1 * b0.y); long_v = m * (n1 * n0.z + t1 * t0.z + b1 * b0.z); }
#endif
#ifdef LENS
	{ vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; really = (VIEW_MATRIX * vec4(w, 1.0)).xyz; vec4 g = bigger(w); below = g.w; VERTEX = transpose(mat3(MODEL_MATRIX)) * (g.xyz - MODEL_MATRIX[3].xyz); }
#endif
#ifdef HURT
	hq = (wound * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz; if (tied > 0.5) VERTEX += NORMAL * egg(hq.xz) * 0.0092 * swell * smoothstep(-0.002, 0.006, hq.y);
#endif
}
void fragment() {
#ifdef WRAP
	{ float t = turns(at_rest); if (at_rest.z < -0.0970 || at_rest.z > 0.0 || t > wound_on || (at_rest.x < -0.041 && at_rest.z < -0.060) || (at_rest.x < -0.0315 - 0.10 * max(-0.060 - at_rest.z, 0.0) && at_rest.z > -0.066 && at_rest.z < -0.018)) discard; }
#endif
#ifdef LENS
	float off; vec3 through = crossing(VERTEX, below, EYE_OFFSET, VIEW_MATRIX, off); if (off > 1.0) discard; DEPTH = in_glass(through, PROJECTION_MATRIX, FRAGCOORD.z); LIGHT_VERTEX = really; vec3 look_v = normalize(really - through);
#elif defined(HOLES)
	vec3 look_v = normalize(VERTEX - EYE_OFFSET);
#endif
	vec3 c = texture(tex_a, UV).rgb; vec3 r = texture(tex_r, UV).rgb; vec3 t = texture(tex_t, UV).rgb;
	float l = dot(c, vec3(0.20, 0.55, 0.25)) / 0.150; float red = smoothstep(1.9, 3.2, c.r / max(c.g, 0.004)); l = mix(l, 0.85, red);      // no old cuts either
#ifdef HOLES
	l = max(l, dot(textureLod(tex_a, UV, 4.6).rgb, vec3(0.20, 0.55, 0.25)) / 0.150 * 0.93); vec4 near_skin = texture(skin_grain, UV * 25.0);      // from this near there would be a lot more to see of them
#endif
	vec3 skin = mix(back * (1.0 - folds * t.b), front, t.r); skin = mix(skin, nails, t.g * 0.85);
	c = mix(c, skin * mix(vec3(1.05, 0.90, 0.86), vec3(1.0), smoothstep(0.3, 1.2, l)) * pow(clamp(l, 0.10, 1.7), 0.75), alive);
	c = mix(c, mix(mix(vec3(0.33, 0.27, 0.25), mix(back, front, 0.35), alive), c, 0.12), UV2.y);      // the flat end of the wrist is plain skin
	float wet = 0.0, tight = 0.0;
#ifndef HURT
#ifndef HOLES
	float carved = 0.0;
	if (wood > 0.0) {
		// flat paint, a dark gap at every joint, and where it has been knocked about you see what is under it
		vec4 worn = texture(tex_w, UV); float gap = smoothstep(0.55, 0.80, t.b), chip = smoothstep(0.70, 0.76, worn.a) * 0.9, vein = 0.5 + 0.5 * sin((UV.x * 1.7 + UV.y) * 260.0 + worn.a * 9.0);
		vec3 paint = mix(vec3(0.60, 0.36, 0.25), vec3(0.42, 0.17, 0.12), t.g * 0.8) * (0.90 + 0.14 * worn.a), bare = mix(vec3(0.24, 0.125, 0.055), vec3(0.36, 0.205, 0.095), vein); vec3 made = mix(paint, bare, chip); made = mix(made, vec3(0.030, 0.015, 0.009), gap * 0.85);
		c = mix(c, made, wood); carved = wood;
	}
#endif
#endif
	if (raw > 0.0 && UV2.y < 0.5) {
		vec4 w = texture(tex_w, UV);
		float sore = smoothstep(0.98 - raw * 1.7, 1.30 - raw * 1.5, w.a + 0.12);
		sore *= mix(0.16, 1.0, smoothstep(0.02, 0.30, w.a));                  // the back of the hand only flushes
		c = mix(c, c * vec3(1.10, 0.58, 0.54), sore * 0.85);
		wet = smoothstep(1.02 - raw * 0.98, 1.14 - raw * 0.94, w.a);
		c = mix(c, w.rgb, wet * 0.93);
	}
#ifdef HURT
	if (tied > 0.5) { float cut_ = bleeds(hq); c = in_blood(c, cut_); wet = max(wet, smoothstep(0.06, 0.30, cut_)); }
	if (tied > 0.5 && UV2.y < 0.5 && hq.y > -0.016) {
		vec2 p = hq.xz, uv = on_map(p); const float e = 0.0005; vec4 a0 = texture(hurt_a, uv), ax = texture(hurt_a, uv + vec2(e / 0.096, 0.0)), az = texture(hurt_a, uv + vec2(0.0, e / 0.104)), b0 = texture(hurt_b, uv);
		float top = smoothstep(-0.016, -0.004, hq.y), h0 = lift(p, a0.r); vec2 g = vec2(lift(p + vec2(e, 0.0), ax.r), lift(p + vec2(0.0, e), az.r)) - h0;
		// a full vein shines through a little blue, and what he has done to you goes from red over purple to black
		c *= mix(vec3(1.0), vec3(0.76, 0.88, 0.96), a0.r * full * 0.75);
		float b = min(b0.b * blue * 1.35, 1.0); vec3 tone = mix(vec3(1.0, 0.80, 0.70), vec3(0.84, 0.46, 0.50), smoothstep(0.04, 0.32, b)); tone = mix(tone, vec3(0.46, 0.20, 0.36), smoothstep(0.30, 0.66, b)); tone = mix(tone, vec3(0.30, 0.105, 0.205), smoothstep(0.64, 1.0, b)); c *= mix(vec3(1.0), tone, smoothstep(0.0, 0.10, b) * top);
		tight = egg(p) * swell;
		vec4 d = vec4(length(p - HOLE_1), length(p - HOLE_2), length((p - HOLE_3) * vec2(0.55, 1.0)), length(p - HOLE_4)); vec4 near_ = holes * exp(-d * d / vec4(1.6e-5, 2.2e-5, 1.2e-5, 1.6e-5)); float sore = max(max(near_.x, near_.y), max(near_.z, near_.w)) * top; c *= mix(vec3(1.0), vec3(1.0, 0.50, 0.46), sore * 0.85);
		vec4 in_ = holes * (vec4(1.0) - smoothstep(vec4(0.00055, 0.0007, 0.0010, 0.0006), vec4(0.00095, 0.0011, 0.0015, 0.0010), d)); float hole = max(max(in_.x, in_.y), max(in_.z, in_.w)) * top; c = mix(c, vec3(0.055, 0.003, 0.003), hole);
		float s = splash > 0.0 ? b0.r * smoothstep(splash + 0.012, splash - 0.012, b0.g) : 0.0; float t0 = max(runs(a0, b0.a), s) * top; g += (vec2(runs(ax, b0.a), runs(az, b0.a)) * top - vec2(runs(a0, b0.a) * top)) * 0.00075;
		c = in_blood(c, t0); wet = max(wet, max(smoothstep(0.06, 0.30, t0), hole));
		vec3 up = (VIEW_MATRIX * vec4(transpose(mat3(wound)) * vec3(g.x, 0.0, g.y), 0.0)).xyz / e * top; NORMAL = normalize(NORMAL - (up - NORMAL * dot(up, NORMAL)));
	}
#endif
#ifdef HOLES
	{
		vec2 uv = (at_rest.xz - holes_on.xy) / holes_on.zw; c *= (1.0 - 0.13 * near_skin.b) * mix(vec3(1.05, 0.95, 0.93), vec3(0.97, 1.02, 1.02), near_skin.a);
		if (UV2.y < 0.5 && at_rest.y > -0.012 && uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
			vec4 who = texture(holes_map, uv); vec2 done = texture(marks, uv).rg * smoothstep(-0.012, -0.006, at_rest.y); c = mix(c, c * vec3(1.04, 0.44, 0.39), min(done.g * (0.62 + 0.55 * near_skin.a), 1.0)); tight = done.g * 0.4;
			c = mix(c, c * vec3(0.20, 0.085, 0.42) + vec3(0.006, 0.0, 0.022), clamp(done.r * (0.80 + 0.45 * near_skin.b), 0.0, 1.0) * (1.0 - 0.35 * truth));
			vec3 n = normalize(out_rest), tx = normalize(vec3(1.0, 0.0, 0.0) - n * n.x), tz = cross(tx, n), look = vec3(dot(look_v, side_v), dot(look_v, up_v), dot(look_v, long_v)); look = vec3(dot(look, tx), dot(look, tz), min(dot(look, n), -0.12)); float px = length(fwidth(at_rest)) * 0.7; vec3 turn = vec3(0.0, 0.0, 1.0); vec2 blot = vec2(near_skin.a, texture(skin_grain, at_rest.xz * 90.0 + 0.3).a);
			for (int k = 0; k < 2; k++) {
				int i = int((k == 0 ? who.r : who.g) * 255.0 + 0.5); if (i >= MANY) continue; vec4 pit = pits[i], in_ = pits_in[i]; if (pit.z < 0.00005) continue;
				vec3 o = at_rest - vec3(pit.x, pit.w, pit.y); vec3 at = vec3(dot(o, tx), dot(o, tz), 0.0); if (dot(at, at) > pit.z * pit.z * 25.0) continue;
				Hole h = hole(at, look, pit.z, in_, fract(float(i) * 0.618), px, blot); turn.xy -= h.tilt * (1.0 - h.on);
				c = mix(c, c * vec3(1.02, 0.40, 0.36), clamp(h.halo, 0.0, 1.0) * (1.0 - h.on) * 0.80); c = mix(c, c * 0.72 + vec3(0.17, 0.125, 0.10), h.pale * (1.0 - h.on) * 0.50); tight = max(tight, max(h.halo * 0.5, h.pale) * (1.0 - h.on));
				if (h.on > 0.0) { c = mix(c, h.col * h.dark, h.on); turn = mix(turn, h.n, h.on); wet = max(wet, h.wet * h.on); tight = max(tight, h.on); }
			}
			turn = normalize(turn); vec3 nr = tx * turn.x + tz * turn.y + n * turn.z; NORMAL = mix(NORMAL, normalize(side_v * nr.x + up_v * nr.y + long_v * nr.z), step(0.0005, dot(turn.xy, turn.xy)));
		}
	}
#endif
	ALBEDO = c * balance; NORMAL_MAP = mix(texture(tex_n, UV).rgb, vec3(0.5, 0.5, 1.0), UV2.y); NORMAL_MAP_DEPTH = 0.38 * (1.0 - 0.75 * max(wet, tight));
#ifdef HOLES
	NORMAL_MAP.xy += (near_skin.rg - 0.5) * 0.75 * (1.0 - UV2.y);
#endif
#ifdef WRAP
	{
		float s = turns(at_rest), e = fract(s), over = smoothstep(0.0, 0.10, e) * smoothstep(1.0, 0.96, e); vec2 th = vec2(atan(at_rest.x - 0.004, at_rest.y + 0.010) * 0.036, at_rest.z) * 1500.0; float weave = 0.5 + 0.25 * sin(th.x * 1.6) + 0.25 * sin(th.y * 1.6), crease = near_skin.a;
		c = vec3(0.60, 0.575, 0.505) * (0.62 + 0.30 * over + 0.16 * weave + 0.10 * crease); float seep = 0.0, dry = 0.0; if (at_rest.y > -0.004) for (int k = 0; k < 6; k++) { vec4 q = seeps[k]; if (q.w <= 0.0) continue; float d = length(at_rest.xz - q.xy) / (q.z * (0.75 + 0.5 * near_skin.b)); seep = max(seep, smoothstep(1.0, 0.62, d) * q.w); dry = max(dry, exp(-pow(abs((d - 0.96) * 6.0), 2.0)) * q.w); }
		c = mix(c, vec3(0.30, 0.016, 0.012), seep * 0.92); c = mix(c, vec3(0.20, 0.018, 0.012), dry * 0.55 * smoothstep(0.1, 0.5, seep)); ALBEDO = c; wet = 0.35 * seep; tight = 1.0; vec3 o = normalize(out_rest); NORMAL = normalize(side_v * o.x + up_v * o.y + long_v * o.z + long_v * (smoothstep(0.16, 0.0, e) - smoothstep(0.92, 1.0, e)) * 0.35);
	}
	ROUGHNESS = 0.92;
#endif
	AO = mix(r.r, 1.0, UV2.y); AO_LIGHT_AFFECT = 0.35; SPECULAR = 0.4;
	EMISSION = ALBEDO * least * (1.0 + 1.8 * UV2.y) * mix(mix(0.45, 1.0, r.r), 1.0, UV2.y) * (0.70 + 0.30 * dot(NORMAL, VIEW_MATRIX[1].xyz));
#ifndef WRAP
	ROUGHNESS = mix(mix(mix(r.g, 0.34, t.g * 0.6), 0.40, tight * 0.7), 0.13, wet);
#ifndef HURT
#ifndef HOLES
	ROUGHNESS = mix(ROUGHNESS, 0.36, carved); NORMAL_MAP_DEPTH *= 1.0 - 0.85 * carved;
#endif
#endif
#endif
}
