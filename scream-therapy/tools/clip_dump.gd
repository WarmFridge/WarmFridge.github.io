extends RefCounted
## Writes every mesh that is in sight, bent the way it is right now, for tools/clip_check.py to see what cuts into what.
## What only bends in a shader (your own hands, ropes, water) cannot be seen from here and is left out when its name is in `less`.
## After the number of the surface comes an s when both sides of it are drawn, a t when you can look through it, and a v when its shader moves its corners, so that it may really be somewhere else (for tools/hole_check.py).

static func save(root: Node, path: String, less: PackedStringArray = []) -> int:
	var f := FileAccess.open(path, FileAccess.WRITE); var n := 0
	for x in root.find_children("*", "GeometryInstance3D", true, false):
		var g := x as GeometryInstance3D
		if not g.is_visible_in_tree() or less.has(String(g.name)): continue
		var mesh: Mesh = null; var places: Array[Transform3D] = []
		if g is MeshInstance3D: mesh = (g as MeshInstance3D).mesh; places = [g.global_transform]
		elif g is MultiMeshInstance3D:
			var mm: MultiMesh = (g as MultiMeshInstance3D).multimesh
			if mm == null: continue
			mesh = mm.mesh; for i in (mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count): places.append(g.global_transform * mm.get_instance_transform(i))
		if mesh == null: continue
		var sk: Skeleton3D = null; var skin: Skin = null
		if g is MeshInstance3D: sk = g.get_node_or_null((g as MeshInstance3D).skeleton) as Skeleton3D; skin = (g as MeshInstance3D).skin
		var bones: Array[Transform3D] = []; var names: PackedStringArray = []
		if sk != null and skin != null:
			for i in skin.get_bind_count():
				var b := skin.get_bind_bone(i); b = b if b >= 0 else sk.find_bone(skin.get_bind_name(i)); bones.append(sk.global_transform * sk.get_bone_global_pose(b) * skin.get_bind_pose(i)); names.append(sk.get_bone_name(b))
		for u in mesh.get_surface_count():
			var mark := _kind(g, mesh, u)
			if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(u) != Mesh.PRIMITIVE_TRIANGLES: continue
			var a := mesh.surface_get_arrays(u); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = PackedInt32Array(a[Mesh.ARRAY_INDEX]) if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size())); var way := PackedInt32Array()
			if bones.size() > 0 and a[Mesh.ARRAY_BONES] != null:
				var bi = a[Mesh.ARRAY_BONES]; var bw = a[Mesh.ARRAY_WEIGHTS]; var per: int = bi.size() / v.size(); var o := PackedVector3Array(); o.resize(v.size()); way.resize(v.size())
				for i in v.size():
					var p := Vector3.ZERO; var top := -1.0; var all := 0.0
					for k in per:
						var w: float = bw[i * per + k]
						if w <= 0.0: continue
						all += w; p += bones[bi[i * per + k]] * v[i] * w
						if w > top: top = w; way[i] = bi[i * per + k]
					o[i] = p / maxf(all, 1e-6)
				_put(f, g, str(u) + mark, o, ix, way, names); n += 1
			else:
				for t in places: _put(f, g, str(u) + mark + ("" if t.basis.determinant() > 0.0 else "m"), t * v, ix, way, names); n += 1
	f.close(); return n

static func _kind(g: GeometryInstance3D, mesh: Mesh, u: int) -> String:
	var m: Material = g.material_override
	if m == null and g is MeshInstance3D: m = (g as MeshInstance3D).get_surface_override_material(u)
	if m == null: m = mesh.surface_get_material(u)
	if m is BaseMaterial3D: return ("s" if (m as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED else "f" if (m as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_FRONT else "") + ("t" if (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else "")
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var c := (m as ShaderMaterial).shader.code; return ("s" if c.contains("cull_disabled") else "f" if c.contains("cull_front") else "") + ("t" if c.contains("ALPHA") or c.contains("blend_") or c.contains("discard") else "") + ("v" if c.contains("void vertex") else "")
	return ""

static func _put(f: FileAccess, g: Node, u: String, v: PackedVector3Array, ix: PackedInt32Array, way: PackedInt32Array, names: PackedStringArray) -> void:
	var p := String(g.get_path()); f.store_pascal_string("%s#%s" % [p, u]); f.store_32(v.size()); f.store_buffer(v.to_byte_array()); f.store_32(ix.size()); f.store_buffer(ix.to_byte_array()); f.store_32(way.size()); f.store_buffer(way.to_byte_array()); f.store_pascal_string(",".join(names))
