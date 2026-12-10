class_name PlatformerDreamAudio
extends Node
## Rüya 2 (Halil) platformer'ının sesleri. PlatformerDreamController ve Dilara'nın sinyallerini dinler,
## ilgili AudioStreamPlayer'ı çalar. Hangi ses dosyasının hangi olaya gideceğine bu script karar vermez:
## her olay için bir alan vardır, node'ları ve içlerindeki sesi Aslan/Ömer editörde ayarlar.
## Boş bırakılan alan sessiz geçer. Köpükte nefes tutarken ses yok (CLAUDE.md, Rüya 2 kuralları).
##
## Beklenen node yapısı (yeri serbest, örnek):
##   Audio (Node, bu script)
##     ├─ AudioStreamPlayer   (her olay için bir tane; Bus: Music veya SFX)
##     └─ ...
## Döngüsel sesler (müzik, ambiyans) için dosyanın Import ayarlarında Loop açık olmalı.

@export var controller: PlatformerDreamController
@export var player: DreamPlatformerPlayer

@export_group("Ortam")
## Rüya müziği. Sahne açılınca başlar, rüya bitince kısılarak susar.
@export var music: AudioStreamPlayer
## Arka plan ambiyansı. Sahne açılınca başlar, rüya bitince kısılarak susar.
@export var ambience: AudioStreamPlayer
## Rüya bitince müzik/ambiyansın kısılma süresi (saniye).
@export var end_fade_time: float = 1.0

@export_group("Dilara")
@export var jump: AudioStreamPlayer
@export var land: AudioStreamPlayer

@export_group("Şeker")
## Her şeker toplandığında.
@export var candy: AudioStreamPlayer
## Sayaç dolunca (bir kez).
@export var meter_full: AudioStreamPlayer

@export_group("Fıçılar")
## Atıcı fıçı fırlattığında.
@export var barrel_throw: AudioStreamPlayer
## Fıçı basamağa indiğinde. Çok fıçı varken kalabalık yapabilir; gerekirse boş bırak.
@export var barrel_bounce: AudioStreamPlayer

@export_group("Bitiş")
## Fıçıya çarpıp ölünce.
@export var death_barrel: AudioStreamPlayer
## Köpükte boğulunca.
@export var death_foam: AudioStreamPlayer
## Halil'e sayaç dolmadan ulaşınca.
@export var death_meter: AudioStreamPlayer
## Kazanınca (köpük ekranı kaplarken).
@export var win: AudioStreamPlayer

@export_group("Çeşitlilik")
## Efekt seslerinin perdesi her çalışta bu kadar rastgele oynar (0 = hep aynı).
@export_range(0.0, 0.3) var pitch_variation: float = 0.0

## Her oynatıcının Inspector'daki Pitch Scale değeri (rastgele perde bunun üstüne uygulanır).
var _base_pitch: Dictionary[AudioStreamPlayer, float] = {}


func _ready() -> void:
	if controller == null:
		push_error("PlatformerDreamAudio: Inspector'da controller bağlı değil, ses çalmayacak.")
		return
	controller.candy_collected.connect(_on_candy_collected)
	controller.candy_meter_filled.connect(_play.bind(meter_full))
	controller.barrel_thrown.connect(_on_barrel_thrown)
	controller.barrel_bounced.connect(_on_barrel_bounced)
	controller.player_died.connect(_on_player_died)
	controller.dream_won.connect(_on_dream_won)
	if player != null:
		player.jumped.connect(_play.bind(jump))
		player.landed.connect(_play.bind(land))
	_play_loop(music)
	_play_loop(ambience)


func _on_candy_collected(_current: int, _required: int) -> void:
	_play(candy)


func _on_barrel_thrown(_tier: int) -> void:
	_play(barrel_throw)


func _on_barrel_bounced(_tier: int) -> void:
	_play(barrel_bounce)


func _on_player_died(reason: String) -> void:
	match reason:
		"barrel":
			_play(death_barrel)
		"foam":
			_play(death_foam)
		_:
			_play(death_meter)
	_fade_out(music)
	_fade_out(ambience)


func _on_dream_won() -> void:
	_play(win)
	_fade_out(music)
	_fade_out(ambience)


## Efekt sesi: baştan çalar. Perde = Inspector'daki Pitch Scale ± pitch_variation.
func _play(audio: AudioStreamPlayer) -> void:
	if audio == null or audio.stream == null:
		return
	if not _base_pitch.has(audio):
		_base_pitch[audio] = audio.pitch_scale
	var base: float = _base_pitch[audio]
	audio.pitch_scale = maxf(base * (1.0 + randf_range(-pitch_variation, pitch_variation)), 0.01)
	audio.play()


## Müzik/ambiyans: Inspector'da Autoplay açık değilse başlatır.
func _play_loop(audio: AudioStreamPlayer) -> void:
	if audio != null and audio.stream != null and not audio.playing:
		audio.play()


func _fade_out(audio: AudioStreamPlayer) -> void:
	if audio == null or not audio.playing:
		return
	var tween: Tween = create_tween()
	tween.tween_property(audio, "volume_db", -60.0, maxf(end_fade_time, 0.01))
	tween.tween_callback(audio.stop)
