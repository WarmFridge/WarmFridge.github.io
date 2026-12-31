shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, shadows_disabled;
// Broken glass: every hole in the window throws its own handful of it into the room, and so does a jar that is hit. It falls, hops once, and lies there and glints.
const int LOTS = 16;
uniform vec4 born[16];                   // where each handful came from, and when. Before that there is none
uniform vec4 way[16];                    // which way it went, and how much of it there is (0 to 1)
uniform float now = 0.0;
uniform float lit = 1.0;
varying float dull;
mat3 turn(vec3 a, float r) { float c = cos(r), s = sin(r), k = 1.0 - c; return mat3(vec3(c + a.x * a.x * k, a.y * a.x * k + a.z * s, a.z * a.x * k - a.y * s), vec3(a.x * a.y * k - a.z * s, c + a.y * a.y * k, a.z * a.y * k + a.x * s), vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, c + a.z * a.z * k)); }
// the lids of the washers, the bench, or the floor
float under(vec2 p, float y) { return p.x > 1.20 && p.x < 1.80 && p.y > -2.44 && p.y < -1.14 && y > 0.91 ? 0.912 : p.x > 0.54 && p.x < 1.02 && p.y > -0.66 && p.y < 0.16 && y > 0.92 ? 0.922 : 0.003; }
void vertex() {
	int k = INSTANCE_ID % LOTS; vec4 r = INSTANCE_CUSTOM; float t = now - born[k].w; vec3 from = born[k].xyz + (vec3(r.y, r.z, r.x) - 0.5) * 0.09; vec3 v = way[k].xyz * (0.25 + 1.1 * r.x) + vec3(r.z - 0.5, 0.9 * r.w - 0.1, r.y - 0.5) * (0.9 + 0.35 * length(way[k].xyz));
	float drop = (v.y + sqrt(v.y * v.y + 19.62 * max(from.y - 0.912, 0.01))) / 9.81; vec3 q = from + v * drop; float low = under(q.xz, from.y); if (low < 0.5) drop = (v.y + sqrt(v.y * v.y + 19.62 * max(from.y - low, 0.01))) / 9.81;
	float f = min(t, drop), hop = clamp((t - drop) / 0.22, 0.0, 1.0); vec3 p = from + v * f - vec3(0.0, 4.905 * f * f, 0.0); p.xz += v.xz * 0.10 * (1.0 - (1.0 - hop) * (1.0 - hop)); if (low > 0.915) p.xz = clamp(p.xz, vec2(0.56, -0.64), vec2(1.00, 0.14)); else if (low > 0.5) p.xz = clamp(p.xz, vec2(1.22, -2.42), vec2(1.78, -1.16)); p.y = max(p.y, low) + 0.05 * r.w * 4.0 * hop * (1.0 - hop); p.x = min(p.x, 1.84);
	vec3 a = normalize(r.xyz - 0.45); mat3 b = turn(a, r.w * 40.0 + (f + 0.1 * hop) * 16.0); mat3 lies = turn(vec3(0.0, 1.0, 0.0), r.x * 6.28) * turn(vec3(1.0, 0.0, 0.0), 0.12 * (r.y - 0.5)); float down = smoothstep(0.6, 1.0, hop); b[0] = normalize(mix(b[0], lies[0], down)); b[1] = normalize(mix(b[1], lies[1], down)); b[2] = normalize(cross(b[0], b[1]) + 1e-4);
	float size = (0.007 + 0.026 * r.z * r.z * r.z) * step(0.0, t) * step(r.y, way[k].w) * step(0.5, born[k].w + 100.0); VERTEX = p + b * (VERTEX * size); NORMAL = normalize(b * NORMAL); dull = r.x;
}
void fragment() { ALBEDO = mix(vec3(0.16, 0.20, 0.19), vec3(0.62, 0.70, 0.67), dull * dull); ROUGHNESS = 0.06; SPECULAR = 0.9; METALLIC = 0.0; EMISSION = ALBEDO * 0.05 * lit; }
