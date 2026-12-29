class_name Matches
extends RefCounted
## One wooden match, for the menu's window.
const LONG := .046
static func wood() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rings := []
	for i in 17: rings.append([lerpf(0.0, LONG - .0040, i / 16.0), .0011, .0])
	for q in [[LONG - .0044, .0013], [LONG - .0034, .0018], [LONG - .0020, .0020], [LONG - .0007, .0016], [LONG, .0006]]: rings.append([q[0], q[1], 1.0])
	for r in rings:
		for k in 9:
			var a := k / 8.0 * TAU; var c := Vector2(cos(a), sin(a)); var n := Vector3(c.x, 0.0, c.y)
			if r[2] == 0.0: c /= maxf(absf(c.x), absf(c.y))
			else: n.y = clampf((r[0] - LONG + .0024) / .0024, -.6, 1.0)
			st.set_normal(n.normalized()); st.set_uv(Vector2(k / 8.0, r[0] / LONG)); st.add_vertex(Vector3(c.x * r[1], r[0], c.y * r[1]))
	for i in rings.size() - 1: for k in 8: for q in [[0, k], [0, k + 1], [1, k], [0, k + 1], [1, k + 1], [1, k]]: st.add_index((i + q[0]) * 9 + q[1])
	return st.commit()
