extends CharacterBody3D

const SPEED = 10
const JUMP_VELOCITY = 4.5

# Sahne ağacındaki düğüm adın hala Sprite3D ise burayı $Sprite3D olarak değiştir
@onready var anim_sprite: AnimatedSprite3D = $AnimatedSprite3D


func _physics_process(delta: float) -> void:
	# Yerçekimi
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Tuş girdilerini al
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	# 1. HAREKET HESAPLAMASI (Hem X hem Z aynı anda çalışmalı)
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		# Tuşlara basılmıyorsa karakteri durdur
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	# 2. ANİMASYON KONTROLÜ (Sadece sağa/sola yürürken walk, diğer her durumda idle)
	if direction.x != 0:
		anim_sprite.play("walk")
		
		# Yön çevirme (Flip)
		if direction.x < 0:
			anim_sprite.flip_h = true
		elif direction.x > 0:
			anim_sprite.flip_h = false
	else:
		# Karakter duruyorsa VEYA sadece ileri/geri (Z ekseninde) gidiyorsa idle oynat
		anim_sprite.play("idle")

	move_and_slide()
