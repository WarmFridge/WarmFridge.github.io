shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The steel cables that hold the mast up. Never thinner than a pixel or so, or they would flicker away in the distance.
#include "air.gdshaderinc"
uniform mat4 mast;                       // from the mast to the scene
uniform vec3 foot;
uniform vec4 gone = vec4(-1.0);          // for the four behind you: seconds since each let go
uniform vec3 bow = vec3(0.0);
varying float alpha; varying vec3 wp; varying float side;
void vertex() {                          // VERTEX: where it is anchored, from the foot. UV.y along it. UV2: (which level, 1 behind you), COLOR: where on the mast
	float t = UV.y; float lev = UV2.x > 2.5 ? (UV2.y < -0.5 ? 299.0 : 305.0) : 74.0 * (UV2.x + 1.0); vec3 at = vec3(COLOR.r * 2.0 - 1.0, 0.0, COLOR.g * 2.0 - 1.0); vec3 a = foot + VERTEX; vec3 b = (mast * vec4(at + vec3(0.0, lev, 0.0) + bow * sin(lev / 300.0 * PI), 1.0)).xyz;
	int k = int(UV2.x + 0.5); float s = UV2.y > 0.5 ? gone[k] : -1.0; float sag = 0.012;
	if (s >= 0.0) { vec3 back = a - b; back.y = 0.0; float f = clamp(s * 0.16, 0.0, 0.92); b += back * f; b.y = max(b.y - 4.4 * s * s, foot.y + 0.2); sag = 0.012 + 0.05 * sin(min(s * 2.0, 1.6)); }
	float L = distance(a, b); vec3 q = mix(a, b, t); q.y -= sag * L * 4.0 * t * (1.0 - t); vec3 f = normalize(b - a); vec3 to = q - CAMERA_POSITION_WORLD; float r = length(to); vec3 x = normalize(cross(f, to / r)); float w = max(0.019, r * 0.00075); alpha = 0.019 / w; side = UV.x * 2.0 - 1.0; wp = q + x * w * side; VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() { vec3 d = wp - CAMERA_POSITION_WORLD; float r = length(d); float n = sqrt(max(1.0 - side * side, 0.0)); ALBEDO = through_air(vec3(0.20, 0.20, 0.205) * (skylight() * (0.4 + 0.6 * n) + sunlight() * 0.35 * n), r, d / r); ALPHA = clamp(alpha * 1.5, 0.22, 1.0); }
