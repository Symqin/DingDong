extends Node
# Memastikan setiap teks yang dilihat pemain punya terjemahan: godot --headless --path . res://tests/bahasa.tscn
const SAMA := ["DING DONG", "Volume", "Mouse", "Shift", "Esc", "Ctrl / C", "W A S D", "II", "Bahasa / Language: Indonesia"]
var bad := 0
var seen := {}

func _ready() -> void:
	var en: Translation = load("res://translations/en.po")
	var isi := RegEx.create_from_string('"((?:[^"\\\\]|\\\\.)*)"')
	var teks := RegEx.create_from_string('(?m)^(?:text|prompt|alt_prompt|label|tooltip_text) = "((?:[^"\\\\]|\\\\.)*)"')
	var baris := RegEx.create_from_string('hud\\.(say|goal|items)\\(|prompt = |\\btr\\(|_finish\\("|\\.text = |tip = |var tip')
	for f in files("res://scenes", ".tscn"):
		for r in teks.search_all(FileAccess.get_file_as_string(f)):
			cek(en, r.get_string(1), f)
	for f in files("res://scripts", ".gd"):
		for l in FileAccess.get_file_as_string(f).split("\n"):
			if baris.search(l):
				for r in isi.search_all(l):
					cek(en, r.get_string(1), f)
	for k in en.get_message_list():
		if k.contains("\u0004") or k == "":
			continue
		if not seen.has(k):
			gagal("terjemahan tidak dipakai lagi: " + k)
		if k.count("%d") != str(en.get_message(k)).count("%d"):
			gagal("jumlah %d berbeda: " + k)
	if en.get_message("Keluar", "sembunyi") != "Leave":
		gagal("konteks sembunyi")
	await tombol()
	print("bahasa: ", "LULUS" if bad == 0 else "%d GAGAL" % bad, " (%d teks)" % seen.size())
	get_tree().quit(bad)

func cek(en: Translation, s: String, f: String) -> void:
	s = s.c_unescape()
	# Nama node, suara, dan id ditulis huruf kecil atau tanpa huruf; bukan teks untuk pemain.
	var mulai := s.strip_edges().trim_prefix("·").strip_edges().trim_prefix('"').trim_prefix("[")
	var teks_pemain := mulai.length() > 1 and (mulai[0] != mulai[0].to_lower() or mulai[0].is_valid_int() or s.contains("%d"))
	if not teks_pemain or s in SAMA or s in ["[E] ", "    [F] ", "Nama", "Bahasa / Language: "]:
		return
	seen[s] = true
	if en.get_message(s) == &"":
		gagal("belum diterjemahkan (%s): %s" % [f.get_file(), s])

## Menekan tombol bahasa di tengah permainan. Pengaturan pemain dikembalikan sesudahnya.
func tombol() -> void:
	var lama := FileAccess.get_file_as_bytes(Game.SAVE)
	var bahasa := Game.language
	Game.language = "id"
	TranslationServer.set_locale("id")
	get_tree().root.set_meta("testing", true)
	var m: Main = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.start(2)
	m._refresh()
	var barang: Label = m.hud.get_node("%Barang")
	if barang.text != "Sekring terpasang 0/3":
		gagal("teks awal: " + barang.text)
	m.hud.get_node("%TombolBahasa").pressed.emit()
	await get_tree().process_frame
	var c := ConfigFile.new()
	c.load(Game.SAVE)
	if barang.text != "Fuses fitted 0/3" or m.hud.get_node("%TombolGrafis").text.left(8) != "Graphics":
		gagal("teks tidak ikut berganti: " + barang.text)
	if c.get_value("s", "language", "") != "en":
		gagal("bahasa tidak tersimpan")
	m.hud.get_node("%TombolBahasaMenu").pressed.emit()
	await get_tree().process_frame
	if barang.text != "Sekring terpasang 0/3":
		gagal("tidak kembali ke Indonesia: " + barang.text)
	Game.language = bahasa
	if lama.is_empty():
		DirAccess.remove_absolute(Game.SAVE)
	else:
		FileAccess.open(Game.SAVE, FileAccess.WRITE).store_buffer(lama)

func gagal(s: String) -> void:
	bad += 1
	print("GAGAL ", s)

func files(dir: String, ext: String) -> Array[String]:
	var out: Array[String] = []
	for d in DirAccess.get_directories_at(dir):
		out.append_array(files(dir + "/" + d, ext))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir + "/" + f)
	return out
