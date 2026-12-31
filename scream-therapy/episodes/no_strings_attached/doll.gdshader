shader_type spatial;
render_mode cull_disabled;                        // the lace is one sheet, seen from both sides
// A doll: cloth, hair and wood, and porcelain with a glaze on it. The sheets say which: tex_r is occlusion, roughness, glaze.
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap_anisotropic;
uniform float tone = 0.86;
uniform vec3 pane : source_color = vec3(0.0);     // what the shop window throws back at you out of the glaze
uniform float shine = 1.0;
varying float fired;
// Cloth lies down when she does. The skirt is one stiff shape: on the floor it would stand up like a cone, so it settles on her legs instead. Nothing changes places on the way down, so nothing goes through anything.
uniform vec4 lies = vec4(0.0);                    // where the floor is, how far she has settled, how large she is, how far it is from her hips to her hem
uniform vec3 hips;
uniform vec3 spine = vec3(0.0, 1.0, 0.0);
void vertex() {
	if (lies.y > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float below = dot(hips - w, spine) / lies.z; float s = lies.y * smoothstep(-0.10, 0.12, below) * (1.0 - smoothstep(lies.w + 0.03, lies.w + 0.10, below));
		float h = max(w.y - lies.x, 0.0) / lies.z; float a = mix(0.190, 0.115, smoothstep(0.0, 0.22, below)); float room = mix(0.060, 0.045, smoothstep(0.0, 0.3, below));
		vec2 side = normalize(vec2(-spine.z, spine.x) + vec2(1e-5)); float x = dot(w.xz - hips.xz, side) / lies.z;
		float over = max(h - a, 0.0) / room; float low = h - over * room + room * (1.0 - exp(-over)); float slope = mix(1.0, exp(-over), s); float to = mix(h, low, s);
		w.xz += side * (sign(x) * min(abs(x), 0.30) * 0.55 * s * (1.0 - to / max(h, 0.001))) * lies.z; w.y = lies.x + to * lies.z + min(w.y - lies.x, 0.0);
		vec3 n = mat3(MODEL_MATRIX) * NORMAL; n.xz *= max(slope, 0.12);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * n);
	}
}
void fragment() {
	vec3 r = texture(tex_r, UV).rgb; ALBEDO = texture(tex_a, UV).rgb * tone; fired = r.b;
	ROUGHNESS = r.g; SPECULAR = mix(0.25, 0.60, r.b); AO = r.r; AO_LIGHT_AFFECT = 0.45;
	NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 1.0;
	vec3 R = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; vec2 w = R.yz / max(abs(R.x), 0.05); vec2 g = abs(fract(w * vec2(1.7, 1.5) + vec2(0.0, 0.5)) - 0.5);
	float in_ = smoothstep(0.0, 0.25, R.x) * smoothstep(0.62, 0.50, abs(w.x - 0.20)) * smoothstep(0.78, 0.66, abs(w.y)) * smoothstep(0.02, 0.05, min(g.x, g.y)); float f = 0.05 + 0.60 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = pane * in_ * f * r.b * r.r * shine;
}
