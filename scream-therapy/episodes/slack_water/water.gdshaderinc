// Shared by everything in Slack Water: the sky, the colour of the sea at any depth, and the shape of the sea bed.
const vec3 SUN = vec3(0.2196, 0.4990, -0.8385);
const vec3 SUN_IN = vec3(0.1647, 0.7600, -0.6288);           // the same sun, bent by the surface
const float SHELF = 20.0;

vec3 sky_color(vec3 d, float disc) {
	float y = max(d.y, 0.0);
	vec3 c = mix(vec3(0.46, 0.63, 0.74), vec3(0.050, 0.180, 0.420), pow(smoothstep(0.0, 0.85, y), 0.55));
	float s = max(dot(d, SUN), 0.0);
	c += vec3(1.0, 0.86, 0.62) * (pow(s, 10.0) * 0.16 + pow(s, 90.0) * 0.30);
	return c + vec3(1.0, 0.93, 0.78) * smoothstep(0.99972, 0.99990, s) * 30.0 * disc;
}
const vec3 FOOT = vec3(0.016, 0.050, 0.068);      // the colour of the sea where the big wave starts to lift it
// k: how rough it is. The same sum is in slack_water.gd, so that the boat rides it.
float swell(vec2 p, float t, float k) {
	return 0.045 * sin(p.x * 0.32 + p.y * 0.21 + t * 0.9) + 0.035 * sin(p.y * 0.46 - p.x * 0.17 + t * 1.17) + 0.012 * sin(p.x * 1.1 - p.y * 0.7 + t * 1.9)
		+ k * (0.105 * sin(p.y * 0.23 - p.x * 0.05 + t * 0.80) + 0.060 * sin(p.x * 0.19 + p.y * 0.30 + t * 1.02) + 0.034 * sin(p.x * 0.55 - p.y * 0.47 + t * 1.55));
}
vec2 slope(vec2 p, float t, float k) {
	float a = k * 0.105 * cos(p.y * 0.23 - p.x * 0.05 + t * 0.80), b = k * 0.060 * cos(p.x * 0.19 + p.y * 0.30 + t * 1.02), c = k * 0.034 * cos(p.x * 0.55 - p.y * 0.47 + t * 1.55);
	return vec2(-0.05 * a + 0.19 * b + 0.55 * c, 0.23 * a + 0.30 * b - 0.47 * c);
}
// Where the shelf stops, in sea bed coordinates. Must match trench() in tools/build_water_models.py.
float lip(float x) { float a = x / 27.0, b = (abs(x) - 46.0) / 16.0; return 3.5 + 15.5 * exp(-a * a) - 4.0 * exp(-b * b); }

// Light left at a depth, and the glow of the water itself looking along d.
float dusk(float depth) { return mix(0.015, 1.0, smoothstep(222.0, 120.0, depth)); }      // the last of it goes all at once
vec3 daylight(float depth) { return vec3(0.34, 0.92, 1.0) * exp(-max(depth, 0.0) * vec3(0.075, 0.0185, 0.0118)) * dusk(depth); }
vec3 water(vec3 d, float depth) {
	float up = d.y * 0.5 + 0.5; vec3 c = mix(vec3(0.0022, 0.0210, 0.0500), vec3(0.045, 0.350, 0.470), pow(up, 1.8));
	c += vec3(0.05, 0.22, 0.24) * pow(max(dot(d, SUN_IN), 0.0), 7.0);
	return c * exp(-max(depth, 0.0) * vec3(0.050, 0.0170, 0.0108)) * dusk(depth) + vec3(0.00005, 0.00018, 0.00030);
}
float clear_to(float dist) { return exp(-dist * 0.0098); }   // how much of a thing you still see through that much water

// What an old torch throws on a wall: a hot middle, a ring or two from the dents in the mirror, a sharp enough edge, and a little that leaks out wide.
float torch_spot(float a) {
	float t = sqrt(max(2.0 - 2.0 * a, 0.0)); float ring = 0.11 * exp(-pow(abs((t - 0.165) / 0.020), 2.0)) - 0.09 * exp(-pow(abs((t - 0.105) / 0.022), 2.0)) + 0.14 * exp(-pow(abs((t - 0.300) / 0.020), 2.0));
	return smoothstep(0.390, 0.285, t) * (0.55 + 0.80 * exp(-t * t / 0.0070) + 0.35 * exp(-t * t / 0.040) + ring) + 0.075 * pow(abs(smoothstep(1.05, 0.25, t)), 2.0);
}
// The torch, worked out by hand because the big things here do not use the engine's lights.
vec3 torch_on(vec3 at, vec3 n, vec3 eye, vec3 pos, vec3 dir, float power, float gloss) {
	if (power < 0.001) return vec3(0.0);
	vec3 l = at - pos; float r = length(l); l /= r; float a = dot(l, dir);
	float spot = torch_spot(a);
	float path = r + distance(at, eye); vec3 h = normalize(-l + normalize(eye - at));
	return vec3(1.0, 0.93, 0.78) * power * spot * exp(-path * vec3(0.050, 0.020, 0.018)) / (0.95 + 0.013 * r * r) * vec3(max(dot(n, -l), 0.0) * 0.92 + 0.08) + vec3(gloss * power * spot * pow(max(dot(n, h), 0.0), 60.0) / (0.6 + 0.05 * r * r));
}
