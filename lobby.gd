extends Control

@onready var input_pemain = $Setup/SetupLobby/HBoxContainer/InputPemain
@onready var input_waktu_giliran = $Setup/SetupLobby/HBoxContainer2/WaktuGiliran
@onready var input_waktu_permainan = $Setup/SetupLobby/HBoxContainer3/WaktuPermainan
@onready var label_kode_room = $Setup/SetupLobby/KodeRoom
@onready var setup_lobby = $Setup
@onready var main_menu = $MainMenu
@onready var nickname_menu = $Nickname
@onready var join_menu = $Join

func _ready():
	main_menu.show()
	setup_lobby.hide()
	nickname_menu.hide()
	join_menu.hide()

func _on_tombol_mulai_pressed():
	# 1. Simpan angka yang dipilih pemain ke memori Global
	Global.jumlah_pemain = int(input_pemain.value)
	Global.waktu_giliran = int(input_waktu_giliran.value)
	Global.waktu_permainan = int(input_waktu_permainan.value)
	print("Pemainan dimulai")
	# 2. Pindah ke arena permainan!
	# Pastikan ejaan nama file World kamu sama persis dengan yang ada di FileSystem
	get_tree().change_scene_to_file("res://world.tscn")


func _on_buat_room_pressed() -> void:
	# Menghasilkan angka acak dari 100000 sampai 999999
	var kode_acak = randi_range(100000, 999999)
	
	# Tampilkan angka tersebut ke Label UI
	label_kode_room.text = "KODE ROOM: " + str(kode_acak)
	print("Kode Room berhasil dibuat: ", kode_acak)
	
	# (Opsional) Jika nanti butuh disimpan ke Global agar bisa dibaca di scene World:
	# Global.kode_room_sekarang = kode_acaky.

func _on_kembali_menu_pressed() -> void:
	setup_lobby.hide()
	nickname_menu.hide()
	join_menu.hide()
	main_menu.show()


func _on_join_pressed() -> void:
	main_menu.hide()
	join_menu.show()


func _on_nickname_pressed() -> void:
	main_menu.hide()
	nickname_menu.show()


func _on_buat_lobby_pressed() -> void:
	main_menu.hide()
	setup_lobby.show()


func _on_input_code_join_text_changed(new_text: String) -> void:
	# 1. Buat objek RegEx
	var regex = RegEx.new()
	regex.compile("[^0-9]")
	
	# 2. Bersihkan karakter non-angka
	var clean_text = regex.sub(new_text, "", true)
	
	# POTONG TEKS agar maksimal hanya 6 angka
	if clean_text.length() > 6:
		clean_text = clean_text.left(6)
	
	# 3. Jika teks berubah (karena ada huruf yang dihapus ATAU karena panjangnya > 6)
	if new_text != clean_text:
		var input_node = $Join/VBoxContainer/HBoxContainer/InputCodeJoin
		input_node.text = clean_text
		input_node.caret_column = clean_text.length()


func _on_level_pressed() -> void:
	get_tree().change_scene_to_file("res://level_1.tscn")


func _on_level_2_pressed() -> void:
	get_tree().change_scene_to_file("res://level_2.tscn")


func _on_level_3_pressed() -> void:
	get_tree().change_scene_to_file("res://level_3.tscn")


func _on_simpan_pressed() -> void:
	setup_lobby.hide()
	nickname_menu.hide()
	join_menu.hide()
	main_menu.show()
