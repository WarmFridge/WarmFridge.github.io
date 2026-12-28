shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Drops. Every one of them belongs to one of five places, and falls like a drop.
uniform float now = 0.0;
uniform vec4 at[5];                      // where, and how wide: foot of the stairs, under the window, under the wall, down the stairs, out of the window
uniform vec4 how[5];                     // how many (0 to 1), how high they jump (m/s), how far to the side, how big
uniform float bright = 0.12;
uniform vec3 up = vec3(0.0);             // drawn at from above
varying float a; varying float shine;
void vertex() {
	float s = INSTANCE_CUSTOM.w; int k = int(INSTANCE_CUSTOM.x * 4.99); vec3 p, v; float life, fade = 1.0; float big = how[k].w * (0.35 + 1.1 * INSTANCE_CUSTOM.z * INSTANCE_CUSTOM.z);
	if (k == 3) {
		// from every second stair to the next, a hop of .42 s
		float n = floor(now / 2.1 + s), w = fract(now / 2.1 + s) * 2.1, hop = floor(w / 0.42), f = w - hop * 0.42; vec3 r = fract(sin(vec3(n * 12.99 + s * 78.23, n * 39.35 + s * 11.14 + hop, n * 73.16 + s * 52.24 + hop)) * 43758.5453); float j = 0.8 + 0.7 * r.y;
		p = vec3(at[3].x + (r.x - 0.5) * 0.82 + (r.z - 0.5) * 0.3 * f, 2.50 - hop * 0.4454 + j * f - 4.905 * f * f + (j - 1.0) * -0.2 * f, -3.26 + hop * 0.470 + 1.12 * f); v = vec3((r.z - 0.5) * 0.3, j - 9.81 * f, 1.12); fade = step(w, at[3].w) * smoothstep(0.42, 0.36, f);
	} else {
		float rate = 1.5 + 0.7 * s, c = now * rate + s * 41.0, n = floor(c); life = (c - n) / rate; vec3 r = fract(sin(vec3(n * 12.9898 + s * 78.233, n * 39.346 + s * 11.135, n * 73.156 + s * 52.235)) * 43758.5453); float g = r.x * 6.2832;
		if (k == 4) { v = vec3(-how[4].y * (0.75 + 0.55 * r.x), 0.9 * (r.y - 0.35), 1.3 * (r.z - 0.5)); p = at[4].xyz + vec3(0.0, (r.y - 0.5) * 0.3, (r.z - 0.5) * at[4].w * 2.0); }
		else { v = vec3(cos(g) * how[k].z * r.y, how[k].y * (0.25 + 0.75 * r.z), sin(g) * how[k].z * r.y); p = at[k].xyz + vec3(cos(g), 0.0, sin(g)) * at[k].w * sqrt(r.y); }
		p += v * life + (up - vec3(0.0, 4.905, 0.0)) * life * life; v += (up * 2.0 - vec3(0.0, 9.81, 0.0)) * life; fade = step(at[k == 4 ? 1 : k].y - 0.02, p.y);
	}
	vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz, y = normalize(v + vec3(0.0, 0.0001, 0.0)), x = normalize(cross(p - cam, y)); a = step(INSTANCE_CUSTOM.y, how[k].x) * fade; shine = INSTANCE_CUSTOM.z;
	VERTEX = p + x * VERTEX.x * big * a + y * VERTEX.y * (big + length(v) * 0.0065) * a; NORMAL = normalize(cam - p + vec3(0.0, 0.3, 0.0));
}
void fragment() { vec2 q = (UV - 0.5) * 2.0; float r = length(q); ALBEDO = mix(vec3(0.17, 0.14, 0.095), vec3(0.62, 0.60, 0.53), smoothstep(0.55, 0.1, length(q - vec2(0.25, -0.3))) * 0.8 + 0.2 * shine); ROUGHNESS = 0.12; SPECULAR = 0.6; EMISSION = ALBEDO * bright; ALPHA = a * smoothstep(1.0, 0.62, r) * 0.80; }
