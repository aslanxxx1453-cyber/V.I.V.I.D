class_name BossDreamAudio
extends Node
## Rüya 3 (Gözde) sesleri. Sadece BossDreamController ve MailPhase sinyallerini dinler; oyun kuralı yok.
## Hangi sesin çalacağı burada değil, Inspector'da seçilir: her olay için bir AudioStreamPlayer bağla.
## Boş bırakılan olay sessiz geçer.
##
## Beklenen node yapısı:
##   Audio (Node, bu script)
##     ├─ Music (AudioStreamPlayer, Autoplay açık, bus Music)
##     ├─ LetterDrop (AudioStreamPlayer)  ← letter_dropped
##     ├─ ... (her olay için bir AudioStreamPlayer, bus SFX)

@export var controller: BossDreamController
@export var mail_phase: MailPhase

@export_group("Faz 1")
## Dağıtıcıdan mektup düştü.
@export var letter_dropped: AudioStreamPlayer
## Mektup konveyöre indi.
@export var letter_landed: AudioStreamPlayer
## Makine mektubu içine çekti.
@export var letter_caught: AudioStreamPlayer
## Mektup öğütüldü.
@export var letter_shredded: AudioStreamPlayer
## Buton basılı tutulurken çalar, bırakınca durur (döngülü ses önerilir).
@export var machine_blocked_loop: AudioStreamPlayer
## Buton ısınıp kendiliğinden bıraktı.
@export var button_overheated: AudioStreamPlayer
## Buton soğudu, yeniden kullanılabilir.
@export var button_cooled_down: AudioStreamPlayer

@export_group("Faz Geçişi")
## Sinir barı doldu, Gözde kafasına vuruyor.
@export var head_hit: AudioStreamPlayer
## Faz 2 başladı (ör. düşüş / ejderha kükremesi).
@export var phase_two_started: AudioStreamPlayer
## Faz 2'de çalmaya başlayacak müzik (Faz 1 müziği varsa onu durdurmak için phase_one_music'i de bağla).
@export var phase_two_music: AudioStreamPlayer
@export var phase_one_music: AudioStreamPlayer

var _blocked_count: int = 0


func _ready() -> void:
	if mail_phase != null:
		mail_phase.letter_dropped.connect(_on_department_event.bind(letter_dropped))
		mail_phase.letter_landed.connect(_on_department_event.bind(letter_landed))
		mail_phase.letter_caught.connect(_on_department_event.bind(letter_caught))
		mail_phase.letter_shredded.connect(_on_department_event.bind(letter_shredded))
		mail_phase.button_overheated.connect(_on_department_event.bind(button_overheated))
		mail_phase.button_cooled_down.connect(_on_department_event.bind(button_cooled_down))
		mail_phase.machine_blocked_changed.connect(_on_machine_blocked_changed)
	if controller != null:
		controller.phase_transition_started.connect(_on_phase_transition_started)
		controller.phase_changed.connect(_on_phase_changed)


func _on_department_event(_department: int, player: AudioStreamPlayer) -> void:
	_play(player)


func _on_machine_blocked_changed(_department: int, is_blocked: bool) -> void:
	_blocked_count = maxi(_blocked_count + (1 if is_blocked else -1), 0)
	if machine_blocked_loop == null:
		return
	if _blocked_count > 0 and not machine_blocked_loop.playing:
		machine_blocked_loop.play()
	elif _blocked_count == 0:
		machine_blocked_loop.stop()


func _on_phase_transition_started() -> void:
	if machine_blocked_loop != null:
		machine_blocked_loop.stop()
	_play(head_hit)


func _on_phase_changed(phase: int) -> void:
	if phase != 2:
		return
	if phase_one_music != null:
		phase_one_music.stop()
	_play(phase_two_started)
	_play(phase_two_music)


func _play(player: AudioStreamPlayer) -> void:
	if player != null:
		player.play()
