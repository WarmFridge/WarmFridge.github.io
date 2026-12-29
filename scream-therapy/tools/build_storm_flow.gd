extends SceneTree
# puts the maps of tools/build_storm_flow.py where the game finds them
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var im := Image.create_from_data(340, 416, false, Image.FORMAT_RGBAH, FileAccess.get_file_as_bytes(a[0] + ".flow")); ResourceSaver.save(ImageTexture.create_from_image(im), "res://art/storm_flow.res", ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(Image.create_from_data(85, 104, false, Image.FORMAT_RF, FileAccess.get_file_as_bytes(a[0] + ".solid")), "res://art/storm_solid.res", ResourceSaver.FLAG_COMPRESS); quit()
