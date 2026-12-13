extends Camera3D
## Gerçek dünya kamerası: oyuncuyu X ekseninde yumuşakça takip eder, min_x / max_x dışına çıkmaz.
## Takip _process'te, oyuncunun ÇİZİLEN (interpolasyonlu) konumuna göre yapılır; kameranın kendi physics
## interpolation'ı kapalıdır. Böylece 60 Hz fizik ile ekran yenilemesi arasındaki fark titreme yaratmaz.
## Kamera hedefe çok yaklaşınca tam oturur: durunca arka planın piksel piksel "dalgalanması" biter.

@export var player: Node3D

## Kameranın X ekseninde gidebileceği en sol ve en sağ sınırlar.
@export var min_x: float = -7.0
@export var max_x: float = 23.0

## Yumuşak takip hızı (büyük = daha sıkı takip).
@export var smooth_speed: float = 5.0
## Hedefe bu mesafeden (metre) yakınsa kamera tam oturur ve durur. Bir çizim pikselinden küçük olmalı.
@export var snap_distance: float = 0.005


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	if player == null:
		return
	var player_x: float = player.get_global_transform_interpolated().origin.x
	var target_x: float = clampf(player_x, min_x, max_x)
	var x: float = global_position.x
	if absf(target_x - x) <= snap_distance:
		x = target_x
	else:
		# Kare hızından bağımsız yumuşatma (60 ve 144 Hz'de aynı his).
		x = lerpf(x, target_x, 1.0 - exp(-smooth_speed * delta))
	global_position.x = x
