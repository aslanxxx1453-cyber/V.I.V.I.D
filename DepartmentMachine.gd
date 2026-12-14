class_name DepartmentMachine
extends Node2D
## Rüya 3 Faz 1: konveyörün üstündeki departman makinesi (İletişim / Finans / Bilim).
## Sadece kendi rengindeki mektubu, tam altından geçerken içine çeker. Çekince amblemi bir kez parlar.
## Bağlı DepartmentButton basılı tutulduğu sürece çalışmaz; bu sürede amblem kırmızı yanıp söner.
## Hangi mektubun çekileceğine MailPhase karar verir; bu script makinenin durumunu ve görüntüsünü tutar.
##
## Beklenen node yapısı:
##   Iletisim (Node2D, bu script)
##     ├─ Sprite (Sprite2D / AnimatedSprite2D)  ← body_sprite (isteğe bağlı, AnimatedSprite2D ise animasyonlar oynar)
##     ├─ Emblem (Sprite2D)                       ← emblem: departman amblemi (parlar / kırmızı yanıp söner)
##     └─ IntakePoint (Marker2D)                  ← intake_point: mektubun çekildiği ağız. Konveyörün hemen üstünde olmalı.
## Makinenin konveyördeki yeri intake_point'in x'ine göre bulunur (boşsa makinenin kendi konumu).

## Ekranda / debug çıktısında görünen ad.
@export var department_name: String = "İletişim"
## Bu departmanın mühür rengi. Sadece bu renkteki mektupları çeker.
@export var seal_color: Color = Color(0.9, 0.2, 0.2)
## Bu departmanın mektup resmi (isteğe bağlı). Boşsa mektup seal_color'a boyanır.
@export var letter_texture: Texture2D
@export var emblem: CanvasItem
@export var intake_point: Node2D
## Mektubun ağzın tam altına ne kadar yakınken çekilebileceği (piksel, sağa ve sola).
@export var catch_half_width: float = 8.0

@export_group("Amblem")
## Normal hali.
@export var emblem_idle_color: Color = Color(1.0, 1.0, 1.0)
## Mektup çekince parlama rengi (1'den büyük değerler daha parlak gösterir).
@export var emblem_glow_color: Color = Color(2.0, 2.0, 2.0)
## Parlayıp sönme süresi (saniye).
@export var glow_time: float = 0.4
## Buton basılıyken yanıp sönme rengi.
@export var emblem_blocked_color: Color = Color(1.0, 0.15, 0.15)
## Kırmızı yanıp sönmenin yarım periyodu (saniye): bu süre kırmızı, bu süre normal.
@export var blink_interval: float = 0.15

@export_group("Animasyonlar")
## body_sprite AnimatedSprite2D ise oynatılacak animasyon adları. Boş veya bulunamayan ad atlanır.
@export var body_sprite: CanvasItem
@export var anim_running: StringName = &"running"
@export var anim_stopped: StringName = &"stopped"
@export var anim_catch: StringName = &"catch"

var is_blocked: bool = false
var _blink_time: float = 0.0
var _glow_tween: Tween


func _ready() -> void:
	if emblem != null:
		emblem.modulate = emblem_idle_color
	var animated: AnimatedSprite2D = body_sprite as AnimatedSprite2D
	if animated != null:
		# Döngüsüz "catch" animasyonu bitince çalışma animasyonuna döner.
		animated.animation_finished.connect(_on_glow_finished)
	_play(anim_running)
	set_process(false)


## Mektubun çekildiği ağzın dünya konumu.
func get_intake_position() -> Vector2:
	return intake_point.global_position if intake_point != null else global_position


## Bu mektubu şu an çekebilir mi? (renk + durma kontrolü; konum kontrolü MailPhase'te)
func can_catch(department_index: int, own_index: int) -> bool:
	return not is_blocked and department_index == own_index


## MailPhase mektubu çektirince çağırır: amblem parlayıp söner.
func play_catch() -> void:
	_play(anim_catch)
	if emblem == null or is_blocked:
		return
	_kill_glow()
	emblem.modulate = emblem_glow_color
	_glow_tween = create_tween()
	_glow_tween.tween_property(emblem, "modulate", emblem_idle_color, maxf(glow_time, 0.01))
	_glow_tween.finished.connect(_on_glow_finished)


## DepartmentButton basılı tutulunca true, bırakılınca false.
func set_blocked(blocked: bool) -> void:
	if blocked == is_blocked:
		return
	is_blocked = blocked
	_kill_glow()
	_blink_time = 0.0
	set_process(blocked)
	if emblem != null:
		emblem.modulate = emblem_blocked_color if blocked else emblem_idle_color
	_play(anim_stopped if blocked else anim_running)


func _process(delta: float) -> void:
	if emblem == null:
		return
	_blink_time += delta
	var red_phase: bool = fmod(_blink_time, maxf(blink_interval, 0.01) * 2.0) < blink_interval
	emblem.modulate = emblem_blocked_color if red_phase else emblem_idle_color


func _kill_glow() -> void:
	if _glow_tween != null and _glow_tween.is_valid():
		_glow_tween.kill()
	_glow_tween = null


func _on_glow_finished() -> void:
	if not is_blocked:
		_play(anim_running)


func _play(animation_name: StringName) -> void:
	var animated: AnimatedSprite2D = body_sprite as AnimatedSprite2D
	if animation_name.is_empty() or animated == null or animated.sprite_frames == null:
		return
	if animated.sprite_frames.has_animation(animation_name):
		animated.play(animation_name)
