shader_type spatial;
render_mode cull_disabled;
// Ground glass, with the corridor behind it. Somebody may be standing there.
uniform float on = 1.0;
uniform float who = 9.0;                                  // where they are, from the middle of the glass, in metres to the right
uniform float near = 0.5;                                 // 1 right against it
varying vec3 at;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void vertex() { at = VERTEX - vec3(-0.376, 1.538, 0.0); }
void fragment() {
	vec2 q = at.xy + (vec2(h(floor(at.xy * 900.0)), h(floor(at.yx * 870.0))) - 0.5) * 0.012; float soft = mix(0.075, 0.022, near); vec2 m = q - vec2(who, 0.0);
	float head = length((m - vec2(0.0, 0.055)) / vec2(0.080, 0.108)) - 1.0, body = max(length((m - vec2(0.0, -0.235)) / vec2(0.215, 0.190)) - 1.0, -1.0), d = min(head * 0.090, body * 0.20), shade = smoothstep(soft, -soft, d) * mix(0.55, 0.90, near);
	float v = 0.80 + 0.20 * smoothstep(0.20, -0.15, at.y); ALBEDO = vec3(0.20, 0.215, 0.205); ROUGHNESS = 0.45; SPECULAR = 0.4;
	EMISSION = vec3(0.60, 0.565, 0.43) * v * on * (1.0 - shade) * (0.92 + 0.16 * h(floor(at.xy * 1300.0)));
}
