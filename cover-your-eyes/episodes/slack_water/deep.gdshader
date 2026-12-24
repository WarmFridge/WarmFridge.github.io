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
uniform vec2 swim = vec2(0.0);           // how far the tail goes, and where in the stroke it is
uniform vec3 bend = vec3(0.0);           // curls something long: per metre along z, sideways and up, and a wriggle
varying vec3 wp;
varying vec3 nw;
varying vec3 tw;
varying vec3 bw;
void vertex() {
	float tail = clamp((0.25 - VERTEX.z) / 1.05, 0.0, 1.0); VERTEX.y += swim.x * tail * tail * sin(swim.y - tail * 1.6);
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
	float see = clear_to(dist); vec3 back = water(d, -eye.y); vec3 a; float shade = 1.0;
	if (metres > 0.0) {
		vec3 w = abs(n); w = pow(w, vec3(6.0)); w /= w.x + w.y + w.z; vec3 q = wp / metres; shade = UV.x;
		vec2 px = vec2(q.z, -q.y), py = q.xz, pz = vec2(q.x, -q.y);
		a = texture(tex_a, px).rgb * w.x + texture(tex_a, py).rgb * w.y + texture(tex_a, pz).rgb * w.z;
		a *= 0.50 + 0.95 * texture(sea, vec2(q.x + q.z, q.y) * 0.23).a;
		vec3 t = (texture(tex_n, px).xyz * 2.0 - 1.0) * w.x + (texture(tex_n, py).xyz * 2.0 - 1.0) * w.y + (texture(tex_n, pz).xyz * 2.0 - 1.0) * w.z;
		vec3 ux = normalize(cross(vec3(0, 1, 0.01), n)); n = normalize(n + (ux * t.x - cross(n, ux) * t.y) * bump * exp(-dist * 0.03));
		if (sandy > 0.5) { float f = smoothstep(0.55, 0.80, nw.y) * smoothstep(-30.0, -23.0, wp.y); a = mix(a, vec3(0.34, 0.30, 0.22) * (0.8 + 0.4 * texture(sea, wp.xz * 0.05).b), f); shade = mix(shade, 1.0, f); }
		if (cull_dark > 0.5 && UV.y > 0.8) { a *= 0.03; shade = 1.0; }
	} else { a = texture(tex_a, UV).rgb; vec3 t = texture(tex_n, UV).xyz * 2.0 - 1.0; t.xy *= bump; n = normalize(normalize(tw) * t.x + normalize(bw) * t.y + n * max(t.z, 0.2)); }
	a *= tint; float depth = -wp.y; vec3 day = daylight(depth);
	float ca = 1.0; if (depth < 45.0) { vec2 p = wp.xz - SUN_IN.xz / SUN_IN.y * wp.y; ca = 1.0 + 2.2 * (pow(1.0 - clamp(abs(texture(sea, p * 0.09 + now * 0.018).b - texture(sea, p.yx * 0.07 - now * 0.014).b) * 3.2, 0.0, 1.0), 6.0) - 0.2) * exp(-depth * 0.06); }
	vec3 c = a * shade * day * (max(dot(n, SUN_IN), 0.0) * 1.15 * ca + 0.46 * (n.y * 0.5 + 0.5) + 0.12);
	c += a * shade * torch_on(wp, n, eye, torch_pos, torch_dir, torch, 0.0) + torch_on(wp, n, eye, torch_pos, torch_dir, torch, gloss) * gloss * 0.0;
	if (gloss > 0.0 && torch > 0.0) { vec3 l = normalize(torch_pos - wp); float sp = pow(max(dot(n, normalize(l - d)), 0.0), 70.0); c += vec3(1.0, 0.95, 0.85) * sp * gloss * torch * smoothstep(0.90, 0.985, dot(-l, torch_dir)) / (1.6 + 0.05 * dot(wp - torch_pos, wp - torch_pos)); }
	ALBEDO = mix(back, c, see);
}
