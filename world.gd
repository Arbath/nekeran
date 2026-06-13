extends Node3D

# --- PENGATURAN DINAMIS MULTIPLAYER ---
var jumlah_pemain = 2
var waktu_permainan =10
@export var scene_pemain: PackedScene 
@export var scene_target: PackedScene 

# --- PERUBAHAN 1: Skala diubah menjadi Meter (Dunia 3D) ---
@export var batas_arena_x = 10.0 # Jarak maksimal 10 meter dari tengah
@export var batas_arena_z = 10.0
@export var radius_zona = 3.0 # Jari-jari zona poin 3 meter

var pemain_sekarang = 1 
var tunggu_kelereng_berhenti = false 
var data_pemain = {}
var material_baru = StandardMaterial3D.new() # Ini membuat material kosong baru

@onready var label_peringkat = $CanvasLayer/LabelPeringkat
@onready var label_waktu = $CanvasLayer/LabelWaktu

# --- PERUBAHAN 2: Kamera dan Benda Fisik 3D ---
@onready var kamera = $Camera3D 
@onready var timer_giliran = $TurnTimer
@onready var zona_poin = $Area3D # Pastikan Node ini adalah Area3D

func _ready():
	randomize()
	jumlah_pemain = Global.jumlah_pemain
	timer_giliran.wait_time = Global.waktu_giliran
	waktu_permainan = Global.waktu_permainan
	# Di 3D, Zona Poin utama biasanya kita letakkan tepat di tengah dunia (0, 0, 0)
	zona_poin.global_position = Vector3.ZERO
	
	for id in range(1, jumlah_pemain + 1):
		data_pemain[id] = {"skor": 0, "penalti": 0}
		spawn_kelereng_pemain_baru(id)
	
	for i in range(10):
		call_deferred("spawn_target_di_dalam")
		
	print("Game Mulai dengan ", jumlah_pemain, " Pemain! Giliran PEMAIN 1")
	update_peringkat_visual()
	mulai_giliran_baru()
	
func update_peringkat_visual():
	# (Fungsi ini 100% SAMA, karena ini adalah murni logika UI 2D)
	var urutan_skor = []
	for id in data_pemain:
		urutan_skor.append({"id": id, "skor": data_pemain[id]["skor"]})
	urutan_skor.sort_custom(func(a, b): return a["skor"] > b["skor"])
	
	var teks_papan_peringkat = "PAPAN SKOR   \n"
	for i in range(urutan_skor.size()):
		var data = urutan_skor[i]
		var medal = ""
		if i == 0: medal = "1. "
		elif i == 1: medal = "2. "
		elif i == 2: medal = "3. "
		else: medal = "▫️ "
		teks_papan_peringkat += medal + "Pemain " + str(data["id"]) + " (" + str(data["skor"]) + ")\n"
	label_peringkat.text = teks_papan_peringkat
	
func spawn_kelereng_pemain_baru(id: int):
	if scene_pemain != null:
		var pemain_baru = scene_pemain.instantiate()
		pemain_baru.name = "KelerengP" + str(id)
		pemain_baru.set("id_pemain", id)
		
		# --- PERUBAHAN 3: Memberi Warna pada Mesh 3D ---
		var mesh = pemain_baru.get_node_or_null("MeshInstance3D")
		if mesh and mesh.mesh.surface_get_material(0) != null:
			# Kita DUPLIKAT material dari editor agar tekstur/motif Noise-nya ikut terbawa
			var material_bermotif = mesh.mesh.surface_get_material(0).duplicate()
			
			# Baru kita ubah warnanya sesuai urutan pemain
			material_bermotif.albedo_color = Color.from_hsv(float(id - 1) / jumlah_pemain, 0.8, 1.0)
			
			# Terapkan material bermotif dan berwarna ini ke kelereng
			mesh.material_override = material_bermotif
		
		# --- PERUBAHAN 4: Mencari Posisi X dan Z di 3D ---
		var posisi_tengah = zona_poin.global_position
		var spawn_x = randf_range(-batas_arena_x, batas_arena_x)
		var spawn_z = randf_range(-batas_arena_z, batas_arena_z)
		
		# Sumbu Y diberi angka 0.5 agar kelereng muncul sedikit di atas lantai
		var posisi_spawn = Vector3(spawn_x, 0.1, spawn_z)
		
		# Pastikan tidak spawn di tengah zona poin
		while posisi_spawn.distance_to(posisi_tengah) < (radius_zona + 2.0):
			spawn_x = randf_range(-batas_arena_x, batas_arena_x)
			spawn_z = randf_range(-batas_arena_z, batas_arena_z)
			posisi_spawn = Vector3(spawn_x, 0.5, spawn_z)
			
		add_child(pemain_baru)
		pemain_baru.global_position = posisi_spawn

func mulai_giliran_baru():
	tunggu_kelereng_berhenti = false 
	timer_giliran.stop()
	timer_giliran.start()
	print("Sisa waktu giliran Pemain ", pemain_sekarang, ": 10 detik...")

func _process(_delta):
	var kelereng_aktif = dapatkan_kelereng_aktif()
	if kelereng_aktif != null:
		# --- PERUBAHAN 5: Offset Kamera di Udara ---
		# Kamera diposisikan persis di atas kelereng (Sumbu Y ditambah 15 meter)
		kamera.global_position = kelereng_aktif.global_position + Vector3(0, 1, 0)
		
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
		if node is RigidBody3D: 
			# 1. CEK JURANG: Jika ada benda jatuh dari lantai arena (Sumbu Y minus)
			if node.global_position.y < -5.0:
				node.linear_velocity = Vector3.ZERO
				node.angular_velocity = Vector3.ZERO
				
			# 2. REM PAKSA: Jika gerakannya sudah sangat pelan, hentikan total!
			if node.linear_velocity.length() < 0.3:
				node.linear_velocity = Vector3.ZERO
				node.angular_velocity = Vector3.ZERO
				
			# 3. EVALUASI: Jika kecepatannya masih di atas 0.1, game belum boleh lanjut
			if node.linear_velocity.length() > 0.1: 
				return false 
				
	return true

func ganti_giliran():
	var total_perulangan_cek = 0
	while total_perulangan_cek < jumlah_pemain:
		pemain_sekarang += 1
		if pemain_sekarang > jumlah_pemain:
			pemain_sekarang = 1 
		
		if data_pemain[pemain_sekarang]["penalti"] > 0:
			data_pemain[pemain_sekarang]["penalti"] -= 1
			print("Giliran P", pemain_sekarang, " di-skip (Sisa penalti: ", data_pemain[pemain_sekarang]["penalti"], ")")
			if data_pemain[pemain_sekarang]["penalti"] == 0:
				bebas_penalti(pemain_sekarang)
			total_perulangan_cek += 1
		else:
			break
		
	print("--- PERGANTIAN GILIRAN! Sekarang giliran PEMAIN ", pemain_sekarang, " ---")
	mulai_giliran_baru()

func evaluasi_akhir_giliran():
	var benda_di_dalam_zona = zona_poin.get_overlapping_bodies()
	
	# Iterasi seluruh objek yang terdeteksi di dalam area terlarang
	for body in benda_di_dalam_zona:
		# Pastikan objek tersebut adalah kelereng pemain (RigidBody3D dan bukan target_poin)
		if body is RigidBody3D and not body.is_in_group("target_poin"):
			var id_terkena = body.get("id_pemain")
			# Pastikan kelereng memiliki ID valid dan statusnya masih aktif/visible
			if id_terkena != null and body.visible:
				hukum_pemain(id_terkena, body)
				
	# Setelah semua pengecekan selesai, bersihkan status dan ganti giliran dengan aman
	tunggu_kelereng_berhenti = false
	ganti_giliran()

func tambah_skor():
	data_pemain[pemain_sekarang]["skor"] += 1
	print("Pemain ", pemain_sekarang, " mendapat poin! Total Skor: ", data_pemain[pemain_sekarang]["skor"])
	update_peringkat_visual()

func hukum_pemain(id, node_kelereng):
	print("PELANGGARAN! Pemain ", id, " berhenti di dalam area terlarang!")
	var poin_dikembalikan = data_pemain[id]["skor"]
	data_pemain[id]["skor"] = 0
	data_pemain[id]["penalti"] = 3 
	update_peringkat_visual()
	
	node_kelereng.set_deferred("freeze", true)
	node_kelereng.hide()
	
	for i in range(poin_dikembalikan):
		call_deferred("spawn_target_di_dalam")

func spawn_target_di_dalam():
	if scene_target != null:
		var target_baru = scene_target.instantiate()
		var posisi_tengah = zona_poin.global_position
		
		var batas_aman = radius_zona * 0.7 
		var acak_x = randf_range(-batas_aman, batas_aman)
		var acak_z = randf_range(-batas_aman, batas_aman)
		
		add_child(target_baru)
		target_baru.global_position = posisi_tengah + Vector3(acak_x, 0.1, acak_z)

func bebas_penalti(id):
	print("Masa hukuman Pemain ", id, " selesai!")
	for node in get_children():
		if node is RigidBody3D and not node.is_in_group("target_poin") and node.get("id_pemain") == id:
			node.set_deferred("freeze", false)
			node.show()
			
			var posisi_tengah = zona_poin.global_position
			var spawn_x = randf_range(-batas_arena_x, batas_arena_x)
			var spawn_z = randf_range(-batas_arena_z, batas_arena_z)
			var posisi_spawn = Vector3(spawn_x, 0.5, spawn_z)
			
			while posisi_spawn.distance_to(posisi_tengah) < (radius_zona + 2.0):
				spawn_x = randf_range(-batas_arena_x, batas_arena_x)
				spawn_z = randf_range(-batas_arena_z, batas_arena_z)
				posisi_spawn = Vector3(spawn_x, 0.5, spawn_z)
				
			node.global_position = posisi_spawn
			node.linear_velocity = Vector3.ZERO # Harus Vector3

func _on_turn_timer_timeout():
	print("WAKTU HABIS! Giliran Pemain ", pemain_sekarang, " dilewati (skip).")
	ganti_giliran()

func kelereng_ditembak():
	timer_giliran.stop() 
	await get_tree().create_timer(0.5).timeout 
	tunggu_kelereng_berhenti = true

# --- PERUBAHAN 6: Mengembalikan Node3D ---
func dapatkan_kelereng_aktif() -> Node3D: 
	for node in get_children():
		if node is RigidBody3D and not node.is_in_group("target_poin"):
			if node.get("id_pemain") == pemain_sekarang and node.visible:
				return node 
	return null

func _on_v_slider_value_changed(value: float) -> void:
	# Untuk kamera 3D mode Orthogonal, efek zoom menggunakan properti 'size'.
	# Angka 20.0 adalah contoh ukuran dasar, bisa kamu ubah sesuai selera luas layarmu.
	kamera.size = 20.0 / value


func _on_area_3d_body_exited(body: Node3D) -> void:
	if body.is_in_group("target_poin"):
		tambah_skor()
		await get_tree().create_timer(0.5).timeout
		body.queue_free()


func _on_game_to_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://lobby.tscn")
