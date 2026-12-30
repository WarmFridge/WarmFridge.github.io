shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, shadows_disabled;
// Water that comes in through a hole, a solid tongue of it at first. It leaves with some speed and then only gravity has a hold of it: it bends, gets thinner as it gets faster, and tears into lumps.
uniform sampler2D sea : repeat_enable, filter_linear_mipmap;
uniform float now = 0.0;
uniform float amount = 0.0;
uniform float front = 0.0;
uniform float level = -1.0;
uniform float bright = 0.0;
uniform vec3 aim = vec3(-1.0, 0.0, 0.0);
uniform float hard = 3.0;                // metres a second
uniform vec4 holes[12];                  // or: one thin one out of every hole in the window (z, y, how wide)
uniform float each[12];                  // and how much comes out of it
uniform bool many = false;
varying float t; varying float g; varying float seed; varying vec3 wp; varying vec3 sx; varying vec3 al;
float lump(float a, float s, float k) { return textureLod(sea, vec2(a * 2.0 + k, s * 0.85 + k * 0.7), 0.0).b * 0.6 + textureLod(sea, vec2(a * 5.0 + k, s * 2.3), 0.0).a * 0.4; }
varying float much;
void vertex() {
	much = amount; vec3 from = VERTEX; vec2 wide = UV2; float strong = COLOR.r; if (many) { int i = int(COLOR.b * 15.0 + 0.5); much = each[i]; from = vec3(1.945, holes[i].y - holes[i].z * 0.4, holes[i].x); wide = vec2(max(holes[i].z * 0.62, 0.007), max(holes[i].z * 0.42, 0.005)); strong *= 0.55 + 0.45 * much; }
	t = UV.y; g = UV.x; seed = COLOR.g; float s = now - t, puff = 0.86 + 0.28 * textureLod(sea, vec2(seed, s * 0.35), 0.0).b, v0 = hard * strong * puff * (0.35 + 0.65 * much); vec3 v = aim * v0 - vec3(0.0, 9.81 * t, 0.0); float sp = length(v), thin = sqrt(max(v0, 0.1) / max(sp, 0.1));
	al = v / max(sp, 0.01); sx = normalize(cross(aim, vec3(0.0, 1.0, 0.0))); vec3 uy = normalize(cross(sx, al)); float a = g * 6.2831853, c = cos(a), d = sin(a); c = sign(c) * pow(abs(c), 0.55); d = sign(d) * pow(abs(d), 0.75);
	float rough = (textureLod(sea, vec2(g * 2.0 + seed, s * 0.55 + seed * 0.7), 1.0).b - 0.5) * (0.35 + 1.2 * t); vec2 size = wide * vec2(mix(1.0, thin, 0.35) * (1.0 + 0.55 * t), thin) * (0.45 + 0.55 * much) * (1.0 + rough * 1.6);
	vec3 wag = sx * (textureLod(sea, vec2(0.7 + seed, s * 0.9), 0.0).b - 0.5) * 0.55 * t; VERTEX = from + aim * v0 * t - vec3(0.0, 4.905 * t * t, 0.0) + sx * c * size.x + uy * d * size.y + wag; wp = VERTEX; NORMAL = normalize(sx * c / max(wide.x, 0.01) + uy * d / max(wide.y, 0.01));
}
void fragment() {
	float s = now - t; if (t > front || much < 0.01 || wp.y < level - 0.03) discard;
	if (many) {
		// a thin one: a glass rod first, then it ties itself off into drops
		float w = texture(sea, vec2(seed, s * 3.1)).b * 0.6 + texture(sea, vec2(seed + 0.4, s * 9.0)).a * 0.4, gone = smoothstep(0.14, 0.52, t) * 0.62, body = smoothstep(gone - 0.03, gone + 0.05, w); if (body < 0.02) discard;
		vec3 n = normalize(NORMAL), v = normalize(-VERTEX); float face = clamp(dot(n, v), 0.0, 1.0), wob = texture(sea, vec2(g * 0.5 + seed, s * 6.0)).g - 0.5; NORMAL = normalize(n + (VIEW_MATRIX * vec4(al, 0.0)).xyz * wob * 1.3);
		ALBEDO = mix(vec3(0.13, 0.105, 0.070), vec3(0.34, 0.32, 0.27), pow(1.0 - face, 2.0)); ROUGHNESS = 0.05; SPECULAR = 0.8; EMISSION = ALBEDO * (bright + 0.20); ALPHA = body * mix(0.92, 0.55, face);
	} else { float h = lump(g, s, seed), fine = texture(sea, vec2(g * 9.0 + seed, s * 5.0)).g, grain = texture(sea, vec2(g * 22.0, s * 11.0)).b;
	float hole = h * 0.65 + fine * 0.35 - (0.02 + 0.36 * smoothstep(0.30, 0.72, t)) * mix(1.5, 0.80, much), da = lump(g + 0.02, s, seed) - lump(g - 0.02, s, seed), ds = lump(g, s - 0.02, seed) - lump(g, s + 0.02, seed);
	vec3 sxv = (VIEW_MATRIX * vec4(sx, 0.0)).xyz, alv = (VIEW_MATRIX * vec4(al, 0.0)).xyz; NORMAL = normalize(NORMAL - cross(alv, NORMAL) * (da * 2.6 + (fine - 0.5) * 0.4) - alv * (ds * 2.0 + (grain - 0.5) * 0.3));
	float foam = clamp((0.45 + 1.5 * t) * smoothstep(0.30, 0.60, h * 0.45 + fine * 0.55) * (0.55 + 0.7 * smoothstep(0.35, 0.65, grain)) + 0.25 * exp(-t * 30.0), 0.0, 1.0);
	vec3 v = normalize(-VERTEX); float face = clamp(dot(normalize(NORMAL), v), 0.0, 1.0); ALBEDO = mix(vec3(0.165, 0.125, 0.076) * (0.6 + 0.9 * h), vec3(0.42, 0.385, 0.31), foam * 0.85); ROUGHNESS = mix(0.16, 0.9, foam); SPECULAR = 0.45; EMISSION = ALBEDO * (bright + 0.16 + 0.12 * h); ALPHA = smoothstep(0.0, 0.16, hole) * smoothstep(0.0, 0.12 + 0.45 * t, face) * mix(0.96, 0.80, t);
	}
}
