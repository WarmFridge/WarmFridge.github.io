// Bends a snake along its path. The mesh lies straight along z with its nose at 0; the path is a row of points in a texture, and the head is somewhere on it.
// The body goes exactly where the head went, which is what a snake does, and it costs the processor nothing.
uniform sampler2D ways : filter_nearest, repeat_disable;     // two rows for every snake: the points of its path, and which way its back faces there
uniform sampler2D now : filter_nearest, repeat_disable;      // one row for every snake, see Snakes in snakes.gd
uniform vec4 jaw_at = vec4(0.0, 0.062, 1.05, 0.12);          // the hinge (y, z), how far open the mouth is in the model, and where the neck begins
uniform vec4 fang_at = vec4(0.0, 0.0, 0.0, 0.0);             // y, z, and how long the head is
uniform float veil = -99.0;                              // what is further away than this is under the cloth of the bag, and there is nothing of it to be seen
const int LONG = 256;                                        // points in a path. It is a ring: new ones go over the oldest
varying flat float skin_of; varying flat float stretched;

#ifdef GULLET
uniform mat4 gullet;                                         // from the world to its throat, see maw.gdshader
uniform sampler2D flesh_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flesh_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float down = 0.0;                                    // you are in there, and then nothing of it, or of what it has coiled in front of you, runs through its throat
bool in_there(vec3 l) { float on_ = max(-l.z - 0.16, 0.0); vec2 c = vec2(0.30, -0.62) * on_ * on_; return l.z < 0.03 && l.z > -1.7 && length(l.xy - c) < 0.205 * mix(1.0, 0.45, smoothstep(-0.4, -1.3, l.z)); }
#endif
vec3 way_at(int r, int k, float s) { vec4 a = texelFetch(ways, ivec2((k % LONG + LONG) % LONG, r), 0); return vec3(a.x, mix(a.y, a.w, s), a.z); }        // it comes to lie on what is under it, see Snakes.sink
vec4 state(int r, int k) { return texelFetch(now, ivec2(k, r), 0); }
vec3 along(int r, float q, out vec3 fwd, out vec3 up) {
	float i = floor(q), f = q - i; int k = int(i); float s = state(r, 9).z; vec3 a = way_at(r * 2, k - 1, s), b = way_at(r * 2, k, s), c = way_at(r * 2, k + 1, s), d = way_at(r * 2, k + 2, s);
	vec3 m = (c - a) * 0.5, n = (d - b) * 0.5, e = 2.0 * b - 2.0 * c + m + n, g = -3.0 * b + 3.0 * c - 2.0 * m - n;
	fwd = (3.0 * e * f + 2.0 * g) * f + m; up = mix(way_at(r * 2 + 1, k, 0.0), way_at(r * 2 + 1, k + 1, 0.0), f); return ((e * f + g) * f + m) * f + b;
}
vec3 swing(vec3 v, vec2 at, float a) { float y = v.y - at.x, z = v.z - at.y, c = cos(a), s = sin(a); return vec3(v.x, at.x + y * c - z * s, at.y + y * s + z * c); }
vec3 spun(vec3 v, float a) { float c = cos(a), s = sin(a); return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c); }

void bend(int r, inout vec3 v, inout vec3 n, inout vec3 t, vec4 part, float flat_) {
	vec4 s0 = state(r, 0), s1 = state(r, 1), s6 = state(r, 6), s7 = state(r, 7), s8 = state(r, 8), s9 = state(r, 9); float size = s0.z; float kind = s0.w;
	// what the head does by itself
	if (part.b > 0.9) { float a = -1.5 * (1.0 - smoothstep(0.25, 0.95, s6.x)); v = swing(v, fang_at.xy, a); n = spun(n, a); t = spun(t, a); }
	else if (part.b > 0.4) { float outside = clamp(-v.z / (0.46 * fang_at.z), 0.0, 1.0); v.z += (1.0 - s6.y) * 0.64 * fang_at.z; v.y += outside * outside * s6.y * 0.20 * fang_at.z * sin(s9.y); v = swing(v, jaw_at.xy, -s6.x); n = spun(n, -s6.x); }
	else if (part.r > 0.0) { float a = (jaw_at.z - s6.x) * part.r; v = swing(v, jaw_at.xy, a); n = spun(n, a); t = spun(t, a); }
	if (part.b > 0.2 && part.b < 0.3) { v.xy *= 1.0 - step(0.5, kind); v.x += s6.w * (v.z - s9.w) * 0.5; }                                 // a rattle, if it has one
	float z = v.z, neck = jaw_at.w;
	if (s9.x > 0.0) { float k = s9.x * smoothstep(neck * 2.6, neck * 0.3, z); v.xy *= 1.0 + k; }                                               // pulled over something
	v.xy *= 1.0 + s7.w * exp(-pow(abs((z / s9.w - 0.30) / 0.14), 2.0)); v *= size; z *= size; neck *= size;
	float back = max(z, neck), q = s0.x - back / s0.y; vec3 f, u; vec3 p = along(r, q, f, u);
	for (int h = 0; h < 2; h++) { vec4 c = state(r, 2 + h * 2); if (c.z > 0.0) { float w = (q - c.x) / c.y; vec4 o = state(r, 3 + h * 2); p += o.xyz * c.z * exp(-w * w); f += o.xyz * c.z * exp(-w * w) * -2.0 * w / c.y; } }
	if (veil > -9.0) { float w = clamp((p.z - veil + 0.03) / 0.17, 0.0, 1.0); p.y -= 0.060 * (1.0 - w * w * (3.0 - 2.0 * w)); f.y += 0.060 * 6.0 * w * (1.0 - w) / 0.17 * f.z; }        // out from under the two sides of the zipper
	float hw = clamp(1.0 - back / max(s1.w, 0.001), 0.0, 1.0), h2 = hw * hw * (3.0 - 2.0 * hw); p += s1.xyz * h2; f += s1.xyz * 6.0 * hw * (1.0 - hw) * s0.y / max(s1.w, 0.001);
	float tw = clamp(1.0 - (s9.w * size - back) / max(s8.w, 0.001), 0.0, 1.0); p += s8.xyz * tw * tw * (3.0 - 2.0 * tw); f -= s8.xyz * 6.0 * tw * (1.0 - tw) * s0.y / max(s8.w, 0.001);
	f = normalize(f); f = normalize(mix(f, s7.xyz, s6.z * smoothstep(neck * 2.4, neck, back)) + vec3(0.0, 1e-5, 0.0));
	u = normalize(u - f * dot(u, f)); vec3 x = cross(f, u); mat3 m = mat3(x, u, -f);                                                        // the nose looks along f, and -z is the nose
	v.y *= flat_; v.z = min(v.z - neck, 0.0); if (p.z < veil - 0.03 && p.z > -1.6) v = vec3(0.0); v = p + m * v; n = m * n; t = m * t;
}
