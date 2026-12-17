class_name PlayerMovement25D
extends CharacterBody3D
## Gerçek dünya 2.5D hareketi: Dilara bir Path3D çizgisi boyunca sağa/sola yürür.
## Z (derinlik) oyuncu kontrolünde DEĞİL; yol nereye kıvrılırsa karakter oraya gider.
## Gerekli sahne yapısı:
##   Path3D
##     └─ PathFollow3D   ← path_follow_ref
##   Path3D (isteğe bağlı dönüş yolu)
##     └─ PathFollow3D   ← return_path_follow
##   CharacterBody3D (bu script)
##     ├─ CollisionShape3D
##     └─ AnimatedSprite3D   ← sprite_3d  ("idle" ve "walk" animasyonları)
## İki yol da AYNI yönde (soldan sağa) çizilmeli.

## Yol boyunca yürüme hızı (birim/saniye).
@export var move_speed: float = 5.0
## Gidiş yolu (sağa yürürken). Path3D'nin çocuğu olan PathFollow3D'yi buraya bağla.
@export var path_follow_ref: PathFollow3D
## Dönüş yolu (sola yürürken). Boş bırakılırsa iki yönde de gidiş yolu kullanılır.
@export var return_path_follow: PathFollow3D
## Yollar arası geçişte karakterin yeni yola kayma hızı, move_speed'in katı olarak.
@export var path_switch_speed_multiplier: float = 1.0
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
## Ayak sesi (tek adım sesi; karakterin altına eklenen AudioStreamPlayer / AudioStreamPlayer3D).
## "walk" animasyonu walk_step_frames'teki karelere geldikçe çalar: animasyon hızlanırsa adımlar da hızlanır.
@export var walk_sound: Node
## Ayağın yere değdiği kareler (0'dan sayılır). SpriteFrames'te walk animasyonuna bakıp seç.
@export var walk_step_frames: Array[int] = [0, 4]
## Yürüme sesi için en düşük hız (m/s); duvara yürürken ses çalmasın.
@export var walk_sound_min_speed: float = 0.3

## Şu an takip edilen yol (gidiş veya dönüş).
var _active_follow: PathFollow3D


func _ready() -> void:
	if sprite_3d != null and normal_frames == null:
		normal_frames = sprite_3d.sprite_frames
	if sprite_3d != null:
		sprite_3d.frame_changed.connect(_on_sprite_frame_changed)
	if path_follow_ref == null:
		push_error("PlayerMovement25D: path_follow_ref bağlı değil. Inspector'dan PathFollow3D'yi seç.")
		return
	path_follow_ref.loop = false # Yolun sonunda başa ışınlanmasın.
	if return_path_follow != null:
		return_path_follow.loop = false
	_active_follow = path_follow_ref
	_snap_progress_to_body()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_x: float = 0.0
	if can_move and not LevelManager.is_player_locked():
		input_x = Input.get_axis(&"move_left", &"move_right")

	move_along_route(input_x)
	_update_animation(input_x)

	move_and_slide()

	# Bir engele takıldıysa yol üzerindeki ilerlemeyi karakterin gerçek konumuna eşitle.
	_snap_progress_to_body()


## input_x: -1 (sol) … 1 (sağ). Yol üzerinde ilerler ve X/Z hızını o noktaya doğru ayarlar.
## Sağa giderken gidiş yolu, sola giderken (varsa) dönüş yolu kullanılır.
func move_along_route(input_x: float) -> void:
	if path_follow_ref == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return

	_select_active_path(input_x)

	var direction: float = -input_x if invert_direction else input_x
	var delta: float = get_physics_process_delta_time()
	_active_follow.progress += direction * move_speed * delta

	# Yoldaki hedef noktaya ulaşmak için gereken X/Z hızı. Y yerçekimine kalır.
	var target: Vector3 = _active_follow.global_position
	var horizontal: Vector3 = Vector3(target.x - global_position.x, 0.0, target.z - global_position.z) / delta
	# Hız sınırı: yol değişince karakter yeni yola ışınlanmaz, yürüyerek kayar.
	horizontal = horizontal.limit_length(move_speed * maxf(path_switch_speed_multiplier, 1.0))
	velocity.x = horizontal.x
	velocity.z = horizontal.z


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


## Hareket yönüne göre gidiş/dönüş yolunu seçer. Durunca son yol korunur.
## Yürüme animasyonu bir adım karesine gelince ayak sesi çalar (duvara yürürken çalmaz).
func _on_sprite_frame_changed() -> void:
	if walk_sound == null or sprite_3d.animation != &"walk" or not sprite_3d.is_playing():
		return
	if not sprite_3d.frame in walk_step_frames:
		return
	if Vector2(velocity.x, velocity.z).length() < walk_sound_min_speed:
		return
	walk_sound.call(&"play")


func _select_active_path(input_x: float) -> void:
	var wanted: PathFollow3D = _active_follow
	if input_x > 0.0:
		wanted = path_follow_ref
	elif input_x < 0.0 and return_path_follow != null:
		wanted = return_path_follow
	if wanted != _active_follow:
		_active_follow = wanted
		_snap_progress_to_body() # Yeni yolda karaktere en yakın noktadan başla.


## Karakterin konumuna en yakın yol noktasını bulur ve aktif PathFollow3D'yi oraya taşır.
func _snap_progress_to_body() -> void:
	if _active_follow == null:
		return
	var path: Path3D = _active_follow.get_parent() as Path3D
	if path == null or path.curve == null:
		return
	var local_position: Vector3 = path.to_local(global_position)
	_active_follow.progress = path.curve.get_closest_offset(local_position)
