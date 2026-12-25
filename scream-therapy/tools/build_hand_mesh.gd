extends SceneTree
## Writes art/hand_mesh.res from art/hand.glb: the same hand, with its bone numbers and shares as plain numbers, for core/hand.gdshader to bend.
## Not every headset bends a mesh with bones cleanly, and a hand must never show it.   xvfb-run godot --path . --xr-mode off -s tools/build_hand_mesh.gd
func _initialize() -> void:
	var mi: MeshInstance3D = load("res://art/hand.glb").instantiate().find_children("*", "MeshInstance3D", true, false)[0]
	var a := mi.mesh.surface_get_arrays(0); var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(); var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	assert(b.size() == n * 4 and w.size() == n * 4)
	var order := ["wrist"]; for f in ["thumb", "index-finger", "middle-finger", "ring-finger", "pinky-finger"]: for k in (["metacarpal", "phalanx-proximal", "phalanx-distal", "tip"] if f == "thumb" else ["metacarpal", "phalanx-proximal", "phalanx-intermediate", "phalanx-distal", "tip"]): order.append(f + "-" + k)
	var to := PackedInt32Array(); for i in mi.skin.get_bind_count(): var s: Skeleton3D = mi.get_node(mi.skeleton); to.append(order.find(String(mi.skin.get_bind_name(i)) if mi.skin.get_bind_name(i) != &"" else s.get_bone_name(mi.skin.get_bind_bone(i))))
	assert(to.find(-1) < 0)
	var c0 := PackedFloat32Array(); var c1 := PackedFloat32Array(); c0.resize(n * 4); c1.resize(n * 4)
	for v in n:
		var sum := w[v * 4] + w[v * 4 + 1] + w[v * 4 + 2] + w[v * 4 + 3]; var least := 0; var own := -1
		for k in 4:
			c0[v * 4 + k] = to[b[v * 4 + k]]; c1[v * 4 + k] = w[v * 4 + k] / sum
			if c0[v * 4 + k] == 0.0 and c1[v * 4 + k] > 0.0: own = k
			if c1[v * 4 + k] < c1[v * 4 + least]: least = k
		# the end of the wrist stays round, whatever the thumb does
		var end := smoothstep(-.034, -.010, (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[v].z); if own < 0: own = least; if end > 0.0: c0[v * 4 + own] = 0.0; c1[v * 4 + own] = 0.0
		var rest := 0.0; for k in 4: if k != own or end == 0.0: c1[v * 4 + k] *= 1.0 - end; rest += c1[v * 4 + k]
		if end > 0.0: c1[v * 4 + own] = 1.0 - rest
	a[Mesh.ARRAY_BONES] = null; a[Mesh.ARRAY_WEIGHTS] = null; a[Mesh.ARRAY_CUSTOM0] = c0; a[Mesh.ARRAY_CUSTOM1] = c1
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	print("hand_mesh.res: ", n, " points, ", ResourceSaver.save(m, "res://art/hand_mesh.res", ResourceSaver.FLAG_COMPRESS)); quit()
