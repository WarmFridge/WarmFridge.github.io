shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Something that was spilled. It runs out from where it was tipped in a few tongues that grow into one another, and because it holds together it is thick at the edge. Over the side of the table it runs down in threads, and what lands on the carpet is drunk by it.
uniform int kind = 0;                    // 0: on the wood, 1: on the edge of the table, 2: in the carpet, 3: falling
uniform vec4 blobs[12];                  // where each tongue ends up (x, z), how wide it gets, and when it sets off. On the edge: where along it, how far down, how wide, when. Falling: where, for how long, how wide, when
uniform vec2 from = vec2(0.0);           // where it came out
uniform float t = 0.0;                   // since it began, in seconds. For the carpet: how much of it has landed, 0 to 1
uniform vec3 color : source_color = vec3(0.93, 0.92, 0.88);
uniform vec4 table = vec4(-0.12, -0.98, 0.51, 0.25);          // the middle and half the size of what it lies on
uniform float corner = 0.06;
uniform sampler2D sea : filter_linear_mipmap, repeat_enable;
uniform vec3 pane = vec3(0.0);           // the window and the television, which you see again in it
uniform vec3 glow = vec3(0.0);
varying vec3 at;
void vertex() { at = VERTEX; }
float inside(vec2 p, vec2 mid, vec2 half_, float soft) { vec2 q = abs(p - mid) - half_; return smoothstep(soft, -soft, max(q.x, q.y)); }
float smin(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
float pool(vec2 p) {
	float d = 1.0;
	for (int i = 0; i < 12; i++) {
		vec4 b = blobs[i]; if (b.z <= 0.0) continue; float u = kind == 2 ? clamp((t - b.w) / 0.45, 0.0, 1.0) : clamp((t - b.w) / 1.9, 0.0, 1.0); if (u <= 0.0) continue; u = 1.0 - (1.0 - u) * (1.0 - u) * (1.0 - u);
		if (kind == 2) { d = smin(d, length((p - b.xy) * vec2(1.0, 1.25)) - b.z * sqrt(u), 0.030); continue; }
		vec2 c = mix(from, b.xy, u), e = mix(from, b.xy, u * 0.55), ab = c - e; float h = clamp(dot(p - e, ab) / max(dot(ab, ab), 1e-5), 0.0, 1.0); d = smin(d, length(p - e - ab * h) - b.z * mix(0.55, 1.0, h) * sqrt(min(u * 1.3, 1.0)), 0.024);
	}
	return d;
}
float threads(vec2 p) {
	float go = clamp((t - 0.55) * 1.3, 0.0, 1.0), d = max(-p.y - (0.0112 + 0.0050 * sin(p.x * 61.0) + 0.0035 * sin(p.x * 137.0 + 1.0)) * go, abs(p.x - 0.088) - 0.098 * go);          // the edge itself is wet all along
	for (int i = 0; i < 12; i++) {
		vec4 b = blobs[i]; if (b.z <= 0.0) continue; float u = t - b.w; if (u <= 0.0) continue; float l = b.y * (1.0 - exp(-u * 1.1)), x = p.x - b.x - 0.004 * sin(p.y * 90.0 + b.x * 60.0), y = -p.y;
		float a = abs(x) - b.z * (0.45 + 0.75 * smoothstep(0.030, 0.0, y)); d = smin(d, max(a, y - l), 0.006); d = smin(d, length(vec2(x, (y - l) * 0.8)) - b.z * 0.85, 0.006);          // and a drop hangs at the end of it
	}
	return d;
}
// It runs over the edge in a few strings that get thinner the faster they fall. When less comes after, they tear into drops, and the last of each falls after the rest.
float strings(vec2 p) {
	float d = 1.0, y = -p.y;
	for (int i = 0; i < 12; i++) {
		vec4 b = blobs[i]; if (b.z <= 0.0) continue; float u = t - b.w; if (u <= 0.0) continue; float low = 4.9 * u * u + 0.02, v = max(u - b.y, 0.0), high = 4.9 * v * v, s = float(i) * 2.1, k = clamp((u - b.y * 0.35) / (b.y * 0.65), 0.0, 1.0);
		float w = b.z * pow(1.0 + 313.0 * max(y, 0.0), -0.25) * (1.0 + 0.25 * sin(y * 41.0 - t * 38.0 + s)) * smoothstep(-0.10, 0.35, sin(y * 57.0 - t * 71.0 + s) + 1.25 - 1.75 * k * smoothstep(0.03, 0.22, y)); if (w < 0.0002) continue;
		float x = p.x - b.x - (0.004 * sin(y * 23.0 - t * 17.0 + s) + 0.003 * sin(t * 5.0 + s)) * smoothstep(0.02, 0.35, y); d = min(d, max(abs(x) - w, max(y - low, high - y)));
	}
	return d;
}
float field(vec2 p) { return kind == 3 ? strings(p) : kind == 1 ? threads(p) : pool(p) + (texture(sea, p * (kind == 2 ? 2.7 : 1.3)).b - 0.5) * (kind == 2 ? 0.030 : 0.012); }
void fragment() {
	bool down = kind == 1 || kind == 3; vec2 p = down ? at.xy : at.xz; float d = field(p), px = clamp(fwidth(d), 1e-4, kind == 3 ? 0.0012 : 1.0); if (d > px) discard;          // where one string ends the field jumps: that must not be taken for a soft edge
	if (kind == 0) { vec2 q = abs(p - table.xy) - table.zw + corner; if (length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner > 0.0) discard; }
	float in_ = smoothstep(px, -px, d); vec3 up = down ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	if (kind == 2) {
		// wet wool: no edge to speak of, the tufts stand out of it, and it only shines a little
		float deep = smoothstep(0.004, -0.050, d), tuft = texture(sea, p * 9.0).r; ALBEDO = color * mix(0.75, 1.0, tuft); ALPHA = in_ * mix(0.12, 0.62, deep) * mix(0.55, 1.0, tuft); ROUGHNESS = 0.45; SPECULAR = 0.35; NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	} else {
		float e = 0.0015, wide = kind == 3 ? 0.0022 : kind == 1 ? 0.004 : 0.0075, h = clamp(-d / wide, 0.0, 1.0); vec2 g = vec2(field(p + vec2(e, 0.0)) - d, field(p + vec2(0.0, e)) - d) / e; float lean = (1.0 - h) * 1.6; vec2 rip = (texture(sea, p * 3.1 + t * 0.02).rg - 0.5) * 0.09 * h;
		vec3 n = down ? normalize(vec3(g.x * lean, g.y * lean + (kind == 1 ? 1.3 : 0.4), 1.0)) : normalize(vec3(g.x * lean + rip.x, 1.0, g.y * lean + rip.y)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
		ALBEDO = color * mix(0.80, 1.0, h); ALPHA = in_ * mix(0.70, 0.985, smoothstep(0.0, 0.5, h)); ROUGHNESS = 0.10; SPECULAR = 0.55; EMISSION = color * color * 0.010;
		if (!down) {
			vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz, v = normalize(at - eye), r = reflect(v, n); float f = 0.05 + 0.55 * pow(1.0 - clamp(abs(dot(v, n)), 0.0, 1.0), 3.0);
			if (r.z < -0.05) {
				vec2 w = at.xy + r.xy * (-2.95 - at.z) / r.z, s = at.xy + r.xy * (-2.34 - at.z) / r.z; float bars = 1.0 - 0.8 * smoothstep(0.03, 0.015, abs(w.x - 1.5)) - 0.8 * smoothstep(0.03, 0.015, abs(w.y - 1.4));
				EMISSION += f * (pane * inside(w, vec2(1.5, 1.4), vec2(0.60, 0.58), 0.02) * bars + glow * inside(s, vec2(-0.055, 0.86), vec2(0.20, 0.15), 0.03));
			}
		}
	}
}
