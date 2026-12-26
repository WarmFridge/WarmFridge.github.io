extends SceneTree
## Adds the seam from tools/build_shoulders.py to art/sleeve_poses.res, as two more rows.   godot --headless --path . --xr-mode off -s tools/build_shoulder_seam.gd -- seam.bin
func _initialize() -> void:
	var old: Texture2D = load("res://art/sleeve_poses.res"); var img := old.get_image(); var tall: int = int(old.get_meta("rows")) * 2 * (old.get_meta("angles") as Array).size(); var b := FileAccess.get_file_as_bytes(OS.get_cmdline_user_args()[0]); var d := img.get_data().slice(0, img.get_width() * tall * 8); d.append_array(b)
	var tex := ImageTexture.create_from_image(Image.create_from_data(img.get_width(), tall + 2, false, Image.FORMAT_RGBAH, d)); tex.set_meta("angles", old.get_meta("angles")); tex.set_meta("rows", old.get_meta("rows")); tex.set_meta("seam", tall)
	print("poses ", tex.get_size(), " ", ResourceSaver.save(tex, "res://art/sleeve_poses.res", ResourceSaver.FLAG_COMPRESS)); quit()
