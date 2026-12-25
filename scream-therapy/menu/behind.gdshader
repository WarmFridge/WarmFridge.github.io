shader_type spatial;
render_mode unshaded;
// The thin light behind a closed shutter. Now and then something passes through it.
uniform float room_up = 1.0;                 // 0 before the room comes to life
uniform vec3 tint : source_color = vec3(0.3);
uniform float seed = 0.0;
uniform float awake = 0.0;
void fragment() {
	float t = TIME * 0.23 + seed * 13.7; float k = fract(t) * 5.0 - 2.0; float body = smoothstep(0.34, 0.12, abs(UV.x - k * (step(0.5, fract(seed * 7.3)) * 2.0 - 1.0) - 0.5) + 0.10 * sin(UV.y * 9.0 + seed * 20.0));
	ALBEDO = (tint * (0.55 + 0.45 * UV.y) * (1.0 - 0.92 * body) * (0.45 + 0.75 * awake)) * room_up;
}
