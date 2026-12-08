class_name RisingFoam
extends Node2D
## Rüya 2'de aşağıdan yükselen sarı köpük. Bu node'un global y'si = köpüğün yüzeyi.
## Hızı zamanla artar. Dilara'nın içinde ne kadar kaldığını PlatformerDreamController takip eder.
## Kazanınca engulf() ile hızla yükselip ekranı kaplar.
##
## Beklenen node yapısı:
##   Foam (Node2D, bu script)  ← yüzey çizgisi
##     └─ ColorRect / Sprite   ← üst kenarı y=0'da, aşağı doğru çok uzun (örn. 2000 px), ekrandan geniş

## Köpüğün yükselmeye başlamadan önceki bekleme (saniye).
@export var start_delay: float = 2.0
## Başlangıç hızı (piksel/saniye).
@export var start_speed: float = 12.0
## Hız artışı (piksel/saniye²).
@export var acceleration: float = 1.5
## En yüksek hız (piksel/saniye).
@export var max_speed: float = 90.0

var current_speed: float = 0.0
var is_rising: bool = false

var _start_y: float = 0.0
var _delay_timer: float = 0.0
var _is_stopped: bool = false


func _ready() -> void:
	_start_y = global_position.y
	_delay_timer = start_delay
	current_speed = start_speed


func _physics_process(delta: float) -> void:
	if _is_stopped:
		return
	if not is_rising:
		_delay_timer -= delta
		if _delay_timer <= 0.0:
			is_rising = true
		return
	current_speed = minf(current_speed + acceleration * delta, max_speed)
	global_position.y -= current_speed * delta


func get_surface_y() -> float:
	return global_position.y


## Başlangıçtan bu yana yükseldiği mesafe (piksel).
func get_height() -> float:
	return _start_y - global_position.y


## Köpüğü kalıcı olarak durdurur (rüya bitince).
func stop() -> void:
	_is_stopped = true
	is_rising = false


## Kazanma efekti: köpük target_y'ye (ekranın üstü) hızla yükselir. Bitişi dinlemek için tween'i döndürür.
func engulf(target_y: float, duration: float) -> Tween:
	stop()
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "global_position:y", target_y, maxf(duration, 0.01))
	return tween
