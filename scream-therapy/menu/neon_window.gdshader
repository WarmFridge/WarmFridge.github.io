shader_type spatial;
render_mode unshaded, cull_disabled;
// The fourth window: a cheap curtain with a red sign going on and off behind it, and one moth that likes it there.
uniform float room_up = 1.0;                 // 0 before the room comes to life
uniform sampler2D cloth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float awake = 0.0;              // 1 while you look at it
uniform float lit = 1.0;                // the sign
void fragment() {
	vec2 u = UV; float t = TIME; float fold = sin(u.x * 46.0 + 1.6 * sin(u.x * 7.0) + 0.5 * u.y); float gap = smoothstep(0.012, 0.0, abs(u.x - 0.53 - 0.012 * sin(u.y * 9.0)) - 0.012 - 0.010 * u.y);
	vec3 c = texture(cloth, vec2(u.x * 1.6 + 0.02 * fold, u.y * 0.8)).rgb; float l = dot(c, vec3(0.33));
	vec2 s = u - vec2(0.60, 0.36); float halo = exp(-dot(s * vec2(1.0, 1.5), s * vec2(1.0, 1.5)) * 9.0);
	vec3 red = vec3(1.0, 0.16, 0.09) * (0.10 + 0.95 * halo) * lit + vec3(0.020, 0.018, 0.026); vec3 k = c * red * (0.75 + 0.35 * fold) * 1.7;
	k = mix(k, vec3(1.0, 0.22, 0.14) * (0.06 + 1.1 * halo * lit), gap * 0.85);
	// the moth, between the curtain and the glass
	float w = 1.0 + 1.6 * awake; vec2 m = vec2(0.57 + 0.17 * sin(t * 0.9 * w) * cos(t * 0.37), 0.40 + 0.13 * sin(t * 1.27 * w + 1.0) + 0.03 * sin(t * 7.0)); vec2 d = (u - m) * vec2(0.80, 1.26); float a = 0.6 * sin(t * 1.7); d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
	float beat = 0.45 + 0.55 * abs(sin(t * 21.0)); vec2 q = vec2(abs(d.x) / beat, d.y); float wing = max(q.x * 0.9 + abs(q.y + 0.004 - q.x * 0.25) * 1.3 - 0.030, -q.x); float body = length(d * vec2(3.2, 1.0)) - 0.014;
	k *= 1.0 - 0.88 * smoothstep(0.004, -0.003, min(wing, body));
	ALBEDO = (k * (0.9 + 0.35 * awake)) * room_up;
}
