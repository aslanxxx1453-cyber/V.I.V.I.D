class_name DreamExitTransition
extends Node
## Rüyadan çıkış, TÜM rüyalar için ortak (GDD §4.2 "Dream Exit & Resolution").
## Rüya kazanılınca dream controller play() çağırır (controller'ın dream_exit alanı):
## ekran flash_color'a döner → sesler çalar, hold_time kadar beklenir → cutscene videosu (varsa) →
## sonraki bölüm, Dilara'nın odası.
## Bölüme göre fark Inspector ayarlarıdır:
##   Ep 1 (boks):     Flash Color siyah, Flash Time 0 (ani kesme), Sounds = TV kapanma + kapı sesi,
##                    Cutscene = taksi videosu.
##   Ep 2 (köpük):    Flash Color siyah, Flash Time 0 (köpük ekranı kaplayınca ani kesme),
##                    Sounds = boğulan kalp atışı + kırılan cam, Cutscene = kulüp + taksi videosu.
##   Ep 3 (final):    Flash Color beyaz, Flash Time ~0.6 (ışık patlaması), Cutscene = final videosu.
## Hangi sesin/videonun gideceğine bu script karar vermez: alanları editörde doldur.
##
## Beklenen node yapısı (rüya sahnesinde, yeri serbest):
##   DreamExit (Node, bu script)       ← controller'ın dream_exit alanına bağlanır
##     └─ AudioStreamPlayer'lar        ← sounds (ekran kapanınca çalar, hold_time boyunca duyulur)

## Ekran kapandıktan sonra oynayacak video (Godot sadece .ogv oynatır). Boşsa doğrudan odaya geçilir.
@export var cutscene: VideoStream
## Ekranın döneceği renk (siyah = kesme, beyaz = ışık patlaması).
@export var flash_color: Color = Color.BLACK
## Ekranın o renge dönme süresi (saniye, 0 = ani kesme).
@export var flash_time: float = 0.0
## Ekran kapalıyken video başlamadan önce bekleme (saniye). sounds bu sırada duyulur.
@export var hold_time: float = 1.0
## Ekran kapanınca çalan sesler (ör. TV kapanma, kalp atışı + cam).
@export var sounds: Array[AudioStreamPlayer] = []

var is_playing: bool = false


## Controller'ların ortak çağrısı: dream_exit bağlıysa onu oynatır, değilse düz geçişle bölümü bitirir.
static func finish(dream_exit: DreamExitTransition) -> void:
	if dream_exit != null:
		dream_exit.play()
	else:
		LevelManager.complete_episode()


func play() -> void:
	if is_playing:
		return
	is_playing = true
	for player: AudioStreamPlayer in sounds:
		if player != null and player.stream != null:
			player.play()
	LevelManager.complete_episode(cutscene, flash_color, flash_time, hold_time)
