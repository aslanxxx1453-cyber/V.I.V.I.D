class_name ShakeCamera2D
extends Camera2D
## Ekran titremesi yapabilen Camera2D. shake() çağrılınca kısa süre rastgele sarsılır, sonra sönümlenir.
## Titreme offset üzerinden yapılır; Inspector'daki Offset değeri korunur.
## Beklenen node yapısı: oyuncunun içindeki Camera2D'ye bu script bağlanır.

## Aynı anda birden fazla titreme gelirse güçlüsü geçerli olur.
var _strength: float = 0.0
var _duration: float = 0.0
var _time_left: float = 0.0
var _base_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	_base_offset = offset
	set_process(false)


## strength: en büyük sarsılma (piksel), duration: süre (saniye).
func shake(strength: float, duration: float) -> void:
	if strength <= 0.0 or duration <= 0.0:
		return
	var current: float = _current_strength()
	if strength >= current:
		_strength = strength
		_duration = duration
		_time_left = duration
	set_process(true)


func stop_shake() -> void:
	_time_left = 0.0
	offset = _base_offset
	set_process(false)


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		stop_shake()
		return
	var amount: float = _current_strength()
	offset = _base_offset + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amount


## Süre azaldıkça titreme de azalır.
func _current_strength() -> float:
	if _time_left <= 0.0 or _duration <= 0.0:
		return 0.0
	return _strength * (_time_left / _duration)
