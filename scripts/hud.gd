class_name Hud
extends CanvasLayer
## Perilaku antarmuka. Tampilan dan teksnya ada di scenes/ui/hud.tscn dan scenes/ui/tema.tres.

signal start_pressed
signal retry_pressed
signal menu_pressed

const LOW := Color(1.0, 0.25, 0.15)

var playing := false
var _sub_id := 0
var _back_to := "menu"
@onready var post: ShaderMaterial = %EfekLayar.material
@onready var _black: ColorRect = %Hitam
@onready var _panels := {menu = %MenuUtama, pause = %Jeda, options = %Pengaturan, help = %CaraMain, end = %Akhir}


func _ready() -> void:
	for b: Button in find_children("*", "Button", true, false):
		b.pressed.connect(func() -> void: Sfx.play("click", -6))
		b.mouse_entered.connect(b.grab_focus)
	%TombolMulai.pressed.connect(func() -> void: start_pressed.emit())
	%TombolPengaturan.pressed.connect(_open_options.bind("menu"))
	%TombolTanya.pressed.connect(_open_help.bind("menu"))
	%TombolTanyaJeda.pressed.connect(_open_help.bind("pause"))
	%TombolTutup.pressed.connect(func() -> void: show_panel(_back_to))
	%TombolKeluar.pressed.connect(func() -> void: get_tree().quit())
	%TombolLanjut.pressed.connect(set_paused.bind(false))
	%TombolPengaturanJeda.pressed.connect(_open_options.bind("pause"))
	%TombolMenuJeda.pressed.connect(func() -> void: menu_pressed.emit())
	%TombolUlang.pressed.connect(func() -> void: retry_pressed.emit())
	%TombolMenuAkhir.pressed.connect(func() -> void: menu_pressed.emit())
	%Sensitivitas.value = Game.sensitivity
	%Sensitivitas.value_changed.connect(func(x: float) -> void: Game.sensitivity = x)
	%Volume.value = Game.volume
	%Volume.value_changed.connect(func(x: float) -> void:
		Game.volume = x
		Game.apply_settings())
	%TombolGrafis.pressed.connect(func() -> void:
		Game.high_quality = not Game.high_quality
		_refresh_options())
	%TombolLayar.pressed.connect(func() -> void:
		Game.fullscreen = not Game.fullscreen
		_refresh_options())
	for b: Button in [%TombolBahasa, %TombolBahasaMenu]:
		b.pressed.connect(func() -> void:
			Game.next_language()
			_refresh_options())
	%TombolKembali.pressed.connect(func() -> void:
		Game.save_settings()
		show_panel(_back_to))
	for l: Label in [%Petunjuk, %Takarir, %Tujuan, %Barang]:
		l.text = ""
	if Game.touch:
		_touch_layout()
		get_tree().root.size_changed.connect(_touch_layout)
	_refresh_options()
	show_panel("")


## Susunan untuk HP: tulisan lebih besar, bar pindah ke atas supaya tidak tertutup stik, dan hindari poni layar.
func _touch_layout() -> void:
	get_tree().root.content_scale_factor = 1.2
	%TombolLayar.visible = false
	%Tombol2.visible = false
	%TombolSentuh.visible = true
	%LabelSensitivitas.text = "Kecepatan melihat"
	%Takarir.offset_left = -440.0
	%Takarir.offset_right = 440.0
	for s: Control in [%Sensitivitas, %Volume]:
		s.custom_minimum_size.y = 58
	var y := 150.0
	for b: Control in [%BarSenter, %BarTenaga, %BarNapas]:
		b.anchor_top = 0.0
		b.anchor_bottom = 0.0
		b.offset_top = y
		b.offset_bottom = y + 30.0
		y += 34.0
	var view := get_viewport().get_visible_rect().size
	%Kertas.scale = Vector2.ONE * minf(1.0, (view.y - 100.0) / 960.0)
	if OS.has_feature("mobile"):
		var win := Vector2(DisplayServer.window_get_size())
		var safe := DisplayServer.get_display_safe_area()
		%Permainan.offset_left = safe.position.x / win.x * view.x
		%Permainan.offset_right = -maxf(0.0, win.x - safe.end.x) / win.x * view.x


func _open_options(from: String) -> void:
	_back_to = from
	show_panel("options")


func _open_help(from: String) -> void:
	_back_to = from
	show_panel("help")


func _refresh_options() -> void:
	Game.apply_settings()
	%TombolGrafis.text = tr("Grafis: Tinggi" if Game.high_quality else "Grafis: Rendah")
	%TombolLayar.text = tr("Layar: Penuh" if Game.fullscreen else "Layar: Jendela")
	for b: Button in [%TombolBahasa, %TombolBahasaMenu]:
		b.text = "Bahasa / Language: " + Game.LANGUAGES[Game.language]


func show_panel(n: String) -> void:
	for k: String in _panels:
		_panels[k].visible = k == n
	if n != "":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		for b in _panels[n].find_children("*", "Button", true, false):
			if b.visible:
				b.grab_focus()
				break


func play_mode(v: bool) -> void:
	playing = v
	%Permainan.visible = v
	if v:
		show_panel("")
		Game.capture_mouse()


func set_paused(v: bool) -> void:
	get_tree().paused = v
	%KontrolSentuh.reset()
	if v:
		show_panel("pause")
	else:
		show_panel("")
		Game.capture_mouse()


func _input(e: InputEvent) -> void:
	if %CaraMain.visible and e.is_action_pressed("pause"):
		show_panel(_back_to)
		get_viewport().set_input_as_handled()
		return
	if playing and e.is_action_pressed("pause"):
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


## Tombol Kembali di Android.
func _go_back() -> void:
	if %CaraMain.visible or %Pengaturan.visible:
		show_panel(_back_to)
	elif playing:
		set_paused(not get_tree().paused)
	elif %MenuUtama.visible:
		get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and playing and is_inside_tree() and not OS.has_feature("no_autopause") and not get_tree().root.has_meta("testing"):
		set_paused(true)


func show_end(title: String, text: String, retry: String) -> void:
	playing = false
	%Permainan.visible = false
	%JudulAkhir.text = title
	%TeksAkhir.text = text
	%TombolUlang.visible = retry != ""
	%TombolUlang.text = retry
	show_panel("end")


func goal(s: String) -> void:
	%Tujuan.text = s


func items(s: String) -> void:
	%Barang.text = s


func say(s: String, sec := 4.0) -> void:
	_sub_id += 1
	var id := _sub_id
	%Takarir.text = s
	%Takarir.modulate.a = 1.0
	await get_tree().create_timer(sec, false).timeout
	if id == _sub_id and is_inside_tree():
		create_tween().tween_property(%Takarir, "modulate:a", 0.0, 0.6)


func fade(to: float, sec: float) -> void:
	var t := create_tween()
	t.tween_property(_black, "color:a", to, sec)
	await t.finished


func peeping(v: bool) -> void:
	post.set_shader_parameter("peep", 1.0 if v else 0.0)
	%TitikBidik.visible = not v


func track(p: Player) -> void:
	post.set_shader_parameter("danger", p.danger)
	post.set_shader_parameter("threat", p.threat)
	post.set_shader_parameter("beat", p.beat)
	%Petunjuk.text = ("" if Game.touch else "[E] Keluar    [Spasi] Tahan napas") if p.spot else (p.target.text() if p.target else "")
	%TitikBidik.color.a = 0.9 if p.target else 0.35
	if Game.touch:
		%KontrolSentuh.track(p)
	_bar(%BarSenter, p.battery, p.has_torch)
	_bar(%BarTenaga, p.stamina, p.stamina < 0.99)
	_bar(%BarNapas, p.breath, p.spot != null)


func _bar(b: Control, v: float, vis: bool) -> void:
	b.visible = vis
	var p: ProgressBar = b.get_node("Nilai")
	p.value = v
	p.self_modulate = Color.WHITE if v > 0.25 else LOW
