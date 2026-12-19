class_name HubWakeUp
extends Node
## Dilara'nın odasında bölüm başı uyanma efekti (GDD §4.2 "Episode Wake-Up"); her bölüm farklı:
##   Ep 1: siyah ekranda alarm çalar, ekran yavaşça açılır (göz açılır gibi), açılış bitince alarm susar.
##         → Ep1 Alarm = alarm, Black Hold ~1, Open Time ~4, Open Sound boş.
##   Ep 2: alarm siyah ekranda çalar, saat duvara çarpıp kırıldığı an ekran birden açılır.
##         → Ep2 Alarm = alarm, Black Hold ~2.5, Open Time 0, Open Sound = çarpıp kırılma.
##   Ep 3: terli uyanış, ekran anında açılır (yavaş kararma yok).
##         → Ep3 Alarm boş, Black Hold 0, Open Time 0, Open Sound = derin nefes / kulak çınlaması.
## Alarm ekran açılırken (Alarm Fade Out kadar sürede) susar.
## Hangi sesin çalacağına bu script karar vermez: AudioStreamPlayer'ları editörde bağla.
## Sahne editörden doğrudan açılırsa (F6) geçiş olmadığı için sadece sesler çalar.
##
## Beklenen node yapısı (Dilara'nın odasında, yeri serbest):
##   WakeUp (Node, bu script)
##     └─ AudioStreamPlayer'lar (alarm, kırılma, nefes...)

@export_group("Bölüm 1")
@export var ep1_alarm: AudioStreamPlayer
@export var ep1_open_sound: AudioStreamPlayer
@export var ep1_black_hold: float = 1.0
@export var ep1_open_time: float = 4.0

@export_group("Bölüm 2")
@export var ep2_alarm: AudioStreamPlayer
@export var ep2_open_sound: AudioStreamPlayer
@export var ep2_black_hold: float = 2.5
@export var ep2_open_time: float = 0.0

@export_group("Bölüm 3")
@export var ep3_alarm: AudioStreamPlayer
@export var ep3_open_sound: AudioStreamPlayer
@export var ep3_black_hold: float = 0.0
@export var ep3_open_time: float = 0.0

@export_group("Alarm")
## Ekran açılmaya başlayınca alarmın susma süresi (saniye). -1 = ekranın açılma süresi kadar (Ep 1: açılırken azalır).
@export var alarm_fade_out: float = -1.0
## Alarmın susunca ineceği ses seviyesi (dB).
@export var alarm_silent_db: float = -60.0

var _alarm: AudioStreamPlayer
var _open_sound: AudioStreamPlayer


func _ready() -> void:
	var episode: int = LevelManager.current_episode
	var black_hold: float = 0.0
	var open_time: float = 0.0
	match episode:
		2:
			_alarm = ep2_alarm
			_open_sound = ep2_open_sound
			black_hold = ep2_black_hold
			open_time = ep2_open_time
		3:
			_alarm = ep3_alarm
			_open_sound = ep3_open_sound
			black_hold = ep3_black_hold
			open_time = ep3_open_time
		_:
			_alarm = ep1_alarm
			_open_sound = ep1_open_sound
			black_hold = ep1_black_hold
			open_time = ep1_open_time
	_play(_alarm)
	if LevelManager.request_fade_in(maxf(open_time, 0.0), maxf(black_hold, 0.0)):
		LevelManager.fade_in_started.connect(_on_fade_in_started, CONNECT_ONE_SHOT)
	else:
		# Geçiş yok (F6): siyah ekran beklemesi kadar sonra "açılış" anı.
		get_tree().create_timer(maxf(black_hold, 0.01), false).timeout.connect(_on_fade_in_started.bind(open_time))


func _on_fade_in_started(open_time: float) -> void:
	_play(_open_sound)
	# has_stream_playback: oyun duraklatılmışken de true (playing false döner, alarm susmadan kalırdı).
	if _alarm == null or not _alarm.has_stream_playback():
		return
	var fade_time: float = open_time if alarm_fade_out < 0.0 else alarm_fade_out
	if fade_time <= 0.0:
		_alarm.stop()
		return
	var tween: Tween = create_tween()
	tween.tween_property(_alarm, "volume_db", alarm_silent_db, fade_time)
	tween.tween_callback(_alarm.stop)


func _play(player: AudioStreamPlayer) -> void:
	if player != null and player.stream != null:
		player.play()
