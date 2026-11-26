extends CharacterBody3D

const SPEED = 5.0
const DEPTH_SMOOTHING = 10.0 # Z ekseninde patikaya oturma yumuşaklığı

# Inspector panelinden sahnedeki Path3D düğümünü buraya sürükleyip bırakacağız
@export var walk_path: Path3D

@onready var anim_sprite: AnimatedSprite3D = $AnimatedSprite3D


func _physics_process(delta: float) -> void:
	# 1. Yerçekimi
	if not is_on_floor():
		velocity += get_gravity() * delta

	# 2. SADECE Sağ ve Sol (X ekseni) girdisini alıyoruz (İleri/Geri iptal edildi)
	var input_x := Input.get_axis("ui_left", "ui_right")
	
	if input_x != 0:
		velocity.x = input_x * SPEED
		anim_sprite.play("walk")
		
		# Yön çevirme
		if input_x < 0:
			anim_sprite.flip_h = true
		elif input_x > 0:
			anim_sprite.flip_h = false
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		anim_sprite.play("idle")

	# 3. DERİNLİK (Z EKSENİ) PATİKA TAKİBİ (Until Then Mantığı)
	if walk_path and walk_path.curve.point_count > 1:
		# Karakterin mevcut konumunu Path3D'nin yerel (local) uzayına çevir
		var local_pos := walk_path.to_local(global_position)
		# Patika üzerinde karaktere en yakın olan noktayı bul
		var closest_point_on_curve := walk_path.curve.get_closest_point(local_pos)
		# Bulunan noktayı tekrar dünya (global) koordinatına çevir
		var target_global_pos := walk_path.to_global(closest_point_on_curve)
		
		# Karakterin gitmesi gereken hedef Z (derinlik) noktasını hız olarak uygula
		var z_diff := target_global_pos.z - global_position.z
		velocity.z = z_diff * DEPTH_SMOOTHING
	else:
		velocity.z = 0.0

	move_and_slide()
