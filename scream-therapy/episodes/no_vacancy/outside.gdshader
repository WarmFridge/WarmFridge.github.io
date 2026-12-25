shader_type spatial;
render_mode unshaded;
// The car park through the kitchen window, with the sign standing in it. Far enough away that it shifts as you move.
uniform sampler2D sign_tex : filter_linear_mipmap;
uniform sampler2D dirt : source_color, filter_linear_mipmap;
uniform float lit = 1.0;                // the sign
uniform float no = 0.0;                 // the word NO
uniform mat4 to_window;                 // x along the sill, y up from it, z out through the glass
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 eye = (to_window * vec4(CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET, 1.0)).xyz; vec3 q = (to_window * vec4(wp, 1.0)).xyz; vec3 d = normalize(q - eye);
	vec2 a = eye.xy + d.xy / max(d.z, 0.05) * (9.0 - eye.z); vec2 uv = vec2(0.46 + a.x / 11.0, 0.56 - (a.y - 0.6) / 8.25); vec3 s = texture(sign_tex, clamp(uv, 0.002, 0.998)).rgb;
	vec3 c = 1.9 * s.r * mix(vec3(0.10, 0.11, 0.16), vec3(0.55, 0.12, 0.09), 0.25 + 0.55 * lit); c += vec3(1.0, 0.14, 0.09) * s.g * (0.03 + 0.97 * lit) + vec3(1.0, 0.16, 0.10) * s.b * (0.03 + 0.97 * no);
	vec3 g = texture(dirt, UV).rgb; float f = dot(g, vec3(0.33)); c = c * (0.55 + 0.6 * f) + vec3(0.030, 0.008, 0.006) * f * (0.3 + lit); ALBEDO = c;
}
