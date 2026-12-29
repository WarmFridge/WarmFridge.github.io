shader_type spatial;
render_mode cull_disabled;
// The tent itself: one layer of nylon. Whatever is bright on the other side comes through it, and whatever stands in the way does not.
#include "lumps.gdshaderinc"
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D weave_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D crease : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D shapes : repeat_disable, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(0.72, 0.50, 0.24);
uniform int part = 0;                    // 0 whole, 1 the front with the door cut out of it, 2 the door
uniform float undone = 0.0;              // how far the door has been unzipped, 1 and it lies on the ground
uniform vec3 fire_at = vec3(-1.1, 0.25, -3.6); uniform float tall = 0.37; uniform float fire = 0.0;
uniform vec4 man = vec4(0.0);            // where somebody stands between the fire and you (x, z), which way he is turned, how much of him there is
uniform float pose = 0.0;                // 0 sitting, 1 standing, 2 bending down, 3 standing sideways
uniform float moon = 0.0;
uniform vec4 beam = vec4(0.0);           // where a flashlight on the outside hits the cloth, and how strong it is
uniform float beam_wide = 0.22;
uniform vec4 push[8]; uniform int pushes = 0;   // what leans against it from inside
varying vec3 where; varying vec3 out_; varying vec2 flat_at;
const float DOOR = 0.055, WIDE = 0.56, TALL = 0.90;
float arch(vec2 p) { return pow(abs(p.x) / WIDE, 3.0) + pow(max(p.y - DOOR, 0.0) / TALL, 3.0); }
void vertex() {
	vec3 p = VERTEX; flat_at = UV2; out_ = NORMAL;
	if (part == 2) {
		float h = max(UV2.y - DOOR, 0.0) / TALL, a = 1.0 - atan(h + 0.001, UV2.x / WIDE) / 3.14159;                    // round the arch from the left to the right
		float o = clamp((undone * 1.7 - a * 0.95 - 0.12 * (1.0 - h)) / 0.42, 0.0, 1.0); o = o * o * (3.0 - 2.0 * o); float turn = o * (1.75 + 0.35 * sin(UV2.x * 9.0)); float k = h * 0.86;
		p.y = DOOR + k * cos(turn) * mix(1.0, 0.92, o); p.z -= (k * sin(turn) * 0.72 + 0.02 * o) ; p.y = max(p.y, 0.012 + 0.030 * h + 0.024 * o * (sin(UV2.x * 23.0 + h * 9.0) + 1.0) * h); p.z += o * 0.10 * h * 0.86;
	}
	for (int i = 0; i < pushes; i++) { vec3 d = p - push[i].xyz; float l = length(d), r = push[i].w; p += d / max(l, 0.001) * max(r - l, 0.0) * smoothstep(0.0, 0.10, p.y); }
	p = shaken(p); where = p; VERTEX = p;
}
void fragment() {
	if (part == 1 && flat_at.y > DOOR && arch(flat_at) < 1.0) discard;
	if (part == 2 && (flat_at.y < DOOR || arch(flat_at) > 1.0)) discard;
	vec3 n0 = normalize(out_); vec2 uv = flat_at / 0.06; vec3 w = texture(weave, uv).rgb; vec3 a = texture(weave_n, uv).xyz * 2.0 - 1.0, b = texture(crease, flat_at / 1.2 + float(part) * 0.37).xyz * 2.0 - 1.0; vec3 m = normalize(vec3(a.xy * 0.5 + b.xy * 0.9, 1.0));
	ALBEDO = tone * w; NORMAL_MAP = m * 0.5 + 0.5; ROUGHNESS = 0.50; SPECULAR = 0.30; if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	float seam = smoothstep(0.020, 0.012, where.y);
	vec3 through = tone * tone * (0.75 + 0.35 * w.r) * (1.0 + 0.55 * (b.x + b.y)); vec3 s = vec3(0.0);
	if (fire > 0.0) {
		vec3 f = fire_at - where; float d2 = dot(f, f); vec3 l = f / sqrt(d2); float on = max(dot(n0, l), 0.0) * 0.9 + 0.10 * smoothstep(-0.6, 0.6, dot(n0, l)); float v = on * 4.0 / (1.4 + d2);
		if (man.w > 0.0) {                                                                               // his shadow: from the fire, past him, on to the cloth
			vec2 at = man.xy - fire_at.xz; float far = length(at); vec2 fw = at / far, sd = vec2(-fw.y, fw.x); vec2 q = where.xz - fire_at.xz; float t = dot(q, fw);
			if (t > far) { float k = far / t; float u = dot(q, sd) * k / tall, y = (fire_at.y + (where.y - fire_at.y) * k) / tall; vec2 c = vec2(u * man.z * 0.5 + 0.5, 1.0 - (y + 0.02) * 0.5); if (c.x > 0.01 && c.x < 0.99 && c.y > 0.0 && c.y < 0.995) v *= 1.0 - 0.93 * man.w * textureLod(shapes, vec2((floor(pose + 0.5) + c.x) / 4.0, c.y), 0.6 + 0.8 * (t / far - 1.0)).r; }
		}
		s += vec3(1.0, 0.42, 0.12) * v * fire;
	}
	s += vec3(0.30, 0.42, 0.62) * moon * (0.25 + 0.75 * max(dot(n0, normalize(vec3(0.35, 0.8, -0.6))), 0.0));
	if (beam.w > 0.0) { float r = length(where - beam.xyz) / beam_wide; s += vec3(1.0, 0.93, 0.80) * beam.w * (exp(-r * r * 2.2) + 0.22 * exp(-r * 1.1)); }
	EMISSION = through * s * (1.0 - 0.6 * seam);
}
