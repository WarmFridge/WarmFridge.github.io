shader_type spatial;
render_mode cull_disabled, unshaded;
// A wire: a ribbon that always faces you and never gets thinner than a pixel.
uniform vec3 tone : source_color = vec3(0.10);
uniform float thick = 0.007;
varying float a;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 to = p - CAMERA_POSITION_WORLD; float w = max(thick, length(to) * 0.00065); a = thick / w; VERTEX += normalize(cross(to, NORMAL)) * (UV.x - 0.5) * 2.0 * w;
}
void fragment() { ALBEDO = tone; ALPHA = clamp(a * 1.5, 0.35, 1.0); }
