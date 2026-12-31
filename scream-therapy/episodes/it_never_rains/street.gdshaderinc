// The neighbourhood from above: streets, lawns, drives, and the track of what has just come through it. Needs weather.gdshaderinc.
uniform vec2 track = vec2(0.418, -0.908);                // which way it came from
const float ROW = 62.0, LOT = 22.0, CROSS = 132.0;       // from street to street, from house to house, and between the streets the other way
uniform vec4 fires[10];                                  // houses that burn: where, and how big
vec3 firelight(vec2 p) { float g = 0.0; for (int i = 0; i < 10; i++) { vec2 q = p - fires[i].xy; float s = max(fires[i].z, 0.1); g += fires[i].w * (0.8 + 0.2 * sin(TIME * 11.0 + float(i) * 4.0)) * exp(-dot(q, q) / (s * s * 3.2)); } return vec3(1.9, 0.62, 0.13) * g; }
float scar(vec2 p) { float along = dot(p, track), off = dot(p, vec2(-track.y, track.x)) + 9.0 * sin(along * 0.021); return smoothstep(27.0, 17.0, abs(off) + 9.0 * (texture(cloud, p * 0.011).r - 0.5)) * smoothstep(-34.0, -14.0, along); }
// The same picture over and over makes a pattern from high up. This pulls it about, so that no two places are alike.
vec2 astray(vec2 p) { return p + 5.5 * (vec2(texture(cloud, p * 0.021).r, texture(cloud, p.yx * 0.017 + 0.37).r) - 0.5) + 1.3 * (vec2(texture(cloud, p.yx * 0.071 + 0.21).r, texture(cloud, p * 0.083 + 0.63).r) - 0.5); }
vec3 street(vec2 p, float k) {
	float n = texture(cloud, p * 0.013).r, m = texture(cloud, p * 0.09).r; float z = p.y + 17.0 - ROW * round((p.y + 17.0) / ROW), x = p.x - 62.0 - CROSS * round((p.x - 62.0) / CROSS);
	vec3 c = mix(vec3(0.060, 0.074, 0.022), vec3(0.120, 0.122, 0.046), n * 0.8 + k * 0.4); float lot = abs(p.x / LOT - round(p.x / LOT)) * LOT, back = abs(abs(z) - ROW * 0.5); c *= 1.0 - 0.45 * smoothstep(0.35, 0.10, back) - 0.35 * smoothstep(0.30, 0.08, lot > LOT * 0.5 - 0.4 ? LOT * 0.5 - lot : 9.0) * step(9.0, abs(z));
	c = mix(c, vec3(0.205, 0.200, 0.190), step(abs(abs(lot) - 7.6), 1.5) * step(abs(z), 15.0) * 0.9);                       // the drives
	float road = min(abs(z), abs(x)); c = mix(c, vec3(0.220, 0.215, 0.205), smoothstep(5.6, 5.4, road) * smoothstep(4.1, 4.3, road)); c = mix(c, vec3(0.052, 0.054, 0.056) * (0.8 + 0.5 * m), smoothstep(4.1, 3.9, road)); c = mix(c, vec3(0.30, 0.26, 0.10), smoothstep(0.14, 0.08, abs(z)) * step(4.0, abs(x)) * step(0.45, fract(p.x * 0.16)) * 0.8);
	float flood = smoothstep(0.47, 0.43, n) * step(road, 4.2); c = mix(c, vec3(0.020, 0.026, 0.028), flood * 0.8);
	float s = scar(p); vec3 mud = mix(vec3(0.095, 0.066, 0.040), vec3(0.200, 0.150, 0.100), k * 0.7 + m * 0.4); mud = mix(mud, vec3(0.25, 0.21, 0.165), smoothstep(0.62, 0.84, texture(cloud, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * astray(p) * vec2(0.23, 0.10) + n * 2.0).r * 0.7 + texture(cloud, p * 0.067).r * 0.4) * 0.6); return mix(c, mud, s);
}
