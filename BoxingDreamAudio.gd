class_name BoxingDreamAudio
extends Node
## Rüya 1 boksunun sesleri. BoxingDreamController'ın sinyallerini dinler, ilgili AudioStreamPlayer'ı çalar.
## Hangi ses dosyasının hangi olaya gideceğine bu script karar vermez: her olay için bir AudioStreamPlayer alanı
## vardır, node'ları ve içlerindeki sesi Aslan/Ömer editörde ayarlar. Boş bırakılan alan sessiz geçer.
##
## Beklenen node yapısı (yeri serbest, örnek):
##   Audio (Node, bu script)
##     ├─ AudioStreamPlayer   (her olay için bir tane; Bus: Music veya SFX)
##     └─ ...
## Döngüsel sesler (ambiyans, müzik) için dosyanın Import ayarlarında Loop açık olmalı.

@export var controller: BoxingDreamController

@export_group("Ortam")
## Arka plan ambiyansı (metro). Sahne açılınca başlar, rüya bitince kısılarak susar.
@export var ambience: AudioStreamPlayer
## Dövüş müziği. Sahne açılınca başlar, rüya bitince kısılarak susar.
@export var music: AudioStreamPlayer
## Dövüş başlarken (zil vb.).
@export var fight_start: AudioStreamPlayer
## Rüya bitince ambiyans/müziğin kısılma süresi (saniye).
@export var end_fade_time: float = 1.5

@export_group("Popsie Man")
## Popsie yumruğa hazırlanırken (isteğe bağlı).
@export var popsie_windup: AudioStreamPlayer
## Popsie'nin yumruğu Dilara'ya isabet etti.
@export var popsie_hit_left: AudioStreamPlayer
@export var popsie_hit_right: AudioStreamPlayer
@export var popsie_hit_straight: AudioStreamPlayer
## Dilara kaçtı, Popsie'nin yumruğu boşa gitti.
@export var popsie_whiff_left: AudioStreamPlayer
@export var popsie_whiff_right: AudioStreamPlayer
@export var popsie_whiff_straight: AudioStreamPlayer
## Popsie nakavt oldu.
@export var popsie_ko: AudioStreamPlayer

@export_group("Dilara")
## Dilara sola/sağa kaçtı.
@export var dodge: AudioStreamPlayer
## Dilara'nın jab'ı Popsie'ye isabet etti.
@export var jab_hit: AudioStreamPlayer
## Dilara Popsie açık değilken vurdu, jab bloklandı.
@export var jab_blocked: AudioStreamPlayer
## Dilara bloklanınca sersemledi.
@export var stunned: AudioStreamPlayer
## Dilara nakavt oldu (lose screen'in kendi sesi ayrıca çalar).
@export var dilara_ko: AudioStreamPlayer

@export_group("Çeşitlilik")
## Efekt seslerinin perdesi her çalışta bu kadar rastgele oynar (0 = hep aynı). Tekrar eden yumruklar mekanik duymasın.
@export_range(0.0, 0.3) var pitch_variation: float = 0.0

## Her oynatıcının Inspector'daki Pitch Scale değeri (rastgele perde bunun üstüne uygulanır).
var _base_pitch: Dictionary[AudioStreamPlayer, float] = {}


func _ready() -> void:
	if controller == null:
		push_error("BoxingDreamAudio: Inspector'da controller bağlı değil, ses çalmayacak.")
		return
	controller.fight_started.connect(_on_fight_started)
	controller.boss_attack_started.connect(_on_boss_attack_started)
	controller.boss_punch_landed.connect(_on_boss_punch_landed)
	controller.player_dodged.connect(_on_player_dodged)
	controller.player_jabbed.connect(_on_player_jabbed)
	controller.player_stunned.connect(_on_player_stunned)
	controller.boss_knocked_out.connect(_on_boss_knocked_out)
	controller.player_defeated.connect(_on_player_defeated)
	_play_loop(ambience)
	_play_loop(music)


func _on_fight_started() -> void:
	_play(fight_start)


func _on_boss_attack_started(_attack: BoxingDreamController.Attack, _windup_duration: float) -> void:
	_play(popsie_windup)


func _on_boss_punch_landed(attack: BoxingDreamController.Attack, was_hit: bool) -> void:
	match attack:
		BoxingDreamController.Attack.LEFT_HOOK:
			_play(popsie_hit_left if was_hit else popsie_whiff_left)
		BoxingDreamController.Attack.RIGHT_HOOK:
			_play(popsie_hit_right if was_hit else popsie_whiff_right)
		_:
			_play(popsie_hit_straight if was_hit else popsie_whiff_straight)


func _on_player_dodged(_direction: BoxingDreamController.DodgeState, _duration: float) -> void:
	_play(dodge)


func _on_player_jabbed(was_hit: bool) -> void:
	_play(jab_hit if was_hit else jab_blocked)


func _on_player_stunned(_duration: float) -> void:
	_play(stunned)


func _on_boss_knocked_out() -> void:
	_play(popsie_ko)
	_fade_out(ambience)
	_fade_out(music)


func _on_player_defeated() -> void:
	_play(dilara_ko)
	_fade_out(ambience)
	_fade_out(music)


## Efekt sesi: baştan çalar. Perde = Inspector'daki Pitch Scale ± pitch_variation.
func _play(player: AudioStreamPlayer) -> void:
	if player == null or player.stream == null:
		return
	# Inspector'daki Pitch Scale ilk çalışta saklanır, rastgelelik onun üstüne eklenir (ezilmesin).
	if not _base_pitch.has(player):
		_base_pitch[player] = player.pitch_scale
	var base: float = _base_pitch[player]
	player.pitch_scale = maxf(base * (1.0 + randf_range(-pitch_variation, pitch_variation)), 0.01)
	player.play()


## Ambiyans/müzik: Inspector'da Autoplay açık değilse başlatır.
func _play_loop(player: AudioStreamPlayer) -> void:
	if player != null and player.stream != null and not player.has_stream_playback():
		player.play()


func _fade_out(player: AudioStreamPlayer) -> void:
	if player == null or not player.has_stream_playback():
		return
	var tween: Tween = create_tween()
	tween.tween_property(player, "volume_db", -60.0, maxf(end_fade_time, 0.01))
	tween.tween_callback(player.stop)
