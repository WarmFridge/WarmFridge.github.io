shader_type spatial;
// The safety wire. It is fixed to the mast, so it runs past the cage as you go up.
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : repeat_enable, filter_linear_mipmap;
uniform float slide = 0.0; uniform float scale = 12.0; uniform float tint = 1.5; uniform float dusk = 0.0; uniform float storm = 0.0; uniform float flash = 0.0; uniform float pour = 0.0; uniform float end = 305.7; uniform float start = 0.0;
varying float y;
void vertex() { VERTEX.y = max(min(VERTEX.y, max(end - slide, -20.0)), min(start - slide, 20.0)); y = VERTEX.y; }
void fragment() { vec2 u = vec2(UV.x, (-y - slide) * scale); ALBEDO = texture(tex_a, u).rgb * tint; NORMAL_MAP = texture(tex_n, u).rgb; ROUGHNESS = mix(0.4, 0.2, pour); METALLIC = 0.5; }
