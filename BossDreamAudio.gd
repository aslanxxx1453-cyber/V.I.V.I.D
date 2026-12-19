class_name BossDreamAudio
extends Node
## Rüya 3 (Gözde) sesleri. Sadece BossDreamController, MailPhase ve BossPhase sinyallerini dinler; oyun kuralı yok.
## Her faz ayrı sahne: Faz 1 sahnesinde mail_phase, Faz 2 sahnesinde boss_phase bağlanır (diğeri boş kalır).
## Her sahnenin müziği kendi Music AudioStreamPlayer'ında (Autoplay).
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
@export var boss_phase: BossPhase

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
## Faz 2 sahnesi açıldı (ör. düşüş / ejderha kükremesi).
@export var phase_two_started: AudioStreamPlayer

@export_group("Faz 2")
## Pençe aşağı vurmak için yükselip titremeye başladı (uyarı).
@export var slam_warning: AudioStreamPlayer
## Pençe masaya indi.
@export var claw_slammed: AudioStreamPlayer
## Platform kırıldı.
@export var platform_broken: AudioStreamPlayer
## Pençe kenara gidip yatay durdu (uyarı).
@export var sweep_warning: AudioStreamPlayer
## Pençe savrulmaya başladı.
@export var sweep_started: AudioStreamPlayer
## Ünlem çıktı (ateş uyarısı).
@export var fireball_warning: AudioStreamPlayer
@export var fireball_launched: AudioStreamPlayer
@export var fireball_impacted: AudioStreamPlayer
## Masa yanarken çalar, sönünce durur (döngülü ses önerilir).
@export var floor_burn_loop: AudioStreamPlayer
## Gözde yeni aşamaya geçti (2 ve 3).
@export var stage_changed: AudioStreamPlayer
## Gözde bayıldı.
@export var boss_collapsed: AudioStreamPlayer
## İmzalı belge süzülmeye başladı / masaya değdi.
@export var document_released: AudioStreamPlayer
@export var document_landed: AudioStreamPlayer
## Dilara öldü.
@export var player_died: AudioStreamPlayer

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
		controller.dream_won.connect(_on_dream_won)
		controller.document_released.connect(_play.bind(document_released))
		controller.document_landed.connect(_play.bind(document_landed))
		controller.player_died.connect(_play.bind(player_died))
	if boss_phase != null:
		boss_phase.attack_telegraphed.connect(_on_attack_telegraphed)
		boss_phase.claw_slammed.connect(_play.bind(claw_slammed))
		boss_phase.platform_broken.connect(_play.bind(platform_broken))
		boss_phase.sweep_started.connect(_play.bind(sweep_started))
		boss_phase.fireball_launched.connect(_play.bind(fireball_launched))
		boss_phase.fireball_impacted.connect(_play.bind(fireball_impacted))
		boss_phase.floor_ignited.connect(_play.bind(floor_burn_loop))
		boss_phase.floor_extinguished.connect(_stop.bind(floor_burn_loop))
		boss_phase.stage_changed.connect(_on_stage_changed)


func _on_department_event(_department: int, player: AudioStreamPlayer) -> void:
	_play(player)


func _on_machine_blocked_changed(_department: int, is_blocked: bool) -> void:
	_blocked_count = maxi(_blocked_count + (1 if is_blocked else -1), 0)
	if machine_blocked_loop == null:
		return
	if _blocked_count > 0 and not machine_blocked_loop.has_stream_playback():
		machine_blocked_loop.play()
	elif _blocked_count == 0:
		machine_blocked_loop.stop()


func _on_phase_transition_started() -> void:
	if machine_blocked_loop != null:
		machine_blocked_loop.stop()
	_play(head_hit)


func _on_phase_changed(phase: int) -> void:
	if phase == 2:
		_play(phase_two_started)


func _on_attack_telegraphed(attack: int) -> void:
	match attack:
		BossPhase.Attack.SLAM:
			_play(slam_warning)
		BossPhase.Attack.SWEEP:
			_play(sweep_warning)
		BossPhase.Attack.FIREBALL:
			_play(fireball_warning)


func _on_dream_won() -> void:
	_stop(floor_burn_loop)
	_play(boss_collapsed)


func _on_stage_changed(_stage: int) -> void:
	_play(stage_changed)


func _play(player: AudioStreamPlayer) -> void:
	if player != null:
		player.play()


func _stop(player: AudioStreamPlayer) -> void:
	if player != null:
		player.stop()
