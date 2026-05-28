extends RigidBody2D

# Pengaturan ID
@export var id_pemain = 1 # Ubah di Inspector: 1 untuk P1, 2 untuk P2
@onready var label_pemain = $LabelPemain

# Pengaturan kekuatan dan batas tarikan
@export var pengali_kekuatan = 5.0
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
			# 1. Cek apakah ini giliran kelereng ini?
			if get_parent().get("pemain_sekarang") != id_pemain:
				return 
			if get_parent().get("tunggu_kelereng_berhenti") == true:
				return
				
			# Mencari node ColorRect di dalam World
			var zona_kontrol = get_parent().get_node_or_null("CanvasLayer/ZonaKontrolVirtual")
			
			if zona_kontrol != null:
				# get_global_rect() mengambil ukuran dan posisi pasti dari kotak UI tersebut
				var kotak_ui = zona_kontrol.get_global_rect()
				var posisi_mouse_layar = event.position # Koordinat klik di monitor
				
				# has_point() mengecek apakah klik mouse tepat berada di dalam area kotak UI
				if not kotak_ui.has_point(posisi_mouse_layar):
					return # Batalkan jika klik di luar ColorRect
			else:
				# Jika tidak sengaja terhapus/salah nama, beri peringatan
				push_warning("ZonaKontrolVirtual tidak ditemukan di CanvasLayer!")
				return
			
			# Jika lolos (klik di dalam kotak UI), mulai menarik!
			is_dragging = true
			posisi_awal_klik = get_global_mouse_position()
			
		elif event.is_released() and is_dragging:
			is_dragging = false
			garis_panah.visible = false
			tembak_kelereng()

func _process(_delta):
	label_pemain.global_position = global_position + Vector2(-10, -40)
	if is_dragging:
		garis_panah.visible = true
		garis_panah.clear_points()
		
		var posisi_mouse_sekarang = get_global_mouse_position()
		var vektor_tarikan = posisi_awal_klik - posisi_mouse_sekarang
		
		if vektor_tarikan.length() > maksimal_tarikan:
			vektor_tarikan = vektor_tarikan.normalized() * maksimal_tarikan
			
		garis_panah.add_point(global_position)
		garis_panah.add_point(global_position + vektor_tarikan)

func tembak_kelereng():
	var posisi_mouse_sekarang = get_global_mouse_position()
	var vektor_tarikan = posisi_awal_klik - posisi_mouse_sekarang
	
	if vektor_tarikan.length() > maksimal_tarikan:
		vektor_tarikan = vektor_tarikan.normalized() * maksimal_tarikan
		
	apply_central_impulse(vektor_tarikan * pengali_kekuatan)
	
	if get_parent().has_method("kelereng_ditembak"):
		get_parent().kelereng_ditembak()

func _physics_process(_delta):
	if angular_velocity > 50:
		angular_velocity = 50
	elif angular_velocity < -50:
		angular_velocity = -50
