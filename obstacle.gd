extends AnimatableBody3D

@export var is_moving: bool = false
@export var move_speed: float = 2.0
@export var patrol_distance: float = 3.0

var start_x: float = 0.0
var move_direction: float = 1.0

func _ready():
	# Catat posisi awal sumbu X saat dimunculkan
	start_x = global_position.x

func _physics_process(delta):
	if is_moving:
		# Gerakkan kubus ke kiri/kanan
		global_position.x += move_speed * move_direction * delta
		
		# Putar balik jika sudah mencapai batas patroli
		var distance_from_start = global_position.x - start_x
		if distance_from_start > patrol_distance:
			move_direction = -1.0
		elif distance_from_start < -patrol_distance:
			move_direction = 1.0
