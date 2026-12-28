shader_type spatial;
render_mode unshaded, shadows_disabled;
// Grass, a path, the road, and the sky behind the houses. One flat piece and one bowl.
#include "weather.gdshaderinc"
#include "beast.gdshaderinc"
uniform bool above = false;
uniform mat4 home = mat4(1.0);           // from the world to the living room
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(wp - (CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET));
	if (above) {
		vec3 c = sky(d);
		if (beast.w > 0.0) { c = mix(c, under(d, 0.75) + flash * vec3(0.62, 0.70, 0.86), beast.w * 0.85); c += strike(d); vec4 f = funnel(d, 0.45); c = mix(c, f.rgb, f.a * beast.w); }
		ALBEDO = c;
	}
	else {
		vec3 q = (home * vec4(wp, 1.0)).xyz; float far = length(wp - CAMERA_POSITION_WORLD); float n = texture(cloud, q.xz * 0.11).r, m = texture(cloud, q.xz * 0.9).r, k = texture(cloud, q.xz * 3.7).r;
		vec3 c = mix(vec3(0.060, 0.120, 0.028), vec3(0.150, 0.200, 0.052), n * 0.6 + m * 0.5) * (0.60 + 0.8 * k);
		float path = max(smoothstep(0.62, 0.58, abs(q.x - 3.9)), smoothstep(0.75, 0.71, abs(q.z + 15.6))); c = mix(c, vec3(0.40, 0.385, 0.35) * (0.8 + 0.4 * m) * mix(1.0, 0.7, smoothstep(0.03, 0.0, abs(fract(q.z * 0.5) - 0.5))), path);
		float road = smoothstep(3.25, 3.20, abs(q.z + 20.0)); c = mix(c, vec3(0.095, 0.095, 0.098) * (0.8 + 0.5 * k), road); c = mix(c, vec3(0.62, 0.50, 0.12), road * smoothstep(0.07, 0.05, abs(q.z + 20.0)) * step(0.45, fract(q.x * 0.22)));
		c *= daylight(vec3(0.0, 1.0, 0.0), 1.0); ALBEDO = mix(c, sky(vec3(d.x, 0.03, d.z)), 1.0 - exp(-far * (0.004 + 0.012 * gloom)));
	}
}
