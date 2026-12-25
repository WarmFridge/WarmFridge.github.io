shader_type spatial;
render_mode cull_disabled;
// A sleeve with an arm in it. The cloth was let fall over a bending arm (tools/build_sleeves.py) and kept at six angles; this is what it does in between, and where the arm is.
uniform sampler2D poses : filter_nearest, repeat_disable;                       // n wide; for every angle the places, with the light that gets there, and then which way the cloth faces
uniform sampler2D weave : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 angles_a = vec4(0.14, 0.61, 1.08, 1.57); uniform vec2 angles_b = vec2(2.0, 2.41); uniform int rows = 79;
uniform mat4 arm; uniform mat4 clav; uniform mat4 chest;                        // from the straight arm to the person
uniform float bend = 1.2; uniform float twist = 0.0; uniform float side = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float bleach = 0.0;
uniform float puff = 0.010;
uniform float spatter = 0.0; uniform float run = 0.0;
varying vec2 cloth; varying float lit; varying float inside;
#include "res://core/spat.gdshaderinc"
float at_angle(int i) { return i < 4 ? angles_a[i] : angles_b[i - 4]; }
void vertex() {
	int i = 0; for (int k = 1; k < 5; k++) if (bend > at_angle(k)) i = k;
	float f = clamp((bend - at_angle(i)) / (at_angle(i + 1) - at_angle(i)), 0.0, 1.0);
	ivec2 q = ivec2(int(UV2.x + 0.5), int(UV2.y + 0.5)); int a = i * 2 * rows + q.y;
	vec4 p = mix(texelFetch(poses, ivec2(q.x, a), 0), texelFetch(poses, ivec2(q.x, a + 2 * rows), 0), f);
	vec3 n = normalize(mix(texelFetch(poses, ivec2(q.x, a + rows), 0).xyz, texelFetch(poses, ivec2(q.x, a + 3 * rows), 0).xyz, f)); p.z *= side; n.z *= side;
	float t = twist * CUSTOM0.y, c = cos(t), s = sin(t); p.yz = vec2(c * p.y - s * p.z, s * p.y + c * p.z); n.yz = vec2(c * n.y - s * n.z, s * n.y + c * n.z);      // the wrist turns, and the cloth goes with it
	float b = bend * CUSTOM0.x; c = cos(b); s = sin(b); vec2 e = p.xy - vec2(0.277, 0.0); p.xy = vec2(0.277, 0.0) + vec2(c * e.x + s * e.y, -s * e.x + c * e.y); n.xy = vec2(c * n.x + s * n.y, -s * n.x + c * n.y);
	mat4 m = arm * (1.0 - CUSTOM0.z - CUSTOM0.w) + clav * CUSTOM0.z + chest * CUSTOM0.w;
	// There is a shoulder in it: with the arm down the cloth goes over the round of it, and does not drop from the seam like a step.
	float far = UV2.y * 0.0061; vec3 out_ = normalize(mat3(m) * n); float round_ = smoothstep(0.0, 0.022, far) * (1.0 - smoothstep(0.045, 0.150, far)) * smoothstep(-0.25, 0.75, out_.y + 0.45 * abs(out_.x)); p.xyz += n * puff * round_;
	VERTEX = (m * vec4(p.xyz, 1.0)).xyz; NORMAL = normalize(out_ + vec3(0.0, 0.55, 0.0) * smoothstep(0.050, 0.0, far) * step(0.0, out_.y)); vec3 along = normalize(mat3(m) * vec3(c, -s, 0.0)); TANGENT = normalize(cross(along, NORMAL)); BINORMAL = cross(NORMAL, TANGENT);
	cloth = vec2(UV.x * 0.055, UV.y * 0.045); lit = p.w; COLOR.rgb = COLOR.rgb;
}
void fragment() {
	float w = texture(weave, UV).r, w2 = texture(weave, UV * 0.23 + 0.4).r; vec3 c0 = mix(COLOR.rgb, vec3(0.46 * pow(dot(COLOR.rgb, vec3(0.2, 0.6, 0.2)) / 0.052, 0.38)), bleach); vec3 c = c0 * tint * (0.80 + 0.30 * w) * (0.82 + 0.30 * w2);
	if (!FRONT_FACING) c *= 0.35;
	ROUGHNESS = 0.92; SPECULAR = 0.25; float o = smoothstep(0.05, 0.95, lit);
	if (spatter > 0.0) { float b = spat(cloth * 1.1 + 0.37, spatter, run); c = in_blood(c, b); ROUGHNESS = mix(ROUGHNESS, 0.40, smoothstep(0.1, 0.5, b)); }
	ALBEDO = c * (0.36 + 0.64 * o); AO = o; AO_LIGHT_AFFECT = 0.45;
	NORMAL_MAP = vec3(0.5 + (dFdx(w) * 0.0 + (texture(weave, UV + vec2(0.012, 0.0)).r - w) * 0.35), 0.5 + (texture(weave, UV + vec2(0.0, 0.012)).r - w) * 0.35, 1.0); NORMAL_MAP_DEPTH = 0.6;
}
