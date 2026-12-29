class_name Warm
## Gets a scene ready behind a black screen. The graphics driver only prepares a material the first time it is really drawn, and again
## for every mix of lamps that falls on it, so whatever turns up late stops the picture for a moment, just when something happens.
## A lamp that only starts or stops throwing shadows later on has to say so: set_meta("both", true).
## Here everything is drawn once, a few things at a time, hidden or not, under every mix of lamps the scene can have.

const AT_ONCE := 10                       # new things per frame
static var skip := false                  # --cold, when only a picture is wanted

static func scene(root: Node3D, p: Player) -> void:
	if DisplayServer.get_name() == "headless" or skip: return
	var t0 := Time.get_ticks_msec(); var tree := root.get_tree(); var mode := root.process_mode; root.process_mode = Node.PROCESS_MODE_DISABLED; p.dark(1.0)
	for _i in 2: await tree.process_frame          # whatever the scene has just thrown away has to be gone before anything is counted
	if not is_instance_valid(root) or not root.is_inside_tree(): return
	var RS := RenderingServer; var groups := {}; var all: Array[GeometryInstance3D] = []; var lamps := {}; var few: Array = []; var both: Array = []
	for n: Node in root.find_children("*", "VisualInstance3D", true, false) + p.find_children("*", "VisualInstance3D", true, false):
		if n is Light3D:
			var k := [n is OmniLight3D, n is SpotLight3D, n.shadow_enabled]
			if not lamps.has(k): lamps[k] = []
			lamps[k].append(n)
			if n.has_meta("both"): both.append(n)
		elif n is GeometryInstance3D:
			if p.is_ancestor_of(n) and n.material_override is ShaderMaterial and (n.material_override as ShaderMaterial).render_priority == 126: continue      # your eyelids stay shut
			all.append(n); var k := _kind(n)
			if not groups.has(k): groups[k] = []
			groups[k].append(n)
			if n is MultiMeshInstance3D and n.multimesh and n.multimesh.visible_instance_count == 0 and n.multimesh.instance_count > 0: few.append(n.multimesh); n.multimesh.visible_instance_count = 1
	var one: Array = groups.values().map(func(g): return g[0])
	for g in all: RS.instance_set_visible(g.get_instance(), false)
	for g in one: RS.instance_set_ignore_culling(g.get_instance(), true)
	var kinds: Array = lamps.keys()
	if Snd.trace: print("TO WARM %d kinds, lamps %s" % [one.size(), kinds])
	var turns := _mixes(kinds); if both.size() > 0: turns.append([]); turns.append_array(_mixes(kinds))
	Loading.at = Loading.BUILT
	for q in turns.size():
		var mix: Array = turns[q]
		if both.size() > 0 and q == _mixes(kinds).size():
			for l in both: if is_instance_valid(l): l.shadow_enabled = not l.shadow_enabled
			continue
		for k in kinds:
			for l in lamps[k]: if is_instance_valid(l): _reach(l, k in mix)
		for i in range(0, one.size(), AT_ONCE):
			Loading.at = lerpf(Loading.BUILT, 1.0, (q + float(i) / one.size()) / turns.size())
			for j in range(maxi(i - AT_ONCE, 0), one.size()):
				if is_instance_valid(one[j]): RS.instance_set_visible(one[j].get_instance(), j >= i and j < i + AT_ONCE)
			await tree.process_frame
			if not is_instance_valid(root) or not root.is_inside_tree(): return
	for l in both: if is_instance_valid(l): l.shadow_enabled = not l.shadow_enabled
	for k in kinds: for l in lamps[k]: if is_instance_valid(l) and l.has_meta("was"): _put_back(l)
	for g in all: if is_instance_valid(g): RS.instance_set_visible(g.get_instance(), g.is_visible_in_tree())
	for g in one: if is_instance_valid(g): RS.instance_set_ignore_culling(g.get_instance(), false)
	for m: MultiMesh in few: m.visible_instance_count = 0
	root.process_mode = mode
	if Snd.trace: print("WARM %d kinds, %d mixes of lamps %s, %d ms" % [one.size(), turns.size(), kinds, Time.get_ticks_msec() - t0])

## Things that look alike to the driver share one turn.
static func _kind(g: GeometryInstance3D) -> Array:
	var a := [g.get_class(), g.cast_shadow]
	if g.material_override: a.append(g.material_override.get_rid())
	elif g is MeshInstance3D and g.mesh:
		for i in g.mesh.get_surface_count(): var m: Material = g.get_active_material(i); a.append(m.get_rid() if m else RID())
	elif g is MultiMeshInstance3D and g.multimesh and g.multimesh.mesh: a.append(g.multimesh.mesh.get_rid())
	else: a.append(g.get_instance_id())
	if g is MeshInstance3D: a.append(g.skin != null); a.append(g.mesh.surface_get_format(0) if g.mesh is ArrayMesh and g.mesh.get_surface_count() > 0 else 0)
	return a

## Every mix of the lamps without shadows. The ones with shadows are drawn in a round of their own, whatever else there is, so they can always be on.
static func _mixes(kinds: Array) -> Array:
	var out := []; var plain := kinds.filter(func(k): return not k[2]); var deep := kinds.filter(func(k): return k[2])
	for bits in range((1 << plain.size()) - 1, -1, -1):
		var m := deep.duplicate(); for i in plain.size(): if bits & (1 << i): m.append(plain[i])
		out.append(m)
	return out

static func _reach(l: Light3D, on: bool) -> void:
	if not l.has_meta("was"): l.set_meta("was", [l.light_energy, l.get_param(Light3D.PARAM_RANGE), l.get_param(Light3D.PARAM_SPOT_ANGLE), l.light_cull_mask])
	RenderingServer.instance_set_visible(l.get_instance(), on)
	if not on: return
	l.light_energy = 1.0; l.light_cull_mask = 0xFFFFF
	if l is DirectionalLight3D: return
	l.set_param(Light3D.PARAM_RANGE, 4000.0)
	if l is SpotLight3D: l.set_param(Light3D.PARAM_SPOT_ANGLE, 80.0); RenderingServer.instance_set_transform(l.get_instance(), Transform3D(Basis.IDENTITY, l.global_position + Vector3(0, 0, 1500)))

static func _put_back(l: Light3D) -> void:
	var was: Array = l.get_meta("was"); l.remove_meta("was"); l.light_energy = was[0]; l.set_param(Light3D.PARAM_RANGE, was[1]); l.set_param(Light3D.PARAM_SPOT_ANGLE, was[2]); l.light_cull_mask = was[3]
	RenderingServer.instance_set_transform(l.get_instance(), l.global_transform); RenderingServer.instance_set_visible(l.get_instance(), l.is_visible_in_tree())
