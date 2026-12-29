shader_type spatial;
render_mode unshaded, cull_disabled;
// The sixth window: a pale green curtain, a very bright lamp behind it, and somebody who is getting something ready. menu/surgeon.gd moves the shadows.
// Everything is in metres from the top left corner of the window, y down.
uniform float room_up = 1.0;                 // 0 before the room comes to life
uniform sampler2D cloth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shade : filter_linear_mipmap, repeat_disable;          // the shadow of a hand with a syringe: r with the plunger out, g with it pressed in
uniform float awake = 0.0;                   // 1 while you look at it
uniform vec4 hand = vec4(0.50, 1.70, 1.4, 4.5);          // where the point of the needle is, how many times its own size, how blurred
uniform float turn = 0.20;
uniform float press = 0.0;
uniform vec4 body = vec4(0.24, 0.30, 1.0, 0.8);          // the head, how many times its own size, how dark
uniform float squirt = -1.0;                 // seconds since a little came out of it
uniform vec3 poke = vec3(0.50, 0.45, 0.0);   // where something comes through the cloth, and how far
uniform float lift = 0.0;                    // the hem, pushed up from behind
uniform float lamp = 1.0;
const vec2 TIP = vec2(0.607, 0.0605);        // the point of the needle in the picture, which is 0.46 m wide
vec2 hold(vec2 p) { return texture(shade, p).rg; }
vec2 soft(vec2 p, float lod) { float r = exp2(lod) / 512.0 * 0.8; vec2 s = vec2(0.0); for (int i = 0; i < 6; i++) { float a = float(i) * 1.0472 + 0.3; s += textureLod(shade, p + vec2(cos(a), sin(a)) * r, lod).rg; } return (s + textureLod(shade, p, lod).rg) / 7.0; }
void fragment() {
	vec2 q = UV * vec2(0.82, 1.18); float t = TIME; float low = UV.y; float air = (0.0030 + 0.004 * awake) * sin(t * 0.8 + q.y * 2.4 + q.x * 3.0) * low;
	// somebody pushes: the folds give way to both sides
	vec2 to = q - poke.xy; float tent = poke.z * exp(-dot(to, to) / 0.0030);
	float x = q.x + 0.014 * sin(q.y * 2.7 + 1.0) * low + air; float a = x * 58.0 + 1.5 * sin(x * 15.0 + 0.6) + 0.5 * sin(x * 31.0 + q.y * 1.3); float tight = 1.0 - smoothstep(0.0, 0.55, low);
	float up = sin(a) + 0.40 * tight * sin(2.0 * a + 1.0); float slope = cos(a) + 0.80 * tight * cos(2.0 * a + 1.0); slope = mix(slope, 2.0 * sin(atan(to.y, to.x) * 5.0 + 0.7), min(tent * 0.9, 0.7));
	float thick = sqrt(1.0 + 2.3 * slope * slope) * (1.0 + 0.10 * up); vec3 weave = texture(cloth, q * vec2(1.7, 1.7) + vec2(0.012 * up, 0.0)).rgb; float w = dot(weave, vec3(0.34)) * 1.25;
	vec3 through = pow(vec3(0.52, 0.71, 0.60), vec3(thick * 1.25)) * (0.72 + 0.45 * w);
	// the lamp: one in the middle and six round it, too bright for the cloth
	vec2 l = q - vec2(0.50, 0.33); float r2 = dot(l, l); float light = 0.40 * exp(-r2 / 0.036) + 0.62 * exp(-r2 / 0.20) + 0.12; float eyes = exp(-r2 / 0.0013);
	for (int i = 0; i < 6; i++) { float b = float(i) * 1.0472 + 0.2; vec2 e = l - vec2(cos(b), sin(b)) * 0.105; eyes += exp(-dot(e, e) / 0.0013); }
	light += eyes * 0.55; light *= lamp;
	// whoever stands there: a head in a cap, a neck, shoulders
	vec2 b = (q - body.xy) / body.z; b.x += 0.012 * sin(b.y * 9.0); float head = length(b * vec2(1.0, 0.76)) - 0.098; float neck = max(abs(b.x) - 0.062, -b.y); float torso = max(0.225 + 0.75 * b.x * b.x - b.y, abs(b.x) - 0.27 - 0.05 * b.y);
	float man = smoothstep(0.050, -0.024, min(min(head, neck), torso)) * body.w;
	// the hand
	vec2 h = q - hand.xy; h = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * h; vec2 p = h / (0.46 * hand.z) + TIP; vec2 m = soft(vec2(p.x, min(p.y, 0.985)), hand.w) * step(0.0, p.y) * smoothstep(0.0, 0.02, p.x) * smoothstep(1.0, 0.98, p.x); float it = mix(m.x, m.y, press) * (1.0 - 0.09 * hand.w);
	if (squirt > 0.0 && squirt < 1.2) for (int i = 0; i < 5; i++) { float f = float(i); vec2 d = vec2(0.10 + 0.075 * f, -1.55 - 0.22 * sin(f * 2.4)); float s = squirt - 0.030 * f; vec2 at = hand.xy + (mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * d) * s + vec2(0.0, 4.9 * s * s); it = max(it, smoothstep(0.0078, 0.0030, length(q - at)) * step(0.0, s) * 0.85); }
	float fist = smoothstep(0.115 - 0.03 * poke.z, 0.030, length(to * vec2(1.0, 0.86) + vec2(0.004, -0.016))) * smoothstep(0.0, 0.25, poke.z) * 0.86;
	float dark = (1.0 - 0.92 * it) * (1.0 - man) * (1.0 - fist);
	vec3 c = through * light * mix(0.075, 1.0, dark) * vec3(1.0, 0.985, 0.90) * 2.10;
	c += weave * vec3(0.55, 0.78, 0.66) * (0.030 + 0.018 * up) * (1.0 + 2.2 * tent);          // what little falls on it from this side
	// a net along the top, a hem along the bottom, and what you see under it
	float net = smoothstep(0.118, 0.114, q.y); c = mix(c, vec3(0.80, 0.90, 0.82) * light * mix(0.10, 1.0, dark) * (0.92 + 0.10 * up), net * 0.75); c *= 1.0 - 0.45 * smoothstep(0.004, 0.001, abs(q.y - 0.119));
	float hem = 1.18 - 0.030 - 0.007 * up * low - lift * (0.12 + 0.13 * exp(-pow(abs((q.x - 0.41) / 0.24), 2.0))); c *= mix(1.0, 0.70, smoothstep(hem - 0.034, hem - 0.031, q.y)); vec3 behind = vec3(0.66, 0.78, 0.70) * lamp * (0.55 + 0.45 * smoothstep(1.18, 0.95, q.y)) * mix(0.35, 1.0, 1.0 - man);
	c = mix(c, behind, smoothstep(hem - 0.0012, hem + 0.0012, q.y));
	ALBEDO = c * (0.44 + 0.34 * awake) * room_up;
}
