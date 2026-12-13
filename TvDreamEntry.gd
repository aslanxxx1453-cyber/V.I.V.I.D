class_name TvDreamEntry
extends DreamEntryTransition
## Ep 1 rüyaya giriş (GDD §4.2): kamera TV ekranına yaklaşır, statik + bozulan ses →
## ani kanal değiştirme sesi → ekran beyaza döner → beyaz hızla açılır, metro rüyası.
## Hangi sesin çalacağına bu script karar vermez: alanlara AudioStreamPlayer'ları editörde bağla.
##
## Beklenen node yapısı (gerçek dünya sahnesinde, yeri serbest):
##   DreamEntry (Node, bu script)       ← TargetNPC'nin entry_transition alanına bağlanır
##   Marker3D                           ← zoom_target: TV ekranının önünde, ekrana bakan nokta.
##                                        Kamera zoom sonunda tam bu konum ve açıya gelir.
##   AudioStreamPlayer'lar              (statik, kanal değiştirme, TV reklam sesi...)

## Gerçek dünya kamerası (takip script'i zoom boyunca durdurulur).
@export var camera: Camera3D
## Kameranın zoom sonunda geleceği nokta (konum + açı).
@export var zoom_target: Node3D

@export_group("Zamanlama")
## Kameranın TV'ye yaklaşma süresi (saniye).
@export var zoom_duration: float = 1.8
## Zoom bittikten sonra kanal değişmeden önce statikte bekleme (saniye).
@export var static_hold: float = 0.4
## Ekranın beyaza dönme süresi (saniye; kısa = ani).
@export var white_flash_time: float = 0.06
## Beyaz ekranın açılıp rüyanın görünme süresi (saniye).
@export var white_clear_time: float = 0.3

@export_group("Sesler")
## Zoom başında başlayan statik sesi.
@export var static_sound: AudioStreamPlayer
## Statik bitince çalan ani kanal değiştirme sesi.
@export var channel_switch_sound: AudioStreamPlayer
## Zoom boyunca bozulan sesler (ör. TV reklam sesi): perdeleri distort_pitch'e kayar.
@export var distorted_sounds: Array[AudioStreamPlayer] = []
## Bozulan seslerin varacağı perde (1 = değişmez, küçük = kalın/yavaş).
@export_range(0.1, 2.0) var distort_pitch: float = 0.6


func _run() -> void:
	if camera != null:
		# Kamera takip script'i (Camera.gd) zoom'u ezmesin.
		camera.set_process(false)
		camera.set_physics_process(false)
		camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if static_sound != null and static_sound.stream != null:
		static_sound.play()
	# Kamera interpolasyonsuz (Camera.gd), bu yüzden tween her karede (idle) ilerler; fizikte ilerlerse kesik kesik görünür.
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_interval(maxf(zoom_duration, 0.01))
	if camera != null and zoom_target != null:
		tween.tween_property(camera, "global_transform", zoom_target.global_transform, maxf(zoom_duration, 0.01)) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	elif camera != null:
		push_warning("TvDreamEntry: zoom_target bağlı değil, kamera hareket etmeyecek.")
	for player: AudioStreamPlayer in distorted_sounds:
		if player != null:
			tween.tween_property(player, "pitch_scale", distort_pitch, maxf(zoom_duration, 0.01))
	tween.chain().tween_interval(maxf(static_hold, 0.0))
	tween.chain().tween_callback(_switch_channel)


func _switch_channel() -> void:
	if channel_switch_sound != null and channel_switch_sound.stream != null:
		channel_switch_sound.play()
	_enter_dream(Color.WHITE, white_flash_time, white_clear_time)
