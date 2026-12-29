shader_type spatial;
render_mode cull_disabled, shadows_disabled, fog_disabled;
// The inside of it. One tube, UV.x round it and VERTEX.z along it, the mouth behind you at +z and everything else ahead of you. The shape is worked out here so that it can move, and so that it gives where you push.
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D skins : source_color, filter_linear_mipmap, repeat_disable;
uniform float now = 0.0;
uniform float slid = 0.0;                // how far it has pulled itself over you
uniform float shut = 0.0;                // the mouth, behind you
uniform float ring = -9.0;               // where it is squeezing
uniform float tight = 0.0;
uniform vec2 pull = vec2(0.0);           // the left side, and the right one
uniform vec4 push[5];                    // your head and your hands
uniform float glow = 0.0;                // what little light there is
uniform vec4 shine[2];                   // a flashlight on the other side of the skin
uniform vec3 last = vec3(0.0);           // what still comes in at the mouth
uniform float beat = 0.0;
uniform float front = 9.0;               // nothing of it before here, while you are still outside
uniform vec3 line[9];                    // where its neck goes, every 0.2 of the way down
uniform float bent = 0.0;                // the throat goes along with it
varying vec3 loc; varying vec3 nl; varying vec2 q; varying float deep; varying float thin;
float pleat(float z, float a) { return 0.5 + 0.5 * cos(a * 8.0 + 2.6 * sin(z * 3.1 + 0.8 * sin(a)) + 1.5 * sin(a * 2.0 + z * 5.0) + 0.9 * sin(a * 3.0 - z * 9.0)); }
vec3 wall(float z, float a) {
	float side = cos(a), w = z - slid - side * 0.5 * (pull.y - pull.x); float f = pleat(w, a);
	float r = 0.172 - 0.040 * pow(f, 1.7) - 0.007 * (0.5 + 0.5 * cos(a * 31.0 + 2.0 * sin(w * 9.0))) - 0.0035 * sin(w * 95.0 + 2.0 * sin(a * 5.0)) - 0.006 * sin(w * 21.0 + 1.7 * sin(a * 3.0));
	float lip = smoothstep(front - 0.17, front, z) * (1.0 - smoothstep(0.30, 0.50, front)); r = mix(r, 0.206 + 0.004 * sin(a * 9.0), lip * lip);       // it widens into the mouth
	r *= 1.0 - tight * exp(-pow(abs((z - ring) / 0.15), 2.0)); r *= 1.0 - 0.055 * beat * exp(-pow(abs((z + 0.5) / 0.4), 2.0));
	r *= mix(1.0, 0.07 + 0.05 * sin(now * 1.3), smoothstep(-0.40, -1.30, z)) * mix(1.0, 0.05, shut * smoothstep(0.10, 0.40, z)); r *= 1.0 + 0.10 * sin(a * 2.0 + w * 3.3) + 0.06 * sin(a * 3.0 - w * 5.1); r -= 0.018 * (pull.x * max(-side, 0.0) + pull.y * max(side, 0.0));
	float on_ = max(-z - 0.16, 0.0); vec3 p = vec3(side * r + 0.30 * on_ * on_ + 0.05 * on_ * sin(w * 6.0), sin(a) * r * 0.94 - 0.62 * on_ * on_, z);
	for (int i = 0; i < 5; i++) if (push[i].w > 0.0) { vec3 d = p - push[i].xyz; float l = length(d), k = push[i].w * 1.7; float out_ = max(k - l, 0.0); out_ *= out_ / k * 1.5; p.xy += normalize(vec2(side, sin(a))) * out_; }
	return p;
}
void vertex() {
	float a = UV.x * 6.2831853, z = VERTEX.z; vec3 o = wall(z, a), da = wall(z, a + 0.012) - o, dz = wall(z + 0.006, a) - o; vec3 n = normalize(cross(da, dz)); if (dot(n.xy, vec2(cos(a), sin(a))) > 0.0) n = -n;
	float w = z - slid - cos(a) * 0.5 * (pull.y - pull.x); deep = 1.0 - pleat(w, a); q = vec2(UV.x * 5.0, w * 4.2); loc = o; nl = n; thin = 0.0; for (int i = 0; i < 5; i++) if (push[i].w > 0.0) thin += smoothstep(push[i].w * 1.7, push[i].w * 0.7, length(o - push[i].xyz));
	if (bent > 0.0 && z < 0.0) {
		float s = min(-z / 0.2, 7.999), f = fract(s); int i = int(s); vec3 b0 = line[i], c0 = line[i + 1], a0 = line[max(i - 1, 0)], d0 = line[min(i + 2, 8)], m0 = (c0 - a0) * 0.5, m1 = (d0 - b0) * 0.5, e = 2.0 * b0 - 2.0 * c0 + m0 + m1, g = -3.0 * b0 + 3.0 * c0 - 2.0 * m0 - m1;
		vec3 c = ((e * f + g) * f + m0) * f + b0, back = -normalize((3.0 * e * f + 2.0 * g) * f + m0 + vec3(0.0, 0.0, -1e-5)), y = normalize(vec3(0.0, 1.0, 0.0) - back * back.y); mat3 m = mat3(cross(y, back), y, back); float on_ = max(-z - 0.16, 0.0);
		vec3 w_ = c + m * vec3((o.xy - vec2(0.30, -0.62) * on_ * on_) * mix(1.0, 0.70, smoothstep(0.02, 0.40, -z)), 0.0); o = mix(o, w_, bent); n = normalize(mix(n, m * n, bent)); da = mix(da, m * da, bent);
	}
	VERTEX = o; NORMAL = n; TANGENT = normalize(da); BINORMAL = normalize(cross(n, TANGENT));
}
void fragment() {
	if (loc.z > front) discard;
	vec3 t = texture(tex_a, q).rgb; float g = dot(t, vec3(0.33)); vec3 m = texture(tex_n, q).xyz * 2.0 - 1.0, m2 = texture(tex_n, q * 2.7 + 0.31).xyz * 2.0 - 1.0;
	NORMAL_MAP = normalize(vec3(m.xy * 0.8 + m2.xy * 0.5, 1.0)) * 0.5 + 0.5; NORMAL_MAP_DEPTH = 1.0; if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	vec3 flesh = mix(vec3(0.70, 0.27, 0.25), vec3(0.40, 0.055, 0.055), deep * 0.8) * (0.55 + 1.1 * g); flesh = mix(flesh, vec3(0.80, 0.52, 0.46), clamp(thin, 0.0, 1.0) * 0.45); float dark = 0.25 + 0.75 * (1.0 - deep * 0.75);
	ALBEDO = flesh * dark; ROUGHNESS = 0.20; SPECULAR = 0.55; AO = dark; AO_LIGHT_AFFECT = 0.6;
	// from the outside: skin stretched until the scales no longer touch, and the dark patches of its back
	float a = atan(loc.y, loc.x); vec2 s = vec2(a / 6.2831853 * 44.0, (loc.z - slid) * 38.0); vec2 c = vec2(s.x + s.y, s.x - s.y) * 0.5; vec2 f = abs(fract(c) - 0.5), wd = fwidth(c); float net = max(smoothstep(0.16 - wd.x, 0.56 + wd.x, f.x), smoothstep(0.16 - wd.y, 0.56 + wd.y, f.y)); net = mix(net, 0.22, clamp(max(wd.x, wd.y) * 1.6, 0.0, 1.0));
	float u = fract(a / 6.2831853 + 0.25); float back_ = dot(textureLod(skins, vec2((8.0 * 48.0 + 2.0 + 40.0 * u) / 432.0, fract((loc.z - slid) * 0.14 + 0.45)), 1.2).rgb, vec3(0.4)); float blotch = smoothstep(0.02, 0.14, back_);
	float veil = (0.42 + 0.58 * net) * (0.25 + 0.75 * blotch) * (0.55 + 0.9 * g) * (0.55 + 0.45 * deep + 0.8 * min(thin, 1.0)); vec3 e = vec3(0.0);
	for (int i = 0; i < 2; i++) if (shine[i].w > 0.0) { vec3 d = shine[i].xyz - loc; float r2 = dot(d, d); float on = max(dot(-normalize(nl), normalize(d)), 0.0); e += vec3(0.80, 0.105, 0.040) * shine[i].w * veil * (0.10 + on) / (0.09 + r2 * 7.0); }
	e += vec3(0.42, 0.030, 0.012) * glow * (0.35 + 0.65 * veil) * (1.0 + 0.35 * beat) * exp(-max(-loc.z - 0.2, 0.0) * 1.9);
	e += last * flesh * exp(-(0.55 - loc.z) * 3.2) * (0.35 + 0.65 * max(nl.z, 0.0)) * (1.0 - shut);
	EMISSION = e;
}
