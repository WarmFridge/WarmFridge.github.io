extends SceneTree
# Builds openxr_action_map.tres with only what the game uses.
func _init() -> void:
	var map := OpenXRActionMap.new()
	var s := OpenXRActionSet.new(); s.resource_name = "godot"; s.localized_name = "Pick Your Phobia"
	var top := PackedStringArray(["/user/hand/left", "/user/hand/right"]); var a := {}
	for d in [["trigger", "Trigger", OpenXRAction.OPENXR_ACTION_FLOAT], ["grip", "Grip", OpenXRAction.OPENXR_ACTION_FLOAT], ["by_button", "B or Y", OpenXRAction.OPENXR_ACTION_BOOL], ["grip_pose", "Grip pose", OpenXRAction.OPENXR_ACTION_POSE], ["haptic", "Haptic", 4]]:
		var x := OpenXRAction.new(); x.resource_name = d[0]; x.localized_name = d[1]; x.action_type = d[2]; x.toplevel_paths = top
		s.add_action(x); a[d[0]] = x
	map.add_action_set(s)
	for prof in ["/interaction_profiles/oculus/touch_controller", "/interaction_profiles/meta/touch_controller_plus", "/interaction_profiles/facebook/touch_controller_pro", "/interaction_profiles/khr/simple_controller"]:
		var q := OpenXRInteractionProfile.new(); q.interaction_profile_path = prof
		var simple: bool = prof.contains("simple"); var b := []
		for hand in ["left", "right"]:
			var h: String = "/user/hand/" + hand
			var list := [["grip_pose", "/input/grip/pose"], ["haptic", "/output/haptic"]]
			if simple: list += [["trigger", "/input/select/click"], ["by_button", "/input/menu/click"]]
			else: list += [["trigger", "/input/trigger/value"], ["grip", "/input/squeeze/value"], ["by_button", "/input/y/click" if hand == "left" else "/input/b/click"]]
			for l in list:
				var i := OpenXRIPBinding.new(); i.action = a[l[0]]; i.binding_path = h + l[1]; b.append(i)
		q.bindings = b; map.add_interaction_profile(q)
	print("saved ", ResourceSaver.save(map, "res://openxr_action_map.tres")); quit()
