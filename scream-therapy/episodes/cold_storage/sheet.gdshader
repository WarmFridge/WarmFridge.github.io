shader_type spatial;
render_mode cull_disabled, specular_disabled;
// The mortuary sheet. It lies over your body, moves with your breath and tents over your fingers.
// While it covers your face, light and shapes show through the weave.
uniform sampler2D cloth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 body = vec3(0.0);          // world position the sheet hangs off, level with your eyes
uniform float edge = -0.34;             // how far up it reaches (z, relative to the eyes)
uniform float breath = 0.0;
uniform float flutter = 0.0;
uniform vec3 head = vec3(0.0);          // your real head, relative to body
uniform vec3 tips[10];                  // fingertips, relative to body
uniform float see_through : hint_range(0, 1) = 1.0;
uniform vec4 bars[6];                   // lights above: x, y, z, strength
uniform vec4 blobs[6];                  // people leaning over: xyz, radius
uniform float ambient = 0.05;
uniform vec3 least = vec3(0.0);         // so that no fold of it is quite black while a lamp is on
varying vec3 lp;
varying float lift;

float bump(vec2 p, vec2 c, vec2 r, float h) { vec2 d = (p - c) / r; return h * exp(-dot(d, d)); }
float hash(vec2 v) { return fract(sin(dot(v, vec2(41.3, 289.1))) * 43758.5453); }
float n2(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }

float height(vec2 p) {
	float h = -0.13;                                                                   // tray
	h = max(h, bump(p, vec2(head.x, head.z - 0.02), vec2(0.17, 0.20), 0.245 + head.y) - 0.13);               // face
	h = max(h, bump(p, vec2(0.0, 0.42), vec2(0.29, 0.34), 0.205 + 0.012 * breath) - 0.13);// chest
	h = max(h, bump(p, vec2(0.0, 0.85), vec2(0.27, 0.40), 0.165) - 0.13);
	h = max(h, max(bump(p, vec2(0.10, 1.25), vec2(0.105, 0.52), 0.130), bump(p, vec2(-0.10, 1.25), vec2(0.105, 0.52), 0.130)) - 0.13);
	h = max(h, max(bump(p, vec2(0.10, 1.70), vec2(0.080, 0.120), 0.150), bump(p, vec2(-0.10, 1.70), vec2(0.080, 0.120), 0.150)) - 0.13);
	h = max(h, bump(p, vec2(0.33, 0.62), vec2(0.075, 0.34), 0.085) - 0.13);
	h = max(h, bump(p, vec2(-0.33, 0.62), vec2(0.075, 0.34), 0.085) - 0.13);
	float side = smoothstep(0.36, 0.46, abs(p.x));
	h -= side * 0.16;
	// folds run between the high points
	float w = n2(p * vec2(7.0, 2.6)) * 6.3;
	h += (sin(p.x * 46.0 + w + p.y * 5.0) * 0.0042 + sin(p.x * 23.0 - p.y * 17.0 + w * 1.7) * 0.0052) * (0.45 + side * 1.6);
	h += sin(p.y * 31.0 + p.x * 9.0 + breath * 0.4) * 0.0016 + flutter * 0.010 * sin(p.y * 9.0 - TIME * 9.0 + p.x * 4.0);
	// breathing pulls the cloth over your mouth
	h += bump(p, vec2(head.x, head.z + 0.07), vec2(0.07, 0.06), 0.011 * breath);
	for (int i = 0; i < 10; i++) {
		vec2 d = p - tips[i].xz;
		h = max(h, tips[i].y + 0.012 - dot(d, d) * 5.5 - length(d) * 0.42);
	}
	return h;
}
const float FEET = 1.60;                 // it stops at the ankles
vec3 surf(vec2 p) {
	float z = clamp(p.y, edge, FEET);
	float over = max(edge - p.y, 0.0) * step(-0.30, edge) + max(p.y - FEET, 0.0) * 1.6;
	vec3 q = vec3(p.x, height(vec2(p.x, z)), z);
	// Past either hem the cloth turns over a soft edge and hangs down to the tray.
	float dir = p.y < edge ? -1.0 : 1.0;
	float room_down = max(q.y + 0.128, 0.0);
	float hang = min(over, room_down);
	q.y -= hang * smoothstep(0.0, 0.05, over);
	q.z += dir * (0.020 * smoothstep(0.0, 0.035, over) + 0.10 * hang * hang / (room_down + 0.01) + 0.006 * sin(p.x * 58.0 + sin(p.x * 17.0) * 2.0) * smoothstep(0.02, 0.10, hang));
	return q;
}
void vertex() {
	vec2 p = vec2(VERTEX.x, VERTEX.z);
	vec3 a = surf(p), b = surf(p + vec2(0.008, 0.0)), c = surf(p + vec2(0.0, 0.008));
	NORMAL = normalize(cross(c - a, b - a));
	lp = a; lift = a.y;
	VERTEX = a + body;
	UV = p * vec2(0.8, 0.8) + 0.5;
}
void fragment() {
	vec3 col = texture(cloth, UV).rgb;
	float th = texture(weave, lp.xz * 38.0).r;
	float fold = n2(lp.xz * vec2(16.0, 6.0));
	ALBEDO = col * (0.80 + 0.28 * th) * (0.40 + 0.22 * fold);
	ROUGHNESS = 0.95; EMISSION = ALBEDO * least * 5.0;
	if (see_through > 0.001) {
		// Follow your line of sight through the cloth to the lights and people beyond.
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 ro = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET;   // each eye for itself, so the lights sit beyond the cloth
		vec3 rd = normalize(wp - ro);
		float glow = 0.0, soft = 0.0;
		for (int i = 0; i < 6; i++) {
			float t = (bars[i].y - wp.y) / max(rd.y, 0.05);
			vec3 h = wp + rd * t;
			vec2 q = abs(h.xz - bars[i].xz) - vec2(0.16, 0.55);
			float d = length(max(q, vec2(0.0)));
			glow += bars[i].w * exp(-d * d * 5.5) * step(0.05, rd.y);
			vec3 l = bars[i].xyz - wp; soft += bars[i].w / (1.0 + dot(l, l) * 0.9);
		}
		float shade = 1.0;
		for (int i = 0; i < 6; i++) {
			vec3 oc = blobs[i].xyz - wp; float t = max(dot(oc, rd), 0.0);
			float d = length(oc - rd * t) - blobs[i].w;
			shade *= 1.0 - 0.80 * smoothstep(0.10 + t * 0.10, -0.05 - t * 0.02, d) * step(0.001, blobs[i].w);
		}
		vec3 thr = vec3(1.0, 0.93, 0.78) * (glow * 0.55 + soft * 0.20 + ambient) * shade;
		thr *= (0.66 + 0.55 * th) * (0.60 + 0.65 * fold) * col * 2.3;
		EMISSION += thr * see_through;
		ALBEDO *= 1.0 - 0.7 * see_through;
	}
}
