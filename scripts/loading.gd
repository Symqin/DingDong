extends Control
## Layar pertama: tampil seketika, lalu memuat game di latar supaya pemain tidak melihat layar hitam.

const GAME := "res://scenes/main.tscn"


func _ready() -> void:
	ResourceLoader.load_threaded_request(GAME)


func _process(_delta: float) -> void:
	var p := []
	var s := ResourceLoader.load_threaded_get_status(GAME, p)
	%Isi.value = p[0]
	if s == ResourceLoader.THREAD_LOAD_LOADED:
		set_process(false)
		%Isi.value = 1.0
		%Teks.text = "Bel sebentar lagi berbunyi..."
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(GAME))
	elif s != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		set_process(false)
		%Teks.text = "Game gagal dimuat. Coba pasang ulang."
