class_name Needs
## Fetches everything a scene is made of in the background, while you are still settling down, so that there is little left to wait for.
## What each scene needs stands in needs_list.gd, which tools/build_needs.py writes.

static var _asked: Array[String] = []
static var _kept: Array[Resource] = []

static func fetch(which: String) -> void:
	drop()
	for f: String in NeedsList.OF.get(which, []):
		if ResourceLoader.exists(f) and ResourceLoader.load_threaded_request(f) == OK: _asked.append(f)

## Returns when all of it is in. The picture goes on meanwhile.
static func ready(tree: SceneTree) -> void:
	var paced := DisplayServer.get_name() != "headless"          # tests without a screen run faster than the clock: there it just waits
	var far := []; var done := 0; Loading.at = maxf(Loading.at, .02)
	for f in _asked:
		while paced and ResourceLoader.load_threaded_get_status(f, far) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await tree.process_frame
		done += 1; Loading.at = Loading.FILES * done / _asked.size()
		var r := ResourceLoader.load_threaded_get(f); if r: _kept.append(r)
	_asked.clear()

## Once the scene stands it holds on to what it uses itself.
static func drop() -> void:
	for f in _asked: if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_LOADED: ResourceLoader.load_threaded_get(f)
	_asked.clear(); _kept.clear()

## For the tool: every file that what stands below this node is made of.
static func of(root: Node) -> Array[String]:
	var out := {}
	for n: Node in root.find_children("*", "", true, false):
		var s: Script = n.get_script(); if s and s.resource_path.begins_with("res://"): out[s.resource_path] = true
		if n.has_meta("needs"): out[n.get_meta("needs")] = true                          # a copy of something no longer knows which file it came out of
		if n is MultiMeshInstance3D and n.multimesh: _add(out, n.multimesh.mesh); _mesh(out, n.multimesh.mesh)
		if n is MeshInstance3D: _add(out, n.mesh); _mesh(out, n.mesh); for i in n.get_surface_override_material_count(): _mat(out, n.get_surface_override_material(i))
		if n is GeometryInstance3D: _mat(out, n.material_override); _mat(out, n.material_overlay)
		if n is Label3D: _add(out, n.font)
		if n is WorldEnvironment and n.environment and n.environment.sky: _mat(out, n.environment.sky.sky_material)
	var r: Array[String] = []; r.assign(out.keys()); r.sort(); return r

static func _add(out: Dictionary, r: Resource) -> void: if r and r.resource_path != "": out[r.resource_path.get_slice("::", 0)] = true
static func _mesh(out: Dictionary, m: Mesh) -> void: if m: for i in m.get_surface_count(): _mat(out, m.surface_get_material(i))
static func _mat(out: Dictionary, m: Material) -> void:
	if m == null: return
	_add(out, m); _mat(out, m.next_pass)
	if m is ShaderMaterial and m.shader:
		_add(out, m.shader)
		for u in m.shader.get_shader_uniform_list(): var v = m.get_shader_parameter(u["name"]); if v is Texture: _add(out, v)
	if m is BaseMaterial3D: for i in BaseMaterial3D.TEXTURE_MAX: _add(out, m.get_texture(i))
