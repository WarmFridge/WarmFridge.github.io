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
		float w = texture(sea, vec2(seed, s * 3.1)).b * 0.6 + texture(sea, vec2(seed + 0.4, s * 9.0)).a * 0.4, gone = 0.12 + smoothstep(0.06, 0.40, t) * 0.56, body = smoothstep(gone - 0.03, gone + 0.05, w); if (body < 0.02) discard;
		vec3 n = normalize(NORMAL), v = normalize(-VERTEX); float face = clamp(dot(n, v), 0.0, 1.0), wob = texture(sea, vec2(g * 0.5 + seed, s * 6.0)).g - 0.5; NORMAL = normalize(n + (VIEW_MATRIX * vec4(al, 0.0)).xyz * wob * 1.3);
		float edge = pow(1.0 - face, 1.6), glint = smoothstep(0.55, 0.85, texture(sea, vec2(seed + 0.2, s * 5.0)).b); ALBEDO = mix(vec3(0.10, 0.085, 0.060), vec3(0.52, 0.52, 0.48), edge * 0.8 + glint * 0.3); ROUGHNESS = 0.04; SPECULAR = 0.9; EMISSION = ALBEDO * (bright + 0.10); ALPHA = body * clamp(0.16 + 0.75 * edge + 0.35 * glint, 0.0, 0.95);
	} else { float h = lump(g, s, seed), fine = texture(sea, vec2(g * 9.0 + seed, s * 5.0)).g, grain = texture(sea, vec2(g * 22.0, s * 11.0)).b;
	float hole = h * 0.65 + fine * 0.35 - (0.02 + 0.30 * smoothstep(0.34, 0.74, t)) * mix(1.5, 0.80, much), da = lump(g + 0.03, s, seed) - lump(g - 0.03, s, seed), ds = lump(g, s - 0.03, seed) - lump(g, s + 0.03, seed);
	float thread_ = texture(sea, vec2(g * 3.0 + seed, s * 0.30)).b * 0.6 + texture(sea, vec2(g * 8.0 + seed * 3.0, s * 0.70)).b * 0.4;          // it is drawn out along the way it falls
	vec3 sxv = (VIEW_MATRIX * vec4(sx, 0.0)).xyz, alv = (VIEW_MATRIX * vec4(al, 0.0)).xyz; NORMAL = normalize(NORMAL - cross(alv, NORMAL) * (da * 0.45 + (thread_ - 0.5) * 0.25) - alv * ds * 0.35);
	vec3 v = normalize(-VERTEX); float face = clamp(dot(normalize(NORMAL), v), 0.0, 1.0), rim = pow(1.0 - face, 2.0);
	float foam = clamp(smoothstep(0.46, 0.78, thread_ * 0.75 + fine * 0.25) * (0.20 + 0.9 * t) + rim * (0.35 + 0.8 * t) * (0.5 + 0.5 * grain) + smoothstep(0.38, 0.72, t) * (0.35 + 0.6 * grain), 0.0, 1.0);
	ALBEDO = mix(vec3(0.150, 0.138, 0.108), vec3(0.46, 0.45, 0.40), foam); ROUGHNESS = mix(0.22, 0.85, foam); SPECULAR = 0.35; EMISSION = ALBEDO * (bright + 0.10); ALPHA = smoothstep(0.0, 0.10, hole) * smoothstep(0.0, 0.10 + 0.40 * t, face) * mix(mix(0.66, 0.50, t), 0.92, foam);
	}
}
