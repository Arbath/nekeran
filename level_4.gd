extends Node3D

# VARIABEL UNTUK MENYIMPAN POIN
var score: int = 0 

@onready var time_label = $UI/TimeLabel
@onready var score_label = $UI/ScoreLabel
@onready var final_score = $UI/PanelGameOver/ScoreGO
@onready var game_timer = $GameTimer
@onready var game_over_panel = $UI/PanelGameOver

# === PENGATURAN RINTANGAN ===
@export_group("Pengaturan Rintangan")
@export var obstacle_scene: PackedScene 
@export var jumlah_rintangan: int = 5 
@export var rintangan_bergerak: bool = false 
@export var lebar_lintasan: float = 4.0 

# === PENGATURAN TARGET ===
@export_group("Pengaturan Target")
@export var target_acak: bool = false # Centang untuk posisi target acak
@export var target_bergerak: bool = false # Centang agar target mondar-mandir
@export var target_area_x: float = 4.0 # Batas kiri-kanan target
@export var target_area_z_min: float = -5.0 # Batas jarak terdekat target dari player
@export var target_area_z_max: float = -10.0 # Batas jarak terjauh target dari player

@export var level = 0
@onready var player = $Player
@onready var player_target = $PlayerTarget
@onready var over = $UI/PanelGameOver

func _ready():
	randomize()
	score_label.text = "Score: 0"
	game_over_panel.hide()
	
	# PENTING: Atur target TERLEBIH DAHULU sebelum memunculkan rintangan
	# Agar rintangan tahu di mana posisi target yang baru.
	setup_target()
	spawn_rintangan()
	player.posisi_direset.connect(reset_arena)

func _process(_delta):
	var time_left = int(game_timer.time_left)
	time_label.text = str(time_left) + "s"

func reset_arena():
	setup_target()         # 1. Acak ulang posisi target
	bersihkan_rintangan()  # 2. Hapus kubus-kubus yang lama
	spawn_rintangan()      # 3. Cetak kubus-kubus baru di posisi acak

func bersihkan_rintangan():
	# Mencari semua node yang memiliki label/grup "rintangan_level"
	# Lalu menghapusnya (queue_free) dari arena
	for obs in get_tree().get_nodes_in_group("rintangan_level"):
		obs.queue_free()
		
func _on_game_timer_timeout():
	game_over_panel.show()
	get_tree().paused = true

func _on_player_target_scored():
	score += 10 
	score_label.text = "Score: " + str(score) 
	final_score.text = "Score: " + str(score)

func _on_kembali_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://lobby.tscn")

func _on_ulangi_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

# FUNGSI BARU UNTUK SETUP TARGET
func setup_target():
	if target_acak:
		var random_x = randf_range(-target_area_x, target_area_x)
		var random_z = randf_range(target_area_z_max, target_area_z_min)
		
		# Pindahkan posisi target (Asumsi tinggi Y kelereng adalah 0.5)
		player_target.global_position = Vector3(random_x, 0.5, random_z)
		
		# SANGAT PENTING: Perbarui variabel spawn_position di script target
		# Jika tidak, saat jatuh/respawn, target akan kembali ke posisi lama di editor
		player_target.spawn_position = player_target.global_position
		
	# Terapkan pengaturan bergerak ke script target
	player_target.is_moving = target_bergerak

func spawn_rintangan():
	if obstacle_scene == null or jumlah_rintangan <= 0:
		return
		
	var player_z = player.global_position.z
	var target_z = player_target.global_position.z
	
	var batas_awal_z = player_z - 3.0 
	var batas_akhir_z = target_z + 5.0 
	
	for i in range(jumlah_rintangan):
		# 1. Cetak rintangan
		var obs = obstacle_scene.instantiate()
		
		# 2. Tentukan posisi
		var random_x = randf_range(-lebar_lintasan, lebar_lintasan)
		var random_z = randf_range(batas_akhir_z, batas_awal_z)
		
		# 3. SET POSISI & PENGATURAN TERLEBIH DAHULU!
		obs.position = Vector3(random_x, 0.5, random_z)
		
		if rintangan_bergerak:
			obs.is_moving = true
			obs.move_speed = randf_range(1.5, 4.0)
			obs.move_direction = 1.0 if randi() % 2 == 0 else -1.0
			
		# 4. TERAKHIR, MASUKKAN KE DALAM LEVEL
		# Dengan cara ini, saat _ready() rintangan berjalan, posisinya sudah benar.
		add_child(obs)
		obs.add_to_group("rintangan_level")
