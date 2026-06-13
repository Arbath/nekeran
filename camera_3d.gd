extends Camera3D

var offset = Vector3.ZERO

func _ready():
	# Membuat kamera mengabaikan rotasi dari node induknya (kelereng)
	set_as_top_level(true)
	
	# Mencatat jarak awal antara kamera dan kelereng
	offset = global_position - get_parent().global_position

func _physics_process(_delta):
	# Kamera hanya mengikuti posisi kelereng, tidak ikut berputar
	if get_parent():
		global_position = get_parent().global_position + offset
