class_name Mat
## Shared materials.

static var _made := {}

## A model with textures from tools/: name_a, name_n, name_r.
static func baked(id: String, normal := 1.0, detail := "") -> StandardMaterial3D:
	var key := id + str(normal) + detail
	if _made.has(key): return _made[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://art/%s_a.png" % id)
	if ResourceLoader.exists("res://art/%s_n.png" % id):
		m.normal_enabled = true; m.normal_texture = load("res://art/%s_n.png" % id); m.normal_scale = normal
	if ResourceLoader.exists("res://art/%s_r.png" % id):
		var r: Texture2D = load("res://art/%s_r.png" % id)
		m.ao_enabled = true; m.ao_texture = r; m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED; m.ao_light_affect = 0.35
		m.roughness_texture = r; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = 1.0; m.metallic_texture = r; m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_made[key] = m
	return m

static func plain(c: Color, rough := 0.7, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c; m.roughness = rough; m.metallic = metal
	return m

static func glow(c: Color, energy := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r * energy, c.g * energy, c.b * energy)
	return m
