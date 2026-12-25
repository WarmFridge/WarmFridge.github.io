shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
// Birds in the air. Every one carries its journey in its own matrix, so a thousand can leave at once and nothing has to be moved by hand.
uniform int mode = 0;                   // 0 a journey from or to a perch, 1 the mob round your head, 2 loose in a room, 3 one bird moved by hand
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform float now = 0.0;
uniform vec3 you = vec3(0.0, 1.6, 0.0);
uniform float amount = 1.0;
uniform float close = 1.0;              // 0 they keep wide, 1 they come at your face
uniform float gulls = 0.12;
uniform float rate = 6.5;
uniform float glide = 0.0;              // alone: 1 holds its wings out
uniform float claws = 0.0;              // alone: feet forward
uniform vec3 tint = vec3(1.0);
uniform float seed = 0.37;              // alone
uniform vec3 joint = vec3(0.036, 0.014, 0.190);       // where a wing starts, how high, and how far out it folds
uniform bool brown = false;             // a sparrow: a stiff little body, and no gloss
uniform vec3 air = vec3(0.4);           // the light of the sky, for the gloss on black feathers
uniform vec3 door = vec3(0.0);          // room: where they come in, and two other ways
uniform vec3 door2 = vec3(0.0);
uniform vec3 door3 = vec3(0.0);
uniform vec2 ways = vec2(1.0, 1.0);     // room: shares of them that use the first, and the first or second
uniform float opened = 99999.0;         // room: before this many seconds there is only the first
uniform vec3 prey = vec3(0.0);          // room: somebody else
uniform float share = 0.0;              // room: how many of them are after somebody else
uniform vec3 low = vec3(-1.0);          // room: its corners
uniform vec3 high = vec3(1.0);
uniform float born = -999.0;
uniform float left = 99999.0;
uniform float spread = 4.0;
uniform float big = 1.12;
varying float gull; varying float out_; varying vec2 uv;
float h(float a) { return fract(sin(a * 91.345) * 47453.5453); }
mat3 face(vec3 f, float roll) { f = normalize(f); vec3 x = normalize(cross(f, vec3(0.0, 1.0, 0.0))); vec3 y = cross(x, f); return mat3(x * cos(roll) + y * sin(roll), y * cos(roll) - x * sin(roll), -f); }
void vertex() {
	vec3 v = VERTEX, n = NORMAL, tg = TANGENT; float s, on = 1.0, fast = 1.0, hold = glide; vec3 at = vec3(0.0); mat3 M = mat3(1.0); vec3 A = MODEL_MATRIX[0].xyz, B = MODEL_MATRIX[1].xyz, C = MODEL_MATRIX[2].xyz, O = MODEL_MATRIX[3].xyz; float size = 1.12;
	if (mode == 0) {
		s = B.z; float t = C.x > 0.0 ? now - B.x : B.x + B.y - now; on = step(0.0, now - B.x) * step(now, B.x + B.y) * (C.x > 0.0 ? smoothstep(0.0, 1.4, B.x + B.y - now) : smoothstep(0.0, 1.8, now - B.x)); t = max(t, 0.0);          // far off they are only specks to begin with, and only specks at the end
		float go = 8.5 * t * t / (t + 1.1); vec3 side = vec3(-A.z, 0.0, A.x); float sw = sin(t * 1.3 + s * 30.0) * 0.55 * t; vec3 p = O + vec3(0.0, 0.20, 0.0) + vec3(A.x, 0.0, A.z) * go + side * sw; p.y += (0.55 * t + A.y * go) * smoothstep(0.0, 0.5, t) + 0.25 * sin(min(t * 4.0, 3.1416)) * 0.5;
		float d8 = 8.5 * (t * t + 2.2 * t) / ((t + 1.1) * (t + 1.1)); vec3 dir = vec3(A.x, 0.0, A.z) * max(d8, 0.3) + side * cos(t * 1.3 + s * 30.0) * 0.7 * t * 0.5; dir.y = 0.55 + A.y * d8; if (C.x < 0.0) dir = -dir * vec3(1.0, 0.6, 1.0); at = p; M = face(dir, sin(t * 1.3 + s * 30.0) * 0.5); fast = mix(1.5, 1.0, smoothstep(0.2, 1.6, t)); gull = C.y;
	} else if (mode == 1) {
		// each of them comes from a long way off to join in
		s = A.x; float joined = clamp((amount * 1.5 - B.x) / 0.5, 0.0, 1.0), late = 1.0 - joined; late = late * late * (1.5 - 0.5 * late); float af = h(s + 8.1) * 6.2832; vec3 F = vec3(cos(af), mix(0.16, 0.42, h(s + 6.3)), sin(af)) * late * 78.0; float T = mix(3.6, 6.7, A.y); float tt = now / T + A.z * 7.0; float k = floor(tt), u = fract(tt); float a = h(k * 1.37 + s * 71.0) * 6.2832, e = mix(-0.06, 0.55, h(k + s * 13.0)); on = smoothstep(0.0, 0.12, joined); gull = step(h(s + 3.3), gulls);
		if (B.y < 0.30) {                                   // the ones that go round
			float R = mix(3.6, 13.0, B.z), w = (h(s) > 0.5 ? 1.0 : -1.0) * mix(6.0, 9.0, A.y) / R; float q = now * w + s * 60.0; vec3 p = vec3(cos(q) * R, mix(0.6, 5.5, C.x) + 0.8 * sin(now * 0.9 + s * 9.0), sin(q) * R); at = vec3(you.x, 0.0, you.z) + p + F; M = face(mix(vec3(-sin(q), 0.15 * cos(now * 0.9 + s * 9.0), cos(q)) * sign(w), -F, smoothstep(0.02, 0.30, late)), -0.55 * sign(w) * joined);
		} else {                                            // the ones that come at you
			vec3 d = normalize(vec3(cos(a), -0.05, sin(a))); vec3 side = vec3(-d.z, 0.0, d.x); float miss = mix(2.2, mix(0.24, 0.95, h(k * 3.1 + s)), close) * (h(k + s * 5.0) > 0.5 ? 1.0 : -1.0); float x = (u * 2.0 - 1.0) * 26.0; float near = exp(-x * x * 0.05); vec3 p = d * x + side * (miss * (0.35 + 0.65 * near) + (h(k + s * 21.0) - 0.5) * 9.0 * (1.0 - near)); p.y = (h(k * 5.3 + s) - 0.42) * 0.75 * near + e * abs(x) * 0.55 * (1.0 - near * 0.8);
			at = you + p; at.y = max(at.y, 0.35); M = face(d + vec3(0.0, sign(x) * e * 0.55 * (1.0 - near), 0.0), miss * 0.5 * near); hold = near * 0.4; at += F; on *= smoothstep(0.0, 0.10, u) * smoothstep(1.0, 0.90, u);
		}
	} else if (mode == 2) {
		s = A.x; size = big * mix(0.85, 1.2, A.z); gull = step(h(s + 3.3), gulls); float due = pow(B.x, 0.45) * spread, age = now - born - due, gone = max(now - left - B.y * 1.1, 0.0); on = smoothstep(0.0, 0.22, age) * step(gone, 0.9); float by = h(s + 7.7); vec3 way = due < opened || by < ways.x ? door : by < ways.y ? door2 : door3; float hers = smoothstep(0.0, 0.08, share - h(s + 1.7)); vec3 mid = mix(you, prey, hers); float R = mix(0.62, 1.60, B.z), w = (h(s) > 0.5 ? 1.0 : -1.0) * mix(2.4, 4.3, A.y) / mix(0.8, 1.25, B.z); float q = now * w + s * 60.0, r = R * (1.0 + 0.28 * sin(now * 1.7 + s * 31.0));
		r *= mix(1.0, 0.42, hers); vec3 p = vec3(mid.x + cos(q) * r, mix(mix(low.y + 0.35, high.y - 0.15, C.x), prey.y + (C.x - 0.5) * 0.7, hers) + 0.30 * sin(now * 2.3 + s * 9.0), mid.z + sin(q) * r); vec2 sight = normalize(you.xz - prey.xz + vec2(0.001)); p.xz -= sight * (dot(p.xz - prey.xz, sight) * 0.72 + 0.10) * hers; p = clamp(p, low, high); float arrive = smoothstep(0.0, 1.7, age), leave = gone / 0.9; at = mix(mix(way, p, arrive), way, leave * leave); vec3 dir = vec3(-sin(q) * w, 0.6 * cos(now * 2.3 + s * 9.0), cos(q) * w); dir = mix(p - way, dir, smoothstep(0.6, 1.6, age)); dir = mix(dir, way - p, step(0.01, gone)); M = face(dir + vec3(0.0001), -0.5 * sign(w)); fast = 1.0;
	} else { s = seed; M = mat3(normalize(A), normalize(B), normalize(C)); at = O; size = length(A); gull = gulls; }
	// wings
	float side = v.x < 0.0 ? -1.0 : 1.0; float r = brown && UV.x < 0.504 ? 0.0 : max(abs(v.x) - joint.x, 0.0); out_ = abs(v.x); float ph = now * rate * fast * 6.2832 * mix(0.88, 1.12, h(s + 0.9)) + s * 40.0; float amp = 1.0 - 0.85 * max(hold, mode == 3 ? glide : smoothstep(0.55, 0.9, sin(now * 0.8 + s * 25.0)) * (mode == 0 ? smoothstep(1.5, 3.0, now - B.x) : 1.0));
	float a1 = (0.16 + 0.78 * sin(ph)) * amp + 0.12 * (1.0 - amp), a2 = (0.62 * sin(ph - 1.05) - 0.10) * amp - 0.05; float w1 = joint.z; float r1 = min(r, w1), r2 = max(r - w1, 0.0); float back = smoothstep(0.0, 1.0, 0.5 + 0.5 * cos(ph)) * 0.45 * amp;
	if (r > 0.0) { float y0 = v.y - joint.y; float cz = v.z; vec2 k1 = vec2(cos(a1), sin(a1)), k2 = vec2(cos(a1 + a2), sin(a1 + a2)); float bend = smoothstep(w1 - 0.02, w1 + 0.03, r); vec2 q = k1 * r1 + k2 * r2 * (1.0 - 0.35 * back) + mix(vec2(-k1.y, k1.x), vec2(-k2.y, k2.x), bend) * y0; v = vec3(side * (joint.x + q.x), joint.y + q.y, cz + r2 * back * 0.9 + smoothstep(0.0, 0.2, cz) * 0.0); float an = mix(a1, a1 + a2, bend) * side; mat2 R = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))); n.xy = R * n.xy; tg.xy = R * tg.xy; }
	else { v.y -= 0.018 * sin(ph) * amp; }
	if (claws > 0.0 && UV.x > 0.4985 && UV.x < 0.5015 && UV.y > 0.2 && UV.y < 0.5 && v.y < -0.015) { float g = -claws * 1.9; vec2 z = v.yz - vec2(-0.030, 0.040); v.yz = vec2(-0.030, 0.040) + mat2(vec2(cos(g), -sin(g)), vec2(sin(g), cos(g))) * z; }
	if (claws > 0.0) { float w = smoothstep(-0.055, -0.125, VERTEX.z) * step(abs(VERTEX.x), 0.045); float g = -claws * 0.95 * w; vec2 z = v.yz - vec2(0.012, -0.075); v.yz = vec2(0.012, -0.075) + mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * z; n.yz = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * n.yz; }
	uv = UV; if (on < 0.01) { VERTEX = vec3(0.0, 0.0, 9000.0); } else { VERTEX = (VIEW_MATRIX * vec4(at + M * v * size * on, 1.0)).xyz; }
	NORMAL = normalize(mat3(VIEW_MATRIX) * (M * n)); TANGENT = normalize(mat3(VIEW_MATRIX) * (M * tg)); BINORMAL = cross(NORMAL, TANGENT);
}
void fragment() {
	vec3 c = texture(tex_a, uv).rgb; if (gull > 0.5) { float l = dot(c, vec3(5.0)); c = uv.x < 0.4985 ? vec3(0.80, 0.80, 0.77) * (0.75 + 0.35 * l) : uv.x < 0.5015 ? vec3(0.75, 0.52, 0.12) : mix(out_ < 0.050 ? vec3(0.80, 0.80, 0.77) * (0.75 + 0.35 * l) : vec3(0.62, 0.64, 0.67) * (0.7 + 0.45 * l), vec3(0.05), smoothstep(0.36, 0.40, out_)); }
	ALBEDO = c * tint; ROUGHNESS = brown ? 0.82 : gull > 0.5 ? 0.6 : 0.44; SPECULAR = brown ? 0.3 : gull > 0.5 ? 0.4 : 0.16; NORMAL_MAP = texture(tex_n, uv).rgb; NORMAL_MAP_DEPTH = 0.7; BACKLIGHT = vec3(0.03);
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW)); EMISSION = air * (gull > 0.5 || brown ? 0.0 : 0.05 + 0.40 * f * f) * (0.35 + 12.0 * dot(c, vec3(0.33)));
}
