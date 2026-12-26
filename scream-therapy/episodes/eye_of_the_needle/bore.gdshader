shader_type spatial;
render_mode cull_disabled;
// A hollow needle that has been used before. UV2.x says which part this is: 0 the outside, 1 the slanting cut, 2 the inside, 3 what stands in it.
uniform int only = -1;                   // 0 the left eye, 1 the right one, -1 both
uniform float fill = 0.0;                // how far it has come up inside
uniform float bulge = 0.0;               // and how much it stands over the edge
uniform vec3 stuff : source_color = vec3(0.86, 0.79, 0.50);
varying vec3 at;
varying float part;
varying float deep;                      // how far down the hole, in metres
float h(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	part = UV2.x; deep = UV2.y;
	if (part > 2.5) { float r = length(VERTEX.xy) / 0.00074; VERTEX.z = mix(0.013, VERTEX.z + 0.0006, fill) - bulge * 0.0007 * (1.0 - r * r); NORMAL = normalize(mix(vec3(VERTEX.xy * 500.0, -1.0), vec3(VERTEX.xy * 1100.0 + vec2(0.0, 0.9), -1.0), fill)); }
	at = VERTEX;
	if (only >= 0 && int(VIEW_INDEX) != only && int(VIEW_INDEX) + only == 1) POSITION = vec4(2.0, 2.0, 2.0, 1.0); else POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}
void fragment() {
	float turn = atan(at.y, at.x); vec3 steel = vec3(0.50, 0.49, 0.47); if (!FRONT_FACING) NORMAL = -NORMAL;
	if (part < 0.5) {                    // drawn wire, with what is left of this morning on it
		float scratch = n(vec2(turn * 30.0, at.z * 90.0)); float crust = smoothstep(0.52, 0.78, n(vec2(turn * 2.2 + 3.0, at.z * 380.0)) + 0.55 * exp(-at.z * 170.0) - 0.25 * smoothstep(0.02, 0.05, at.z));
		ALBEDO = mix(steel * (0.72 + 0.4 * scratch), vec3(0.13, 0.022, 0.012), crust); METALLIC = mix(0.55, 0.0, crust); ROUGHNESS = mix(0.24 + 0.15 * scratch, 0.55, crust); SPECULAR = 0.7;
	} else if (part < 1.5) {             // ground flat, and bright
		float lines = n(vec2(at.x * 9000.0, at.z * 700.0)); float crust = smoothstep(0.60, 0.80, n(vec2(turn * 3.0, at.z * 600.0)) + 0.30 * smoothstep(0.003, 0.008, at.z));
		ALBEDO = mix(vec3(0.74, 0.73, 0.70) * (0.8 + 0.3 * lines), vec3(0.16, 0.026, 0.014), crust); METALLIC = 0.5 * (1.0 - crust); ROUGHNESS = 0.18; SPECULAR = 0.9; EMISSION = vec3(0.055, 0.052, 0.046) * (1.0 - crust) * (0.5 + 0.8 * lines);
	} else if (part < 2.5) {             // you can see down it
		float d = exp(-deep / 0.0028); float rust = n(vec2(turn * 2.0, deep * 700.0));
		ALBEDO = mix(steel * 0.8, vec3(0.20, 0.045, 0.018), 0.35 + 0.6 * rust) * d; METALLIC = 0.2; ROUGHNESS = 0.35; SPECULAR = 0.6 * d; AO = d; AO_LIGHT_AFFECT = 1.0;
	} else {                             // wet, cloudy, with a thread of somebody in it
		float r = length(at.xy) / 0.00074; float thread_ = smoothstep(0.12, 0.0, abs(n(at.xy * 2600.0 + TIME * 0.15) - 0.5)) * 0.6; float up = mix(0.25, 1.0, fill); vec3 c = mix(stuff, vec3(0.42, 0.05, 0.025), thread_);
		ALBEDO = c * 0.22 * up; EMISSION = c * (0.05 + 0.16 * smoothstep(0.4, -0.9, at.y / 0.00074)) * up; ROUGHNESS = 0.04; SPECULAR = 0.9; vec2 w = at.xy / 0.00074 - vec2(-0.25, 0.35); EMISSION += vec3(1.0, 0.92, 0.76) * smoothstep(0.24, 0.14, length(w)) * 0.55 * fill;
	}
}
