class_name Main
extends Node3D
## Sutradara: menu, tiga babak, dan semua akhir cerita. Semua node ada di scenes/main.tscn.

signal ended(id: String)

const FUSE := preload("res://scenes/items/sekring.tscn")
const BATTERY := preload("res://scenes/items/baterai.tscn")
const KEY := preload("res://scenes/items/kunci.tscn")
const TORCH := preload("res://scenes/items/senter.tscn")

var act := 0
var fuses := 0
var _warned := false   # kalimat peringatan pertama saat Tamu mendekat
var fitted := 0
var has_key := false
var over := false
var fuse_nodes: Array[Touch] = []
var key_node: Touch
var torch_node: Touch
var _bell_rung := false
var _peeped := false
var _busy := false
var _flash := 0.0
var _next_thunder := 9.0
var _t := 0.0
@onready var house: House = $Rumah
@onready var player: Player = $Pemain
@onready var guest: Guest = $Tamu
@onready var hud: Hud = $Antarmuka
@onready var env: Environment = $Lingkungan.environment
@onready var moon: DirectionalLight3D = $Bulan
@onready var menu_cam: Camera3D = $KameraMenu
@onready var peep_cam: Camera3D = $KameraLubangPintu
@onready var _menu_light: SpotLight3D = $LampuMenu
@onready var _moon_base := moon.light_energy
@onready var _sky := env.background_color


func _ready() -> void:
	house.set_candles(false)
	house.tv_touch.on_use = _tv_off
	house.fuse_touch.on_use = _use_fuse_box
	house.front_touch.on_use = _front_use
	house.front_touch.on_alt = _front_open
	house.back_touch.prompt = "Buka pintu belakang"
	house.back_touch.on_use = _back_use
	guest.caught.connect(_caught)
	hud.start_pressed.connect(func() -> void: start(1))
	hud.retry_pressed.connect(func() -> void: _reload(maxi(1, act)))
	hud.menu_pressed.connect(func() -> void: _reload(0))
	Game.settings_changed.connect(_quality)
	_quality()
	var rain := Sfx.play("rain", -19)
	rain.bus = "Master"
	Sfx.play("drone", -17).bus = "Master"
	if Game.checkpoint > 0:
		start(Game.checkpoint)
	else:
		_show_menu()


func _quality() -> void:
	var hi := Game.high_quality
	env.volumetric_fog_enabled = hi
	env.ssao_enabled = hi
	get_viewport().scaling_3d_scale = 1.0 if hi else (0.6 if OS.has_feature("mobile") else 0.7)
	for c in house.candles:
		c.light.shadow_enabled = hi


func _show_menu() -> void:
	hud.play_mode(false)
	hud.show_panel("menu")
	house.set_time(23.75)
	house.power = 0.0
	house.set_tv(false)
	# Posisi Tamu, kamera, dan lampu menu diatur di scenes/main.tscn.
	menu_cam.make_current()
	hud.fade(0.0, 2.5)


func _reload(checkpoint: int) -> void:
	Game.checkpoint = checkpoint
	get_tree().paused = false
	Sfx.stop_all()
	get_tree().reload_current_scene()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, false).timeout


func start(from: int) -> void:
	hud.play_mode(true)
	_menu_light.visible = false
	hud._black.color.a = 1.0
	player.cam.make_current()
	guest.visible = false
	guest.position = Vector3(3, 0, -30)
	house.set_porch(true)
	if from <= 1:
		_act_one()
	else:
		player.has_torch = true
		player.global_position = Vector3(3.2, 0.05, 9.4)
		player.face(0)
		player.control = true
		house.set_tv(false)
		_blackout_state()
		if from == 2:
			_act_two()
		else:
			fitted = 3
			_act_three()
	hud.fade(0.0, 1.6)


# --- Babak 1: ding dong --------------------------------------------------------

func _act_one() -> void:
	act = 1
	house.power = 1.0
	house.set_tv(true)
	house.set_time(23.75)
	player.global_position = Vector3(13.0, 0.05, 9.0)
	player.face(deg_to_rad(20))
	player.control = true
	_place_torch()
	house.front_touch.prompt = "Periksa pintu"
	hud.goal("Matikan TV di ruang keluarga")
	await _wait(1.5)
	hud.say("Pesan Ibu: \"Ibu pulang jam tiga. Jangan bukakan pintu untuk siapa pun.\"", 6.0)


func _tv_off() -> void:
	if act != 1 or _bell_rung:
		return
	house.set_tv(false)
	Sfx.play("click", -4)
	hud.goal("")
	await _wait(2.2)
	_bell_rung = true
	Sfx.at("bell", Vector3(3, 2, 11.5), 6.0)
	guest.position = Vector3(3, 0, 13.35)
	guest.rotation.y = 0.0
	guest.visible = true
	house.front_touch.prompt = "Intip"
	house.front_touch.alt_prompt = "Bukakan pintu"
	await _wait(2.6)
	hud.say("Bel? Hampir tengah malam begini...", 3.5)
	hud.goal("Lihat siapa di pintu depan")


func _front_use() -> void:
	if _busy or over:
		return
	if act == 1 and _bell_rung and not _peeped:
		_peep()
	elif act == 1 and not _bell_rung:
		hud.say("Terkunci. Ibu bilang jangan dibuka.", 2.5)
	else:
		hud.say("Kuncinya macet. Dari luar, ada yang menahan gagangnya.", 3.0)


func _peep() -> void:
	_busy = true
	_peeped = true
	house.front_touch.alt_prompt = ""
	player.control = false
	hud.goal("")
	hud.peeping(true)
	peep_cam.make_current()
	await _wait(2.4)
	hud.say("\"Kamu sendirian, kan? Main petak umpet, yuk.\"", 3.4)
	Sfx.play("knock", -6)
	var tw := create_tween()
	tw.tween_property(guest, "position:z", 12.85, 2.6).set_trans(Tween.TRANS_SINE)
	await tw.finished
	await _wait(0.5)
	house.set_porch(false)
	Sfx.play("click", 0)
	await _wait(0.7)
	guest.visible = false
	house.set_porch(true)
	await _wait(1.3)
	hud.peeping(false)
	player.cam.make_current()
	hud.say("Tidak ada siapa-siapa.", 2.0)
	await _wait(2.4)
	_blackout()


func _blackout() -> void:
	for i in 5:
		house.power = 0.15 if i % 2 == 0 else 0.9
		await _wait(0.09)
	Sfx.play("power", -2)
	_blackout_state()
	_lightning()
	await _wait(1.6)
	Sfx.at("giggle", Vector3(8, 1.2, 6), 2.0)
	hud.say("Tawa itu... dari DALAM rumah.", 3.5)
	player.control = true
	_busy = false
	if player.has_torch:
		_act_two()
	else:
		hud.goal("Ambil senter di meja ruang tamu")


func _blackout_state() -> void:
	house.power = 0.0
	house.set_porch(false)
	house.set_candles(true)
	house.front_touch.prompt = "Periksa pintu"
	house.front_touch.alt_prompt = ""


func _place_torch() -> void:
	torch_node = _item(TORCH, house.torch_spot, func() -> void:
		player.has_torch = true
		player.set_torch(true)
		torch_node.queue_free()
		Sfx.play("pickup", -8)
		if act == 1 and _peeped and not _busy:
			_act_two())


func _front_open() -> void:
	if act != 1 or not _bell_rung or _peeped or _busy or over:
		return
	over = true
	player.control = false
	hud.goal("")
	Sfx.play("door_open1", -2, 0.75)
	guest.position = Vector3(3, 0, 12.75)
	var tw := create_tween()
	tw.tween_property(house.front_leaf, "rotation:y", deg_to_rad(105), 2.6).set_trans(Tween.TRANS_SINE)
	_look_at(guest.position + Vector3.UP * 1.3, 1.6)
	await tw.finished
	await _wait(1.2)
	hud.say("\"Kamu membukakan pintu... Tidak ada yang pernah membukakan pintu.\"", 4.5)
	await _wait(5.0)
	hud.say("\"Kalau begitu, sekarang giliranmu yang jaga.\"", 3.5)
	await _wait(3.0)
	Sfx.play("bell", 0)
	await hud.fade(1.0, 1.5)
	_finish("secret", "GILIRANMU", "Akhir rahasia. Pita merah itu pas di lehermu.\nBesok malam, kamu yang akan menekan bel.", "Ulang dari awal")


# --- Babak 2: aku masuk -------------------------------------------------------

func _act_two() -> void:
	act = 2
	Game.checkpoint = 2
	house.set_time(24.5)
	_spawn_fuses()
	_spawn_batteries()
	_refresh()
	await _wait(1.0)
	hud.say("Sekringnya putus. Tiga sekring cadangan ada di rumah ini, kotaknya di gudang.", 5.0)
	await _wait(6.0)
	if over:
		return
	hud.say("\"Satu... dua... tiga... aku cari, ya.\"", 3.5)
	_release_guest()


func _release_guest() -> void:
	# Muncul di ruangan yang jauh dari pemain.
	var best := Vector3.ZERO
	for r: String in house.rooms:
		var p: Vector3 = house.rooms[r]
		if p.distance_to(player.global_position) > best.distance_to(player.global_position) or best == Vector3.ZERO:
			best = p
	guest.wake(best)


func _item(scene: PackedScene, pos: Vector3, fn: Callable) -> Touch:
	var t: Touch = scene.instantiate()
	t.on_use = fn
	add_child(t)
	t.global_position = pos
	return t


func _spawn_fuses() -> void:
	var spots := house.fuse_spots.duplicate()
	spots.shuffle()
	for i in 3:
		fuse_nodes.append(_item(FUSE, spots[i] + Vector3(0, 0.02, 0), func() -> void:
			var me := fuse_nodes[i]
			if me.enabled:
				me.enabled = false
				me.queue_free()
				fuses += 1
				Sfx.play("pickup", -6)
				_refresh()))


func _spawn_batteries() -> void:
	for p in house.battery_spots:
		var t := _item(BATTERY, p + Vector3(0, 0.03, 0), Callable())
		t.on_use = func() -> void:
			player.battery = minf(1.0, player.battery + 0.5)
			Sfx.play("pickup", -10, 1.3)
			t.queue_free()


func _refresh() -> void:
	if act == 2:
		hud.items("Sekring terpasang %d/3" % fitted + ("   ·   di tangan: %d" % fuses if fuses > 0 else ""))
		hud.goal("Pasang sekring di kotak listrik, gudang" if fitted + fuses >= 3 else "Cari sekring cadangan")
		house.fuse_touch.prompt = "Pasang sekring" if fuses > 0 else "Periksa kotak listrik"
	elif act == 3:
		hud.items("Kunci pintu belakang" if has_key else "")
		hud.goal("Kabur lewat pintu belakang di dapur" if has_key else "Cari kunci pintu belakang di kamar orang tua")


func _use_fuse_box() -> void:
	if act != 2:
		hud.say("Kotak listrik rumah.", 2.0)
		return
	if fuses == 0:
		hud.say("Butuh tiga sekring. Baru %d yang terpasang." % fitted, 2.5)
		return
	fitted += fuses
	fuses = 0
	house.set_fuses(fitted)
	Sfx.play("click", 0, 0.7)
	Game.make_noise(player.global_position, 6.0)
	if fitted >= 3:
		_act_three()
	else:
		_refresh()


# --- Babak 3: ketemu ----------------------------------------------------------

func _act_three() -> void:
	act = 3
	Game.checkpoint = 3
	house.set_time(26.9)
	house.set_fuses(3)
	if house.battery_spots.size() > 0 and fuse_nodes.is_empty():
		_spawn_batteries()
	guest.sleep()
	guest.visible = false
	key_node = _item(KEY, house.key_spot, func() -> void:
		if not has_key:
			has_key = true
			key_node.queue_free()
			Sfx.play("pickup", -4, 0.8)
			_refresh()
			hud.say("\"Mau ke mana? Kita belum selesai main.\"", 3.5)
			Game.make_noise(player.global_position, 14.0))
	_refresh()
	Sfx.play("power", -4, 1.7)
	for i in 6:
		house.power = 0.5 if i % 2 == 0 else 0.0
		await _wait(0.12)
	# Listrik pulih, tapi redup; lampu mati di dekat Tamu jadi penanda posisinya.
	house.power = 0.32
	await _wait(1.0)
	hud.say("Lampu menyala. Lampu yang berkedip berarti dia dekat.", 4.5)
	await _wait(5.0)
	if over:
		return
	hud.say("\"Aku sudah hafal tempat sembunyimu.\"", 3.5)
	guest.aggression = 1
	_release_guest()


func _back_use() -> void:
	if over:
		return
	if not has_key:
		hud.say("Terkunci. Kuncinya disimpan Ibu di kamar." if act >= 2 else "Terkunci.", 2.5)
		return
	over = true
	player.control = false
	guest.sleep()
	guest.visible = false
	hud.goal("")
	hud.items("")
	Sfx.play("door_open0", -2, 0.9)
	create_tween().tween_property(house.back_leaf, "rotation:y", deg_to_rad(-105), 1.4)
	_look_at(Vector3(2.5, 1.3, -3), 0.8)
	await _wait(1.6)
	create_tween().tween_property(player, "global_position", Vector3(2.5, 0.05, -2.2), 2.4)
	await _wait(1.6)
	await hud.fade(1.0, 1.6)
	Sfx.play("bell", -10)
	_finish("good", "JAM TIGA", "Kamu lolos. Ibu menemukanmu di ujung gang, basah kuyup.\nDi rumah, bel pintu masih berbunyi.", "Main lagi")


# --- Tertangkap ---------------------------------------------------------------

func _look_at(p: Vector3, sec: float) -> void:
	var d := p - player.cam.global_position
	var yaw := atan2(-d.x, -d.z)
	var pitch := atan2(d.y, Vector2(d.x, d.z).length())
	var y0 := player._yaw
	var p0 := player._pitch
	create_tween().tween_method(func(k: float) -> void:
		player._yaw = lerp_angle(y0, yaw, k)
		player._pitch = lerpf(p0, pitch, k), 0.0, 1.0, sec).set_trans(Tween.TRANS_SINE)


func _caught() -> void:
	if over:
		return
	over = true
	player.control = false
	guest.sleep()
	hud.goal("")
	hud.items("")
	hud.say("", 0.1)
	player.leave(true)
	player.set_torch(false)
	var eye := player.global_position + Vector3.UP * Player.EYE
	var dir := guest.global_position - player.global_position
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.1 else -player.global_basis.z
	guest.model.pose = GuestModel.Pose.GRAB
	guest.model.set_rage(1.0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.45)
	l.light_energy = 0.32
	l.omni_range = 2.0
	l.light_volumetric_fog_energy = 0.0
	add_child(l)
	l.global_position = eye + dir * 0.12 + Vector3(0, -0.28, 0)
	Sfx.play("scare", 0)
	var yaw := atan2(-dir.x, -dir.z)
	var t := 0.0
	while t < 1.35:
		var dt := get_process_delta_time()
		t += dt
		var near := lerpf(1.0, 0.40, ease(clampf(t / 0.35, 0, 1), 0.3))
		guest.global_position = player.global_position + dir * near
		guest.global_position.y = 0.0
		guest.rotation.y = yaw + PI
		# Samakan tinggi wajah dengan mata pemain.
		var face := guest.model.head.global_transform * Vector3(0, 0.055, -0.1)
		guest.global_position.y = eye.y - face.y
		var off := face - guest.global_position
		off.y = 0
		guest.global_position -= off - dir * dir.dot(off)
		player._yaw = yaw + randf_range(-0.02, 0.02)
		player._pitch = randf_range(-0.02, 0.02)
		player.danger = 1.0
		await get_tree().process_frame
	hud._black.color.a = 1.0
	Sfx.play("slam", 0)
	await _wait(1.2)
	_finish("bad", "KETEMU", "Kamu kalah petak umpet.\n%s" % (("Tahan napas saat dia" if Game.touch else "Tahan napas dengan Spasi saat dia") + " memeriksa tempatmu." if act == 2 else "Ganti-ganti tempat sembunyi. Dia ingat yang sering kamu pakai."), "Coba lagi dari babak %d" % act)


func _finish(id: String, title: String, text: String, retry: String) -> void:
	if id != "bad":
		act = 1
	hud.show_end(title, text, retry)
	ended.emit(id)


# --- Suasana ------------------------------------------------------------------

func _lightning() -> void:
	_flash = 1.0
	Sfx.play("thunder", -5, randf_range(0.85, 1.1))


func _process(delta: float) -> void:
	_t += delta
	_next_thunder -= delta
	if _next_thunder <= 0.0:
		_next_thunder = randf_range(16, 38)
		_lightning()
	_flash = maxf(0.0, _flash - delta * 1.7)
	var f := _flash * (0.5 + 0.5 * signf(sin(_t * 47.0)))
	moon.light_energy = _moon_base + f * 7.0
	env.background_color = _sky.lerp(Color(0.35, 0.42, 0.55), f * 0.6)
	if not over and act > 0:
		var d := 0.0
		if guest.state != Guest.State.SCRIPT:
			d = 1.0 - smoothstep(1.5, 8.0, guest.global_position.distance_to(player.global_position))
			if guest.state == Guest.State.CHASE:
				d = maxf(d, 0.65)
		player.danger = lerpf(player.danger, d, 1.0 - exp(-delta * 3.0))
		player.threat = Vector2.ZERO
		if guest.state != Guest.State.SCRIPT:
			var to := player.cam.global_basis.inverse() * (guest.global_position + Vector3.UP * 1.2 - player.cam.global_position)
			player.threat = Vector2(to.x, to.z).normalized()
			if not _warned and player.danger > 0.3:
				_warned = true
				hud.say("Jantungku berdebar... dia ada di dekat sini.", 3.5)
	else:
		player.threat = Vector2.ZERO
	if hud.playing:
		hud.track(player)
