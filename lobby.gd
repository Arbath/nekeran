extends Control

@onready var input_pemain = $Setup/SetupLobby/HBoxContainer/InputPemain
@onready var input_waktu_giliran = $Setup/SetupLobby/HBoxContainer2/WaktuGiliran
@onready var input_waktu_permainan = $Setup/SetupLobby/HBoxContainer3/WaktuPermainan
@onready var label_kode_room = $Setup/SetupLobby/KodeRoom
@onready var setup_lobby = $Setup
@onready var main_menu = $MainMenu
@onready var nickname_menu = $Nickname
@onready var join_menu = $Join
@onready var level_menu = $Level
@onready var koleksi_menu = $Koleksi
@onready var peringkat_menu = $Peringkat
@onready var user = $User

# Tambahkan referensi ke HBoxContainer tempat tombol level berada
@onready var container_level = $Level/ScrollContainer/HBoxContainer

func _ready():
	main_menu.show()
	setup_lobby.hide()
	nickname_menu.hide()
	join_menu.hide()
	level_menu.hide()
	
	# Hubungkan semua tombol level secara otomatis saat game dimulai
	persiapkan_tombol_level()

func persiapkan_tombol_level() -> void:
	# Loop untuk mendeteksi setiap Node anak di dalam HBoxContainer
	for tombol in container_level.get_children():
		if tombol is Button:
			# Hubungkan sinyal klik tombol langsung ke fungsi perpindahan level
			# Ambil nama tombol (misal tombol dinamai "1", "2", "3") sebagai penanda level
			tombol.pressed.connect(_on_level_dipilih.bind(tombol.name))

# Fungsi tunggal untuk menangani perpindahan ke level manapun
func _on_level_dipilih(nomor_level: String) -> void:
	print("Membuka level: ", nomor_level)
	var path_scene = "res://level_" + nomor_level + ".tscn"
	
	# Validasi apakah file scene level tersebut benar-benar ada di folder res://
	if ResourceLoader.exists(path_scene):
		get_tree().change_scene_to_file(path_scene)
	else:
		push_error("Gagal membuka scene! File tidak ditemukan: " + path_scene)

func _on_tombol_mulai_pressed():
	# 1. Simpan angka yang dipilih pemain ke memori Global
	Global.jumlah_pemain = int(input_pemain.value)
	Global.waktu_giliran = int(input_waktu_giliran.value)
	Global.waktu_permainan = int(input_waktu_permainan.value)
	print("Pemainan dimulai")
	# 2. Pindah ke arena permainan!
	get_tree().change_scene_to_file("res://world.tscn")

func _on_buat_room_pressed() -> void:
	var kode_acak = randi_range(100000, 999999)
	label_kode_room.text = "KODE ROOM: " + str(kode_acak)
	print("Kode Room berhasil dibuat: ", kode_acak)

func _on_kembali_menu_pressed() -> void:
	setup_lobby.hide()
	nickname_menu.hide()
	join_menu.hide()
	main_menu.show()
	level_menu.hide()
	user.show()
	koleksi_menu.hide()
	peringkat_menu.hide()

func _on_join_pressed() -> void:
	main_menu.hide()
	join_menu.show()
	user.hide()

func _on_nickname_pressed() -> void:
	main_menu.hide()
	nickname_menu.show()
	user.hide()

func _on_buat_lobby_pressed() -> void:
	main_menu.hide()
	setup_lobby.show()
	user.hide()

func _on_input_code_join_text_changed(new_text: String) -> void:
	var regex = RegEx.new()
	regex.compile("[^0-9]")
	var clean_text = regex.sub(new_text, "", true)
	
	if clean_text.length() > 6:
		clean_text = clean_text.left(6)
	
	if new_text != clean_text:
		var input_node = $Join/VBoxContainer/HBoxContainer/InputCodeJoin
		input_node.text = clean_text
		input_node.caret_column = clean_text.length()

func _on_simpan_pressed() -> void:
	setup_lobby.hide()
	nickname_menu.hide()
	join_menu.hide()
	main_menu.show()


func _on_level_pressed() -> void:
	level_menu.show()
	user.hide()


func _on_koleksi_pressed() -> void:
	main_menu.hide()
	user.hide()
	koleksi_menu.show()


func _on_peringkat_pressed() -> void:
	main_menu.hide()
	user.hide()
	peringkat_menu.show()
