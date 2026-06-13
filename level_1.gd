extends Node3D

# VARIABEL UNTUK MENYIMPAN POIN
var score: int = 0 

@onready var time_label = $UI/TimeLabel
@onready var score_label = $UI/ScoreLabel # Masukkan referensi label poin
@onready var final_score = $UI/PanelGameOver/ScoreGO
@onready var game_timer = $GameTimer
@onready var game_over_panel = $UI/PanelGameOver

func _ready():
	# Pastikan tampilan poin awal adalah 0 saat game dimulai
	score_label.text = "Score: 0"
	game_over_panel.hide()

func _process(_delta):
	var time_left = int(game_timer.time_left)
	time_label.text = str(time_left) + "s"

func _on_game_timer_timeout():
	game_over_panel.show()
	get_tree().paused = true

# FUNGSI BARU UNTUK MENAMBAH POIN
func _on_player_target_scored():
	score += 10 # Setiap target jatuh, tambah 10 poin (silakan ubah angkanya)
	score_label.text = "Score: " + str(score) # Update teks di layar
	final_score.text = "Score: " + str(score)

func _on_kembali_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://lobby.tscn")

func _on_ulangi_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://level_1.tscn")
