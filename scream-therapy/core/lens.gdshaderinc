// Seen through a magnifying glass. A second copy of a thing is drawn where the glass makes it appear: bigger and further away, and only inside the ring.
// It is a real thing at a real distance, so both your eyes agree about it. The first copy, the thing itself, is hidden behind it.
uniform mat4 glass = mat4(1.0);                                                 // from the world into the glass: x and y across it, z out of it towards you
uniform float wide = 0.0750;                                                    // how far it is from the middle to the ring
uniform float power = 2.6;                                                      // it can make things this much bigger, and one
uniform float reach = 0.060;                                                    // and this is how far below it that starts to tell. Right against the glass nothing is bigger
varying vec3 really;                                                            // where it is, seen from your eyes
varying float below;                                                            // how far under the glass
vec4 bigger(vec3 at) {                                                          // both in the world, and in the last one how far under the glass it is
	vec3 g = (glass * vec4(at, 1.0)).xyz; float d = -g.z; g *= 1.0 + power * (1.0 - exp(-max(d, 0.0) / reach));
	return vec4(transpose(mat3(glass)) * (g - glass[3].xyz), d);
}
// Where your look goes through the glass on the way to this spot. One eye at a time, because the edge of the ring is not in the same place for both.
vec3 crossing(vec3 at, float under_it, vec3 eye, mat4 view, out float off) {
	vec3 n = mat3(view) * transpose(mat3(glass)) * vec3(0.0, 0.0, 1.0), c = (view * vec4(transpose(mat3(glass)) * -glass[3].xyz, 1.0)).xyz, r = at - eye; float t = dot(c - eye, n) / min(dot(r, n), -1e-5);
	off = t < 0.0 || t > 1.0 || under_it < 0.0 ? 9.0 : distance(eye + r * t, c) / wide; return eye + r * t;
}
// Everything that is seen in the glass is as deep as the glass itself, but in the right order.
float in_glass(vec3 through, mat4 proj, float own) { vec4 q = proj * vec4(through, 1.0); float d = q.z / q.w * 0.5 + 0.5; return d + (own - d) * 0.012; }
