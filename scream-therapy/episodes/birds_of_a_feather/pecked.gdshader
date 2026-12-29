shader_type spatial;
render_mode cull_back;
// Planks with real holes in them. The wood gives way along the grain, one fibre at a time, and what is outside is what you see.
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec4 holes[3];                   // where (on the plank), how big, and which shape
uniform vec3 open = vec3(0.0);
uniform float slope = 0.0;               // a roof: the sine of its pitch
uniform float ridge = 0.0;
uniform vec3 least = vec3(0.0);          // what the room throws back at the side that no lamp reaches
varying vec3 at;
float h(float a, float s) { return fract(sin(a * 91.345 + s * 17.17) * 47453.5453); }
void vertex() { at = VERTEX; }
void fragment() {
	vec3 c = texture(tex_a, UV).rgb * tint; vec3 o = texture(tex_r, UV).rgb; float raw = 0.0, cut = 0.0, tone = 0.0, dark = 0.0;
	vec2 q = at.xy; float grain_x = 0.0; if (slope > 0.0) { q = vec2(at.y / slope, at.x); grain_x = 1.0; }
	for (int i = 0; i < 3; i++) {
		if (open[i] < 0.02 || (slope > 0.0 && (holes[i].w > 0.0) != (at.z < ridge))) { continue; }
		vec2 d = q - holes[i].xy; float s = abs(holes[i].w) + 1.0; float W = holes[i].z * 0.33 * open[i], H = holes[i].z * 0.52 * open[i]; if (abs(d.x) > 0.20 || abs(d.y) > 0.30) { continue; }
		float clump = floor(d.x / 0.0105 + 40.0), fibre = floor(d.x / 0.0034 + 100.0), in_f = abs(fract(d.x / 0.0034 + 100.0) - 0.5) * 2.0; float side = d.y > 0.0 ? 0.0 : 7.0;
		float wide = W * (0.92 + 0.16 * h(floor(d.y / 0.021 + 30.0), s + 3.0)); float x = clamp(abs(d.x) / wide, 0.0, 1.0); float bow = sqrt(1.0 - x * x);
		float spike = pow(abs(h(clump, s + side)), 2.0) * 0.55 + pow(h(fibre, s + side + 1.0), 3.0) * 0.45; float reach = H * bow * (0.62 + 0.62 * spike) - in_f * 0.006 * bow; float y = abs(d.y);
		if (abs(d.x) < wide && y < reach) { cut = 1.0; }
		float peel = reach + (0.006 + 0.050 * pow(h(fibre, s + side + 2.0), 2.5) + 0.018 * h(clump, s + side + 4.0)) * open[i]; float r1 = step(abs(d.x), wide + 0.0035 + 0.004 * h(floor(d.y / 0.013), s)) * smoothstep(peel + 0.001, peel - 0.002, y);
		raw = max(raw, r1); tone = max(tone, r1 * (0.45 + 0.55 * h(fibre, s + 5.0)) * (1.0 - 0.5 * in_f * in_f)); dark = max(dark, r1 * smoothstep(0.004, 0.0, min(abs(y - reach), abs(abs(d.x) - wide) + step(H, y))) * 0.65);
		for (int k = 0; k < 2; k++) { float lx = (h(float(k), s + 8.0) - 0.5) * W * 1.5; float len = H * (1.0 + 1.0 * h(float(k), s + 9.0)); float up = (k == 0 ? 1.0 : -1.0) * d.y; dark = max(dark, step(0.0, up) * smoothstep(0.0013, 0.0004, abs(d.x - lx + 0.002 * sin(d.y * 60.0))) * smoothstep(len, len * 0.6, up) * open[i]); }
		vec2 cell = floor(d / 0.017), f = fract(d / 0.017) - 0.5; float n = cell.x * 13.0 + cell.y * 57.0; vec2 o2 = vec2(h(n, s + 10.0), h(n, s + 11.0)) * 0.5 - 0.25; float near_it = smoothstep(2.3, 0.9, length(d / vec2(W + 0.03, H + 0.03))); float pit = step(1.0 - 0.55 * near_it, h(n, s + 12.0)); float e = length((f - o2) * vec2(1.5, 0.95)) / (0.16 + 0.12 * h(n, s + 13.0)); raw = max(raw, pit * smoothstep(1.25, 1.0, e) * 0.8); tone = max(tone, pit * smoothstep(1.25, 1.0, e) * 0.6); dark = max(dark, pit * smoothstep(0.75, 0.35, e) * 0.8);
	}
	if (cut > 0.5) { discard; }
	vec3 wood = mix(vec3(0.17, 0.115, 0.070), vec3(0.50, 0.385, 0.250), tone); ALBEDO = mix(c, wood, raw * 0.9) * (1.0 - 0.88 * dark); ROUGHNESS = mix(o.g, 0.95, raw); METALLIC = o.b * (1.0 - raw); SPECULAR = mix(0.5, 0.12, raw); AO = o.r; AO_LIGHT_AFFECT = 0.35; EMISSION = ALBEDO * least; NORMAL_MAP = texture(tex_n, UV).rgb;
}
