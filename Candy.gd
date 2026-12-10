class_name Candy
extends Area2D
## Rüya 2 şekeri. Dilara değince toplanır, sayacı doldurur (PlatformerDreamController dinler).
## Beklenen node yapısı: Candy (Area2D, bu script) + CollisionShape2D + Sprite2D (← sprite).
## Görünüm (ilk dolu olan kullanılır):
##   1. texture doluysa o (tek tek seçmek için).
##   2. random_textures doluysa listeden rastgele biri (ayrı PNG'ler için).
##   3. Sprite2D'ye sprite sheet verilmişse (Animation → Hframes/Vframes > 1) sheet'ten bir kare:
##      sheet_frame >= 0 ise o kare, değilse rastgele.
##   Hiçbiri yoksa Sprite2D'nin kendi texture'ı kalır.

signal collected(value: int)

## Sayaca eklenecek miktar.
@export var value: int = 1
@export var sprite: Sprite2D
## Bu şekerin görseli (boşsa listeden / sheet'ten rastgele).
@export var texture: Texture2D
## Görsel seçilmemiş şekerlerin rastgele seçileceği tasarımlar (ayrı PNG'ler).
@export var random_textures: Array[Texture2D] = []
@export_group("Sprite Sheet")
## Sheet'teki belirli kare (0'dan, soldan sağa, yukarıdan aşağı). -1 = rastgele.
@export var sheet_frame: int = -1
## Sheet'te kaç kare dolu (sondaki boş kareler seçilmesin). 0 = Hframes × Vframes'in hepsi.
@export var sheet_frame_count: int = 0

var _is_collected: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_apply_look()


func _apply_look() -> void:
	if sprite == null:
		return
	if texture != null:
		sprite.texture = texture
		return
	var choices: Array[Texture2D] = []
	for choice: Texture2D in random_textures:
		if choice != null:
			choices.append(choice)
	if not choices.is_empty():
		sprite.texture = choices.pick_random()
		return
	_apply_sheet_frame()


func _apply_sheet_frame() -> void:
	var total: int = sprite.hframes * sprite.vframes
	if total <= 1:
		return
	if sheet_frame_count > 0:
		total = mini(total, sheet_frame_count)
	if sheet_frame >= 0:
		sprite.frame = mini(sheet_frame, total - 1)
	else:
		sprite.frame = randi_range(0, total - 1)


func _on_body_entered(body: Node2D) -> void:
	if _is_collected or not body is DreamPlatformerPlayer:
		return
	if (body as DreamPlatformerPlayer).is_dead:
		return
	_is_collected = true
	collected.emit(value)
	queue_free()
