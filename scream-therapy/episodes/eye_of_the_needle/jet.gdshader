shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Blood under pressure. Every drop of it leaves with a heartbeat and falls the way things fall.
uniform vec3 source = vec3(0.0);
uniform vec3 way = vec3(0.0, 0.6, -1.0);  // metres a second
uniform float clock = 0.0;
uniform float on_from = 1000.0;
uniform float on_to = 1000.0;
uniform float weak = 0.0;                // a thumb on it: less of it, and in every direction
uniform vec4 wall = vec4(0.0, 0.0, 1.0, -100.0);   // where it lands
varying float dark;
void vertex() {
	vec4 r = INSTANCE_CUSTOM; float life = 0.62, t = clock / life + r.x, born = clock - fract(t) * life; vec4 q = fract(r * 7.13 + floor(t) * vec4(0.137, 0.317, 0.513, 0.719));
	float beat = pow(0.5 + 0.5 * sin(born * 12.6), 2.5); float age = clock - born; float on = step(on_from, born) * step(born, on_to) * step(q.w, 0.25 + beat);
	vec3 v = way * (0.50 + 0.62 * beat) * (0.93 + 0.14 * q.x) * (1.0 - 0.45 * weak) + (q.yzx - 0.5) * (0.10 + 1.5 * weak) * length(way) * 0.55; vec3 at = source + v * age + vec3(0.0, -4.9, 0.0) * age * age; vec3 go = normalize(v + vec3(0.0, -9.8, 0.0) * age);
	on *= step(dot(wall.xyz, at) + wall.w, 0.0); float size = (0.00055 + 0.0016 * q.y * q.y * q.y) * (1.0 - 0.3 * weak); vec3 x = normalize(cross(go, vec3(0.3, 0.9, 0.1))), y = cross(go, x);
	VERTEX = at + (x * VERTEX.x + y * VERTEX.y + go * VERTEX.z * (1.0 + 11.0 * exp(-age * 9.0))) * size * on; NORMAL = normalize(x * NORMAL.x + y * NORMAL.y + go * NORMAL.z); dark = q.z;
}
void fragment() { ALBEDO = mix(vec3(0.34, 0.010, 0.008), vec3(0.17, 0.005, 0.005), dark); EMISSION = ALBEDO * 0.22; ROUGHNESS = 0.08; SPECULAR = 0.7; if (!FRONT_FACING) NORMAL = -NORMAL; }
