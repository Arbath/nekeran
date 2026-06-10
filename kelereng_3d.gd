extends RigidBody3D

@export var id_pemain = 1 
@onready var label_pemain = $LabelPemain

@export var pengali_kekuatan = 0.5
@export var maksimal_tarikan = 100.0 

var is_dragging = false
var posisi_awal_klik = Vector2.ZERO

@onready var garis_panah = $Line2D

func _ready():
	garis_panah.top_level = true
	garis_panah.visible = false
	label_pemain.top_level = true 
	label_pemain.text = "P" + str(id_pemain) 

func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if get_parent().get("pemain_sekarang") != id_pemain:
				return 
			if get_parent().get("tunggu_kelereng_berhenti") == true:
				return
				
			var zona_kontrol = get_parent().get_node_or_null("CanvasLayer/ZonaKontrolVirtual")
			
			if zona_kontrol != null:
				var kotak_ui = zona_kontrol.get_global_rect()
				var posisi_mouse_layar = event.position 
				
				if not kotak_ui.has_point(posisi_mouse_layar):
					return 
			else:
				push_warning("ZonaKontrolVirtual tidak ditemukan di CanvasLayer!")
				return
			
			is_dragging = true
			
			# --- SOLUSI MOUSE 3D ---
			# Mengambil posisi mouse 2D langsung dari layar monitor
			posisi_awal_klik = get_viewport().get_mouse_position()
			
		elif event.is_released() and is_dragging:
			is_dragging = false
			garis_panah.visible = false
			tembak_kelereng()

func _process(_delta):
	# Dapatkan kamera 3D yang sedang aktif
	var kamera = get_viewport().get_camera_3d()
	
	if kamera != null:
		# --- SOLUSI TRANSLASI 3D KE 2D UNTUK UI ---
		# Ubah koordinat dunia 3D kelereng menjadi titik piksel X & Y di layar
		var posisi_kelereng_di_layar = kamera.unproject_position(global_position)
		
		# Sekarang Label dan Line2D bisa bekerja dengan normal menggunakan Vector2
		label_pemain.global_position = posisi_kelereng_di_layar + Vector2(-10, -40)
		
		if is_dragging:
			garis_panah.visible = true
			garis_panah.clear_points()
			
			var posisi_mouse_sekarang = get_viewport().get_mouse_position()
			var vektor_tarikan = posisi_awal_klik - posisi_mouse_sekarang
			
			if vektor_tarikan.length() > maksimal_tarikan:
				vektor_tarikan = vektor_tarikan.normalized() * maksimal_tarikan
				
			garis_panah.add_point(posisi_kelereng_di_layar)
			
			# --- CARA MEMENDEKKAN PANAH ---
			# Kalikan vektor_tarikan dengan angka desimal (0.1 sampai 0.9)
			# Contoh: 0.5 berarti panjang panah menjadi setengah (50%) dari tarikan aslinya.
			# Contoh: 0.3 berarti panah menjadi sangat pendek (30%).
			var vektor_visual = vektor_tarikan * 0.3
			
			garis_panah.add_point(posisi_kelereng_di_layar + vektor_visual)

func tembak_kelereng():
	var posisi_mouse_sekarang = get_viewport().get_mouse_position()
	var vektor_tarikan = posisi_awal_klik - posisi_mouse_sekarang
	
	if vektor_tarikan.length() > maksimal_tarikan:
		vektor_tarikan = vektor_tarikan.normalized() * maksimal_tarikan
		
	# Menerjemahkan Vector2 UI menjadi dorongan Vector3 di dunia game
	var gaya_dorong_3d = Vector3(vektor_tarikan.x, 0.0, vektor_tarikan.y)
	apply_central_impulse(gaya_dorong_3d * pengali_kekuatan)
	
	if get_parent().has_method("kelereng_ditembak"):
		get_parent().kelereng_ditembak()

func _physics_process(_delta):
	# Mencegah kelereng berputar terlalu liar (Sumbu X, Y, Z)
	var kecepatan_putar = angular_velocity
	angular_velocity = kecepatan_putar.clamp(Vector3(-50, -50, -50), Vector3(50, 50, 50))
