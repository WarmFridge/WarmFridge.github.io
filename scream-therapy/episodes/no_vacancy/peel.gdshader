shader_type spatial;
render_mode cull_disabled;
// One width of old wallpaper. Things move about behind it, and it comes away from the top wherever you pull it.
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 uv_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float high = 1.1;               // metres. The strip hangs from y = 0 down to y = -high, and faces +z
uniform float off = 0.06;               // how much has come away, in metres
uniform vec3 end = vec3(0.0, -0.06, 0.05);        // where its loose end is
uniform vec4 lumps[6];                  // x, y, size, height
uniform float tremble = 0.0;
uniform vec4 bugs[18];                  // the small ones: x, y, and which way each is going, longer when it runs
varying float behind;
varying float bump;
float bumps(vec2 q) { float h = 0.0; for (int i = 0; i < 18; i++) { vec2 d = q - bugs[i].xy; if (dot(d, d) < 0.0036) { float a = dot(d, bugs[i].zw), b = dot(d, vec2(-bugs[i].w, bugs[i].z)); h = max(h, exp(-a * a * 2100.0 - b * b * 5200.0)); } } return h; }
vec3 at(vec2 q) {
	float s = -q.y; vec3 p = vec3(q.x, q.y, 0.0);
	if (s >= off) {
		for (int i = 0; i < 6; i++) { vec2 d = (q - lumps[i].xy) / max(lumps[i].z, 0.001); p.z += lumps[i].w * exp(-dot(d, d)); }
		p.z += 0.0085 * tremble * bumps(q);
		p.z += 0.0014 * tremble * sin(q.x * 60.0 + TIME * 31.0) * sin(q.y * 47.0 - TIME * 27.0);
	} else {
		float k = (off - s) / off; vec3 a = vec3(q.x, -off, 0.0), c = vec3(q.x, 0.0, 0.0) + end - vec3(0.0, 0.0, 0.0); float bow = length(end - vec3(0.0, -off, 0.0));
		vec3 b = a + vec3(0.0, 0.42 * min(off, bow + 0.10) + 0.02, 0.018); vec3 m = mix(mix(a, b, k), mix(b, c, k), k);
		m.z += 0.030 * k * sin(q.x * 9.0 + 1.0) + 0.05 * k * k * (q.x * 1.4) * step(0.0, 1.0); p = m;
	}
	return p;
}
void vertex() {
	vec2 q = VERTEX.xy; float e = 0.006; vec3 p = at(q); vec3 dx = at(q + vec2(e, 0)) - at(q - vec2(e, 0)); vec3 dy = at(q + vec2(0, e)) - at(q - vec2(0, e));
	vec3 n = normalize(cross(dx, dy)); NORMAL = n; TANGENT = normalize(dx); BINORMAL = cross(n, TANGENT); behind = smoothstep(0.0, 0.02, off + q.y); bump = q.y < -off ? tremble * bumps(q) : 0.0; VERTEX = p + vec3(0, 0, 0.0015); UV = uv_rect.xy + uv_rect.zw * vec2(VERTEX.x * 0.0 + (q.x / 0.6 + 0.5), -q.y / high);
}
void fragment() {
	vec3 a = texture(tex_a, UV).rgb; vec4 r = texture(tex_r, UV); 
	if (!FRONT_FACING) { a = mix(vec3(0.36, 0.28, 0.17), vec3(0.14, 0.085, 0.040), smoothstep(0.35, 0.75, texture(tex_r, UV * 0.7 + 0.3).g)) * (0.7 + 0.5 * a.r); ROUGHNESS = 0.95; }
	else { NORMAL_MAP = texture(tex_n, UV).rgb; ROUGHNESS = r.g; }
	SPECULAR = 0.22; if (FRONT_FACING) a *= 1.0 - 0.42 * smoothstep(0.02, 0.30, bump) * smoothstep(0.75, 0.35, bump) + 0.10 * smoothstep(0.6, 1.0, bump);        // the paper is tight over them, and dark round their edges
	ALBEDO = a; BACKLIGHT = vec3(0.12, 0.09, 0.05);
}
