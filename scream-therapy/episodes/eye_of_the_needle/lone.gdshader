shader_type spatial;
// Something so close to one eye that only that eye is shown it: two eyes cannot meet on it.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int only = -1;                   // 0 the left eye, 1 the right one, -1 both
uniform float metal = 0.45;
uniform vec3 glint : source_color = vec3(1.0, 0.95, 0.85);   // the lamp, drawn along whatever is thin and bright
uniform vec3 lamp = vec3(0.2, 2.0, -0.2);
uniform float shine = 0.35;
uniform bool hollow = false;             // its needle is drawn by bore.gd
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; if (only >= 0 && int(VIEW_INDEX) != only && int(VIEW_INDEX) + only == 1 || hollow && VERTEX.z < 0.0625 && length(VERTEX.xy) < 0.0007) POSITION = vec4(2.0, 2.0, 2.0, 1.0); else POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); }
void fragment() {
	vec3 r = texture(orm, UV).rgb; ALBEDO = texture(skin, UV).rgb; NORMAL_MAP = texture(bumps, UV).xyz; AO = r.r; AO_LIGHT_AFFECT = 0.5; ROUGHNESS = r.g; METALLIC = r.b * metal;
	vec3 to = normalize((VIEW_MATRIX * vec4(lamp, 1.0)).xyz - VERTEX); vec3 h = normalize(to + VIEW);
	EMISSION = glint * shine * r.b * pow(clamp(dot(NORMAL, h), 0.0, 1.0), 40.0);
}
