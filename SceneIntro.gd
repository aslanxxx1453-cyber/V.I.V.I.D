class_name SceneIntro
extends Node
## Gerçek dünya sahnesine girişin açılışı (GDD §4.2 "Real World Entry"):
## siyah ekranın ne kadar yavaş açılacağı ve açılış sesleri.
## Ep 1: kapı açılma sesi, ardından TV reklam sesi. (Ep 2: kulüp müziği, Ep 3: asansör zili → ofis uğultusu.)
## Hangi sesin çalacağına bu script karar vermez: alanlara AudioStreamPlayer'ları editörde bağla.
##
## Beklenen node yapısı (sahnede, yeri serbest):
##   Intro (Node, bu script)
##     ├─ AudioStreamPlayer   ← first_sound
##     └─ AudioStreamPlayer   ← follow_sounds (döngü olacaksa dosyanın Import'unda Loop açık)
## Not: Sahne editörden doğrudan açılınca (F6) geçiş olmadığı için sadece sesler çalar.

## Siyah ekranın açılma süresi (saniye). Uzun = yavaşça göz açılır gibi.
@export var fade_in_duration: float = 2.5
## İlk çalan ses (ör. kapı açılma).
@export var first_sound: AudioStreamPlayer
## İlk ses bittikten sonra başlayanlar (ör. TV reklam sesi).
@export var follow_sounds: Array[AudioStreamPlayer] = []
## İlk ses bittikten sonra, takip eden sesler başlamadan önce bekleme (saniye).
@export var follow_delay: float = 0.0


func _ready() -> void:
	LevelManager.request_fade_in(fade_in_duration)
	if first_sound != null and first_sound.stream != null:
		first_sound.finished.connect(_on_first_sound_finished, CONNECT_ONE_SHOT)
		first_sound.play()
	else:
		_on_first_sound_finished()


func _on_first_sound_finished() -> void:
	if follow_delay > 0.0:
		get_tree().create_timer(follow_delay, false).timeout.connect(_play_follow_sounds)
	else:
		_play_follow_sounds()


func _play_follow_sounds() -> void:
	for player: AudioStreamPlayer in follow_sounds:
		if player != null and player.stream != null and not player.has_stream_playback():
			player.play()
