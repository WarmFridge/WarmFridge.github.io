class_name Build
## Small helpers for putting sets together in code.

## A flat panel facing normal. uv is the part of the texture it shows. cells adds vertices.
static func panel(to: Node3D, at: Vector3, size: Vector2, normal: Vector3, up: Vector3, mat: Material, uv := Rect2(0, 0, 1, 1)) -> MeshInstance3D:
	var n := normal.normalized(); var v := up.normalized(); var u := v.cross(n)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in [[-1, 1, 0, 0], [1, 1, 1, 0], [1, -1, 1, 1], [-1, -1, 0, 1]]:
		st.set_normal(n); st.set_tangent(Plane(u, 1.0))
		st.set_uv(uv.position + uv.size * Vector2(c[2], c[3]))
		st.add_vertex(at + u * c[0] * size.x * 0.5 + v * c[1] * size.y * 0.5)
	for i in [0, 1, 2, 0, 2, 3]: st.add_index(i)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat
	to.add_child(m)
	return m

static func box(to: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = size
	return mesh(to, b, at, mat)

## A length of timber: the grain follows its longest side.
static func beam(to: Node3D, at: Vector3, size: Vector3, m: Material, board := 0) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ax := size.max_axis_index(); var i := 0
	for f in 6:
		var n := Vector3.ZERO; n[f / 2] = 1.0 if f % 2 == 0 else -1.0
		var v := Vector3.ZERO; v[ax if f / 2 != ax else (ax + 1) % 3] = 1.0; var u := v.cross(n)
		for c in [[-1, 1], [1, 1], [1, -1], [-1, -1]]:
			var q: Vector3 = (n + u * c[0] + v * c[1]) * size * .5
			st.set_normal(n); st.set_tangent(Plane(u, 1.0)); st.set_uv(Vector2((board + .5) / 8.0 + clampf(q.dot(u) / 1.2, -.055, .055), .37 * board - (q.dot(v)) / 1.2)); st.add_vertex(at + q)
		for k in [0, 1, 2, 0, 2, 3]: st.add_index(i + k)
		i += 4
	var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; to.add_child(o)
	return o

static func tube(to: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, sides := 12) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = a.distance_to(b); c.radial_segments = sides; c.rings = 0
	var m := mesh(to, c, (a + b) * 0.5, mat)
	var y := (b - a).normalized(); var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	m.basis = Basis(x, y, x.cross(y))
	return m

static func mesh(to: Node3D, geo: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = geo; m.position = at; m.material_override = mat
	to.add_child(m)
	return m

static func model(to: Node3D, id: String, mat: Material) -> Node3D:
	var n: Node3D = load("res://art/%s.glb" % id).instantiate()
	for m in n.find_children("*", "MeshInstance3D", true, false): m.material_override = mat
	to.add_child(n)
	return n

## Only the shape of a model that is a single part.
static func mesh_in(id: String) -> Mesh:
	var n: Node = load("res://art/%s.glb" % id).instantiate(); var m := (n.get_child(0) as MeshInstance3D).mesh; n.free()
	return m

## A light for bounce and fill: no shadow, no hard highlight.
static func soft_light(to: Node3D, at: Vector3, c: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = at; l.light_color = c; l.light_energy = energy; l.omni_range = reach; l.light_specular = .15; l.omni_attenuation = 1.0
	to.add_child(l)
	return l

## Joins every still mesh below a node into one mesh per material, so a whole room costs a handful of draw calls.
static func merge(root: Node3D, skip: Array = []) -> void:
	var by := {}
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.material_override == null or m.material_override is ShaderMaterial or m.skeleton != NodePath("") and m.skin != null: continue
		var t := Transform3D.IDENTITY; var n: Node = m; var no := false
		while n != root:
			if n in skip: no = true
			t = n.transform * t; n = n.get_parent()
		if no: continue
		var key := [m.material_override, m.cast_shadow, m.layers]
		if not by.has(key): by[key] = []
		by[key].append([m, t])
	for key in by:
		if by[key].size() < 2: continue
		var st := SurfaceTool.new()
		for e in by[key]:
			for i in e[0].mesh.get_surface_count(): st.append_from(e[0].mesh, i, e[1])
			e[0].free()
		var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = key[0]; o.cast_shadow = key[1]; o.layers = key[2]
		root.add_child(o)
