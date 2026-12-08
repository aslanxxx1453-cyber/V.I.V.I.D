class_name Candy
extends Area2D
## Rüya 2 şekeri. Dilara değince toplanır, sayacı doldurur (PlatformerDreamController dinler).
## Beklenen node yapısı: Candy (Area2D, bu script) + CollisionShape2D + görsel.
## Öneri: bir sahne dosyası yaparsan şekerlerin görünümünü tek yerden değiştirebilirsin.

signal collected(value: int)

## Sayaca eklenecek miktar.
@export var value: int = 1

var _is_collected: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _is_collected or not body is DreamPlatformerPlayer:
		return
	if (body as DreamPlatformerPlayer).is_dead:
		return
	_is_collected = true
	collected.emit(value)
	queue_free()
