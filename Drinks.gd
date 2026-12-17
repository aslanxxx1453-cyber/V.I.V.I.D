extends Sprite3D
## Kulüp masalarındaki içecek: her açılışta rastgele bir içecek, rastgele dolu veya boş görünür.
## Görsel tek sıralı sprite sheet: önce drink_types kadar dolu içecek, sonra aynı sırayla boşları.
## (ör. 6 çeşit → 12 kare: 0-5 dolu, 6-11 boş)
##
## Beklenen node yapısı:
##   Drink (Sprite3D, bu script)  ← texture: içecek sprite sheet'i

## Sprite sheet'teki içecek çeşidi sayısı (dolu kareler; boşlar bunların hemen arkasında).
@export var drink_types: int = 6
## Boş görünme olasılığı.
@export_range(0.0, 1.0, 0.05) var empty_chance: float = 0.5


func _ready() -> void:
	var types: int = maxi(drink_types, 1)
	hframes = types * 2
	vframes = 1
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	centered = true
	if texture != null:
		# Alt kenar masaya otursun.
		offset.y = texture.get_height() * 0.5
	var is_empty: bool = randf() < empty_chance
	frame = randi_range(0, types - 1) + (types if is_empty else 0)
