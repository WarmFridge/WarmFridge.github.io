// The lines of the boat, the same as in tools/build_water_props.py: how wide it is, its rim and its keel, from the stern (0) to the bow (1).
float hull_wide(float u) { float p = clamp((0.42 - u) / 0.42, 0.0, 1.0), q = clamp((u - 0.42) / 0.58, 0.0, 1.0); return 0.70 * (1.0 - 0.28 * p * p) * (1.0 - pow(q, 2.6)) + 0.012; }
float hull_top(float u) { return 0.40 + 0.24 * pow(u, 2.5) + 0.07 * pow(1.0 - u, 3.0); }
float hull_bot(float u) { float q = clamp((u - 0.78) / 0.22, 0.0, 1.0); return -0.16 + 0.50 * q * q; }
float hull_in(float u, float y) { float c = clamp(1.0 - (y - hull_bot(u)) / (hull_top(u) - hull_bot(u)), 0.0, 1.0); return hull_wide(u) * pow(max(1.0 - c * c, 0.0), 0.40); }      // how far the side is from the middle at that height
float hull_floor(float u, float x) { float s = pow(clamp(abs(x) / hull_wide(u), 0.0, 1.0), 1.25); return hull_bot(u) + (hull_top(u) - hull_bot(u)) * (1.0 - sqrt(max(1.0 - s * s, 0.0))); }
// Is this place, in the boat's own space, inside its rim? There is no sea in there.
bool in_hull(vec3 b, float over) { float u = (1.75 - b.z) / 3.7; return u > 0.0 && u < 1.0 && b.y < hull_top(u) + over && abs(b.x) < hull_wide(u) * 1.02; }
// How far the sea has to give way at this place to stay under the rim: when the boat dips a side, the water does not stand in it like a wall.
float hull_press(vec3 b) { float u = clamp((1.75 - b.z) / 3.7, 0.0, 1.0); float off = max(max(abs(b.x) - hull_wide(u), max(b.z - 1.75, -1.95 - b.z)), 0.0); return max(b.y - (hull_top(u) - 0.07 + 0.40 * off), 0.0) * smoothstep(2.4, 1.2, off); }
