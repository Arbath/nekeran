extends RigidBody3D

signal scored 

var spawn_position: Vector3 = Vector3.ZERO
var is_respawning: bool = false
@export var fall_limit_y: float = -0.1

# ==========================================
# VARIABEL BARU UNTUK FITUR BERGERAK
# ==========================================
@export var is_moving: bool = false # Sakelar nyala/mati
@export var move_speed: float = 2.0 # Kecepatan gerak
@export var patrol_distance: float = 3.0 # Jarak maksimal ke kiri/kanan
var move_direction: float = 1.0 # 1 untuk kanan, -1 untuk kiri
# ==========================================

func _ready():
	spawn_position = global_position

func _physics_process(_delta):
	# Deteksi jatuh ke jurang
	if global_position.y < fall_limit_y and not is_respawning:
		target_scored()
		
	# LOGIKA MONDAR-MANDIR KIRI & KANAN (Sumbu X)
	if is_moving and not is_respawning:
		# Hitung jarak kelereng saat ini dari titik awal dia muncul
		var distance_from_start = global_position.x - spawn_position.x
		
		# Jika sudah melewati batas jarak ke kanan atau ke kiri, putar balik!
		if distance_from_start > patrol_distance:
			move_direction = -1.0
		elif distance_from_start < -patrol_distance:
			move_direction = 1.0
			
		# Terapkan kecepatan pada sumbu X (kiri/kanan)
		# Sumbu Y (jatuh) dan Z (terpental ke belakang) tidak kita ubah agar fisikanya tetap jalan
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
