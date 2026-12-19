class_name BossFireball
extends Area2D
## Rüya 3 Faz 2: ejderhanın ağzından masaya atılan ateş topu. Uçarken değerse Dilara ölür;
## masaya çarpınca kaybolur ve impacted sinyali verir (BossPhase masayı yakar).
## Sahnede tek bir ateş topu durur, her atışta yeniden kullanılır.
##
## Beklenen node yapısı:
##   Fireball (Area2D, bu script)
##     ├─ CollisionShape2D
##     └─ Sprite (Sprite2D / AnimatedSprite2D)

signal impacted

## Uçuş hızı (piksel/saniye).
@export var speed: float = 450.0
## Açıksa ateş topu gittiği yöne döner (resim sağa bakacak şekilde çizilmiş olmalı).
@export var rotate_to_direction: bool = false

var is_flying: bool = false
var _tween: Tween


func _ready() -> void:
	visible = false


func launch(from: Vector2, to: Vector2) -> void:
	stop()
	global_position = from
	if rotate_to_direction:
		rotation = (to - from).angle()
	visible = true
	# Konum + dönüş + görünürlük ayarlandıktan SONRA: yoksa eski yerinden/açısından kayarak çizilir.
	reset_physics_interpolation()
	is_flying = true
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "global_position", to, from.distance_to(to) / maxf(speed, 1.0)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_on_arrived)


func hits(body: Node2D) -> bool:
	return is_flying and body != null and overlaps_body(body)


## Rüya bitti: ateş topu olduğu yerde durur.
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	# Uçarken durdurulursa (Dilara öldü / Gözde bayıldı) havada asılı kalmasın.
	is_flying = false
	visible = false


func _on_arrived() -> void:
	is_flying = false
	visible = false
	impacted.emit()
