shader_type spatial;
// Birds sitting. One draw for a whole crowd: each looks about on its own, until they all look at you.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_b : source_color, filter_linear_mipmap_anisotropic;      // the same shape as a gull
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap;
uniform bool plain = false;             // the far crowd has one flat sheet
uniform bool alone = false;             // one bird, moved by hand
uniform float now = 0.0;
uniform vec3 you = vec3(0.0, 1.6, 0.0);
uniform float stare = 0.0;
uniform vec2 turn = vec2(0.0);          // alone: where its head points, left and up
uniform float jaw = 0.0;
uniform float crouch = 0.0;
uniform vec4 hole = vec4(0.0);           // it has its head through a hole: half its width and height, where the front of the wood is, and 1. The rest of it stays outside
uniform vec3 lamp = vec3(0.0, -99.0, 0.0);      // the headlights: where, which way, how strong
uniform vec3 beam = vec3(0.0, 0.0, 1.0);
uniform float power = 0.0;
uniform vec3 air = vec3(0.4);
varying vec3 own; varying float gull; varying float far; varying float lit;

float h(float a) { return fract(sin(a * 91.345) * 47453.5453); }
void vertex() {
	vec4 c = alone ? vec4(0.3, 0.0, 0.0, 0.0) : INSTANCE_CUSTOM; float s = c.x; gull = c.y; own = VERTEX; vec3 o = MODEL_MATRIX[3].xyz; far = distance(o, you);
	float t = now * mix(0.35, 0.9, h(s + 0.3)) + s * 53.0; float k = floor(t), f = smoothstep(0.0, 0.10, fract(t)); vec2 look = mix(vec2(h(k - 1.0 + s), h(k + 6.7 + s)), vec2(h(k + s), h(k + 7.7 + s)), f) * vec2(3.0, 0.9) - vec2(1.5, 0.35);
	vec3 L = transpose(mat3(MODEL_MATRIX)) * (you - o); vec2 at = vec2(clamp(atan(-L.x, -L.z), -2.3, 2.3), atan(L.y - 0.26, length(L.xz)) * 0.9); at.x += (h(s + 4.1) - 0.5) * 0.25; look = alone ? turn : mix(look, at, smoothstep(0.0, 1.0, stare * 1.6 - 0.6 * h(s + 9.0)));
	// the beak opens
	float low = step(VERTEX.y - (0.2530 + (VERTEX.z + 0.120) * 0.060), 0.0) * step(VERTEX.z, -0.118) * step(0.232, VERTEX.y); float j = -jaw * 0.42 * low; vec3 q = VERTEX - vec3(0.0, 0.2525, -0.118); q.yz = mat2(vec2(cos(j), sin(j)), vec2(-sin(j), cos(j))) * q.yz; VERTEX = q + vec3(0.0, 0.2525, -0.118);
	// the head turns on the neck
	vec3 P = vec3(0.0, 0.214, -0.068); float w = smoothstep(-0.010, 0.040, dot(VERTEX - P, vec3(0.0, 0.76, -0.65))); float a = look.x * w, b = look.y * w; vec3 v = VERTEX - P, n = NORMAL; mat2 B = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))); v.yz = B * v.yz * vec2(1.0) ; n.yz = B * n.yz;
	mat2 A = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))); v.xz = A * v.xz; n.xz = A * n.xz; TANGENT.xz = A * TANGENT.xz; BINORMAL.xz = A * BINORMAL.xz; VERTEX = v + P; NORMAL = n;
	// breathing, shifting its weight, a flick of the tail
	float up = smoothstep(0.045, 0.11, VERTEX.y); float flick = smoothstep(0.93, 0.97, h(floor(now * 1.7 + s * 31.0))) * sin(fract(now * 1.7 + s * 31.0) * 12.0) * exp(-fract(now * 1.7 + s * 31.0) * 4.0);
	VERTEX.y += up * (0.003 * sin(now * 2.1 + s * 40.0) - 0.045 * crouch) + flick * 0.05 * smoothstep(0.06, 0.22, VERTEX.z); VERTEX.x += up * 0.004 * sin(now * 0.7 + s * 17.0);
	if (hole.w > 0.5) { float rho = length((VERTEX.xy - vec2(0.0, 0.255)) / hole.xy); float in_front = smoothstep(0.80, 1.0, rho) * (1.0 - smoothstep(0.5, 0.95, w)); VERTEX.z = mix(VERTEX.z, max(VERTEX.z, hole.z + 0.030), in_front); }
	vec3 r = o - lamp; float d = length(r); lit = power * smoothstep(0.80, 0.93, dot(r / max(d, 0.01), beam)) * smoothstep(75.0, 12.0, d);
}
void fragment() {
	vec3 c = texture(tex_a, UV).rgb; if (gull > 0.5) { c = plain ? mix(vec3(0.80, 0.80, 0.78), vec3(0.42, 0.45, 0.49), smoothstep(0.02, 0.10, own.z) * smoothstep(0.12, 0.17, own.y)) : texture(tex_b, UV).rgb; }
	float eye = 0.0;
	if (plain) { ROUGHNESS = 0.62; } else { vec3 r = texture(tex_r, UV).rgb; ROUGHNESS = r.g; NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 1.0; AO = r.r; AO_LIGHT_AFFECT = 0.4; eye = r.b; }
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * (1.0 - gull); c += vec3(0.010, 0.016, 0.055) * rim;
	SPECULAR = 0.42; 
	// every eye the same: black and wet, with one small light in it
	eye = smoothstep(0.35, 0.65, eye); ALBEDO = mix(c, vec3(0.006, 0.005, 0.005), eye); ROUGHNESS = mix(ROUGHNESS, 0.05, eye); SPECULAR = mix(SPECULAR, 0.75, eye); rim *= 1.0 - eye;
	float glint = eye * smoothstep(0.93, 0.985, dot(NORMAL, normalize(vec3(-0.30, 0.62, 0.72)))); EMISSION = (air * 0.9 + 0.012 + vec3(1.0, 0.78, 0.50) * lit * 0.35) * glint + air * rim * 0.10 + vec3(1.0, 0.78, 0.50) * pow(abs(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0)), 2.0) * lit * (0.10 + c * 1.2);
}
