class_name BarrelThrower
extends Node2D
## Rüya 2 varil atıcı. Kolun tepe basamağının dışında durur; o kolun fıçıları buradan çıkar.
## Atıcı kolun "0. basamağı" sayılır: ilk sekmede Yeşil tepe basamağa, Sarı 2., Kırmızı 3. basamağa iner.
##
## Ne zaman atacağına kendisi karar verir (her atıcı bağımsız, hepsi aynı anda çalışır):
##   - Aynı anda en fazla max_barrels fıçısı olabilir (kendi attıkları; yok olana kadar sayılır).
##   - Sınır dolmadıysa iki atış arası throw_interval_min–max arasında rastgele beklenir.
##   - Sınır doluyken fıçılardan biri yok olursa HEMEN yenisi atılır.
## Rengi/hızı PlatformerDreamController seçer, fıçıyı BarrelLane oluşturur.
##
## Beklenen node yapısı (BarrelLane'in içinde, lane'in thrower alanına bağlı):
##   BarrelThrower (Node2D, bu script)
##     ├─ AnimatedSprite2D   ← sprite (isteğe bağlı; "idle" ve "throw" animasyonları, throw loop kapalı)
##     ├─ ColorRect          (placeholder görsel, isteğe bağlı)
##     └─ Marker2D           ← launch_point (isteğe bağlı; fıçının çıktığı ağız, boşsa atıcının konumu)
## Öneri: Rüzgar'ın sprite'ı gelince bu yapıyı bir sahne dosyası yapıp dört kolda tekrar kullanabilirsin.

## Fıçı atıldı.
signal barrel_thrown(tier: int, at: Vector2)

@export var sprite: AnimatedSprite2D
## Fıçının çıktığı nokta. Boşsa atıcının kendi konumu kullanılır.
@export var launch_point: Marker2D

@export_group("Atış")
## Bu atıcıdan aynı anda en fazla kaç fıçı olabilir. Biri yok olunca hemen yenisi atılır.
@export_range(1, 10) var max_barrels: int = 2
## Sınır dolmamışken iki atış arasındaki rastgele bekleme (saniye).
@export var throw_interval_min: float = 1.0
@export var throw_interval_max: float = 2.0
## Rüya başlayınca ilk atışa kadar rastgele bekleme (saniye).
@export var first_throw_delay_min: float = 0.5
@export var first_throw_delay_max: float = 2.0

var is_running: bool = false

var _barrels: Array[Barrel] = []
var _cooldown: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if sprite != null:
		sprite.animation_finished.connect(_on_sprite_animation_finished)
	_play(&"idle")


## Atıcıyı başlatır (ilk atış rastgele gecikmeyle).
func start() -> void:
	is_running = true
	_cooldown = _random_range(first_throw_delay_min, first_throw_delay_max)


func stop() -> void:
	is_running = false


## Controller her fizik adımında çağırır. true dönerse şimdi atış zamanı.
func update_timer(delta: float) -> bool:
	if not is_running or get_barrel_count() >= max_barrels:
		return false
	_cooldown -= delta
	return _cooldown <= 0.0


## Şu an bu atıcıya ait (henüz yok olmamış) fıçı sayısı.
func get_barrel_count() -> int:
	return _barrels.size()


## Fıçının çıkacağı global konum.
func get_launch_position() -> Vector2:
	if launch_point != null:
		return launch_point.global_position
	return global_position


## BarrelLane yeni fıçıyı oluşturunca çağırır: fıçıyı sayar, sonraki atışı ayarlar.
func register_barrel(barrel: Barrel) -> void:
	_barrels.append(barrel)
	barrel.tree_exited.connect(_on_barrel_tree_exited.bind(barrel))
	# Sınır dolduysa bekleme yok: bir fıçı yok olduğu an yenisi atılır.
	_cooldown = 0.0 if get_barrel_count() >= max_barrels else _random_range(throw_interval_min, throw_interval_max)
	_play(&"throw")
	barrel_thrown.emit(barrel.rhythm_jump_tier, barrel.global_position)


## Bu atıcının tüm fıçılarını durdurur.
func freeze_barrels() -> void:
	stop()
	for barrel: Barrel in _barrels:
		if is_instance_valid(barrel):
			barrel.freeze()


func _on_barrel_tree_exited(barrel: Barrel) -> void:
	_barrels.erase(barrel)


## "throw" bitince "idle"a döner.
func _on_sprite_animation_finished() -> void:
	if sprite.animation == &"throw":
		_play(&"idle")


func _play(animation_name: StringName) -> void:
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(animation_name):
		sprite.play(animation_name)


func _random_range(a: float, b: float) -> float:
	return _rng.randf_range(minf(a, b), maxf(a, b))
