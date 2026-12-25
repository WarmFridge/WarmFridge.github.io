extends SceneTree
## art/sleeve.res (left) and art/sleeve_poses.res from what tools/build_sleeves.py wrote.   godot --headless --path . --xr-mode off -s tools/build_sleeve_mesh.gd -- where.bin
func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ); var r := f.get_32(); var n := f.get_32(); var k := f.get_32(); f.get_32(); var angles := []
	for i in k: angles.append(f.get_float())
	var how := f.get_buffer(r * n * 16).to_float32_array(); var col := f.get_buffer(r * n * 12).to_float32_array(); var poses := f.get_buffer(r * n * 2 * k * 8)
	var img := Image.create_from_data(n, r * 2 * k, false, Image.FORMAT_RGBAH, poses); var tex := ImageTexture.create_from_image(img); tex.set_meta("angles", angles); tex.set_meta("rows", r)
	for side in 2:
		var v := PackedVector3Array(); var at := PackedVector2Array(); var uv := PackedVector2Array(); var c0 := PackedFloat32Array(); var c := PackedColorArray(); var nn := PackedVector3Array(); var ix := PackedInt32Array()
		for y in r: for x in n + 1:
			var q := y * n + x % n; v.append(Vector3(.53 * y / r, .06 * cos(TAU * x / n), .06 * sin(TAU * x / n))); nn.append(Vector3.UP); at.append(Vector2(x % n, y)); uv.append(Vector2(x / float(n) * 7.0, y / float(r) * 11.0)); c.append(Color(col[q * 3], col[q * 3 + 1], col[q * 3 + 2]))
			for j in 4: c0.append(how[q * 4 + j])
		for y in r - 1: for x in n: var a := y * (n + 1) + x; for q in ([a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2] if side == 0 else [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]): ix.append(q)
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = at; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_CUSTOM0] = c0; arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		print("sleeve ", side, ": ", v.size(), " points, ", ix.size() / 3, " triangles, ", ResourceSaver.save(m, "res://art/sleeve_%s.res" % ["l", "r"][side], ResourceSaver.FLAG_COMPRESS))
	print("poses ", img.get_size(), " ", ResourceSaver.save(tex, "res://art/sleeve_poses.res", ResourceSaver.FLAG_COMPRESS)); quit()
