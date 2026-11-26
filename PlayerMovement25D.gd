class_name PlayerMovement25D
extends CharacterBody3D
## Gerçek dünya 2.5D hareketi: Dilara bir Path3D çizgisi boyunca sağa/sola yürür.
## Z (derinlik) oyuncu kontrolünde DEĞİL; yol nereye kıvrılırsa karakter oraya gider.
## Gerekli sahne yapısı:
##   Path3D
##     └─ PathFollow3D   ← path_follow_ref
##   CharacterBody3D (bu script)
##     ├─ CollisionShape3D
##     └─ AnimatedSprite3D   ← sprite_3d  ("idle" ve "walk" animasyonları)

## Yol boyunca yürüme hızı (birim/saniye).
@export var move_speed: float = 5.0
## Yolun üzerindeki takipçi. Path3D'nin çocuğu olan PathFollow3D'yi buraya bağla.
@export var path_follow_ref: PathFollow3D
## Karakterin sprite'ı.
@export var sprite_3d: AnimatedSprite3D
## Yol sağdan sola çizildiyse işaretle (sağ tuş yolda geri gitmesin).
@export var invert_direction: bool = false
## Gerçek dünya kıyafeti (boş bırakılırsa sahnedeki mevcut SpriteFrames kullanılır).
@export var normal_frames: SpriteFrames
## Rüya kıyafetleri: 0 = Ep 1, 1 = Ep 2, 2 = Ep 3.
@export var dream_costume_frames: Array[SpriteFrames] = []
## false iken oyuncu girdisi yok sayılır (cutscene, diyalog vb.).
@export var can_move: bool = true


func _ready() -> void:
	if sprite_3d != null and normal_frames == null:
		normal_frames = sprite_3d.sprite_frames
	if path_follow_ref == null:
		push_error("PlayerMovement25D: path_follow_ref bağlı değil. Inspector'dan PathFollow3D'yi seç.")
		return
	path_follow_ref.loop = false # Yolun sonunda başa ışınlanmasın.
	_snap_progress_to_body()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_x: float = 0.0
	if can_move and not LevelManager.is_transitioning:
		input_x = Input.get_axis(&"move_left", &"move_right")

	move_along_route(input_x)
	_update_animation(input_x)

	move_and_slide()

	# Bir engele takıldıysa yol üzerindeki ilerlemeyi karakterin gerçek konumuna eşitle.
	_snap_progress_to_body()


## input_x: -1 (sol) … 1 (sağ). Yol üzerinde ilerler ve X/Z hızını o noktaya doğru ayarlar.
func move_along_route(input_x: float) -> void:
	if path_follow_ref == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var direction: float = -input_x if invert_direction else input_x
	var delta: float = get_physics_process_delta_time()
	path_follow_ref.progress += direction * move_speed * delta

	# Yoldaki hedef noktaya ulaşmak için gereken X/Z hızı. Y yerçekimine kalır.
	var target: Vector3 = path_follow_ref.global_position
	velocity.x = (target.x - global_position.x) / delta
	velocity.z = (target.z - global_position.z) / delta


## 0 = gerçek dünya kıyafeti, 1-3 = ilgili bölümün rüya kıyafeti.
func set_dream_costume(episode_id: int) -> void:
	if sprite_3d == null:
		return
	var frames: SpriteFrames = normal_frames
	var index: int = episode_id - 1
	if episode_id > 0:
		if index < dream_costume_frames.size() and dream_costume_frames[index] != null:
			frames = dream_costume_frames[index]
		else:
			push_warning("PlayerMovement25D: Ep %d için rüya kıyafeti atanmamış." % episode_id)
			return
	var current_animation: StringName = sprite_3d.animation
	sprite_3d.sprite_frames = frames
	sprite_3d.play(current_animation)


func _update_animation(input_x: float) -> void:
	if sprite_3d == null:
		return
	if input_x != 0.0:
		sprite_3d.play(&"walk")
		sprite_3d.flip_h = input_x < 0.0
	else:
		sprite_3d.play(&"idle")


## Karakterin konumuna en yakın yol noktasını bulur ve PathFollow3D'yi oraya taşır.
func _snap_progress_to_body() -> void:
	if path_follow_ref == null:
		return
	var path: Path3D = path_follow_ref.get_parent() as Path3D
	if path == null or path.curve == null:
		return
	var local_position: Vector3 = path.to_local(global_position)
	path_follow_ref.progress = path.curve.get_closest_offset(local_position)
