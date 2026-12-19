class_name DreamPlatformerPlayer
extends CharacterBody2D
## Rüya 2'de Dilara: A/D ile yürür, Space ile SABİT yükseklikte zıplar (bir basamak çıkar / fıçı üstünden atlar).
## Ölüm ve kazanma kararını PlatformerDreamController verir; bu script sadece hareket eder.
## Beklenen node yapısı:
##   Player (CharacterBody2D, bu script)
##     ├─ CollisionShape2D
##     ├─ Sprite (AnimatedSprite2D)  ← sprite  (animasyon adları Inspector'da, "Animasyonlar" grubu)
##     └─ Camera2D                   (Dilara'yı takip eder)
## Input Map: move_left, move_right, jump; aşağı inme açıksa move_down.

## Yatay hız (piksel/saniye).
@export var move_speed: float = 240.0
## Kenardan düştükten sonra hâlâ zıplanabilen kısa süre (saniye).
@export var coyote_time: float = 0.08
## Yere inmeden hemen önce basılan zıplamanın hatırlanma süresi (saniye).
@export var jump_buffer_time: float = 0.12
@export var sprite: AnimatedSprite2D
## false iken girdi yok sayılır.
@export var can_move: bool = true
## false iken Space ile zıplanamaz (Rüya 3 Faz 1: sadece yürüme).
@export var can_jump: bool = true

## Zıplama yer çekiminden değil, yükseklik + süreden hesaplanır: yükseklik sabit kalırken hissi süreler belirler.
## Kısa süreler = daha keskin, kontrollü zıplama. Düşüş süresi yükselişten kısa olunca "süzülme" kaybolur.
@export_group("Ziplama")
## Zıplama yüksekliği (piksel). Bir basamaktan yüksek, iki basamaktan alçak olmalı.
@export var jump_height: float = 96.0
## Yerden tepeye çıkış süresi (saniye).
@export var jump_time_to_peak: float = 0.3
## Tepeden aynı yüksekliğe iniş süresi (saniye). Kenardan yürüyerek düşerken de bu yer çekimi kullanılır.
@export var jump_time_to_descent: float = 0.22
## En yüksek düşüş hızı (piksel/saniye). 0 = sınırsız.
@export var max_fall_speed: float = 600.0
## Açıksa Space erken bırakılınca zıplama kısalır (Hollow Knight gibi). Kapalıyken her zıplama aynı yükseklikte.
@export var variable_jump: bool = false
## variable_jump açıkken Space bırakılınca kalan yükselme hızının çarpanı (0 = hemen düşmeye başlar).
@export_range(0.0, 1.0) var jump_cut_multiplier: float = 0.4

@export_group("Aşağı İnme")
## Açıksa üstünde durduğu BreakablePlatform'dan drop_action ile aşağı iner (Rüya 3 Faz 2). Masa gibi diğer
## zeminlerden inilmez.
@export var can_drop_through: bool = false
## Input Map'teki aşağı inme aksiyonu.
@export var drop_action: StringName = &"move_down"
## Platformun içinden geçerken çarpışmanın kapalı kaldığı süre (saniye). Platformdan tamamen çıkacak kadar uzun olmalı.
@export var drop_through_time: float = 0.25

@export_group("Animasyonlar")
## SpriteFrames'teki animasyon adları. Boş veya bulunamayan ad atlanır.
@export var anim_idle: StringName = &"idle"
@export var anim_run: StringName = &"run"
@export var anim_jump: StringName = &"jump"
@export var anim_fall: StringName = &"fall"
@export var anim_dead: StringName = &"dead"

## Zıpladı (ses için).
signal jumped
## Havadan yere indi (ses için).
signal landed

var is_dead: bool = false
var _was_on_floor: bool = true

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
## Oyun duraklatmadan çıkarken (öğretici kartı / pause menüsü Space ile kapatıldı) Space basılıysa,
## bırakılana kadar zıplama yok sayılır: kartı kapatan tuş Dilara'yı zıplatmasın.
var _jump_locked: bool = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_jump_locked = true


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += _current_gravity() * delta
		if max_fall_speed > 0.0:
			velocity.y = minf(velocity.y, max_fall_speed)

	var accepts_input: bool = can_move and not is_dead and not LevelManager.is_transitioning
	var input_x: float = Input.get_axis(&"move_left", &"move_right") if accepts_input else 0.0
	velocity.x = input_x * move_speed

	_coyote_timer = coyote_time if is_on_floor() else maxf(_coyote_timer - delta, 0.0)
	if _jump_locked and not Input.is_action_pressed(&"jump"):
		_jump_locked = false
	if accepts_input and can_jump and not _jump_locked and Input.is_action_just_pressed(&"jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = _jump_velocity()
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		jumped.emit()
	elif variable_jump and velocity.y < 0.0 and Input.is_action_just_released(&"jump"):
		velocity.y *= jump_cut_multiplier

	if accepts_input and can_drop_through and is_on_floor() and InputMap.has_action(drop_action) \
			and Input.is_action_pressed(drop_action):
		_try_drop_through()

	move_and_slide()
	var on_floor: bool = is_on_floor()
	if on_floor and not _was_on_floor and not is_dead:
		landed.emit()
	_was_on_floor = on_floor
	_update_animation(input_x)


## Controller öldüğüne karar verince çağırır.
func die() -> void:
	is_dead = true
	velocity = Vector2.ZERO
	_play(anim_dead)


## Üstünde durduğu BreakablePlatform'la çarpışmayı kısa süre kapatır; Dilara içinden aşağı düşer.
func _try_drop_through() -> void:
	for i: int in get_slide_collision_count():
		var collision: KinematicCollision2D = get_slide_collision(i)
		if collision.get_normal().y > -0.7:
			continue # Zemin değil (duvar / tavan).
		var platform: BreakablePlatform = collision.get_collider() as BreakablePlatform
		if platform == null:
			continue
		add_collision_exception_with(platform)
		velocity.y = maxf(velocity.y, 1.0)
		# Timer'a bağlanıyor (await değil): sahne kapanırsa çağrı kendiliğinden düşer.
		get_tree().create_timer(maxf(drop_through_time, 0.01), false, true).timeout \
				.connect(_end_drop_through.bind(platform))
		return


func _end_drop_through(platform: BreakablePlatform) -> void:
	if is_instance_valid(platform):
		remove_collision_exception_with(platform)


## Yükselirken yükseliş, düşerken düşüş yer çekimi. h = g·t²/2 → g = 2h / t².
func _current_gravity() -> float:
	var time: float = jump_time_to_peak if velocity.y < 0.0 else jump_time_to_descent
	return 2.0 * jump_height / pow(maxf(time, 0.01), 2.0)


## Tepeye tam jump_time_to_peak'te varan başlangıç hızı: v = 2h / t (yukarı = eksi).
func _jump_velocity() -> float:
	return -2.0 * jump_height / maxf(jump_time_to_peak, 0.01)


## Kazanınca: hareket kilitlenir.
func freeze() -> void:
	can_move = false


func _update_animation(input_x: float) -> void:
	if is_dead or sprite == null:
		return
	if input_x != 0.0:
		sprite.flip_h = input_x < 0.0
	if not is_on_floor():
		_play(anim_jump if velocity.y < 0.0 else anim_fall)
	elif input_x != 0.0:
		_play(anim_run)
	else:
		_play(anim_idle)


func _play(animation_name: StringName) -> void:
	if animation_name.is_empty():
		return
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(animation_name):
		sprite.play(animation_name)
