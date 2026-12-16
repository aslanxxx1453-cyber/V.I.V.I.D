class_name BossClaw
extends Node2D
## Rüya 3 Faz 2: Makine-Ejderha Gözde'nin gövdesinden ayrı pençesi (sol veya sağ).
## Sahnede durduğu yer dinlenme konumudur. İki saldırısı var; hangisini ne zaman yapacağına BossPhase karar verir.
##
## - Aşağı vurma (slam): hedef sütunun üstüne yükselir ve titrer (uyarı) → hızla masaya iner. İnerken çarptığı
##   BreakablePlatform'u kırar, masaya çarpınca durur.
## - Yatay savurma (sweep): ekranın kenarına gidip 90° dönerek yatay durur (uyarı) → diğer kenara savrulur.
##   Platformlara çarpmaz.
## Saldırıdan sonra kararmış halde yerine döner; dönerken Dilara'ya zarar vermez. Yerinde beklerken ve uyarı
## sırasında (yükselip titrerken / kenarda yatay dururken) da kararmış durur; saldırdığı an normal rengine döner.
## Sadece tehlikeli anda (iniş + masada bekleme, savrulma) Hitbox Dilara'yı öldürür.
##
## Beklenen node yapısı:
##   LeftClaw (Node2D, bu script)
##     ├─ Sprite (Sprite2D / AnimatedSprite2D)  ← sprite (AnimatedSprite2D ise animasyonlar oynar; titreyen bu)
##     └─ Hitbox (Area2D)                         ← hitbox: pençenin değdiği alan
##          └─ CollisionShape2D
## Vuruş noktaları (Marker2D) pençenin dışında, kendi tarafındaki masada durur: slam_points.
## Marker, pençe masaya indiğinde pençenin (bu node'un) duracağı yerdir.

## Masaya indi (ekran titremesi / ses için).
signal slam_landed
## Saldırının tehlikeli kısmı bitti (stamina düşer).
signal attack_finished
## Dinlenme yerine döndü; yeniden saldırabilir.
signal returned
## Savrulma başladı (ses için).
signal sweep_started

## Aşağı vurabileceği sütunlar: pençe indiğinde duracağı noktalar. Rastgele biri seçilir.
@export var slam_points: Array[Node2D] = []
@export var hitbox: Area2D
@export var sprite: CanvasItem

@export_group("Aşağı Vurma")
## Hedef sütunun üstünde ne kadar yükseğe kalkar (piksel, dinlenme yüksekliğinin üstüne).
@export var slam_rise_height: float = 60.0
## Sütunun üstüne kalkma süresi (saniye).
@export var slam_move_time: float = 0.45
## Havada titreyerek bekleme (uyarı) süresi (saniye).
@export var slam_telegraph_time: float = 0.8
## Titreme genliği (piksel).
@export var tremble_strength: float = 2.0
## Masaya iniş süresi (saniye).
@export var slam_fall_time: float = 0.15
## Masada kalma süresi (saniye); bu sürede de tehlikeli.
@export var slam_floor_pause: float = 0.3

@export_group("Yatay Savurma")
## Kenara gidip dönme süresi (saniye).
@export var sweep_move_time: float = 0.5
## Kenarda yatay bekleme (uyarı) süresi (saniye).
@export var sweep_telegraph_time: float = 0.8
## Savrulma hızı (piksel/saniye).
@export var sweep_speed: float = 600.0
## Yatay dururkenki dönüş açısı (derece). Sol ve sağ pençe için ters işaretli olabilir.
@export var sweep_rotation_degrees: float = 90.0

@export_group("Dönüş")
## Saldırıdan sonra yerine dönme süresi (saniye).
@export var return_time: float = 0.6
## Zararsızken (yerine dönerken ve yerinde beklerken) rengi. Tam siyah için (0, 0, 0).
@export var returning_color: Color = Color(0.45, 0.45, 0.45)
## Saldırırken normal rengine dönme süresi (saniye, 0 = anında).
@export var light_up_time: float = 0.0

@export_group("Animasyonlar")
## sprite AnimatedSprite2D ise oynatılacak animasyon adları. Boş veya bulunamayan ad atlanır.
@export var anim_idle: StringName = &"idle"
@export var anim_raised: StringName = &"raised"
@export var anim_slam: StringName = &"slam"
@export var anim_sweep: StringName = &"sweep"

## Bir saldırının içinde (yerinde değil).
var is_busy: bool = false
## Şu an Dilara'ya değerse öldürür.
var is_dangerous: bool = false
## Şu an aşağı vuruyor (uyarı dahil).
var is_slamming: bool = false
## Tüm hareketlerin hız çarpanı (BossPhase aşamaya göre ayarlar; sonraki saldırıdan itibaren geçerli).
var speed_scale: float = 1.0

var _rest_position: Vector2 = Vector2.ZERO
var _rest_rotation: float = 0.0
var _rest_modulate: Color = Color.WHITE
var _sprite_rest_position: Vector2 = Vector2.ZERO
var _is_trembling: bool = false
var _tween: Tween
var _color_tween: Tween


func _ready() -> void:
	_rest_position = global_position
	_rest_rotation = rotation
	_rest_modulate = modulate
	var sprite_node: Node2D = sprite as Node2D
	if sprite_node != null:
		_sprite_rest_position = sprite_node.position
	if hitbox == null:
		push_error("BossClaw (%s): hitbox bağlı değil." % name)
	_set_returning_look(true)
	_play(anim_idle)


func _physics_process(_delta: float) -> void:
	if _is_trembling:
		var sprite_node: Node2D = sprite as Node2D
		if sprite_node != null:
			sprite_node.position = _sprite_rest_position \
					+ Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * tremble_strength
	if is_slamming and is_dangerous and hitbox != null:
		for body: Node2D in hitbox.get_overlapping_bodies():
			if body is BreakablePlatform:
				(body as BreakablePlatform).break_platform()


## Bu pençe şu an Dilara'yı öldürüyor mu?
func hits(body: Node2D) -> bool:
	return is_dangerous and hitbox != null and body != null and hitbox.overlaps_body(body)


## Aşağı vurma. target: slam_points'ten biri (pençenin masada duracağı yer).
func slam(target: Vector2) -> void:
	is_busy = true
	is_slamming = true
	var raised: Vector2 = Vector2(target.x, _rest_position.y - slam_rise_height)
	_new_tween()
	_tween.tween_callback(_play.bind(anim_raised))
	_tween.tween_property(self, "global_position", raised, maxf(slam_move_time, 0.01)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_set_trembling.bind(true))
	_tween.tween_interval(maxf(slam_telegraph_time, 0.0))
	_tween.tween_callback(_begin_slam_fall)
	_tween.tween_property(self, "global_position", target, maxf(slam_fall_time, 0.01)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_on_slam_landed)
	_tween.tween_interval(maxf(slam_floor_pause, 0.0))
	_tween.tween_callback(_finish_attack)
	_append_return()


## Yatay savurma: start_x kenarında yatay durur, end_x kenarına savrulur, lane_y yüksekliğinde.
func sweep(start_x: float, end_x: float, lane_y: float) -> void:
	is_busy = true
	var start: Vector2 = Vector2(start_x, lane_y)
	var end: Vector2 = Vector2(end_x, lane_y)
	_new_tween()
	_tween.tween_callback(_play.bind(anim_sweep))
	_tween.set_parallel(true)
	_tween.tween_property(self, "global_position", start, maxf(sweep_move_time, 0.01)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "rotation", _rest_rotation + deg_to_rad(sweep_rotation_degrees), maxf(sweep_move_time, 0.01))
	_tween.set_parallel(false)
	_tween.tween_interval(maxf(sweep_telegraph_time, 0.0))
	_tween.tween_callback(_begin_sweep)
	_tween.tween_property(self, "global_position", end, start.distance_to(end) / maxf(sweep_speed, 1.0))
	_tween.tween_callback(_finish_attack)
	_append_return()


## Rüya bitti (kazanma / ölüm): pençe olduğu yerde durur.
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _color_tween != null and _color_tween.is_valid():
		_color_tween.kill()
	_set_trembling(false)
	is_dangerous = false
	is_slamming = false


func _new_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.set_speed_scale(maxf(speed_scale, 0.01))


## Saldırının sonuna kararmış dönüşü ekler.
func _append_return() -> void:
	_tween.tween_callback(_set_returning_look.bind(true))
	_tween.set_parallel(true)
	_tween.tween_property(self, "global_position", _rest_position, maxf(return_time, 0.01)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "rotation", _rest_rotation, maxf(return_time, 0.01))
	_tween.set_parallel(false)
	_tween.tween_callback(_on_returned)


func _begin_slam_fall() -> void:
	_set_trembling(false)
	_light_up()
	_play(anim_slam)
	is_dangerous = true


func _on_slam_landed() -> void:
	slam_landed.emit()


func _begin_sweep() -> void:
	_light_up()
	is_dangerous = true
	sweep_started.emit()


func _finish_attack() -> void:
	is_dangerous = false
	is_slamming = false
	attack_finished.emit()


func _on_returned() -> void:
	is_busy = false
	_play(anim_idle)
	returned.emit()


func _set_returning_look(returning: bool) -> void:
	if _color_tween != null and _color_tween.is_valid():
		_color_tween.kill()
	modulate = returning_color if returning else _rest_modulate


## Saldırı başladı: normal rengine döner.
func _light_up() -> void:
	if light_up_time <= 0.0:
		_set_returning_look(false)
		return
	if _color_tween != null and _color_tween.is_valid():
		_color_tween.kill()
	_color_tween = create_tween()
	_color_tween.tween_property(self, "modulate", _rest_modulate, light_up_time)


func _set_trembling(trembling: bool) -> void:
	_is_trembling = trembling
	if not trembling:
		var sprite_node: Node2D = sprite as Node2D
		if sprite_node != null:
			sprite_node.position = _sprite_rest_position


func _play(animation_name: StringName) -> void:
	var animated: AnimatedSprite2D = sprite as AnimatedSprite2D
	if animation_name.is_empty() or animated == null or animated.sprite_frames == null:
		return
	if animated.sprite_frames.has_animation(animation_name):
		animated.play(animation_name)
