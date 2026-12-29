shader_type spatial;
render_mode cull_disabled;
// A sleeve with an arm in it. The cloth was let fall over a bending arm (tools/build_sleeves.py) and kept at six angles; this is what it does in between, and where the arm is.
uniform sampler2D poses : filter_nearest, repeat_disable;                       // n wide; for every angle the places, with the light that gets there, and then which way the cloth faces
uniform sampler2D weave : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 angles_a = vec4(0.14, 0.61, 1.08, 1.57); uniform vec2 angles_b = vec2(2.0, 2.41); uniform int rows = 79;
uniform mat4 arm; uniform mat4 clav; uniform mat4 chest;                        // from the straight arm to the person
uniform float roll = 0.0;                                                       // how far the arm has turned over since the shoulder: the cloth does that little by little, all the way down to the elbow
uniform float bend = 1.2; uniform float twist = 0.0; uniform float side = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float bleach = 0.0;
uniform float puff = 0.010;
uniform int seam = 948;                                                         // the row in poses where it is sewn to the gown: from the top of the shoulder to the arm pit (tools/build_shoulders.py)
uniform float spatter = 0.0; uniform float run = 0.0;
varying vec2 cloth; varying float lit; varying float inside;
#include "res://core/spat.gdshaderinc"
float at_angle(int i) { return i < 4 ? angles_a[i] : angles_b[i - 4]; }
const float ROW = 0.0061; const float SET_IN = 0.125;
uniform float loose = 0.42;                                                     // how much of its own fullness the cloth keeps: below that you see the arm in it, two straight bones and an elbow
// x is along the straightened arm. Shoulder, the swell of the upper arm, the elbow, the thick end of the forearm, the wrist.
float limb(float x) { return x < 0.277 ? mix(0.0560, 0.0425, smoothstep(0.02, 0.20, x)) + 0.0025 * exp(-pow(abs((x - 0.135) / 0.05), 2.0)) : mix(0.0425, 0.0285, smoothstep(0.32, 0.47, x)) + 0.0030 * exp(-pow(abs((x - 0.335) / 0.035), 2.0)); }
vec3 on_the_arm(vec3 p, float far) {
	float r = length(p.yz), want = limb(p.x); want = want + (r - want) * loose; float k = mix(1.0, want / max(r, 0.001), smoothstep(0.03, 0.13, far) * (1.0 - smoothstep(0.425, 0.450, far))); p.yz *= k;
	float tip = exp(-pow(abs((p.x - 0.280) / 0.022), 2.0)) * smoothstep(0.35, 1.5, bend) * smoothstep(0.3, 1.0, p.y / max(length(p.yz), 0.001)); p.y += 0.013 * tip; return p;      // the point of the elbow
}
// The cloth over the upper arm, where it hangs by itself.
vec4 hangs(int x, int y, int i, float f, mat4 m, out vec3 n) {
	int a = i * 2 * rows + y; vec4 p = mix(texelFetch(poses, ivec2(x, a), 0), texelFetch(poses, ivec2(x, a + 2 * rows), 0), f); n = mix(texelFetch(poses, ivec2(x, a + rows), 0).xyz, texelFetch(poses, ivec2(x, a + 3 * rows), 0).xyz, f); p.xyz = on_the_arm(p.xyz, float(y) * ROW); p.z *= side; n.z *= side; n = normalize(n);
	float far = float(y) * ROW, t = -roll * (1.0 - smoothstep(0.01, 0.235, far)), c = cos(t), s = sin(t); p.yz = vec2(c * p.y - s * p.z, s * p.y + c * p.z); n.yz = vec2(c * n.y - s * n.z, s * n.y + c * n.z);
	float up = (mat3(m) * n).y; p.xyz += n * puff * smoothstep(0.0, 0.022, far) * (1.0 - smoothstep(0.045, 0.150, far)) * smoothstep(-0.25, 0.75, up); return p;
}
// It leaves the seam the way the gown was going there, and becomes the sleeve over the next hand's breadth.
vec3 sewn(int x, int y, int i, float f, out float light) {
	vec3 n; vec4 c = hangs(x, y, i, f, arm, n); vec4 s0 = texelFetch(poses, ivec2(x, seam), 0), s1 = texelFetch(poses, ivec2(x, seam + 1), 0); s0.z *= side; s1.z *= side; float far = float(y) * ROW, w = smoothstep(0.0, SET_IN, far);
	mat4 g = clav * s0.w + chest * (1.0 - s0.w); float r = float(x) * 0.1121997; vec3 out_ = vec3(0.0, cos(r), sin(r) * side) * (0.0095 + 0.0110 * max(cos(r - 1.5708), 0.0)) * smoothstep(0.030, 0.0, far);      // it comes out from well under the edge of the gown, which is not cut so evenly
	vec3 at = (g * vec4(s0.xyz - out_ + s1.xyz * (far * (1.0 - 0.45 * w) - 0.010 - 0.016 * (1.0 - 0.6 * max(sin(r), 0.0)) * smoothstep(0.034, 0.0, far)), 1.0)).xyz; light = mix(s1.w, c.w, w); return mix(at, (arm * vec4(c.xyz, 1.0)).xyz, w);
}
void vertex() {
	int i = 0; for (int k = 1; k < 5; k++) if (bend > at_angle(k)) i = k;
	float f = clamp((bend - at_angle(i)) / (at_angle(i + 1) - at_angle(i)), 0.0, 1.0); ivec2 q = ivec2(int(UV2.x + 0.5), int(UV2.y + 0.5)); float far = UV2.y * ROW;
	if (far < SET_IN) {
		float l, z; int wide = 56; int y0 = max(q.y - 1, 0), y1 = min(q.y + 1, rows - 1); VERTEX = sewn(q.x, q.y, i, f, l); vec3 along = normalize(sewn(q.x, y1, i, f, z) - sewn(q.x, y0, i, f, z)), round_ = sewn((q.x + 1) % wide, q.y, i, f, z) - sewn((q.x + wide - 1) % wide, q.y, i, f, z);
		NORMAL = normalize(cross(round_, along)) * side; vec3 n0; hangs(q.x, q.y, i, f, arm, n0); float r = float(q.x) * 0.1121997; vec3 calm = normalize(mix(mat3(clav) * vec3(0.0, cos(r), sin(r) * side), mat3(arm) * n0, smoothstep(0.0, SET_IN, far)));      // where the cloth is crumpled its neighbours say nothing about which way it faces
		NORMAL = normalize(mix(NORMAL, calm, smoothstep(0.55, 0.0, dot(NORMAL, calm)) + 0.35 * smoothstep(0.05, SET_IN, far))); TANGENT = normalize(cross(along, NORMAL)); BINORMAL = cross(NORMAL, TANGENT); lit = l;
	} else {
		vec3 n; vec4 p = hangs(q.x, q.y, i, f, arm, n);
		float t = twist * CUSTOM0.y, c = cos(t), s = sin(t); p.yz = vec2(c * p.y - s * p.z, s * p.y + c * p.z); n.yz = vec2(c * n.y - s * n.z, s * n.y + c * n.z);      // the wrist turns, and the cloth goes with it
		float b = bend * CUSTOM0.x; c = cos(b); s = sin(b); vec2 e = p.xy - vec2(0.277, 0.0); p.xy = vec2(0.277, 0.0) + vec2(c * e.x + s * e.y, -s * e.x + c * e.y); n.xy = vec2(c * n.x + s * n.y, -s * n.x + c * n.y);
		VERTEX = (arm * vec4(p.xyz, 1.0)).xyz; NORMAL = normalize(mat3(arm) * n); vec3 along = normalize(mat3(arm) * vec3(c, -s, 0.0)); TANGENT = normalize(cross(along, NORMAL)); BINORMAL = cross(NORMAL, TANGENT); lit = p.w;
	}
	cloth = vec2(UV.x * 0.055, UV.y * 0.045); COLOR.rgb = COLOR.rgb;
}
void fragment() {
	float w = texture(weave, UV).r, w2 = texture(weave, UV * 0.23 + 0.4).r; vec3 c0 = mix(COLOR.rgb, vec3(0.46 * pow(dot(COLOR.rgb, vec3(0.2, 0.6, 0.2)) / 0.052, 0.38)), bleach); vec3 c = c0 * tint * (0.80 + 0.30 * w) * (0.82 + 0.30 * w2);
	if (!FRONT_FACING) c *= 0.35;
	ROUGHNESS = 0.92; SPECULAR = 0.25; float o = smoothstep(0.05, 0.95, lit);
	if (spatter > 0.0) { float b = spat(cloth * 1.1 + 0.37, spatter, run); c = in_blood(c, b); ROUGHNESS = mix(ROUGHNESS, 0.40, smoothstep(0.1, 0.5, b)); }
	ALBEDO = c * (0.36 + 0.64 * o); AO = o; AO_LIGHT_AFFECT = 0.45;
	NORMAL_MAP = vec3(0.5 + (dFdx(w) * 0.0 + (texture(weave, UV + vec2(0.012, 0.0)).r - w) * 0.35), 0.5 + (texture(weave, UV + vec2(0.0, 0.012)).r - w) * 0.35, 1.0); NORMAL_MAP_DEPTH = 0.6;
}
