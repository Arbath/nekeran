extends RigidBody3D
signal posisi_direset

@export var max_power: float = 100.0
@export var fall_limit_y: float = -0.1 

var start_position: Vector3 = Vector3.ZERO
var is_respawning: bool = false
var shot_fired: bool = false
var is_dragging: bool = false

# --- VARIABEL JOYSTICK BARU ---
var joystick_vector: Vector2 = Vector2.ZERO
var max_joystick_radius: float = 50.0 # Sesuaikan dengan ukuran jari-jari AnalogRing kamu

@onready var aim_pivot = $AimPivot
@onready var arrow = $AimPivot/Arrow

# Referensi ke UI Analog dan Power Bar
@onready var analog_ring = $PlayerUI/AnalogRing
@onready var analog_knob = $PlayerUI/AnalogRing/AnalogKnob
@onready var power_bar = $PlayerUI/PowerBar

func _ready():
	aim_pivot.set_as_top_level(true)
	arrow.visible = false
	start_position = global_position
	
	# Atur tampilan UI ke posisi awal
	reset_joystick()

func _input(event):
	if is_respawning or shot_fired: return
	
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		# Menentukan titik tengah Analog Ring di layar
		var ring_center = analog_ring.global_position + (analog_ring.size / 2.0)
		
		if event.pressed:
			# Mengecek apakah pemain menyentuh area dekat Analog
			if event.position.distance_to(ring_center) <= max_joystick_radius * 2.0:
				is_dragging = true
				arrow.visible = true
		else:
			# Saat dilepas
			if is_dragging:
				is_dragging = false
				arrow.visible = false
				shoot_marble()
				reset_joystick()
				
	if is_dragging and (event is InputEventScreenDrag or event is InputEventMouseMotion):
		var ring_center = analog_ring.global_position + (analog_ring.size / 2.0)
		
		# Arah tarikan dari tengah Ring ke jari pemain
		var dir = event.position - ring_center
		
		# Kunci posisi Knob agar tidak keluar dari batas lingkaran
		if dir.length() > max_joystick_radius:
			dir = dir.normalized() * max_joystick_radius
			
		# Pindahkan Knob secara visual mengikuti jari
		analog_knob.global_position = ring_center + dir - (analog_knob.size / 2.0)
		
		# Hitung nilai tarikan dalam bentuk persentase (0.0 sampai 1.0)
		joystick_vector = dir / max_joystick_radius
		
		# Isi Power Bar sesuai kekuatan tarikan (dikali 100 karena ProgressBar maksimal 100)
		power_bar.value = joystick_vector.length() * 100.0

func reset_joystick():
	# Mengembalikan analog dan bar ke posisi nol
	joystick_vector = Vector2.ZERO
	power_bar.value = 0
	if analog_ring and analog_knob:
		analog_knob.position = (analog_ring.size / 2.0) - (analog_knob.size / 2.0)

func _physics_process(_delta):
	# AimPivot selalu mengikuti posisi kelereng
	aim_pivot.global_position = global_position
	
	if is_dragging:
		var aim_dir = Vector3(-joystick_vector.x, 0, -joystick_vector.y)
		
		# Jika analog ditarik sedikit saja
		if aim_dir.length() > 0.05:
			# Putar AimPivot (dan panah di atasnya) menghadap arah bidikan
			aim_pivot.look_at(aim_pivot.global_position + aim_dir, Vector3.UP)
			
			# KITA HAPUS SEMUA KODE SCALE DI SINI
			# Panah sekarang ukurannya tetap, hanya berputar mengikuti analog
			
	# Reset jika masuk jurang
	if global_position.y < fall_limit_y and not is_respawning:
		reset_player_position()
		
	# Reset jika kelereng sudah berhenti
	if shot_fired and not is_respawning:
		if linear_velocity.length() < 0.15:
			reset_player_position()

func shoot_marble():
	# DIBALIK (-): Kekuatan dorong berlawanan dengan arah tarikan analog
	var aim_dir = Vector3(-joystick_vector.x, 0, -joystick_vector.y)
	
	# Karena aim_dir maksimal adalah 1.0, kita tinggal kalikan dengan max_power
	var power = aim_dir.length() * max_power
	
	if power > 1.0:
		apply_central_impulse(aim_dir.normalized() * power)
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
	posisi_direset.emit()
