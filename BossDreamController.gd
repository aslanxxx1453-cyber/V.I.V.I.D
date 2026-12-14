class_name BossDreamController
extends Node2D
## Rüya 3 (Gözde): iki fazlı boss rüyası. Fazları ve aralarındaki geçişi yönetir.
##
## - Faz 1 (MailPhase): mektup konveyörü + departman butonları. Kaybetme yok; sinir barı dolunca Faz 2.
## - Faz 1 → 2 geçişi (GDD §4.2): Gözde kendi kafasına vurur (ekran sarsılır) → kamera göze zoom yapar
##   → kararma → Faz 2. Dilara'nın göz çukurundan masaya düşmesi Faz 2'nin açılışında (TODO).
## - Faz 2: boss platformer (TODO: henüz tasarlanmadı). Faz 2'de ölünce lose screen → rüya Faz 2'nin
##   başından açılır (LevelManager.dream_checkpoint = 2).
##
## Beklenen node yapısı (bu script rüya sahnesinin kökünde):
##   GozdeDream (Node2D, bu script)
##     ├─ PhaseOne (MailPhase)            ← phase_one (içinde kendi Player + ShakeCamera2D'si)
##     ├─ PhaseTwo (Node2D)               ← phase_two (şimdilik boş olabilir)
##     ├─ EyePoint (Marker2D)             ← eye_point: geçişte kameranın zoom yaptığı göz
##     ├─ TransitionCamera (Camera2D)     ← transition_camera: sadece geçişte kullanılır, Enabled açık kalabilir
##     ├─ HUD (CanvasLayer)
##     │    ├─ NerveBar (ProgressBar)     (MailPhase'e bağlı)
##     │    └─ Fade (ColorRect, siyah, tam ekran) ← fade_overlay
##     └─ Audio (Node, BossDreamAudio)

## Faz değişti (1 veya 2).
signal phase_changed(phase: int)
## Sinir barı doldu, Gözde kafasına vuruyor (ses / görüntü için).
signal phase_transition_started
## Faz 2: Gözde'nin staminası değişti.
signal boss_stamina_changed(value: float, max_value: float)
signal player_died
signal dream_won

@export var phase_one: MailPhase
@export var phase_two: Node2D

@export_group("Faz Geçişi")
## Gözde kafasına vurunca ekran sarsıntısı (piksel / saniye).
@export var head_hit_shake_strength: float = 10.0
@export var head_hit_shake_duration: float = 1.0
## Geçişte kameranın zoom yaptığı göz. Boşsa zoom atlanır.
@export var eye_point: Node2D
## Geçişte kullanılan ayrı kamera. Boşsa zoom atlanır.
@export var transition_camera: Camera2D
## Gözün içine girerkenki son zoom.
@export var eye_zoom: Vector2 = Vector2(8.0, 8.0)
@export var eye_zoom_duration: float = 1.5
## Tam ekran siyah ColorRect (HUD içinde). Boşsa kararma atlanır.
@export var fade_overlay: CanvasItem
@export var fade_out_time: float = 0.4
## Karanlıkta bekleme (saniye).
@export var black_hold_time: float = 0.4
@export var fade_in_time: float = 0.6

@export_group("Faz 2")
@export var max_boss_stamina: float = 100.0
## Ölünce lose screen'e kadar bekleme (saniye).
@export var lose_delay: float = 1.0
## Bu rüyanın kaybetme ekranı görseli. Boşsa düz karartma.
@export var lose_image: Texture2D

## 1 = mektup fazı, 2 = boss platformer.
var current_phase: int = 1
var boss_stamina: float = 0.0
var is_over: bool = false
var _is_transitioning: bool = false


func _ready() -> void:
	LevelManager.debug_register_dream(scene_file_path)
	LevelManager.lose_image = lose_image
	boss_stamina = max_boss_stamina
	if fade_overlay != null:
		fade_overlay.modulate.a = 0.0
	if phase_one == null:
		push_error("BossDreamController: phase_one bağlı değil.")
		return
	phase_one.nerve_filled.connect(_on_nerve_filled)
	if transition_camera != null:
		# Tween'le idle'da hareket ettirilir; interpolasyon kapalı olmazsa kayarak çizilir.
		transition_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		transition_camera.enabled = false
	if LevelManager.dream_checkpoint >= 2:
		start_phase_two()
	else:
		_start_phase_one()


# --- UML fonksiyonları ---

## Faz 2'yi başlatır. Faz 1 → 2 geçişinin sonunda veya Faz 2 checkpoint'inden restart'ta çağrılır.
func start_phase_two() -> void:
	current_phase = 2
	LevelManager.dream_checkpoint = 2
	phase_one.stop()
	phase_one.hide_hud()
	_set_phase_active(phase_one, false)
	_set_phase_active(phase_two, true)
	boss_stamina = max_boss_stamina
	boss_stamina_changed.emit(boss_stamina, max_boss_stamina)
	phase_changed.emit(2)
	if OS.is_debug_build():
		print("[Gözde Rüyası] Faz 2 başladı (TODO: boss platformer henüz yok)")
	# TODO (Faz 2): Dilara göz çukurundan masaya düşer, ejderhaya döner; Faz 2 kamerası make_current().


## Faz 2: Gözde'nin staminasını düşürür; 0 olunca kazanılır.
func deplete_boss_stamina(amount: float) -> void:
	if is_over or current_phase != 2:
		return
	boss_stamina = maxf(boss_stamina - amount, 0.0)
	boss_stamina_changed.emit(boss_stamina, max_boss_stamina)
	if boss_stamina <= 0.0:
		_win()


## Faz 2'de Dilara ölünce: lose screen → "Tekrar Dene" → rüya Faz 2'den açılır.
func on_player_died() -> void:
	if is_over:
		return
	is_over = true
	player_died.emit()
	# Timer'a bağlanıyor (await değil): sahne bu arada kapanırsa çağrı kendiliğinden düşer.
	get_tree().create_timer(lose_delay).timeout.connect(_on_lose_delay_finished)


# --- Faz 1 ---

func _start_phase_one() -> void:
	current_phase = 1
	_set_phase_active(phase_two, false)
	_set_phase_active(phase_one, true)
	phase_one.start()
	phase_changed.emit(1)


# --- Faz 1 → 2 geçişi ---

func _on_nerve_filled() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	if phase_one.player != null:
		phase_one.player.freeze()
	phase_transition_started.emit()
	if OS.is_debug_build():
		print("[Gözde Rüyası] Sinir barı doldu → Faz 2'ye geçiş")
	if phase_one.camera != null:
		phase_one.camera.shake(head_hit_shake_strength, head_hit_shake_duration)
	get_tree().create_timer(maxf(head_hit_shake_duration, 0.01)).timeout.connect(_zoom_to_eye)


func _zoom_to_eye() -> void:
	var source: Camera2D = phase_one.camera
	if transition_camera == null or eye_point == null or source == null:
		_fade_out()
		return
	if source is ShakeCamera2D:
		(source as ShakeCamera2D).stop_shake()
	transition_camera.global_position = source.get_screen_center_position()
	transition_camera.zoom = source.zoom
	transition_camera.enabled = true
	transition_camera.make_current()
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(transition_camera, "global_position", eye_point.global_position, eye_zoom_duration) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(transition_camera, "zoom", eye_zoom, eye_zoom_duration) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_fade_out)


func _fade_out() -> void:
	if fade_overlay == null:
		_on_black()
		return
	var tween: Tween = create_tween()
	tween.tween_property(fade_overlay, "modulate:a", 1.0, maxf(fade_out_time, 0.01))
	tween.tween_interval(maxf(black_hold_time, 0.0))
	tween.tween_callback(_on_black)


func _on_black() -> void:
	if transition_camera != null:
		transition_camera.enabled = false
	start_phase_two()
	_is_transitioning = false
	if fade_overlay != null:
		var tween: Tween = create_tween()
		tween.tween_property(fade_overlay, "modulate:a", 0.0, maxf(fade_in_time, 0.01))


# --- İç akış ---

func _win() -> void:
	is_over = true
	dream_won.emit()
	# TODO (Faz 2 / W14): Gözde çöker, gözlerinden ve ağzından altın akar, imzalı belge iner,
	# altına değince beyaz ışık patlaması → final cutscene (GDD §4.2).
	LevelManager.complete_episode()


func _on_lose_delay_finished() -> void:
	LevelManager.show_lose_screen()


## Kapalı fazın node'ları görünmez, işlem yapmaz ve çarpışmaları kapanır.
func _set_phase_active(phase: Node2D, active: bool) -> void:
	if phase == null:
		return
	phase.visible = active
	phase.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
