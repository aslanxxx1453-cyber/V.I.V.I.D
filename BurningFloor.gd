class_name BurningFloor
extends Area2D
## Rüya 3 Faz 2: ateş topu masaya çarpınca masanın yüzeyi boydan boya yanar. Yandığı sürece değen Dilara ölür.
## Bu alan masanın kendisi değil, yüzeyinin hemen üstündeki ince şerittir (masanın çarpışması ayrı node'da).
##
## Beklenen node yapısı:
##   FloorFire (Area2D, bu script)
##     ├─ CollisionShape2D               (masa yüzeyini boydan boya kaplayan ince dikdörtgen;
##     │                                  masada duran Dilara'nın ayaklarına değmeli)
##     └─ Fire (Sprite2D / AnimatedSprite2D / TileMapLayer...) ← fire_visual: yanarken görünür

signal ignited
signal extinguished

@export var fire_visual: CanvasItem
## fire_visual bir AnimatedSprite2D ise yanarken oynayan animasyon (SpriteFrames'te döngü açık olmalı).
@export var fire_animation: StringName = &"default"

var is_burning: bool = false
## Üst üste ateş gelirse eski zamanlayıcı yok sayılsın diye.
var _burn_id: int = 0


func _ready() -> void:
	if fire_visual != null:
		fire_visual.visible = false


## duration saniye yanar. Zaten yanıyorsa süre baştan başlar.
func ignite(duration: float) -> void:
	_burn_id += 1
	var was_burning: bool = is_burning
	is_burning = true
	if fire_visual != null:
		fire_visual.visible = true
		var anim_sprite: AnimatedSprite2D = fire_visual as AnimatedSprite2D
		if not was_burning and anim_sprite != null and anim_sprite.sprite_frames != null \
				and anim_sprite.sprite_frames.has_animation(fire_animation):
			anim_sprite.play(fire_animation)
	if not was_burning:
		ignited.emit()
	get_tree().create_timer(maxf(duration, 0.01), false, true).timeout.connect(_on_burn_timeout.bind(_burn_id))


func extinguish() -> void:
	if not is_burning:
		return
	is_burning = false
	if fire_visual != null:
		fire_visual.visible = false
		if fire_visual is AnimatedSprite2D:
			(fire_visual as AnimatedSprite2D).stop()
	extinguished.emit()


func hits(body: Node2D) -> bool:
	return is_burning and body != null and overlaps_body(body)


func _on_burn_timeout(id: int) -> void:
	if id == _burn_id:
		extinguish()
