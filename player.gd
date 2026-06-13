extends RigidBody3D

@export var max_power: float = 100
@export var power_multiplier: float = 5.0 

var is_dragging: bool = false
var drag_start_pos: Vector2 = Vector2.ZERO
var drag_current_pos: Vector2 = Vector2.ZERO
var start_position: Vector3 = Vector3.ZERO
var is_respawning: bool = false
@export var fall_limit_y: float = -0.1 

# BANNER BARU: Mencegah input & mendeteksi kapan kelereng sedang meluncur
var shot_fired: bool = false

@onready var aim_pivot = $AimPivot
@onready var arrow = $AimPivot/Arrow

func _ready():
	aim_pivot.set_as_top_level(true)
	arrow.visible = false
	start_position = global_position

func _input(event):
	# JIKA SEDANG RESPAWN ATAU KELERENG LAGI MELUNCUR, KUNCI INPUTNYA
	if is_respawning or shot_fired: return
	
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.position.x > get_viewport().get_visible_rect().size.x / 2.0:
			if event.pressed:
				is_dragging = true
				drag_start_pos = event.position
				arrow.visible = true
			else:
				if is_dragging:
					is_dragging = false
					arrow.visible = false
					shoot_marble()
	
	if is_dragging and (event is InputEventScreenDrag or event is InputEventMouseMotion):
		drag_current_pos = event.position

func _physics_process(_delta):
	aim_pivot.global_position = global_position
	
	if is_dragging:
		var drag_vector = drag_start_pos - drag_current_pos
		var aim_dir = Vector3(drag_vector.x, 0, drag_vector.y)
		
		if aim_dir.length() > 0.1:
			aim_pivot.look_at(aim_pivot.global_position + aim_dir, Vector3.UP)
			var pull_length = clamp(aim_dir.length() * power_multiplier, 0, max_power)
			arrow.scale.z = max(pull_length / 5.0, 0.5)
			
	# 1. KONDISI RESET JIKA MASUK JURANG
	if global_position.y < fall_limit_y and not is_respawning:
		reset_player_position()
		
	# 2. KONDISI RESET JIKA KELERENG SUDAH BERHENTI DI ATAS LANTAI
	if shot_fired and not is_respawning:
		# linear_velocity.length() adalah kecepatan mutlak kelereng.
		# Jika di bawah 0.15, artinya kelereng sudah hampir diam/berhenti menggelinding.
		if linear_velocity.length() < 0.15:
			reset_player_position()

func shoot_marble():
	var drag_vector = drag_start_pos - drag_current_pos
	var aim_dir = Vector3(drag_vector.x, 0, drag_vector.y)
	var power = clamp(aim_dir.length() * power_multiplier, 0, max_power)
	
	if power > 1.0:
		apply_central_impulse(aim_dir.normalized() * power)
		
		# Panggil fungsi untuk mulai mengawasi pergerakan kelereng
		start_tracking_shot()

func start_tracking_shot():
	# JEDA LOGIKA: Berikan waktu 0.5 detik agar kelereng sempat meluncur dulu.
	# Jika tidak diberi jeda, program akan langsung mendeteksi kelereng "diam" 
	# pada frame yang sama saat disentil sebelum fisika sempat berjalan.
	await get_tree().create_timer(0.5).timeout
	
	# Jika dalam waktu 0.5 detik kelereng belum masuk jurang/kena target, aktifkan deteksi berhenti
	if not is_respawning:
		shot_fired = true

func reset_player_position():
	is_respawning = true
	shot_fired = false # Matikan status tracking tembakan agar tidak looping otomatis
	
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	freeze = true 
	
	await get_tree().create_timer(1.0).timeout
	
	global_position = start_position + Vector3(0, 0.2, 0)
	
	freeze = false 
	is_respawning = false
