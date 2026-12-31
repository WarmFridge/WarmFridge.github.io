shader_type spatial;
render_mode unshaded, shadows_disabled;
// Whatever stands outside. The light is worked out here, so that it can go from a fine afternoon to the wrong green to night.
#include "weather.gdshaderinc"
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : hint_default_white, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform float sway = 0.0;                // how far the wind bends it, per metre up, squared
uniform float cut = 0.0;                 // leaves are holes with something round them
varying vec3 wp; varying vec3 wn; varying vec3 wt; varying float side;
void vertex() {
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float h = max(VERTEX.y, 0.0); v += vec3(-1.0, -0.12, 0.25) * sway * h * h * (0.75 + 0.25 * sin(TIME * 5.1 + v.x) + 0.15 * sin(TIME * 13.0 + v.z * 3.0 + h));
	wp = v; wn = mat3(MODEL_MATRIX) * NORMAL; wt = mat3(MODEL_MATRIX) * TANGENT; side = dot(cross(NORMAL, TANGENT), BINORMAL); VERTEX = (inverse(MODEL_MATRIX) * vec4(v, 1.0)).xyz;
}
uniform float lamps = 0.0;               // somebody has left the lights on in there: seen from close by, in a dark sky
void fragment() {
	vec4 a = texture(tex_a, UV); if (cut > 0.0 && a.a < cut) discard;
	vec3 n = normalize(wn), t = normalize(wt - n * dot(wt, n)), b = cross(n, t) * sign(side); vec2 q = texture(tex_n, UV).xy * 2.0 - 1.0; n = normalize(n + t * q.x + b * q.y); if (!FRONT_FACING && cut > 0.0) n = -n;
	float far = length(wp - CAMERA_POSITION_WORLD); vec3 c = a.rgb * tint * daylight(n, texture(tex_r, UV).r); vec3 d = normalize(wp - CAMERA_POSITION_WORLD);
	if (lamps > 0.0) { c = c * (1.0 + 1.6 * lamps) + a.rgb * vec3(0.10, 0.11, 0.13) * lamps; float pane = smoothstep(0.16, 0.05, max(a.r, max(a.g, a.b))) * smoothstep(0.45, 0.20, texture(tex_r, UV).g); c = mix(c, vec3(1.5, 0.92, 0.42), pane * lamps); }
	ALBEDO = mix(c, sky(vec3(d.x, 0.03, d.z)), 1.0 - exp(-far * (0.004 + 0.012 * gloom)));
}
