class_name PlatformerDreamAudio
extends Node
## Rüya 2 (Halil) platformer'ının sesleri. PlatformerDreamController ve Dilara'nın sinyallerini dinler,
## ilgili AudioStreamPlayer'ı çalar. Hangi ses dosyasının hangi olaya gideceğine bu script karar vermez:
## her olay için bir alan vardır, node'ları ve içlerindeki sesi Aslan/Ömer editörde ayarlar.
## Boş bırakılan alan sessiz geçer. Köpükte nefes tutarken ses yok (CLAUDE.md, Rüya 2 kuralları): köpüğe
## girince foam_enter bir kez çalar, müzik/ambiyans kısılır ve efekt sesleri çalmaz; çıkınca geri gelir.
##
## Beklenen node yapısı (yeri serbest, örnek):
##   Audio (Node, bu script)
##     ├─ AudioStreamPlayer   (her olay için bir tane; Bus: Music veya SFX)
##     ├─ AudioStreamPlayer2D (fıçı sesleri: konumlu kalıp, Max Distance ile duyulma mesafesi)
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

@export_group("Köpük")
## Köpüğün altına girince (bir kez, ör. baloncuk sesi).
@export var foam_enter: AudioStreamPlayer
## Köpükten çıkınca (ör. nefes alma).
@export var foam_exit: AudioStreamPlayer
## Köpük altındayken müzik/ambiyansın ses seviyesi (dB, Inspector'daki seviyeye göre; -80 = tamamen sessiz).
@export var submerged_volume_db: float = -80.0
## Köpüğe girince/çıkınca müzik/ambiyansın kısılma/açılma süresi (saniye).
@export var submerged_fade_time: float = 0.2

@export_group("Dilara")
@export var jump: AudioStreamPlayer
## Havadan yere değdiği an (zıplama veya düşüş sonrası iniş).
@export var land: AudioStreamPlayer
## Ayak sesi (tek adım sesi). Dilara'nın koşu animasyonu (player.anim_run) walk_step_frames'teki karelere
## geldikçe çalar: animasyon hızlanırsa adımlar da hızlanır.
@export var walk: AudioStreamPlayer
## Ayağın yere değdiği kareler (0'dan sayılır). SpriteFrames'te koşu animasyonuna bakıp seç.
@export var walk_step_frames: Array[int] = [0, 4]

@export_group("Şeker")
## Her şeker toplandığında.
@export var candy: AudioStreamPlayer
## Sayaç dolunca (bir kez).
@export var meter_full: AudioStreamPlayer

@export_group("Fıçılar")
## Fıçı sesleri konumludur (AudioStreamPlayer2D): fıçının olduğu yerde çalar, uzaktaysa duyulmaz, yaklaştıkça
## belirginleşir. Duyulma mesafesi node'un Max Distance'ı (piksel), azalma eğrisi Attenuation'ı.
## Bu node'lar kalıptır: her ses için kopyası fıçının yerinde çalar (aynı anda birden çok fıçı duyulabilir).
## Atıcı fıçı fırlattığında (atıcının yerinde).
@export var barrel_throw: AudioStreamPlayer2D
## Atış sesinin fıçı fırlatıldıktan kaç saniye sonra çalacağı (atıcının animasyonuna denk getirmek için).
@export var barrel_throw_delay: float = 0.0
## Fıçı basamağa indiğinde (fıçının yerinde).
@export var barrel_bounce: AudioStreamPlayer2D
## Aynı anda çalabilecek en fazla fıçı sesi (fazlası atlanır).
@export var max_barrel_voices: int = 8

@export_group("Bitiş")
## Fıçıya çarpıp ölünce.
@export var death_barrel: AudioStreamPlayer
## Köpükte boğulunca.
@export var death_foam: AudioStreamPlayer
## Halil'e sayaç dolmadan ulaşınca.
@export var death_meter: AudioStreamPlayer
## Kazanınca (köpük ekranı kaplarken).
@export var win: AudioStreamPlayer
## Kazanma: köpük ekranı kaplayıp ekran aniden kararınca (GDD: boğulan kalp atışı + kırılan cam).
@export var wakeup_heartbeat: AudioStreamPlayer
@export var wakeup_glass: AudioStreamPlayer

@export_group("Çeşitlilik")
## Efekt seslerinin perdesi her çalışta bu kadar rastgele oynar (0 = hep aynı).
@export_range(0.0, 0.3) var pitch_variation: float = 0.0

## Her oynatıcının Inspector'daki Pitch Scale değeri (rastgele perde bunun üstüne uygulanır).
var _base_pitch: Dictionary[AudioStreamPlayer, float] = {}
## Müzik/ambiyansın Inspector'daki Volume dB değeri (köpükten çıkınca buna döner).
var _base_volume: Dictionary[AudioStreamPlayer, float] = {}
var _volume_tweens: Dictionary[AudioStreamPlayer, Tween] = {}
var _is_submerged: bool = false
var _is_over: bool = false
var _barrel_voices: int = 0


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
	controller.foam_entered.connect(_on_foam_entered)
	controller.foam_exited.connect(_on_foam_exited)
	controller.wakeup_cut.connect(_on_wakeup_cut)
	for loop: AudioStreamPlayer in [music, ambience]:
		if loop != null:
			_base_volume[loop] = loop.volume_db
	if player != null:
		player.jumped.connect(_play.bind(jump))
		player.landed.connect(_play.bind(land))
	_play_loop(music)
	_play_loop(ambience)
	if player != null and player.sprite != null:
		player.sprite.frame_changed.connect(_on_player_frame_changed)


## Koşu animasyonu bir adım karesine gelince ayak sesi çalar.
func _on_player_frame_changed() -> void:
	if walk == null or player == null or player.sprite == null:
		return
	var sprite: AnimatedSprite2D = player.sprite
	if sprite.animation != player.anim_run or not sprite.is_playing() or not sprite.frame in walk_step_frames:
		return
	if _is_over or _is_submerged or player.is_dead or not player.is_on_floor() or absf(player.velocity.x) <= 1.0:
		return
	if walk.stream != null:
		walk.play() # Perde değişimi yok (pitch_variation ayak sesine uygulanmaz).


func _on_candy_collected(_current: int, _required: int) -> void:
	_play(candy)


func _on_barrel_thrown(_tier: int, at: Vector2) -> void:
	if barrel_throw_delay <= 0.0:
		_play_at(barrel_throw, at)
	else:
		get_tree().create_timer(barrel_throw_delay, false).timeout.connect(_play_at.bind(barrel_throw, at))


func _on_barrel_bounced(_tier: int, at: Vector2) -> void:
	_play_at(barrel_bounce, at)


func _on_foam_entered() -> void:
	if _is_over:
		return
	_is_submerged = true
	_play(foam_enter, true)
	_fade_volume(music, submerged_volume_db, submerged_fade_time)
	_fade_volume(ambience, submerged_volume_db, submerged_fade_time)


func _on_foam_exited() -> void:
	if _is_over:
		return
	_is_submerged = false
	_play(foam_exit)
	_fade_volume(music, 0.0, submerged_fade_time)
	_fade_volume(ambience, 0.0, submerged_fade_time)


func _on_wakeup_cut() -> void:
	_play(wakeup_heartbeat, true)
	_play(wakeup_glass, true)


func _on_player_died(reason: String) -> void:
	_is_over = true
	_is_submerged = false # Ölüm sesi köpük altında da çalar.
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
	_is_over = true
	_play(win, true)
	_fade_out(music)
	_fade_out(ambience)


## Efekt sesi: baştan çalar. Perde = Inspector'daki Pitch Scale ± pitch_variation.
## Köpük altındayken çalmaz (always = true olanlar hariç).
func _play(audio: AudioStreamPlayer, always: bool = false) -> void:
	if audio == null or audio.stream == null:
		return
	if _is_submerged and not always:
		return
	if not _base_pitch.has(audio):
		_base_pitch[audio] = audio.pitch_scale
	var base: float = _base_pitch[audio]
	audio.pitch_scale = maxf(base * (1.0 + randf_range(-pitch_variation, pitch_variation)), 0.01)
	audio.play()


## Konumlu efekt: kalıp node'un kopyasını at noktasında çalar, bitince siler. Köpük altındayken çalmaz.
func _play_at(template: AudioStreamPlayer2D, at: Vector2) -> void:
	if template == null or template.stream == null or _is_submerged or _is_over:
		return
	if _barrel_voices >= max_barrel_voices:
		return
	var voice: AudioStreamPlayer2D = template.duplicate() as AudioStreamPlayer2D
	voice.autoplay = false
	add_child(voice)
	voice.global_position = at
	voice.pitch_scale = maxf(template.pitch_scale * (1.0 + randf_range(-pitch_variation, pitch_variation)), 0.01)
	_barrel_voices += 1
	voice.finished.connect(_on_voice_finished.bind(voice))
	voice.play()


func _on_voice_finished(voice: AudioStreamPlayer2D) -> void:
	_barrel_voices = maxi(_barrel_voices - 1, 0)
	voice.queue_free()


## Müzik/ambiyans: Inspector'da Autoplay açık değilse başlatır.
func _play_loop(audio: AudioStreamPlayer) -> void:
	if audio != null and audio.stream != null and not audio.has_stream_playback():
		audio.play()


## Müzik/ambiyansı Inspector seviyesine göre offset_db'ye getirir (0 = Inspector'daki seviye).
func _fade_volume(audio: AudioStreamPlayer, offset_db: float, duration: float) -> void:
	if audio == null or not _base_volume.has(audio):
		return
	_kill_volume_tween(audio)
	var target: float = maxf(_base_volume[audio] + offset_db, -80.0)
	var tween: Tween = create_tween()
	tween.tween_property(audio, "volume_db", target, maxf(duration, 0.01))
	_volume_tweens[audio] = tween


func _kill_volume_tween(audio: AudioStreamPlayer) -> void:
	var tween: Tween = _volume_tweens.get(audio)
	if tween != null and tween.is_valid():
		tween.kill()


func _fade_out(audio: AudioStreamPlayer) -> void:
	if audio == null or not audio.has_stream_playback():
		return
	_kill_volume_tween(audio)
	var tween: Tween = create_tween()
	tween.tween_property(audio, "volume_db", -60.0, maxf(end_fade_time, 0.01))
	tween.tween_callback(audio.stop)
