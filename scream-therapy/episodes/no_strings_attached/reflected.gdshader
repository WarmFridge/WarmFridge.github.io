shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
// Somebody in a mirror. He really stands behind it, as far as you are in front of it, so both your eyes agree about him. You only see what the glass shows, and all of it is as deep as the glass.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap;
uniform mat4 glass = mat4(1.0);                   // from the scene into the mirror: z looks out of it
uniform float wide = 0.066;
uniform vec3 lamp = vec3(0.0);
uniform float eyes = 0.0;                         // 1: these are the glass ones
uniform vec3 iris : source_color = vec3(0.13, 0.24, 0.38);
varying vec3 at;
varying vec3 n;
varying vec3 q;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = mat3(MODEL_MATRIX) * NORMAL; q = NORMAL; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, e = (glass * vec4(eye, 1.0)).xyz, g = (glass * vec4(at, 1.0)).xyz; float t = e.z / max(e.z - g.z, 1e-5); vec3 h = e + (g - e) * t; if (g.z > 0.0 || e.z < 0.0 || length(vec2(h.x, h.y * 0.93)) > wide) discard;
	vec4 c = PROJECTION_MATRIX * VIEW_MATRIX * vec4(eye + (at - eye) * t, 1.0); float d = c.z / c.w * 0.5 + 0.5; DEPTH = d + 0.00004 + (FRAGCOORD.z - d) * 0.01;
	vec3 N = normalize(n), V = normalize(eye - at); if (dot(N, V) < 0.0) N = -N; vec3 L = normalize(lamp - at + vec3(0.0, 0.3, 0.0)), H = normalize(L + V); vec3 r = texture(tex_r, UV).rgb, a = texture(tex_a, UV).rgb;
	if (eyes > 0.5) { float o = length(q.xy), f = q.z; a = mix(iris * 1.2, vec3(0.70, 0.66, 0.60), smoothstep(0.54, 0.58, o)); a *= mix(0.02, 1.0, smoothstep(0.24, 0.28, o)); if (f < 0.0) a = vec3(0.5); r = vec3(1.0, 0.08, 1.0); }
	float soft = clamp(dot(N, L) * 0.6 + 0.4, 0.0, 1.0); vec3 light = vec3(1.0, 0.74, 0.44) * soft * soft * 1.25 + vec3(0.10, 0.085, 0.08); ALBEDO = a * light * r.r * 0.92 + vec3(1.0, 0.80, 0.55) * pow(max(dot(N, H), 0.0), mix(12.0, 160.0, 1.0 - r.g)) * (0.04 + 0.7 * r.b);
}
