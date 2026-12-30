shader_type spatial;
// Everything in the house: a baked surface, the shade in the corners, and how high the water has been.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_r : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shade : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float depth = 1.0;
uniform float through = 0.0;             // a lampshade with the lamp on, or the bulb itself
uniform vec3 warm = vec3(1.0, 0.70, 0.38);
uniform vec3 lift = vec3(0.0);           // light from round the corner, for a room that is only seen from another one
uniform float wet = -9.0;                // everything below this has been under water
uniform float seep = 0.0;                // how far water has run down it, for the walls of the basement: 0 to 3
uniform vec4 sway = vec4(0.0);           // a curtain: how far the wind lifts its hem into the room, how much it flaps, how fast, and since when
varying vec3 where; varying vec3 facing;
void vertex() {
	if (sway.x + sway.y > 0.0) {
		float h = clamp(-VERTEX.y / 1.81, 0.0, 1.0), f = sway.w * sway.z, w = sin(f - h * 4.2 + VERTEX.x * 7.0) * 0.6 + sin(f * 1.63 - h * 6.9 - VERTEX.x * 11.0 + 1.3) * 0.4;
		VERTEX.z += h * h * (sway.x * (1.0 + 0.35 * w) + sway.y * w); VERTEX.x += h * h * sway.y * 0.55 * sin(f * 0.81 - h * 3.0 + 2.0); VERTEX.y += h * h * h * sway.x * sway.x * 0.9; NORMAL.y += h * (sway.x * 1.2 + sway.y * cos(f - h * 4.2 + VERTEX.x * 7.0) * 2.0);
	}
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; facing = mat3(MODEL_MATRIX) * NORMAL; }
// Water finds a joint, comes down in a thread that wanders, stops at a ledge, and goes on. x: wet, y: water on it now, z: which way the edge of the thread leans
vec3 thread(float s, float y, float wide, float seed) {
	float id = floor(s / wide), a = fract(sin((id + seed) * 12.9898) * 43758.5453), b = fract(a * 57.31), f = s - (id + 0.5) * wide - (a - 0.5) * wide * 0.5, way = 0.030 * sin(y * 7.0 + b * 6.3) + 0.012 * sin(y * 19.0 + a * 9.0) + 0.004 * sin(y * 53.0 + b * 20.0);
	float thin = mix(0.004, 0.013, b) * (1.0 + 0.45 * sin(y * 27.0 + a * 20.0)), run = seep * (0.55 + b) - a * 0.9, head = 2.25 - run + 0.05 * sin(run * 9.0), on = step(0.36, a) * smoothstep(head - 0.004, head + 0.012, y), d = f - way;
	return vec3(on * smoothstep(thin * 3.4, thin * 1.2, abs(d)), on * smoothstep(thin, thin * 0.55, abs(d)), clamp(d / thin, -1.0, 1.0));
}
void fragment() {
	vec3 r = texture(tex_r, UV).rgb, c = texture(tex_a, UV).rgb * tint; float s = texture(shade, UV2).r;
	float w = smoothstep(wet + 0.035, wet - 0.02, where.y + 0.012 * sin(where.x * 7.0 + where.z * 5.0));
	vec2 lean = vec2(0.0);
	if (seep > 0.0 && abs(facing.y) < 0.5) {
		float along = abs(facing.x) > 0.5 ? where.z + 11.0 : where.x; vec3 t = thread(along, where.y, 0.31, 3.0), u = thread(along + 0.13, where.y, 0.53, 41.0); w = max(w, max(t.x, u.x) * 0.85); float wet_ = max(t.y, u.y); lean = vec2(t.y > u.y ? t.z : u.z, 0.5 * sin(where.y * 70.0 + TIME * 16.0) * sin(where.y * 23.0 + TIME * 7.0)) * 0.30 * wet_; w = max(w, wet_);
	}
	c *= mix(vec3(1.0), vec3(0.50, 0.46, 0.40), w);
	ALBEDO = c; NORMAL_MAP = texture(tex_n, UV).xyz + vec3(lean, 0.0); NORMAL_MAP_DEPTH = depth * mix(1.0, 0.6, w); AO = r.r * s; AO_LIGHT_AFFECT = 0.45; ROUGHNESS = mix(r.g, 0.16, w * 0.85); METALLIC = r.b;
	EMISSION = c * warm * through + c * s * lift;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
