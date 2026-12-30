@tool
extends EditorPlugin
## Godot's own OpenXR support adds the loader and the standard entries. This adds the ones Meta asks for.

var _export := QuestExport.new()

func _enter_tree() -> void: add_export_plugin(_export)
func _exit_tree() -> void: remove_export_plugin(_export)

class QuestExport extends EditorExportPlugin:
	func _get_name() -> String: return "quest_app"
	func _supports_platform(platform: EditorExportPlatform) -> bool: return platform is EditorExportPlatformAndroid
	## Godot says that head tracking is optional, and Meta wants it required. The same entry twice in one file stops the
	## build, but the project's base file may hold it as well: when Android joins the two, "required" wins.
	func _export_begin(_f: PackedStringArray, _d: bool, _path: String, _flags: int) -> void:
		var at := "res://android/build/src/main/AndroidManifest.xml"
		var s := FileAccess.get_file_as_string(at)
		if s.is_empty() or s.contains("android.hardware.vr.headtracking"): return
		var f := FileAccess.open(at, FileAccess.WRITE)
		f.store_string(s.replace("<application", "<uses-feature android:name=\"android.hardware.vr.headtracking\" android:required=\"true\" android:version=\"1\" />\n\n    <application"))
		f.close()
	func _get_android_manifest_element_contents(_p: EditorExportPlatform, _d: bool) -> String:
		return """
	<uses-feature android:name="oculus.software.handtracking" android:required="false" />
	<uses-permission android:name="com.oculus.permission.HAND_TRACKING" />
"""
	func _get_android_manifest_application_element_contents(_p: EditorExportPlatform, _d: bool) -> String:
		return """
	<meta-data android:name="com.oculus.supportedDevices" android:value="quest2|questpro|quest3|quest3s" />
	<meta-data android:name="com.oculus.handtracking.version" android:value="V2.0" />
	<meta-data android:name="com.oculus.handtracking.frequency" android:value="HIGH" />
"""
	## The first line promises that the game copes with the headset's own menu lying over it: see rest() in core/player.gd.
	func _get_android_manifest_activity_element_contents(_p: EditorExportPlatform, _d: bool) -> String:
		return """
	<meta-data android:name="com.oculus.vr.focusaware" android:value="true" />
	<intent-filter>
		<action android:name="android.intent.action.MAIN" />
		<category android:name="com.oculus.intent.category.VR" />
	</intent-filter>
"""
