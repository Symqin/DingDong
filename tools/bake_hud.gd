class_name BakeHud
extends RefCounted
## Pembuat awal scenes/ui/hud.tscn dan scenes/ui/tema.tres. Hanya dipakai tools/bake.gd.

const CREAM := Color(0.86, 0.80, 0.68)
var hud := CanvasLayer.new()


func _u(parent: Node, n: Node, title: String) -> Node:
	n.name = title
	parent.add_child(n, true)
	n.unique_name_in_owner = true
	return n


func _theme() -> Theme:
	var t := Theme.new()
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("shadow_offset_x", "Label", 2)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_font_size("font_size", "Label", 28)
	t.set_font_size("font_size", "Button", 38)
	t.set_color("font_color", "Button", CREAM)
	for k in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(k, "Button", Color(1, 0.35, 0.25))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for k: Array in [["background", Color(0, 0, 0, 0.45)], ["fill", CREAM]]:
		var s := StyleBoxFlat.new()
		s.bg_color = k[1]
		t.set_stylebox(k[0], "ProgressBar", s)
	ResourceSaver.save(t, "res://scenes/ui/tema.tres")
	return load("res://scenes/ui/tema.tres")


func _place(c: Control, ax: float, ay: float, off: Vector2, size: Vector2) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.x + size.x
	c.offset_bottom = off.y + size.y
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _label(parent: Node, title: String, px: int, a: Vector2, off: Vector2, size: Vector2, left := false, text := "") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_u(parent, l, title)
	_place(l, a.x, a.y, off, size)
	return l


func _panel(title: String, dim: float, theme: Theme) -> VBoxContainer:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, dim)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.theme = theme
	bg.visible = title == "MenuUtama"
	_u(hud, bg, title)
	var v := VBoxContainer.new()
	v.name = "Isi"
	v.anchor_left = 0.08
	v.anchor_right = 0.5
	v.anchor_top = 0.18
	v.anchor_bottom = 0.9
	v.add_theme_constant_override("separation", 14)
	bg.add_child(v)
	return v


func _text(v: Node, title: String, s: String, px: int, col := CREAM) -> void:
	var l := Label.new()
	l.text = s
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", px)
	if col != CREAM:
		l.add_theme_color_override("font_color", col)
	_u(v, l, title)


func _gap(v: Node, h: float) -> void:
	var c := Control.new()
	c.name = "Jarak"
	c.custom_minimum_size.y = h
	v.add_child(c, true)


func _button(v: Node, title: String, text: String) -> void:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_u(v, b, title)


func _slider(v: Node, title: String, text: String, lo: float, hi: float) -> void:
	_text(v, "Label" + title, text, 28)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.custom_minimum_size = Vector2(420, 34)
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_u(v, s, title)


func make() -> void:
	hud.name = "Hud"
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.set_script(load("res://scripts/hud.gd"))
	var theme := _theme()
	var post := ShaderMaterial.new()
	post.shader = load("res://shaders/post.gdshader")
	var pr := ColorRect.new()
	pr.material = Mats._keep("efek_layar", post)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pr.set_anchors_preset(Control.PRESET_FULL_RECT)
	_u(hud, pr, "EfekLayar")
	var g := Control.new()
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.theme = theme
	_u(hud, g, "Permainan")
	var dot := ColorRect.new()
	_u(g, dot, "TitikBidik")
	_place(dot, 0.5, 0.5, Vector2(-2, -2), Vector2(4, 4))
	_label(g, "Petunjuk", 30, Vector2(0.5, 0.6), Vector2(-600, 0), Vector2(1200, 50))
	_label(g, "Takarir", 34, Vector2(0.5, 0.82), Vector2(-650, 0), Vector2(1300, 110))
	_label(g, "Tujuan", 26, Vector2.ZERO, Vector2(48, 40), Vector2(900, 40), true)
	_label(g, "Barang", 24, Vector2.ZERO, Vector2(48, 78), Vector2(900, 40), true).modulate.a = 0.7
	var i := 0
	for k: String in ["Senter", "Tenaga", "Napas"]:
		var c := Control.new()
		_u(g, c, "Bar" + k)
		_place(c, 0.0, 1.0, Vector2(48, -70 - i * 34), Vector2(310, 30))
		var l := Label.new()
		l.name = "Nama"
		l.text = k
		l.add_theme_font_size_override("font_size", 20)
		c.add_child(l)
		var b := ProgressBar.new()
		b.name = "Nilai"
		b.max_value = 1.0
		b.step = 0.001
		b.value = 1.0
		b.show_percentage = false
		b.position = Vector2(102, 12)
		b.size = Vector2(200, 8)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(b)
		i += 1
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_u(hud, black, "Hitam")
	var v := _panel("MenuUtama", 0.0, theme)
	_text(v, "Judul", "DING DONG", 120)
	_text(v, "Semboyan", "Jangan bukakan pintu.", 32, Color(0.78, 0.26, 0.18))
	_gap(v, 28)
	_button(v, "TombolMulai", "Mulai")
	_button(v, "TombolPengaturan", "Pengaturan")
	_button(v, "TombolKeluar", "Keluar")
	_gap(v, 22)
	_text(v, "BantuanKontrol", "WASD jalan · Shift lari · Ctrl jongkok · E pakai · Q senter\nSpasi tahan napas saat sembunyi · Esc jeda\nPaling seram dengan headphone.", 22, Color(0.7, 0.66, 0.57))
	v = _panel("Jeda", 0.72, theme)
	_text(v, "JudulJeda", "Jeda", 84)
	_button(v, "TombolLanjut", "Lanjut")
	_button(v, "TombolPengaturanJeda", "Pengaturan")
	_button(v, "TombolMenuJeda", "Menu utama")
	v = _panel("Pengaturan", 0.82, theme)
	_text(v, "JudulPengaturan", "Pengaturan", 72)
	_slider(v, "Sensitivitas", "Sensitivitas mouse", 0.2, 3.0)
	_slider(v, "Volume", "Volume", 0.0, 1.0)
	_button(v, "TombolGrafis", "Grafis: Tinggi")
	_button(v, "TombolLayar", "Layar: Jendela")
	_button(v, "TombolKembali", "Kembali")
	v = _panel("Akhir", 1.0, theme)
	_text(v, "JudulAkhir", "KETEMU", 92, Color(0.80, 0.20, 0.14))
	_text(v, "TeksAkhir", "Teks akhir cerita.", 32)
	_gap(v, 28)
	_button(v, "TombolUlang", "Coba lagi")
	_button(v, "TombolMenuAkhir", "Menu utama")
	Bake.save(hud, "res://scenes/ui/hud.tscn")
