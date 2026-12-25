@tool
extends EditorPlugin
## Godot's own OpenXR support adds the loader and the standard entries. This adds the ones Meta asks for.

var _export := QuestExport.new()

func _enter_tree() -> void: add_export_plugin(_export)
func _exit_tree() -> void: remove_export_plugin(_export)

class QuestExport extends EditorExportPlugin:
	func _get_name() -> String: return "quest_app"
	func _supports_platform(platform: EditorExportPlatform) -> bool: return platform is EditorExportPlatformAndroid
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
	func _get_android_manifest_activity_element_contents(_p: EditorExportPlatform, _d: bool) -> String:
		return """
	<intent-filter>
		<action android:name="android.intent.action.MAIN" />
		<category android:name="com.oculus.intent.category.VR" />
	</intent-filter>
"""
