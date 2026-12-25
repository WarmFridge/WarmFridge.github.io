shader_type spatial;
render_mode cull_disabled;
// A loose sheet of paper, bending in the wind.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform float curl = 0.15;
uniform float wind = 0.0;
uniform float seed = 0.0;
float up_(vec2 p) { float a = p.x * cos(seed * 5.0) + p.y * sin(seed * 5.0); return curl * (a * a * 3.2) + wind * 0.013 * sin(a * 26.0 + TIME * 17.0 + seed * 30.0); }
void vertex() { float e = 0.004; vec2 p = VERTEX.xz; float h = up_(p); vec3 dx = vec3(e, up_(p + vec2(e, 0.0)) - h, 0.0), dz = vec3(0.0, up_(p + vec2(0.0, e)) - h, e); VERTEX.y += h; NORMAL = normalize(cross(dz, dx)); }
void fragment() { vec3 c = texture(tex_a, UV).rgb; if (!FRONT_FACING) { c = textureLod(tex_a, vec2(1.0 - UV.x, UV.y), 4.5).rgb * vec3(1.04, 1.02, 0.96); c *= 0.93 + 0.07 * smoothstep(0.002, 0.012, abs(fract(UV.y * 3.03) - 0.02)); } else { NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 0.6; } ALBEDO = c; ROUGHNESS = 0.92; SPECULAR = 0.2; BACKLIGHT = c * 0.08; }
