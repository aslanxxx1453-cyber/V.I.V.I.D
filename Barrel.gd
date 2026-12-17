class_name Barrel
extends Area2D
## Rüya 2 fıçısı. Kendi kendine spawn olmaz: BarrelLane oluşturur, BarrelThrower'ın ağzından yola çıkar.
##
## Hareket: rengine göre basamak atlayarak seker (Yeşil=1, Sarı=2, Kırmızı=3). Atıcı kolun 0. basamağı sayılır.
## Hız "saniyede basamak": hızlar eşitse renkler aynı sürede iner, sadece sekme ritmi farklıdır.
## Gövdesine değen Dilara ölür (havadayken de). Atladığı basamaklarda duran Dilara'ya değmez.
## Son basamaktan kenara seker → zararsız olur → düşerek solar → yok olur. Atıcı o an yeni fıçı atabilir.
##
## Tween/await yok: tüm hareket _physics_process'te → durdurulunca, silinince yarım kalan iş olmaz.
##
## Beklenen node yapısı:
##   Barrel (Area2D, bu script)
##     ├─ CollisionShape2D
##     └─ görsel (AnimatedSprite2D veya ColorRect)  ← visual
## visual bir AnimatedSprite2D ise renge göre anim_green/yellow/red animasyonunu oynatır; yoksa tier rengine boyanır.
## Atıcılar yeni fıçıyı bir kalıptan kopyaladığı için bu yapı bir .tscn dosyası olarak kaydedilir
## ve kökteki barrel_scene alanına verilir.

## Dilara'ya değdi.
signal hit_player
## Bir basamağa indi (ses için).
signal bounced(tier: int, at: Vector2)

enum State { WAITING, POPPING, HOPPING, LEAVING, FADING, FROZEN }

## Atıcının ağzında büyüyerek belirme süresi (saniye). 0 = anında belirir. Bu sırada zararsızdır.
@export var spawn_pop_time: float = 0.25
## Sekme yayının yüksekliği (piksel), atlanan her basamak için eklenir.
@export var arc_height_per_step: float = 50.0
## Kenardan düştükten sonra solup kaybolma süresi (saniye).
@export var fade_time: float = 0.3
## Havadayken dönme hızı (derece/saniye). 0 = dönmez. Sadece visual bir Node2D ise (ör. AnimatedSprite2D) döner.
@export var spin_speed: float = 360.0
@export var visual: CanvasItem
## Sprite yoksa kullanılan renkler: yeşil, sarı, kırmızı.
@export var tier_colors: Array[Color] = [Color(0.3, 0.9, 0.3), Color(1.0, 0.85, 0.2), Color(0.95, 0.25, 0.2)]

@export_group("Animasyonlar")
## visual'ın SpriteFrames'indeki renk animasyonları.
@export var anim_green: StringName = &"green"
@export var anim_yellow: StringName = &"yellow"
@export var anim_red: StringName = &"red"

## 1 = Yeşil, 2 = Sarı, 3 = Kırmızı.
var rhythm_jump_tier: int = 1
## İniş hızı (saniyede basamak).
var speed: float = 2.2
var is_harmful: bool = false
var state: State = State.WAITING

var _points: PackedVector2Array = PackedVector2Array() # Ebeveyne göre yerel: [atıcı, basamaklar (tepeden aşağı)..., çıkış]
var _index: int = 0
var _elapsed: float = 0.0
var _hop_start: Vector2 = Vector2.ZERO
var _hop_target: Vector2 = Vector2.ZERO
var _hop_duration: float = 1.0
var _hop_arc: float = 0.0
var _hop_target_index: int = 0
var _fall_velocity: float = 0.0
var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")


## Sahneye eklenmeden ÖNCE çağrılır. points: [atıcı, basamak iniş noktaları (tepeden aşağı)..., çıkış].
func setup(points: PackedVector2Array, tier: int, new_speed: float) -> void:
	_points = points
	rhythm_jump_tier = clampi(tier, 1, 3)
	speed = maxf(new_speed, 0.1)
	if _points.size() > 0:
		position = _points[0]


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# Projede physics interpolation açık: oluştuğu yerden kayarak çizilmesin.
	reset_physics_interpolation()
	if _points.size() < 3:
		push_error("Barrel: setup() çağrılmadan sahneye eklendi, siliniyor.")
		queue_free()
		return
	_apply_tier_look()
	if spawn_pop_time > 0.0:
		scale = Vector2.ONE * 0.05
		_enter_state(State.POPPING)
	else:
		_start_rhythm()


## Fıçıyı olduğu yerde durdurur (rüya bitince). Artık kimseyi öldürmez.
func freeze() -> void:
	is_harmful = false
	set_deferred(&"monitoring", false)
	_enter_state(State.FROZEN)


## Sonraki sekme: tier kadar aşağıdaki basamağa (son basamağı geçmez). Son basamaktaysa kenara seker.
func execute_rhythm_jump(tier: int) -> void:
	var last_step: int = _points.size() - 2
	if _index >= last_step:
		is_harmful = false
		set_deferred(&"monitoring", false)
		_begin_hop(_points.size() - 1, 1)
		_enter_state(State.LEAVING)
		return
	var target: int = mini(_index + tier, last_step)
	_begin_hop(target, target - _index)
	_enter_state(State.HOPPING)


func _physics_process(delta: float) -> void:
	match state:
		State.POPPING:
			_elapsed += delta
			var t: float = clampf(_elapsed / spawn_pop_time, 0.0, 1.0)
			scale = Vector2.ONE * lerpf(0.05, 1.0, t)
			if t >= 1.0:
				_start_rhythm()
		State.HOPPING, State.LEAVING:
			_spin(delta)
			_elapsed += delta
			var t: float = clampf(_elapsed / _hop_duration, 0.0, 1.0)
			position = _hop_start.lerp(_hop_target, t) + Vector2(0.0, -_hop_arc * 4.0 * t * (1.0 - t))
			if t >= 1.0:
				_on_hop_finished()
		State.FADING:
			_spin(delta)
			_elapsed += delta
			_fall_velocity += _gravity * delta
			position.y += _fall_velocity * delta
			modulate.a = 1.0 - clampf(_elapsed / maxf(fade_time, 0.01), 0.0, 1.0)
			if _elapsed >= fade_time:
				queue_free()


func _start_rhythm() -> void:
	scale = Vector2.ONE
	is_harmful = true
	# Belirirken üstünde biri duruyorsa body_entered tekrar gelmez → elle kontrol et.
	for body: Node2D in get_overlapping_bodies():
		_on_body_entered(body)
	execute_rhythm_jump(rhythm_jump_tier)


func _on_hop_finished() -> void:
	if state == State.LEAVING:
		_enter_state(State.FADING)
		return
	_index = _hop_target_index
	bounced.emit(rhythm_jump_tier, global_position)
	execute_rhythm_jump(rhythm_jump_tier)


func _begin_hop(target_index: int, steps: int) -> void:
	var step_count: float = float(maxi(steps, 1))
	_hop_start = position
	_hop_target = _points[target_index]
	_hop_target_index = target_index
	_hop_arc = arc_height_per_step * step_count
	# Süre atlanan basamakla orantılı → tüm renkler aynı hızda iner.
	_hop_duration = step_count / speed


func _enter_state(new_state: State) -> void:
	state = new_state
	_elapsed = 0.0


func _spin(delta: float) -> void:
	var visual_2d: Node2D = visual as Node2D # ColorRect gibi Control'ler döndürülmez.
	if visual_2d != null and spin_speed != 0.0:
		visual_2d.rotation_degrees += spin_speed * delta


func _apply_tier_look() -> void:
	if visual == null:
		return
	var sprite: AnimatedSprite2D = visual as AnimatedSprite2D
	var animation_name: StringName = [anim_green, anim_yellow, anim_red][rhythm_jump_tier - 1]
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(animation_name):
		sprite.play(animation_name)
	elif rhythm_jump_tier - 1 < tier_colors.size():
		visual.modulate = tier_colors[rhythm_jump_tier - 1]


func _on_body_entered(body: Node2D) -> void:
	if is_harmful and body is DreamPlatformerPlayer:
		hit_player.emit()
