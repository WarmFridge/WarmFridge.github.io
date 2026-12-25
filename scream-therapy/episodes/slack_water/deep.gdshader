shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Anything large in the water: lit by what daylight is left and by the torch, and lost in the blue with distance.
#include "water.gdshaderinc"
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform float metres = 0.0;              // 0: the model has its own texture. Otherwise the size of a repeating one
uniform float cull_dark = 0.0;           // 1: UV.y above .8 marks a hole
uniform vec3 tint = vec3(1.0);
uniform float sandy = 0.0;               // 1: pale sand lies on the flat parts near the top
uniform float gloss = 0.0;
uniform float bump = 1.0;
uniform float now = 0.0;
uniform vec3 torch_pos;
uniform vec3 torch_dir = vec3(0, 0, -1);
uniform float torch = 0.0;
uniform sampler2D tex_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;      // what the skin is like up close, repeating
uniform sampler2D tex_d : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fine = 0.0;                // how many times it repeats per unit of the model
uniform float lume = 0.0;                // the small things in the water that light up when something big moves through them
uniform vec4 lamp = vec4(0.0);           // the little lamp of the radio: where, and how bright
uniform vec2 curl = vec2(0.0);           // how it bends while it turns, sideways and up
uniform vec2 swim = vec2(0.0);           // how far the tail goes, and where in the stroke it is
uniform vec3 bend = vec3(0.0);           // curls something long: per metre along z, sideways and up, and a wriggle
varying vec3 wp;
varying vec3 op;
varying vec3 on;
varying vec3 nw;
varying vec3 tw;
varying vec3 bw;
varying mat3 axes;                       // the model's own, in the world
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() {
	axes = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	op = VERTEX; on = NORMAL;
if (swim.x != 0.0) {                                                                 // the back half beats, and all of it bends along the way it has come
		float tail = clamp((0.25 - VERTEX.z) / 1.05, 0.0, 1.0), l = VERTEX.z - 0.325, k = swim.y - tail * 1.9; vec2 at = curl * 0.5 * l * l, by = curl * l; at.y += swim.x * tail * tail * sin(k); by.y -= swim.x * (2.0 * tail * sin(k) - tail * tail * 1.9 * cos(k)) / 1.05;
		VERTEX.xy += at; NORMAL.z -= dot(by, NORMAL.xy); TANGENT.z += dot(by, TANGENT.xy);
	}
	if (bend.x != 0.0 || bend.y != 0.0 || bend.z != 0.0) {                             // walk along the curve, carrying the cross-section with it
		float z = VERTEX.z; vec3 at = vec3(0.0); float ax = 0.0, ay = 0.0; float ds = z / 14.0;
		for (int i = 0; i < 14; i++) { float a = (float(i) + 0.5) * ds; float w = bend.z * sin(a * 3.4 - now * 1.3); ax += (bend.x * (0.35 + a * 0.75) + w) * ds; ay += (bend.y * (0.35 + a * 0.75) + w * 0.6) * ds; at += vec3(sin(ax) * cos(ay), sin(ay), cos(ax) * cos(ay)) * ds; }
		vec3 f = vec3(sin(ax) * cos(ay), sin(ay), cos(ax) * cos(ay)); vec3 x = normalize(cross(vec3(0, 1, 0), f)); vec3 y = cross(f, x);
		VERTEX = at + x * VERTEX.x + y * VERTEX.y; NORMAL = x * NORMAL.x + y * NORMAL.y + f * NORMAL.z; TANGENT = x * TANGENT.x + y * TANGENT.y + f * TANGENT.z;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nw = normalize(mat3(MODEL_MATRIX) * NORMAL); tw = normalize(mat3(MODEL_MATRIX) * TANGENT); bw = cross(nw, tw) * sign(BINORMAL.x * cross(NORMAL, TANGENT).x + BINORMAL.y * cross(NORMAL, TANGENT).y + BINORMAL.z * cross(NORMAL, TANGENT).z + 1e-6);
}
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET; vec3 v = wp - eye; float dist = length(v); vec3 d = v / dist; vec3 n = normalize(nw); if (!FRONT_FACING) n = -n;
	float see = clear_to(dist); vec3 back = water(d, -eye.y); vec3 a; float shade = 1.0, wet = 0.0;
	if (metres > 0.0) {
		vec3 w = abs(n); w = pow(w, vec3(6.0)); w /= w.x + w.y + w.z; vec3 q = wp / metres; shade = UV.x;
		vec2 px = vec2(q.z, -q.y), py = q.xz, pz = vec2(q.x, -q.y);
		a = texture(tex_a, px).rgb * w.x + texture(tex_a, py).rgb * w.y + texture(tex_a, pz).rgb * w.z;
		a *= 0.50 + 0.95 * texture(sea, vec2(q.x + q.z, q.y) * 0.23).a;
		vec3 t = (texture(tex_n, px).xyz * 2.0 - 1.0) * w.x + (texture(tex_n, py).xyz * 2.0 - 1.0) * w.y + (texture(tex_n, pz).xyz * 2.0 - 1.0) * w.z;
		vec3 ux = normalize(cross(vec3(0, 1, 0.01), n)); n = normalize(n + (ux * t.x - cross(n, ux) * t.y) * bump * exp(-dist * 0.03));
		if (sandy > 0.5) { float f = smoothstep(0.55, 0.80, nw.y) * smoothstep(-30.0, -23.0, wp.y); a = mix(a, vec3(0.34, 0.30, 0.22) * (0.8 + 0.4 * texture(sea, wp.xz * 0.05).b), f); shade = mix(shade, 1.0, f); }
		if (cull_dark > 0.5 && UV.y > 0.8) { a *= 0.03; shade = 1.0; }
	} else {                                                                       // a packed normal map keeps only x and y: z has to be worked out
		a = texture(tex_a, UV).rgb; vec3 t = vec3(texture(tex_n, UV).xy * 2.0 - 1.0, 0.0); t.z = sqrt(max(1.0 - dot(t.xy, t.xy), 0.0)); t.xy *= bump; n = normalize(normalize(tw) * t.x + normalize(bw) * t.y + n * max(t.z, 0.2));
		if (fine > 0.0) {                                                              // two flat projections are enough for something this round
			float k = smoothstep(0.35, 0.65, abs(normalize(on).x) / (abs(normalize(on).x) + abs(normalize(on).y) + 1e-4)); vec2 px = op.yz * fine, py = op.xz * fine; float near = exp(-dist * 0.030);
			a *= mix(vec3(1.0), mix(texture(tex_c, py).rgb, texture(tex_c, px).rgb, k) * 2.5, 0.35 + 0.65 * near); vec3 g = texture(tex_d, px).xyz * 2.0 - 1.0, h = texture(tex_d, py).xyz * 2.0 - 1.0; n = normalize(n + (axes * vec3(h.x * (1.0 - k), g.x * k, -mix(h.y, g.y, k))) * 0.85 * near); wet = near * (0.55 + 0.9 * mix(texture(tex_c, py).g, texture(tex_c, px).g, k));
		}
	}
	a *= tint; float depth = -wp.y; vec3 day = daylight(depth);
	float ca = 1.0; if (depth < 45.0) { vec2 p = wp.xz - SUN_IN.xz / SUN_IN.y * wp.y; ca = 1.0 + 2.2 * (pow(1.0 - clamp(abs(texture(sea, p * 0.09 + now * 0.018).b - texture(sea, p.yx * 0.07 - now * 0.014).b) * 3.2, 0.0, 1.0), 6.0) - 0.2) * exp(-depth * 0.06); }
	vec3 c = a * shade * day * (max(dot(n, SUN_IN), 0.0) * 1.15 * ca + 0.46 * (n.y * 0.5 + 0.5) + 0.12);
	c += a * shade * torch_on(wp, n, eye, torch_pos, torch_dir, torch, 0.0) + torch_on(wp, n, eye, torch_pos, torch_dir, torch, gloss) * gloss * 0.0;
	if (gloss > 0.0 && torch > 0.0) { vec3 l = normalize(torch_pos - wp); float sp = pow(max(dot(n, normalize(l - d)), 0.0), 70.0); c += vec3(1.0, 0.95, 0.85) * sp * gloss * torch * smoothstep(0.90, 0.985, dot(-l, torch_dir)) / (1.6 + 0.05 * dot(wp - torch_pos, wp - torch_pos)); }
	if (wet > 0.0 && torch > 0.0) { vec3 l = torch_pos - wp; float far = length(l); l /= far; vec3 hv = normalize(l - d); float nh = max(dot(n, hv), 0.0); c += vec3(0.92, 0.97, 1.0) * wet * (0.075 * pow(nh, 12.0) + 0.045 * pow(nh, 48.0)) * torch * torch_spot(dot(-l, torch_dir)) * exp(-(far + dist) * 0.022) / (0.95 + 0.013 * far * far) * step(0.0, dot(n, l)); }
	if (lume > 0.0) {                                                                  // small things in the water that light up where it is stirred: sparks close by, a haze of them further off
		vec2 q = (abs(on.x) > abs(on.y) ? op.yz : op.xz) * max(fine, 0.2) * 3.0 * 9.0, i = floor(q), f = fract(q) - 0.5; float r1 = h21(i), r2 = h21(i + 17.0); vec2 o = (vec2(r2, h21(i + 41.0)) - 0.5) * 0.7; float on_off = pow(max(sin(now * (1.0 + 2.2 * r2) + r1 * 40.0), 0.0), 3.0);
		float where = smoothstep(0.30, 0.75, 0.5 * (textureLod(sea, op.yz * max(fine, 0.2) * 0.23 - vec2(0.0, now * 0.02), 3.0).b + textureLod(sea, op.xz * max(fine, 0.2) * 0.31 + vec2(0.3, now * 0.015), 3.0).b)); float close = smoothstep(26.0, 7.0, dist); float edge = pow(1.0 - abs(dot(n, d)), 2.2);
		float spark = smoothstep(0.13, 0.02, length(f - o)) * step(0.62, r1) * on_off * 5.0; c += vec3(0.020, 0.170, 0.215) * lume * (mix(0.10, spark, close) * where * (0.35 + 0.65 * min(lume, 1.0)) + 0.60 * edge * (0.35 + 0.65 * where)) * smoothstep(74.0, 26.0, dist);
	}
	if (lamp.w > 0.0) { vec3 l = lamp.xyz - wp; float r = length(l); c += a * shade * vec3(1.0, 0.50, 0.14) * lamp.w * (0.15 + 0.85 * max(dot(n, l / r), 0.0)) / (0.06 + r * r); }
	ALBEDO = mix(back, c, see);
}
