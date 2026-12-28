shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
// The white cloud of fine water that stands over the place where a lot of it lands.
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;
uniform vec4 at[2];                      // where it lands, and how much
uniform vec3 tone = vec3(0.10, 0.095, 0.08);
varying float a; varying float seed;
void vertex() {
	float s = INSTANCE_CUSTOM.w; int k = int(INSTANCE_CUSTOM.x * 1.99); float c = now * (1.1 + 0.5 * s) + s * 37.0, n = floor(c), f = c - n; vec3 r = fract(sin(vec3(n * 12.99 + s * 78.23, n * 39.35 + s * 11.14, n * 73.16 + s * 52.24)) * 43758.5453); float g = r.x * 6.2832;
	vec3 p = at[k].xyz + vec3(cos(g) * (0.12 + 0.55 * f), 0.05 + (0.75 * f - 0.65 * f * f) * (0.4 + 0.8 * r.y), sin(g) * (0.12 + 0.55 * f)); vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz, z = normalize(cam - p), x = normalize(cross(vec3(0.0, 1.0, 0.0), z)), y = cross(z, x);
	float big = (0.16 + 0.42 * f) * (0.7 + 0.6 * r.z), t = r.z * 6.28; vec2 q = vec2(VERTEX.x * cos(t) - VERTEX.y * sin(t), VERTEX.x * sin(t) + VERTEX.y * cos(t)); VERTEX = p + (x * q.x + y * q.y) * big; a = at[k].w * smoothstep(0.0, 0.12, f) * pow(1.0 - f, 1.4); seed = r.y + r.x;
}
void fragment() { vec2 q = UV - 0.5; float r = length(q) * 2.0, h = texture(sea, UV * 0.45 + seed).b * 0.6 + texture(sea, UV * 1.3 + seed * 1.7).a * 0.4; ALBEDO = tone * (0.7 + 0.6 * h); ALPHA = a * smoothstep(1.0, 0.15, r) * smoothstep(0.32, 0.62, h + 0.18 * (1.0 - r)) * 0.70; }
