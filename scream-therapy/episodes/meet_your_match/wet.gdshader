shader_type spatial;
// The road in the rain. What lights up over there stands in it upside down, pulled out long and broken up by the drops. Worked out, not drawn twice.
render_mode unshaded, shadows_disabled;
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 rects[4];                    // windows in the front of the house: left, right, foot, top, measured from the street node
uniform vec4 lit = vec4(0.0);             // how bright each of them is
uniform vec3 post = vec3(3.35, 3.60, -6.15);
uniform vec3 home = vec3(0.0);            // where the street node stands
uniform float front = -7.3;
varying vec3 at;
float h(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - home; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - home, v = normalize(at - eye); float puddle = smoothstep(0.42, 0.62, n2(at.xz * vec2(0.55, 1.3) + 4.0));
	vec2 w = vec2(n2(at.xz * vec2(19.0, 11.0)) - 0.5, n2(at.xz * vec2(17.0, 13.0) + 9.0) - 0.5) * mix(0.16, 0.05, puddle) + vec2(n2(at.xz * 90.0) - 0.5, n2(at.xz * 90.0 + 5.0) - 0.5) * mix(0.10, 0.012, puddle);
	vec2 c = floor(at.xz * 7.0), f = fract(at.xz * 7.0) - 0.5; float ph = fract(TIME * 1.7 + h(c)); float r = length(f + 0.35 * (vec2(h(c + 3.0), h(c + 8.0)) - 0.5)); w += normalize(f + 1e-4) * 0.10 * sin((r - ph * 0.42) * 60.0) * smoothstep(0.05, 0.0, abs(r - ph * 0.42)) * (1.0 - ph);
	vec3 d = reflect(v, normalize(vec3(w.x, 1.0, w.y * 1.6))); vec3 c0 = vec3(0.0);
	if (d.z < -0.01) {
		vec3 q = at + d * ((front - at.z) / d.z); float s = 0.05 + 0.05 * (at.z - front), t = 0.35 + 0.42 * (at.z - front);
		for (int i = 0; i < 4; i++) { vec4 b = rects[i]; float a = smoothstep(b.x - s, b.x + s, q.x) * smoothstep(b.y + s, b.y - s, q.x) * smoothstep(b.z - t, b.z + t, q.y) * smoothstep(b.w + t, b.w - t, q.y); c0 += vec3(1.0, 0.62, 0.30) * a * lit[i]; }
	}
	vec3 e = post - at; vec2 eh = normalize(e.xz), dh = normalize(d.xz); float az = eh.x * dh.y - eh.y * dh.x, el = d.y - e.y / length(e); c0 += vec3(1.0, 0.76, 0.46) * step(0.0, dot(eh, dh)) * (exp(-az * az * 900.0) * exp(-el * el * 7.0) * 1.3 + exp(-az * az * 40.0) * exp(-el * el * 6.0) * 0.10);
	float fres = 0.05 + 0.95 * pow(1.0 - clamp(d.y, 0.0, 1.0), 4.0); vec3 l = post - at; float dif = max(l.y, 0.0) / pow(dot(l, l), 1.05);
	ALBEDO = texture(tex_a, UV).rgb * (vec3(1.0, 0.76, 0.46) * dif * 9.0 + 0.05) + c0 * mix(0.35, 0.75, puddle) * clamp(fres * 2.4, 0.0, 1.0);
}
