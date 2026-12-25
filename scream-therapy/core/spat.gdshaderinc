// Drops that have landed on something, and the way they ran afterwards. One tile of it is baked by tools/build_blood.py; 0.24 m a side.
// uv in metres, y down. how 0..1: how many of them have landed yet. flow 0..1: how far they have run. Comes back as how thick it lies there.
uniform sampler2D spat_map : filter_linear_mipmap, repeat_enable;
float spat(vec2 uv, float how, float flow) {
	vec4 t = texture(spat_map, uv / 0.24); float on = smoothstep(how + 0.012, how - 0.012, t.g);
	return max(t.r, t.b * smoothstep(flow + 0.02, flow - 0.02, t.a)) * on;
}
// What something looks like with that much blood on it: bright where it is thin, nearly black where it stands.
vec3 in_blood(vec3 c, float t) { return mix(c, mix(c * vec3(0.55, 0.050, 0.038) + vec3(0.040, 0.0012, 0.0008), vec3(0.125, 0.0045, 0.0032), smoothstep(0.22, 0.80, t)), smoothstep(0.05, 0.30, t)); }
