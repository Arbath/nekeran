extends RigidBody3D

signal scored 

var spawn_position: Vector3 = Vector3.ZERO
var is_respawning: bool = false
@export var fall_limit_y: float = -2.0

# ==========================================
# VARIABEL BERGERAK (DIPERBARUI)
# ==========================================
@export var is_moving: bool = false
@export var move_speed: float = 2.0 
@export var batas_area_x: float = 4.0 # <- Ganti patrol_distance menjadi batas mutlak lantai
var move_direction: float = 1.0 
# ==========================================

func _ready():
	spawn_position = global_position

func _physics_process(_delta):
	# Deteksi jatuh ke jurang
	if global_position.y < fall_limit_y and not is_respawning:
		target_scored()
		
	# LOGIKA MONDAR-MANDIR YANG AMAN (ANTI JATUH)
	if is_moving and not is_respawning:
		# Mengecek langsung apakah posisi target sudah melebihi batas ujung lantai
		if global_position.x > batas_area_x:
			move_direction = -1.0 # Putar balik ke kiri
		elif global_position.x < -batas_area_x:
			move_direction = 1.0 # Putar balik ke kanan
			
		# Terapkan kecepatan pada sumbu X
		var current_vel = linear_velocity
		current_vel.x = move_speed * move_direction
		linear_velocity = current_vel

func target_scored():
	is_respawning = true
	scored.emit() 
	
	visible = false
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	
	await get_tree().create_timer(1.0).timeout
	
	global_position = spawn_position
	visible = true
	freeze = false
	is_respawning = false
