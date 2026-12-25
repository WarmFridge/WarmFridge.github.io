shader_type spatial;
render_mode cull_disabled;
// A bag for blood. y runs from 0 (the ports) to 0.17 (where it hangs). level: 1 is where somebody ought to stop it.
uniform float level = 0.0;
uniform float swing = 0.0;
uniform sampler2D label : source_color, filter_linear_mipmap_anisotropic;
varying vec3 at;
varying float front;
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float top() { return 0.012 + 0.108 * clamp(level, 0.0, 1.0) + 0.030 * clamp(level - 1.0, 0.0, 1.0); }
float thick(vec2 q) {                                                        // q: x -1..1, y in metres
	float edge = pow(max(1.0 - q.x * q.x, 0.0), 0.55) * smoothstep(0.0, 0.022, q.y) * smoothstep(0.172, 0.150, q.y);
	float full = smoothstep(top() + 0.050, top() * 0.35, q.y); float fat = 0.004 + 0.017 * min(level, 1.0) * full + 0.015 * clamp(level - 0.9, 0.0, 1.2);
	return edge * fat * (1.0 + 0.10 * sin(q.x * 9.0 + q.y * 60.0) * (1.0 - 0.6 * min(level, 1.0)));
}
void vertex() {
	vec2 q = vec2(VERTEX.x / 0.056, VERTEX.y); float s = VERTEX.z; front = s; float e = 0.002; float x0 = VERTEX.x * (1.0 - 0.10 * min(level, 1.4));
	vec3 p = vec3(x0, VERTEX.y, thick(q) * s); vec3 px = vec3(x0 + e, VERTEX.y, thick(q + vec2(e / 0.056, 0.0)) * s), py = vec3(x0, VERTEX.y + e, thick(q + vec2(0.0, e)) * s);
	NORMAL = normalize(cross(px - p, py - p)) * s; at = vec3(VERTEX.xy, s); VERTEX = p;
}
void fragment() {
	float line = top() + 0.0012 * sin(at.x * 160.0 + TIME * 2.0) + swing * at.x; float in_ = smoothstep(line + 0.0010, line - 0.0010, at.y) * step(0.02, level); float film = smoothstep(line + 0.030, line, at.y) * (0.35 + 0.5 * n(at.xy * vec2(300.0, 90.0)));
	vec3 clear = vec3(0.30, 0.31, 0.27) * (0.85 + 0.25 * n(at.xy * 120.0)); vec3 blood = mix(vec3(0.115, 0.006, 0.004), vec3(0.036, 0.0015, 0.0012), smoothstep(line, line - 0.05, at.y));
	vec3 c = mix(clear, vec3(0.20, 0.018, 0.010), film * step(0.02, level) * 0.8); c = mix(c, blood, in_); c = mix(c, vec3(0.24, 0.02, 0.012), in_ * smoothstep(0.004, 0.0, abs(at.y - line)) * 0.7);
	float seam = smoothstep(0.86, 0.90, abs(at.x) / 0.056) + smoothstep(0.012, 0.009, at.y) + smoothstep(0.156, 0.160, at.y); c = mix(c, vec3(0.42, 0.43, 0.39), clamp(seam, 0.0, 1.0) * 0.85);
	vec2 l = vec2(at.x / 0.070 + 0.5, (0.132 - at.y) / 0.068); float on = step(0.0, l.x) * step(l.x, 1.0) * step(0.0, l.y) * step(l.y, 1.0) * step(0.0, front); c = mix(c, texture(label, l).rgb * 0.8, on);
	ALBEDO = c; ROUGHNESS = mix(0.16, 0.6, on); SPECULAR = 0.6; if (!FRONT_FACING) NORMAL = -NORMAL;
}
