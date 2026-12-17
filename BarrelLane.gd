class_name BarrelLane
extends Node2D
## Rüya 2'de bir zikzak kolu: fıçının yolunu bilir. Yol = atıcının ağzı → basamaklar (tepeden aşağı) → kenar dışı çıkış.
## Ne zaman fıçı atılacağına BarrelThrower, rengine/hızına PlatformerDreamController karar verir.
##
## Basamakların kendisi (görüntü + collision) TileMapLayer'a boyanır; bu script sadece fıçının yolunu bilir.
## Beklenen node yapısı:
##   Lane (Node2D, bu script)
##     ├─ BarrelThrower           ← thrower (zorunlu)
##     ├─ Marker2D'ler            (her basamağın üstünde bir tane = fıçının indiği nokta; fıçının merkezi buraya gelir,
##     │                           yani basamağın üst yüzeyinden fıçı yarıçapı kadar yukarı. Sıraları ve adları
##     │                           önemli değil, yüksekliğe göre sıralanır; en az 2 tane)
##     └─ Marker2D                ← exit_point (son basamağın dışında, fıçının sekip düşeceği yer)
## Eski yapı da çalışır: içinde "Landing" Marker2D'si olan StaticBody2D basamaklar.

## Bu kolun bir fıçısı Dilara'ya değdi.
signal barrel_hit_player
## Bu kolun bir fıçısı basamağa indi (ses için).
signal barrel_bounced(tier: int, at: Vector2)

## Kolun dibinde, kenarın dışındaki nokta. Fıçı buraya seker, sonra düşüp kaybolur.
@export var exit_point: Marker2D
## Bu kolun varil atıcısı.
@export var thrower: BarrelThrower
## Sadece eski yapı (StaticBody2D basamaklar) için: tek yönlü yap. Tile basamaklarda bunu TileSet ayarlar.
@export var one_way_steps: bool = true

var _points: PackedVector2Array = PackedVector2Array() # Bu node'a göre yerel: [atıcı, basamaklar..., çıkış]
var _top_y: float = 0.0
var _bottom_y: float = 0.0
var _is_valid: bool = false


func _ready() -> void:
	_is_valid = _collect_points()


## Kurulum doğru mu (atıcı, en az 2 basamak, çıkış noktası). Değilse bu kol fıçı atmaz.
func is_valid() -> bool:
	return _is_valid


## Atıcının ağzından bir fıçı çıkarır. speed: saniyede kaç basamak. Kurulum bozuksa null döner.
func spawn_barrel(barrel_scene: PackedScene, tier: int, speed: float) -> Barrel:
	if not _is_valid or barrel_scene == null:
		return null
	var barrel: Barrel = barrel_scene.instantiate() as Barrel
	if barrel == null:
		push_error("BarrelLane (%s): barrel_scene'in kökünde Barrel.gd yok." % name)
		return null
	# Atıcı oyun sırasında hareket ettirilirse diye ağız konumu her atışta güncellenir.
	_points[0] = to_local(thrower.get_launch_position())
	barrel.setup(_points, tier, speed)
	barrel.hit_player.connect(_on_barrel_hit_player)
	barrel.bounced.connect(barrel_bounced.emit)
	add_child(barrel)
	thrower.register_barrel(barrel)
	return barrel


## Kolun en üst / en alt basamağının global y'si (yukarı = küçük y).
func get_top_y() -> float:
	return _top_y


func get_bottom_y() -> float:
	return _bottom_y


func _collect_points() -> bool:
	if thrower == null or exit_point == null:
		push_error("BarrelLane (%s): Inspector'da thrower ve exit_point bağlı olmalı." % name)
		return false
	var landings: Array[Marker2D] = []
	for child: Node in get_children():
		if child == exit_point:
			continue
		var marker: Marker2D = child as Marker2D
		if marker != null:
			landings.append(marker)
			continue
		# Eski yapı: basamak node'unun içindeki "Landing".
		var landing: Marker2D = child.get_node_or_null(^"Landing") as Marker2D
		if landing == null:
			continue
		landings.append(landing)
		if one_way_steps:
			_make_one_way(child)
	if landings.size() < 2:
		push_error("BarrelLane (%s): en az 2 iniş noktası (Marker2D) olmalı." % name)
		return false
	# Tepeden aşağı (Godot'ta yukarı = küçük y).
	landings.sort_custom(func(a: Marker2D, b: Marker2D) -> bool: return a.global_position.y < b.global_position.y)
	_points.append(to_local(thrower.get_launch_position()))
	for landing: Marker2D in landings:
		_points.append(to_local(landing.global_position))
	_points.append(to_local(exit_point.global_position))
	_top_y = landings[0].global_position.y
	_bottom_y = landings[landings.size() - 1].global_position.y
	return true


func _make_one_way(step: Node) -> void:
	for child: Node in step.get_children():
		var shape: CollisionShape2D = child as CollisionShape2D
		if shape != null:
			shape.one_way_collision = true


func _on_barrel_hit_player() -> void:
	barrel_hit_player.emit()
