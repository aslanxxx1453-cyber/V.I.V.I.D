extends AnimatedSprite3D
## Kulüpteki kalabalık gölgeleri: Inspector'da seçili animasyonu (Animation) döngüyle oynatır.
## Farklı dans eden gölgeler için node'un Animation alanından başka bir animasyon seç (default, default0, default2...).
##
## Beklenen node yapısı:
##   Shadow (AnimatedSprite3D, bu script)  ← sprite_frames'te animasyonlar


func _ready() -> void:
	if sprite_frames == null or not sprite_frames.has_animation(animation):
		return
	sprite_frames.set_animation_loop(animation, true)
	play(animation)
