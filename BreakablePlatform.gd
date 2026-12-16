class_name BreakablePlatform
extends StaticBody2D
## Rüya 3 Faz 2: pençenin aşağı vurmasıyla kırılan platform. respawn_time sonra geri gelir.
##
## Beklenen node yapısı:
##   LeftPlatform (StaticBody2D, bu script)
##     ├─ CollisionShape2D   ← collision (One Way Collision açık önerilir: alttan zıplanarak çıkılır)
##     └─ Sprite (Sprite2D / AnimatedSprite2D) ← sprite
## sprite AnimatedSprite2D ise kırılınca anim_broken, geri gelince anim_intact oynar;
## değilse kırılınca gizlenir.

signal broken
signal restored

@export var collision: CollisionShape2D
@export var sprite: CanvasItem
## Kırıldıktan kaç saniye sonra geri gelir.
@export var respawn_time: float = 5.0

@export_group("Animasyonlar")
@export var anim_intact: StringName = &"intact"
@export var anim_broken: StringName = &"broken"

var is_broken: bool = false


func _ready() -> void:
	if collision == null:
		push_error("BreakablePlatform (%s): collision bağlı değil." % name)
	_play(anim_intact)


func break_platform() -> void:
	if is_broken:
		return
	is_broken = true
	if collision != null:
		collision.set_deferred("disabled", true)
	if not _play(anim_broken) and sprite != null:
		sprite.visible = false
	broken.emit()
	# Timer'a bağlanıyor (await değil): sahne kapanırsa çağrı kendiliğinden düşer.
	get_tree().create_timer(maxf(respawn_time, 0.01), false, true).timeout.connect(_restore)


func _restore() -> void:
	if not is_broken:
		return
	is_broken = false
	if collision != null:
		collision.set_deferred("disabled", false)
	if sprite != null:
		sprite.visible = true
	_play(anim_intact)
	restored.emit()


## Animasyon oynatılabildiyse true.
func _play(animation_name: StringName) -> bool:
	var animated: AnimatedSprite2D = sprite as AnimatedSprite2D
	if animation_name.is_empty() or animated == null or animated.sprite_frames == null:
		return false
	if not animated.sprite_frames.has_animation(animation_name):
		return false
	animated.play(animation_name)
	return true
