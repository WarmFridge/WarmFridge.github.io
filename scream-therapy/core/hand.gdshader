shader_type spatial;
// Your hands. raw goes from 0 to 1 as you ruin them.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap;
uniform sampler2D tex_w : source_color, filter_linear_mipmap_anisotropic;      // the wound, and in alpha how early each spot goes
uniform sampler2D tex_t : filter_linear_mipmap;                                // red the palm, green the nails, blue the knuckles
uniform float raw : hint_range(0, 1) = 0.0;
uniform float alive : hint_range(0, 1) = 1.0;                                  // 0 is how you look in the morgue
uniform vec3 back = vec3(0.42, 0.300, 0.243);                                  // whose hands they are, one person per episode
uniform vec3 front = vec3(0.45, 0.300, 0.250);
uniform vec3 nails = vec3(0.50, 0.350, 0.310);
uniform float folds = 0.25;                                                    // how much darker the knuckles are
uniform vec3 balance = vec3(1.0);                                              // takes the colour of the water back out, so they stay the hands you came with
uniform mat4 wound;                                                             // from the world to the hand: x to the little finger, y the back of the hand, -z the fingers
uniform vec2 bled = vec2(0.0);                                                 // how far it has run, and how blue it has gone
varying vec3 wp;
float nz(vec3 q) { vec3 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); vec4 k = vec4(0.0, 57.0, 113.0, 170.0) + dot(i, vec3(1.0, 57.0, 113.0)); vec4 a = fract(sin(k) * 43758.5), b = fract(sin(k + 1.0) * 43758.5); vec4 m = mix(a, b, f.x); return mix(mix(m.x, m.y, f.y), mix(m.z, m.w, f.y), f.z); }
uniform vec4 bones[75];                                                         // three rows for each of the 25: from the open hand to this one, measured from the wrist
void share(float k, float w, vec4 p, vec3 n, vec3 t, inout vec3 op, inout vec3 on, inout vec3 ot) {
	if (w <= 0.0) return;
	int i = int(k + 0.5) * 3; vec4 a = bones[i], b = bones[i + 1], c = bones[i + 2];
	op += w * vec3(dot(a, p), dot(b, p), dot(c, p)); on += w * vec3(dot(a.xyz, n), dot(b.xyz, n), dot(c.xyz, n)); ot += w * vec3(dot(a.xyz, t), dot(b.xyz, t), dot(c.xyz, t));
}
void vertex() {
	float turn = dot(cross(NORMAL, TANGENT), BINORMAL) < 0.0 ? -1.0 : 1.0; vec4 p = vec4(VERTEX, 1.0); vec3 op = vec3(0.0), on = vec3(0.0), ot = vec3(0.0);
	share(CUSTOM0.x, CUSTOM1.x, p, NORMAL, TANGENT, op, on, ot); share(CUSTOM0.y, CUSTOM1.y, p, NORMAL, TANGENT, op, on, ot); share(CUSTOM0.z, CUSTOM1.z, p, NORMAL, TANGENT, op, on, ot); share(CUSTOM0.w, CUSTOM1.w, p, NORMAL, TANGENT, op, on, ot);
	VERTEX = op / max(CUSTOM1.x + CUSTOM1.y + CUSTOM1.z + CUSTOM1.w, 0.001); NORMAL = normalize(on); TANGENT = normalize(ot); BINORMAL = cross(NORMAL, TANGENT) * turn;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = texture(tex_a, UV).rgb; vec3 r = texture(tex_r, UV).rgb; vec3 t = texture(tex_t, UV).rgb;
	float l = dot(c, vec3(0.20, 0.55, 0.25)) / 0.150; float red = smoothstep(1.9, 3.2, c.r / max(c.g, 0.004)); l = mix(l, 0.85, red);      // no old cuts either
	vec3 skin = mix(back * (1.0 - folds * t.b), front, t.r); skin = mix(skin, nails, t.g * 0.85);
	c = mix(c, skin * mix(vec3(1.05, 0.90, 0.86), vec3(1.0), smoothstep(0.3, 1.2, l)) * pow(clamp(l, 0.10, 1.7), 0.75), alive);
	c = mix(c, mix(mix(vec3(0.33, 0.27, 0.25), mix(back, front, 0.35), alive), c, 0.12), UV2.y);      // the flat end of the wrist is plain skin
	float wet = 0.0;
	if (raw > 0.0 && UV2.y < 0.5) {
		vec4 w = texture(tex_w, UV);
		float sore = smoothstep(0.98 - raw * 1.7, 1.30 - raw * 1.5, w.a + 0.12);
		sore *= mix(0.16, 1.0, smoothstep(0.02, 0.30, w.a));                  // the back of the hand only flushes
		c = mix(c, c * vec3(1.10, 0.58, 0.54), sore * 0.85);
		wet = smoothstep(1.02 - raw * 0.98, 1.14 - raw * 0.94, w.a);
		c = mix(c, w.rgb, wet * 0.93);
	}
	if (bled.y > 0.0) {
		vec3 q = (wound * vec4(wp, 1.0)).xyz; float n = nz(q * 420.0), m = nz(q * 130.0); vec2 a = q.xz - vec2(0.0040, -0.0600), b = q.xz - vec2(-0.0130, -0.0520); float top = step(-0.012, q.y);
		float blue = max(smoothstep(0.017, 0.002, length(a * vec2(1.0, 0.8)) + 0.006 * (m - 0.5)), 0.7 * smoothstep(0.013, 0.002, length(b) + 0.006 * (m - 0.5))) * bled.y * top; c = mix(c, c * vec3(0.46, 0.30, 0.52), blue * 0.80);
		float x = 0.004 - q.x, on = clamp(x / 0.052, 0.0, 1.0); float line = -0.0605 - 0.34 * x + 0.0022 * sin(x * 210.0) * smoothstep(0.0, 0.01, x); float w = mix(0.0026, 0.0015, on) * (0.75 + 0.5 * n) + 0.0016 * smoothstep(0.004, 0.0, abs(x - 0.052 * bled.x));
		float run = smoothstep(w, w * 0.65, abs(q.z - line)) * step(0.0, x) * smoothstep(0.052 * bled.x + 0.0008, 0.052 * bled.x, x); float spot = smoothstep(0.0032, 0.0024, length(a) + 0.0008 * (n - 0.5)) * step(0.02, bled.x); run = max(run, spot) * top;
		c = mix(c, vec3(0.105, 0.004, 0.003) * (0.8 + 0.4 * n), run * 0.95); wet = max(wet, run);
	}
	ALBEDO = c * balance; NORMAL_MAP = mix(texture(tex_n, UV).rgb, vec3(0.5, 0.5, 1.0), UV2.y); NORMAL_MAP_DEPTH = 0.38;
	AO = mix(r.r, 1.0, UV2.y); AO_LIGHT_AFFECT = 0.35; ROUGHNESS = mix(mix(r.g, 0.34, t.g * 0.6), 0.20, wet); SPECULAR = 0.4;
}
