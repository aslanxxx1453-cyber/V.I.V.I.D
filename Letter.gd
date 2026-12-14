class_name Letter
extends Node2D
## Rüya 3 Faz 1: konveyördeki renkli mühürlü mektup. Oyun sırasında MailPhase kopyalar (kalıp sahne).
## Konveyör üzerindeki hareketini MailPhase yürütür; bu script düşme / çekilme / öğütülme animasyonlarını yapar.
##
## Beklenen node yapısı (kalıp sahne, ör. Letter.tscn):
##   Letter (Node2D, bu script)
##     ├─ Sprite (Sprite2D)   ← sprite: zarf. Departmanın letter_texture'ı doluysa o resim konur.
##     └─ Seal (Sprite2D)     ← seal (isteğe bağlı): mühür, departman rengine boyanır.
## seal boşsa ve departmanın resmi yoksa zarfın kendisi departman rengine boyanır.

enum State { FALLING, ON_BELT, LEAVING }

## Konveyöre indi (ses için).
signal landed(letter: Letter)

@export var sprite: Sprite2D
@export var seal: CanvasItem

## Bu mektubun ait olduğu departman makinesinin sırası (MailPhase'teki makine listesi).
var department_index: int = -1
var state: State = State.FALLING
## Konveyörün başından itibaren alınan yol (piksel). MailPhase günceller.
var belt_distance: float = 0.0


## MailPhase mektubu ürettiğinde çağırır.
func setup(index: int, color: Color, texture: Texture2D) -> void:
	department_index = index
	if texture != null and sprite != null:
		sprite.texture = texture
	elif seal != null:
		seal.modulate = color
	elif sprite != null:
		sprite.modulate = color


## Dağıtıcıdan konveyöre düşer; inince ON_BELT olur.
func drop_to(target: Vector2, duration: float) -> void:
	state = State.FALLING
	var tween: Tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "global_position", target, maxf(duration, 0.01)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.finished.connect(_on_landed)


## Makineye çekilirken veya öğütücüye girerken: hedefe gidip küçülür, solar ve silinir.
func leave_to(target: Vector2, duration: float) -> void:
	state = State.LEAVING
	var time: float = maxf(duration, 0.01)
	var tween: Tween = create_tween().set_parallel(true)
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "global_position", target, time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "scale", scale * 0.3, time)
	tween.tween_property(self, "modulate:a", 0.0, time)
	tween.chain().tween_callback(queue_free)


func _on_landed() -> void:
	if state == State.FALLING:
		state = State.ON_BELT
		belt_distance = 0.0
		landed.emit(self)
