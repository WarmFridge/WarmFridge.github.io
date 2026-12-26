shader_type spatial;
// One drop: heavy at the bottom, drawn out at the top, light through the middle of it.
uniform int only = -1;
uniform float hang = 1.0;                // 1 it hangs from something, 0 it falls
uniform vec3 stuff : source_color = vec3(0.86, 0.79, 0.50);
varying vec3 at;
void vertex() {
	at = VERTEX; float up = max(VERTEX.y, 0.0); VERTEX.xz *= 1.0 - 0.62 * hang * up * up; VERTEX.y += 0.55 * hang * up * up; NORMAL = normalize(NORMAL + vec3(0.0, 0.5 * hang * up, 0.0));
	if (only >= 0 && int(VIEW_INDEX) != only && int(VIEW_INDEX) + only == 1) POSITION = vec4(2.0, 2.0, 2.0, 1.0); else POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
}
void fragment() {
	// Mostly you see through it, upside down and small: the lamp from above ends up at the bottom, and the edge is dark.
	float edge = 1.0 - max(dot(NORMAL, VIEW), 0.0); vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; vec3 side = (VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz; float y = dot(NORMAL, up), x = dot(NORMAL, side);
	float pool = smoothstep(0.55, -0.75, y + 0.35 * x * x) * (1.0 - smoothstep(0.55, 0.92, edge)); float cloud = 0.5 + 0.5 * sin(at.x * 5.0 + 2.0 * sin(at.y * 4.0 + at.z * 3.0));
	ALBEDO = stuff * (0.10 + 0.10 * cloud) * (1.0 - 0.7 * edge); EMISSION = stuff * (0.028 + 0.46 * pool * (0.75 + 0.25 * cloud)); ROUGHNESS = 0.04; SPECULAR = 0.9;
	vec2 w = vec2(x, y) - vec2(-0.30, 0.42); EMISSION += vec3(1.0, 0.92, 0.76) * smoothstep(0.17, 0.10, length(w * vec2(1.0, 1.5))) * 0.65;            // the lamp over the chair, small, in every drop
}
