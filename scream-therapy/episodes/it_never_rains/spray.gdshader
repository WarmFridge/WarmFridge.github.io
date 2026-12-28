shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Drops thrown up where water lands. Every drop belongs to one of four places.
uniform float now = 0.0;
uniform vec4 at[4];                      // where, and how wide
uniform vec4 how[4];                     // how many (0 to 1), how high they jump (m/s), how far to the side, how big
uniform vec3 up = vec3(0.0);             // drawn at from above
varying float a;
void vertex() {
	float s = INSTANCE_CUSTOM.w; int k = int(INSTANCE_CUSTOM.x * 3.99); float t = now * (1.4 + 0.9 * s) + s * 41.0, n = floor(t), f = t - n; vec3 r = fract(sin(vec3(n * 12.9898 + s * 78.233, n * 39.346 + s * 11.135, n * 73.156 + s * 52.235)) * 43758.5453); float g = r.x * 6.2832, life = f * 0.62;
	vec3 v = vec3(cos(g) * how[k].z * r.y, how[k].y * (0.35 + 0.65 * r.z), sin(g) * how[k].z * r.y), p = at[k].xyz + vec3(cos(g), 0.0, sin(g)) * at[k].w * sqrt(r.y) + v * life + (up - vec3(0.0, 4.9, 0.0)) * life * life; v += (up * 2.0 - vec3(0.0, 9.8, 0.0)) * life;
	vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz, y = normalize(v + vec3(0.0, 0.0001, 0.0)), x = normalize(cross(p - cam, y)); float big = how[k].w * (0.4 + r.x); a = step(INSTANCE_CUSTOM.y, how[k].x) * smoothstep(1.0, 0.7, f) * step(at[k].y - 0.03, p.y);
	VERTEX = p + x * VERTEX.x * big + y * VERTEX.y * (big + length(v) * 0.009); NORMAL = normalize(cam - p);
}
void fragment() { float r = length(UV - 0.5) * 2.0; ALBEDO = vec3(0.50, 0.48, 0.41); ROUGHNESS = 0.15; ALPHA = a * smoothstep(1.0, 0.5, r) * 0.55; }
