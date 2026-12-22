class_name Mats
## Pustaka material prosedural (tanpa berkas gambar).

static var _c := {}
static var reuse := false   # pakai material yang ada, jangan timpa suntingan


static func _keep(key: String, r: Resource, dir := "materials", ext := "tres") -> Resource:
	var path := "res://%s/%s.%s" % [dir, key, ext]
	if reuse and ResourceLoader.exists(path):
		return load(path)
	ResourceSaver.save(r, path)
	r.take_over_path(path)
	return r


static func noise() -> Texture2D:
	if not _c.has("noise"):
		var f := FastNoiseLite.new()
		f.seed = 7
		f.frequency = 0.012
		f.fractal_octaves = 5
		var img := f.get_seamless_image(512, 512)
		img.generate_mipmaps()
		_c["noise"] = _keep("noise", ImageTexture.create_from_image(img), "textures", "res")
	return _c["noise"]


static func shader(key: String, file: String, params := {}) -> ShaderMaterial:
	if not _c.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % file)
		m.set_shader_parameter("noise", noise())
		for k: String in params:
			m.set_shader_parameter(k, params[k])
		_c[key] = _keep(key, m)
	return _c[key]


static func wall() -> ShaderMaterial: return shader("tembok", "wall")
static func outer() -> ShaderMaterial:
	return shader("tembok_luar", "wall", {upper = Color(0.42, 0.41, 0.36), lower = Color(0.2, 0.19, 0.17), split = 0.7})
static func ceiling() -> ShaderMaterial:
	return shader("plafon", "wall", {upper = Color(0.36, 0.34, 0.29), lower = Color(0.36, 0.34, 0.29), split = -9.0})
static func tile() -> ShaderMaterial: return shader("tegel", "tile")
static func wood() -> ShaderMaterial: return shader("kayu", "wood")
static func dark_wood() -> ShaderMaterial:
	return shader("kayu_gelap", "wood", {tint = Color(0.27, 0.15, 0.09), gloss = 0.62})
static func paint_wood() -> ShaderMaterial:
	return shader("kayu_cat", "wood", {tint = Color(0.21, 0.36, 0.32), gloss = 0.45, grain = 0.3})
static func cloth(key: String, col: Color, dirt := 0.35, sway := 0.0) -> ShaderMaterial:
	return shader("kain_" + key, "cloth", {tint = col, dirt = dirt, sway = sway})


static func flat(col: Color, rough := 0.7, metal := 0.0) -> StandardMaterial3D:
	var key := "f%s%s%s" % [col.to_html(), rough, metal]
	if not _c.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		if metal > 0.0:
			m.roughness_texture = noise()
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 2.0
		_c[key] = _keep("%s_%s" % ["logam" if metal > 0.0 else "polos", col.to_html(false) + "_" + str(roundi(rough * 100))], m)
	return _c[key]


static func glow(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


static func glass() -> StandardMaterial3D:
	if not _c.has("glass"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.35, 0.45, 0.55, 0.16)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.12
		m.metallic_specular = 0.7
		_c["glass"] = _keep("kaca", m)
	return _c["glass"]
