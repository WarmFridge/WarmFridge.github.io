shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// What gets into your eyes, each for itself. x is the left eye, y the right one.
uniform vec2 wet = vec2(0.0);            // drops: light swims and runs
uniform vec2 milk = vec2(0.0);           // what the needle leaves behind
uniform vec2 cup = vec2(0.0);            // a black cup slid over it from the outside
uniform float faint = 0.0;               // you have lost too much blood
uniform float night = 0.0;               // behind the milk it is getting dark
uniform vec4 glow = vec4(0.0);           // a little lamp held right up to it: where, how wide, how strong
uniform vec3 him = vec3(0.0);            // through the milk he is only something darker that moves: where, how much of him
uniform float flecks = 0.0;              // somebody's blood, much too near to be sharp
uniform float lit = 1.0;                 // how light it is where you are
uniform vec3 tint : source_color = vec3(0.92, 0.95, 0.90);
uniform bool one_view = false;           // no headset: half the picture each
uniform float seen_by = -1.0;            // no headset: the whole picture is this eye
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float pick(vec2 v, float r) { return mix(v.x, v.y, r); }
void fragment() {
	vec2 q = VERTEX.xy / max(-VERTEX.z, 0.001) * 0.75; float r = float(VIEW_INDEX);
	if (one_view) r = seen_by >= 0.0 ? seen_by : smoothstep(0.47, 0.53, SCREEN_UV.x);
	float w = pick(wet, r), m = pick(milk, r), c = pick(cup, r); if (w + m + c + faint + flecks + night < 0.004) discard;
	float side = r * 2.0 - 1.0, t = TIME;
	vec2 v = q * 1.7 + 0.35 * vec2(n(q * 2.0 + t * 0.35), n(q * 2.0 + 7.0 - t * 0.30)); float a = n(v * 2.1 + vec2(0.0, t * 0.45)), b = n(v * 4.7 - vec2(t * 0.25, t * 0.6));
	float line = 0.30 * pow(1.0 - abs(a * 0.65 + b * 0.35 - 0.5) * 2.0, 3.0) + 0.45 * smoothstep(0.52, 0.80, a) , pool = smoothstep(0.35, -0.9, q.y + 0.25 * a);
	vec3 col = tint * (0.26 + 0.30 * line) * lit; float al = clamp(w * (0.10 + 0.62 * line + 0.34 * pool), 0.0, 0.85);
	if (flecks > 0.0) { float f = 0.0; r = step(0.5, r); for (int i = 0; i < 7; i++) { vec2 k = vec2(fract(sin(float(i) * 12.99 + r * 4.1) * 437.58), fract(sin(float(i) * 78.23 + r * 2.3) * 437.58)); vec2 to = (k - 0.5) * vec2(1.5, 1.25); to.y -= 0.05 * (1.0 - flecks); float big = 0.035 + 0.075 * k.x * k.y; f = max(f, smoothstep(big * 1.7, big * 0.3, length((q - to) * vec2(1.0, 0.86)))); } f *= flecks * 0.88; col = mix(col, vec3(0.105, 0.004, 0.003), f / max(f + al * (1.0 - f), 0.001)); al = f + al * (1.0 - f); }
	// It comes out of the point like cream into coffee.
	vec2 s = q - vec2(side * 0.10, -0.06); float turn = 1.4 * n(q * 1.6 + 3.0) + t * 0.10; s = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * s; float curl = n(s * 3.0 + vec2(t * 0.12, 0.0)) * 0.6 + n(s * 7.0 - vec2(0.0, t * 0.2)) * 0.4;
	float full = smoothstep(0.0, 0.45, m * 2.3 - length(q - vec2(side * 0.10, -0.06)) - 0.55 * curl * (1.0 - 0.6 * m)); vec3 cream = mix(vec3(0.55, 0.53, 0.44), vec3(0.86, 0.85, 0.77), curl); 
	if (him.z > 0.0) { vec2 b = q - him.xy + 0.05 * vec2(a - 0.5, curl - 0.5); float is = max(smoothstep(0.30, 0.06, length(b * vec2(1.0, 0.76))), smoothstep(0.62, 0.20, length((b + vec2(0.0, 0.62)) * vec2(0.74, 1.1)))); cream *= 1.0 - 0.72 * is * him.z; }
	col = mix(col, cream * mix(0.42, 1.0, lit), full); al = mix(al, 0.985, full);
	float dim = smoothstep(1.25 - 0.95 * faint, 1.85 - 1.05 * faint, length(q) + 0.10 * n(q * 2.0 + t * 0.2)) * min(faint * 3.0, 1.0); col = mix(col, vec3(0.006, 0.004, 0.005), dim / max(dim + al * (1.0 - dim), 0.001)); al = dim + al * (1.0 - dim);
	if (night > 0.0 && r < 0.5) {            // it goes from the outside in, and it does not go evenly
		float edge_ = length(q) * 0.8 + 0.30 * (n(q * 2.3 + t * 0.05) - 0.5) + 0.12 * n(q * 7.0 - t * 0.08); float gone = smoothstep(1.35 - 1.75 * night, 1.95 - 1.55 * night, edge_ + 0.55 * night); gone = mix(gone, 1.0, smoothstep(0.55, 1.0, night));
		col *= (1.0 - 0.93 * gone) * (1.0 - night * 0.55) * (1.0 - smoothstep(0.85, 1.0, night)); al = max(al, smoothstep(0.0, 0.25, night));
		vec2 g = q - glow.xy; float d2 = dot(g, g) / (glow.z * glow.z); float ray = 0.75 + 0.5 * n(vec2(atan(g.y, g.x) * 4.0, 2.0) + 0.3 * t); col += glow.w * (vec3(1.0, 0.80, 0.55) * exp(-d2 * 3.0) * 0.75 + vec3(0.60, 0.16, 0.06) * exp(-d2 * 0.55) * 0.34 * ray);
	}
	float x = q.x * side, edge = mix(1.9, -1.9, c); float over = c > 0.0 ? smoothstep(edge - 0.10, edge + 0.10, x + 0.12 * q.y * q.y) : 0.0; col = mix(col, vec3(0.004), over); al = mix(al, 1.0, over);
	ALBEDO = col; ALPHA = al;
}
