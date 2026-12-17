class_name DreamEntryTransition
extends Node
## Gerçek dünyadan rüyaya geçiş efekti, TÜM bölümler için ortak (GDD §4.2 "Dream Entry").
## TargetNPC uyutulunca play() çağrılır. Her adım isteğe bağlıdır; boş bırakılan alan atlanır.
## Bölüme göre fark Inspector ayarlarıdır:
##   Ep 1 (TV):     Camera + Zoom Target (TV ekranı), Start Sound = statik, Distorted Sounds = TV reklamı,
##                  End Sound = kanal değiştirme, Flash Color = beyaz, Black Hold 0.
##   Ep 2 (kulüp):  Start Sound boş, Distorted Sounds = kulüp müziği (ses bozulur), Flicker Overlay = kulüp
##                  ışığı renginde tam ekran ColorRect (giderek yoğunlaşıp hızla yanıp söner), Flash Color = beyaz.
##   Ep 3 (ofis):   Camera + Zoom Target isteğe bağlı (Gözde'ye yaklaşma), Flash Color = siyah,
##                  End Sound = metalik yankı, Black Hold = yankının siyah ekranda duyulacağı süre.
## Akış: efekt (effect_duration: zoom + ses bozulması + ışık yanıp sönmesi) → hold_time bekleme →
## end_sound + ekran flash_color'a döner → black_hold kadar o renkte kalır → rüya sahnesi açılır.
## Efekt boyunca oyuncu hareket/etkileşim yapamaz (LevelManager.is_input_locked).
## Hangi sesin çalacağına bu script karar vermez: alanlara AudioStreamPlayer'ları editörde bağla.
##
## Beklenen node yapısı (gerçek dünya sahnesinde, yeri serbest):
##   DreamEntry (Node, bu script)        ← TargetNPC'nin entry_transition alanına bağlanır
##     └─ AudioStreamPlayer'lar          (start_sound, end_sound)
##   Marker3D                            ← zoom_target (isteğe bağlı): kamera zoom sonunda bu konum + açıya gelir
##   CanvasLayer
##     └─ ColorRect (tam ekran)          ← flicker_overlay (isteğe bağlı; Modulate alfası 0 başlar)

signal started

## Gerçek dünya kamerası (zoom boyunca takip script'i durdurulur). Boşsa zoom yok.
@export var camera: Camera3D
## Kameranın zoom sonunda geleceği nokta (konum + açı). Boşsa zoom yok.
@export var zoom_target: Node3D

@export_group("Zamanlama")
## Efektin süresi: zoom, ses bozulması ve ışık yanıp sönmesi bu kadar sürer (saniye).
@export var effect_duration: float = 1.8
## Efekt bittikten sonra ekran dönmeden önce bekleme (saniye).
@export var hold_time: float = 0.4
## Ekranın flash_color'a dönme süresi (saniye; kısa = ani).
@export var flash_time: float = 0.06
## Ekran flash_color'dayken rüya yüklenmeden önce bekleme (saniye). Ör. Ep 3 metalik yankı burada duyulur.
@export var black_hold: float = 0.0
## Rüyanın görünme (ekranın açılma) süresi (saniye).
@export var clear_time: float = 0.3

@export_group("Ekran")
## Geçiş ekranının rengi (Ep 1-2: beyaz, Ep 3: siyah).
@export var flash_color: Color = Color.BLACK
## Efekt boyunca giderek yoğunlaşıp yanıp sönen tam ekran katman (Ep 2 kulüp ışıkları). Boşsa yok.
@export var flicker_overlay: CanvasItem
## Yanıp sönme aralığı (saniye).
@export var flicker_interval: float = 0.08
## Efekt sonunda katmanın ulaştığı en yüksek opaklık (0-1).
@export_range(0.0, 1.0) var flicker_max_alpha: float = 0.8

@export_group("Sesler")
## Efekt başında çalan ses (Ep 1: TV statiği).
@export var start_sound: AudioStreamPlayer
## Ekran dönerken çalan ses (Ep 1: kanal değiştirme, Ep 3: metalik yankı).
@export var end_sound: AudioStreamPlayer
## Efekt boyunca bozulan sesler (Ep 1: TV reklamı, Ep 2: kulüp müziği): perdeleri distort_pitch'e kayar.
@export var distorted_sounds: Array[AudioStreamPlayer] = []
## Bozulan seslerin varacağı perde (1 = değişmez, küçük = kalın/yavaş).
@export_range(0.1, 2.0) var distort_pitch: float = 0.6

var is_playing: bool = false

var _dream_path: String = ""
var _elapsed: float = 0.0
var _flicker_on: bool = false
var _flicker_timer: float = 0.0


func _ready() -> void:
	set_process(false)
	if flicker_overlay != null:
		flicker_overlay.modulate.a = 0.0


func play(dream_path: String) -> void:
	if is_playing or LevelManager.is_player_locked():
		return
	is_playing = true
	_dream_path = dream_path
	LevelManager.is_input_locked = true
	started.emit()
	_run()


func _run() -> void:
	var duration: float = maxf(effect_duration, 0.01)
	var zooming: bool = camera != null and zoom_target != null
	if zooming:
		# Kamera takip script'i (Camera.gd) zoom'u ezmesin.
		camera.set_process(false)
		camera.set_physics_process(false)
		camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_play_sound(start_sound)
	if flicker_overlay != null:
		_elapsed = 0.0
		_flicker_timer = 0.0
		set_process(true)
	# Kamera interpolasyonsuz (Camera.gd), bu yüzden tween her karede (idle) ilerler; fizikte ilerlerse kesik kesik görünür.
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_interval(duration)
	if zooming:
		tween.tween_property(camera, "global_transform", zoom_target.global_transform, duration) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	for player: AudioStreamPlayer in distorted_sounds:
		if player != null:
			tween.tween_property(player, "pitch_scale", distort_pitch, duration)
	tween.chain().tween_interval(maxf(hold_time, 0.0))
	tween.chain().tween_callback(_on_effect_finished)


## Işık yanıp sönmesi: opaklık efekt boyunca 0'dan flicker_max_alpha'ya çıkar, her aralıkta açılıp kapanır.
func _process(delta: float) -> void:
	_elapsed += delta
	_flicker_timer -= delta
	if _flicker_timer <= 0.0:
		_flicker_timer = maxf(flicker_interval, 0.01)
		_flicker_on = not _flicker_on
	var strength: float = clampf(_elapsed / maxf(effect_duration, 0.01), 0.0, 1.0) * flicker_max_alpha
	flicker_overlay.modulate.a = strength if _flicker_on else strength * 0.25


func _on_effect_finished() -> void:
	set_process(false)
	_play_sound(end_sound)
	LevelManager.load_dream_scene(_dream_path, flash_color, flash_time, clear_time, black_hold)


func _play_sound(player: AudioStreamPlayer) -> void:
	if player != null and player.stream != null:
		player.play()
