extends Node3D
## What stands and hangs in the kitchen and the bathroom, made by tools/build_motel_props.py: each set is one mesh with one set of textures.
## Things that move are nodes of their own and go under the nodes the script turns (the door, the tap, the shower head, the bulb, the telephone).

func dress(e: Node3D) -> Node3D:
	var kitchen: Node3D = e.get("kitchen"); var bath: Node3D = e.get("bath")
	for id: String in ["motel_units", "motel_fridge", "motel_room"]: _place(id, kitchen, 1)
	_place("motel_doors", kitchen, 1, {"door": [e.get("door"), 5]})
	var ph := _place("motel_phone", kitchen, 1, {"handset": [e.get("handset"), 3]}); ph.position = e.PHONE; for c: Node3D in ph.get_children(): c.position = Vector3.ZERO
	_place("motel_bath", bath, 4, {"bulb": [e.get("lamp"), 4], "tap": [e.get("tap"), 4], "rose": [e.get("rose"), 4]})
	var thin := _mat("motel_cloth"); thin.cull_mode = BaseMaterial3D.CULL_DISABLED; thin.backlight_enabled = true; thin.backlight = Color(.17, .15, .10)
	_place("motel_cloth", bath, 4, {"shower": [bath, 4, thin], "net": [kitchen, 1, thin]})
	_shade(kitchen, e.K, "k"); _shade(bath, e.B, "b")
	return self

func _mat(id: String) -> StandardMaterial3D:
	var m := Mat.baked(id).duplicate() as StandardMaterial3D; m.metallic = .45; m.ao_light_affect = .6; return m             # there is nothing here for metal to mirror, so it keeps some colour of its own

## Puts a set into a room. apart: node in the model -> [where it goes, its layer, its own material if it has one].
func _place(id: String, to: Node3D, layer: int, apart := {}) -> Node3D:
	var o := Build.model(to, id, _mat(id))
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		m.layers = layer
		if not apart.has(str(m.name)): continue
		var a: Array = apart[str(m.name)]; m.reparent(a[0], false); m.transform = Transform3D.IDENTITY; m.layers = a[1]
		if a.size() > 2: m.material_override = a[2]
	return o

## The light that does not reach the corners, the floor under the worktop, the wall behind the fridge: worked out beforehand, laid over walls, floor and ceiling through their second set of texture places.
func _shade(room: Node3D, r: Array, id: String) -> void:
	var made := {}; var high := 2.35; var w: float = r[1] - r[0]; var d: float = r[3] - r[2]; var a := .03; var g := .04; var b := a + w + g; var y := a + d + g
	for m: MeshInstance3D in room.get_child(0).find_children("*", "MeshInstance3D", true, false):
		var old := m.material_override as StandardMaterial3D
		if old == null or old.albedo_texture == null or not old.albedo_texture.resource_path.get_file().get_basename() in ["paper70_a", "lino_a", "stain_a", "tiles_a", "mosaic_a"]: continue
		var parts := m.mesh.surface_get_arrays(0); var at: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]; var way: PackedVector3Array = parts[Mesh.ARRAY_NORMAL]; var uv := PackedVector2Array()
		for i in at.size():
			var p := m.transform * at[i]; var n := m.basis * way[i]; var x: float = p.x - r[0]; var z: float = p.z - r[2]; var q: Vector2
			if n.y > .5: q = Vector2(a + x, a + 2.0 * (high + g) + z)
			elif n.y < -.5: q = Vector2(b + x, a + z)
			elif n.z < -.5: q = Vector2(a + x, a + p.y)
			elif n.z > .5: q = Vector2(a + x, a + high + g + p.y)
			elif n.x > .5: q = Vector2(b + z, y + p.y)
			else: q = Vector2(b + d + g + z, y + p.y)
			uv.append(q / 6.4)
		parts[Mesh.ARRAY_TEX_UV2] = uv; var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts); m.mesh = mesh
		if not made.has(old): var s := old.duplicate() as StandardMaterial3D; s.ao_enabled = true; s.ao_on_uv2 = true; s.ao_texture = load("res://art/motel_shade_%s.png" % id); s.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED; s.ao_light_affect = 1.0; made[old] = s
		m.material_override = made[old]
