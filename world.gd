extends Node2D

# --- PENGATURAN DINAMIS MULTIPLAYER ---
@export var jumlah_pemain = 3 # Ubah angka ini di Inspector untuk menentukan jumlah pemain
@export var scene_pemain: PackedScene # Taruh file Kelereng.tscn kamu di sini via Inspector
@export var scene_target: PackedScene # File KelerengTarget.tscn

@export var batas_layar_x = 1152 
@export var batas_layar_y = 648
@export var radius_zona = 200.0 

var pemain_sekarang = 1 
var tunggu_kelereng_berhenti = false 

# Dictionary global untuk menampung data skor & penalti seluruh pemain secara dinamis
var data_pemain = {}

@onready var label_peringkat = $CanvasLayer/LabelPeringkat
@onready var label_waktu = $CanvasLayer/LabelWaktu
@onready var kamera = $Camera2D
@onready var timer_giliran = $TurnTimer
@onready var zona_poin = $ZonaPoin

func _ready():
	randomize()
	zona_poin.global_position = get_viewport_rect().size / 2.0
	
	# 1. Inisialisasi Data dan Auto-Spawn Kelereng Pemain
	for id in range(1, jumlah_pemain + 1):
		# Buat slot data kosong untuk setiap pemain
		data_pemain[id] = {"skor": 0, "penalti": 0}
		# Panggil fungsi untuk spawn kelerengnya ke lapangan
		spawn_kelereng_pemain_baru(id)
	
	# 2. Inisiasi 10 Kelereng Target di dalam zona kotak
	for i in range(10):
		call_deferred("spawn_target_di_dalam")
		
	print("Game Mulai dengan ", jumlah_pemain, " Pemain! Giliran PEMAIN 1")
	update_peringkat_visual()
	mulai_giliran_baru()
	
func update_peringkat_visual():
	var urutan_skor = []
	
	# Salin data dari Dictionary ke Array agar bisa kita urutkan secara kustom
	for id in data_pemain:
		urutan_skor.append({
			"id": id,
			"skor": data_pemain[id]["skor"]
		})
	
	# Urutkan array menggunakan fungsi Lambda bawaan Godot 4 (Descending / Skor tertinggi ke terendah)
	urutan_skor.sort_custom(func(a, b): return a["skor"] > b["skor"])
	
	# Buat string teks multibaris untuk ditampilkan di Label
	var teks_papan_peringkat = "PAPAN SKOR   \n"
	
	for i in range(urutan_skor.size()):
		var data = urutan_skor[i]
		var medal = ""
		
		# Variasi visual pemanis: Berikan emotikon juara untuk peringkat 1, 2, dan 3
		if i == 0: medal = "1. "
		elif i == 1: medal = "2. "
		elif i == 2: medal = "3. "
		else: medal = "▫️ "
		
		teks_papan_peringkat += medal + "Pemain " + str(data["id"]) + " (" + str(data["skor"]) + ")\n"
	
	# Masukkan hasil teks ke komponen Label UI
	label_peringkat.text = teks_papan_peringkat
	
# Fungsi untuk memunculkan kelereng pemain secara otomatis di awal game
func spawn_kelereng_pemain_baru(id: int):
	if scene_pemain != null:
		var pemain_baru = scene_pemain.instantiate()
		pemain_baru.name = "KelerengP" + str(id)
		
		# AUTO FILL ID: Isi properti id_pemain pada skrip kelereng secara otomatis
		pemain_baru.set("id_pemain", id)
		
		# OTOMATIS MEMBEDAKAN WARNA KELERENG:
		# Menggunakan rumus HSV agar warna setiap pemain berbeda secara merata dan kontras
		var sprite = pemain_baru.get_node_or_null("Sprite2D")
		if sprite:
			sprite.modulate = Color.from_hsv(float(id - 1) / jumlah_pemain, 0.8, 1.0)
		
		# Tentukan lokasi spawn acak di luar zona tengah
		var posisi_tengah = zona_poin.global_position
		var spawn_x = randf_range(50, batas_layar_x - 50)
		var spawn_y = randf_range(50, batas_layar_y - 50)
		
		while Vector2(spawn_x, spawn_y).distance_to(posisi_tengah) < (radius_zona + 50):
			spawn_x = randf_range(50, batas_layar_x - 50)
			spawn_y = randf_range(50, batas_layar_y - 50)
			
		pemain_baru.global_position = Vector2(spawn_x, spawn_y)
		add_child(pemain_baru)

func mulai_giliran_baru():
	tunggu_kelereng_berhenti = false 
	timer_giliran.stop()
	timer_giliran.start()
	print("Sisa waktu giliran Pemain ", pemain_sekarang, ": 10 detik...")

func _process(_delta):
	var kelereng_aktif = dapatkan_kelereng_aktif()
	if kelereng_aktif != null:
		kamera.global_position = kelereng_aktif.global_position
		
	if tunggu_kelereng_berhenti == true:
		label_waktu.text = "Meluncur..."
		if cek_semua_kelereng_berhenti() == true:
			tunggu_kelereng_berhenti = false 
			evaluasi_akhir_giliran()
	else:
		var sisa_waktu = str(ceil(timer_giliran.time_left))
		label_waktu.text = "P" + str(pemain_sekarang) + ": " + sisa_waktu

func cek_semua_kelereng_berhenti() -> bool:
	for node in get_children():
		if node is RigidBody2D: 
			if node.linear_velocity.length() > 5.0: 
				return false 
	return true

# Mengganti giliran secara dinamis berputar (Loop) menggunakan batas jumlah_pemain
func ganti_giliran():
	var total_perulangan_cek = 0
	
	# Menggunakan perulangan 'while' untuk mencari pemain berikutnya yang tidak terkena penalti
	while total_perulangan_cek < jumlah_pemain:
		pemain_sekarang += 1
		if pemain_sekarang > jumlah_pemain:
			pemain_sekarang = 1 # Kembali ke Pemain 1 jika urutan sudah mentok
		
		# Cek status penalti pemain terpilih di dalam Dictionary
		if data_pemain[pemain_sekarang]["penalti"] > 0:
			data_pemain[pemain_sekarang]["penalti"] -= 1
			print("Giliran P", pemain_sekarang, " di-skip (Sisa penalti: ", data_pemain[pemain_sekarang]["penalti"], ")")
			
			if data_pemain[pemain_sekarang]["penalti"] == 0:
				bebas_penalti(pemain_sekarang)
				
			total_perulangan_cek += 1
		else:
			# Ditemukan pemain yang bebas dari penalti, hentikan pencarian
			break
		
	print("--- PERGANTIAN GILIRAN! Sekarang giliran PEMAIN ", pemain_sekarang, " ---")
	mulai_giliran_baru()

func evaluasi_akhir_giliran():
	var kelereng_aktif = dapatkan_kelereng_aktif()
	if kelereng_aktif != null:
		var benda_di_dalam_zona = zona_poin.get_overlapping_bodies()
		if kelereng_aktif in benda_di_dalam_zona:
			hukum_pemain(pemain_sekarang, kelereng_aktif)
			return 
	ganti_giliran()

func tambah_skor():
	data_pemain[pemain_sekarang]["skor"] += 1
	print("Pemain ", pemain_sekarang, " mendapat poin! Total Skor: ", data_pemain[pemain_sekarang]["skor"])
	update_peringkat_visual()

func _on_zona_poin_body_exited(body):
	if body.is_in_group("target_poin"):
		tambah_skor()
		await get_tree().create_timer(0.5).timeout
		body.queue_free()

func hukum_pemain(id, node_kelereng):
	print("PELANGGARAN! Pemain ", id, " berhenti di dalam area terlarang!")
	
	# Ambil data skor terakhir dari dictionary sebelum di-reset
	var poin_dikembalikan = data_pemain[id]["skor"]
	data_pemain[id]["skor"] = 0
	data_pemain[id]["penalti"] = 3 # Setel masa hukuman selama 3 turn kedepan
	update_peringkat_visual()
	
	node_kelereng.set_deferred("freeze", true)
	node_kelereng.hide()
	
	for i in range(poin_dikembalikan):
		call_deferred("spawn_target_di_dalam")
		
	tunggu_kelereng_berhenti = false
	ganti_giliran()

func spawn_target_di_dalam():
	if scene_target != null:
		var target_baru = scene_target.instantiate()
		var posisi_tengah = zona_poin.global_position
		var batas_aman = 80.0 
		var acak_x = randf_range(-batas_aman, batas_aman)
		var acak_y = randf_range(-batas_aman, batas_aman)
		target_baru.global_position = posisi_tengah + Vector2(acak_x, acak_y)
		add_child(target_baru)

func bebas_penalti(id):
	print("Masa hukuman Pemain ", id, " selesai!")
	for node in get_children():
		if node is RigidBody2D and not node.is_in_group("target_poin") and node.get("id_pemain") == id:
			node.set_deferred("freeze", false)
			node.show()
			
			var posisi_tengah = zona_poin.global_position
			var spawn_x = randf_range(50, batas_layar_x - 50)
			var spawn_y = randf_range(50, batas_layar_y - 50)
			
			while Vector2(spawn_x, spawn_y).distance_to(posisi_tengah) < (radius_zona + 50):
				spawn_x = randf_range(50, batas_layar_x - 50)
				spawn_y = randf_range(50, batas_layar_y - 50)
				
			node.global_position = Vector2(spawn_x, spawn_y)
			node.linear_velocity = Vector2.ZERO

func _on_turn_timer_timeout():
	print("WAKTU HABIS! Giliran Pemain ", pemain_sekarang, " dilewati (skip).")
	ganti_giliran()

func kelereng_ditembak():
	timer_giliran.stop() 
	await get_tree().create_timer(0.5).timeout 
	tunggu_kelereng_berhenti = true

func dapatkan_kelereng_aktif() -> Node2D:
	for node in get_children():
		if node is RigidBody2D and not node.is_in_group("target_poin"):
			if node.get("id_pemain") == pemain_sekarang and node.visible:
				return node 
	return null

func _on_v_slider_value_changed(value: float) -> void:
	kamera.zoom = Vector2(value, value)
