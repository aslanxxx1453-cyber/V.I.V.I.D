class_name BossDreamController
extends Node2D
## Rüya 3 (Gözde): iki fazlı boss rüyası. Her faz AYRI sahnedir; bu script iki sahnenin de kökünde durur.
## Hangi fazın sahnesi olduğu bağlı olan alandan anlaşılır: phase_one doluysa Faz 1, phase_two doluysa Faz 2.
##
## - Faz 1 sahnesi (MailPhase): mektup konveyörü + departman butonları. Kaybetme yok; sinir barı dolunca geçiş:
##   Gözde kendi kafasına vurur (ekran sarsılır) → kamera göze zoom yapar → kararma → Faz 2 sahnesi
##   (LevelManager.change_dream_scene). Bundan sonra "Tekrar Dene" Faz 2 sahnesini açar.
## - Faz 2 sahnesi (BossPhase): Makine-Ejderha Gözde'nin saldırılarından kaçma. Her saldırı Gözde'yi yorar
##   (boss_stamina düşer); 0 olunca bayılır → kazanılır. Faz 2'de ölünce lose screen → Faz 2 baştan.
##
## Beklenen node yapısı — Faz 1 sahnesi:
##   GozdeDream (Node2D, bu script)
##     ├─ PhaseOne (MailPhase)            ← phase_one (içinde kendi Player + ShakeCamera2D'si)
##     ├─ EyePoint (Marker2D)             ← eye_point: geçişte kameranın zoom yaptığı göz
##     ├─ TransitionCamera (Camera2D)     ← transition_camera: sadece geçişte kullanılır
##     ├─ HUD (CanvasLayer)
##     │    ├─ NerveBar (ProgressBar)     (MailPhase'e bağlı)
##     │    └─ Fade (ColorRect, siyah, tam ekran) ← fade_overlay
##     └─ Audio (Node, BossDreamAudio)
##   + Inspector'da phase_two_scene = Faz 2 sahne dosyası.
##
## Beklenen node yapısı — Faz 2 sahnesi:
##   GozdeBossDream (Node2D, bu script)
##     ├─ PhaseTwo (BossPhase)            ← phase_two (içinde kendi Player + sabit kamerası)
##     ├─ Document (Sprite2D vb.)         ← document: ekranın üstünde, süzülen imzalı belge
##     ├─ DocumentLanding (Marker2D)      ← document_landing: belgenin masaya değeceği nokta
##     ├─ DreamExit (DreamExitTransition) ← dream_exit: beyaz ışık patlaması → final cutscene
##     ├─ HUD (CanvasLayer)
##     │    └─ StaminaBar (ProgressBar)   (BossPhase'e bağlı)
##     └─ Audio (Node, BossDreamAudio)

## Faz başladı (1 veya 2). Sahne açılışında verilir.
signal phase_changed(phase: int)
## Sinir barı doldu, Gözde kafasına vuruyor (ses / görüntü için).
signal phase_transition_started
## Faz 2: Gözde'nin staminası değişti.
signal boss_stamina_changed(value: float, max_value: float)
signal player_died
signal dream_won
## Gözde düştükten sonra imzalı belge inmeye başladı / masaya değdi (ses için).
signal document_released
signal document_landed

## Faz 1 sahnesinde bağlanır.
@export var phase_one: MailPhase
## Faz 2 sahnesinde bağlanır.
@export var phase_two: BossPhase

@export_group("Faz Geçişi (Faz 1 sahnesi)")
## Sinir barı dolunca açılacak Faz 2 sahnesi.
@export_file("*.tscn") var phase_two_scene: String = ""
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
## Tam ekran siyah ColorRect (HUD içinde). Boşsa kararma LevelManager'ın geçişiyle yapılır.
@export var fade_overlay: CanvasItem
@export var fade_out_time: float = 0.4
## Karanlıkta bekleme (saniye).
@export var black_hold_time: float = 0.4
## Faz 2 sahnesinin açılma süresi (saniye).
@export var fade_in_time: float = 0.6

@export_group("Faz 2 (Faz 2 sahnesi)")
@export var max_boss_stamina: float = 100.0
## Gözde düşüp ekrandan çıktıktan sonra belgenin görünmesine (belge yoksa çıkışa) kadar bekleme (saniye).
@export var collapse_delay: float = 0.5

@export_group("İmzalı Belge (Faz 2 sahnesi)")
## Gözde düştükten sonra yukarıdan süzülerek inen imzalı belge (gizli başlar; başlangıç = editördeki konumu,
## ekranın üstü). Boşsa belge inmeden çıkılır.
@export var document: Node2D
## Belgenin değeceği nokta (Marker2D, masanın üstü). Değdiği an dream_exit başlar.
@export var document_landing: Node2D
## Belgenin inme süresi (saniye).
@export var document_fall_time: float = 2.5
## İnerken sağa sola salınma genişliği (piksel, 0 = düz iner).
@export var document_sway: float = 24.0
## İnme boyunca kaç kez sağa sola salınır.
@export var document_sway_count: float = 2.0
## Belge değdikten sonra çıkışa kadar bekleme (saniye, 0 = tam o an).
@export var document_land_delay: float = 0.0
## Ölünce lose screen'e kadar bekleme (saniye).
@export var lose_delay: float = 1.0
## Bu rüyanın kaybetme ekranı görseli. Boşsa düz karartma.
@export var lose_image: Texture2D
## Gözde bayılınca rüyadan çıkış (beyaz ışık patlaması → final cutscene). Boşsa düz geçiş.
@export var dream_exit: DreamExitTransition

## 1 = mektup fazı, 2 = boss platformer.
var current_phase: int = 1
var _document_start: Vector2 = Vector2.ZERO
var boss_stamina: float = 0.0
var is_over: bool = false
var _is_transitioning: bool = false


func _ready() -> void:
	LevelManager.debug_register_dream(scene_file_path)
	LevelManager.lose_image = lose_image
	boss_stamina = max_boss_stamina
	if document != null:
		_document_start = document.global_position
		document.visible = false
	if fade_overlay != null:
		fade_overlay.modulate.a = 0.0
	if transition_camera != null:
		# Tween'le idle'da hareket ettirilir; interpolasyon kapalı olmazsa kayarak çizilir.
		transition_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		transition_camera.enabled = false
	if phase_one != null:
		_start_phase_one()
	elif phase_two != null:
		start_phase_two()
	else:
		push_error("BossDreamController: phase_one (Faz 1 sahnesi) veya phase_two (Faz 2 sahnesi) bağlı değil.")


# --- UML fonksiyonları ---

## Faz 2 sahnesi açılınca başlar (geçişten sonra veya "Tekrar Dene" ile).
func start_phase_two() -> void:
	current_phase = 2
	boss_stamina = max_boss_stamina
	phase_two.attack_finished.connect(_on_attack_finished)
	phase_two.player_hit.connect(on_player_died)
	phase_two.tiredness = 0.0
	phase_two.update_stamina(boss_stamina, max_boss_stamina)
	phase_two.start()
	boss_stamina_changed.emit(boss_stamina, max_boss_stamina)
	phase_changed.emit(2)
	if OS.is_debug_build():
		print("[Gözde Rüyası] Faz 2 başladı")


## Faz 2: Gözde'nin staminasını düşürür; 0 olunca kazanılır.
func deplete_boss_stamina(amount: float) -> void:
	if is_over or current_phase != 2:
		return
	boss_stamina = maxf(boss_stamina - amount, 0.0)
	phase_two.tiredness = 1.0 - boss_stamina / maxf(max_boss_stamina, 0.01)
	phase_two.update_stamina(boss_stamina, max_boss_stamina)
	boss_stamina_changed.emit(boss_stamina, max_boss_stamina)
	if OS.is_debug_build():
		print("[Gözde Rüyası] Gözde yoruldu → stamina %.0f" % boss_stamina)
	if boss_stamina <= 0.0:
		_win()


## Faz 2'de Dilara ölünce: lose screen → "Tekrar Dene" → Faz 2 sahnesi baştan.
func on_player_died() -> void:
	if is_over:
		return
	is_over = true
	phase_two.stop()
	if phase_two.player != null:
		phase_two.player.die()
	player_died.emit()
	if OS.is_debug_build():
		print("[Gözde Rüyası] Dilara öldü → lose screen, Faz 2'den tekrar")
	# Timer'a bağlanıyor (await değil): sahne bu arada kapanırsa çağrı kendiliğinden düşer.
	get_tree().create_timer(lose_delay, false).timeout.connect(_on_lose_delay_finished)


# --- Faz 1 ---

func _start_phase_one() -> void:
	current_phase = 1
	phase_one.nerve_filled.connect(_on_nerve_filled)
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
	get_tree().create_timer(maxf(head_hit_shake_duration, 0.01), false).timeout.connect(_zoom_to_eye)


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
		# Kendi karartmamız yok: LevelManager kendi süresiyle karartır.
		_go_to_phase_two(-1.0)
		return
	var tween: Tween = create_tween()
	tween.tween_property(fade_overlay, "modulate:a", 1.0, maxf(fade_out_time, 0.01))
	tween.tween_interval(maxf(black_hold_time, 0.0))
	tween.tween_callback(_go_to_phase_two.bind(0.0))


func _go_to_phase_two(level_fade_out: float) -> void:
	if phase_two_scene.is_empty():
		push_error("BossDreamController: phase_two_scene seçilmemiş (Faz 2 sahnesi).")
		return
	LevelManager.change_dream_scene(phase_two_scene, level_fade_out, fade_in_time)


# --- İç akış ---

func _on_attack_finished(_attack: int, stamina_cost: float) -> void:
	deplete_boss_stamina(stamina_cost)


func _win() -> void:
	is_over = true
	phase_two.stop()
	phase_two.play_collapse()
	dream_won.emit()
	if OS.is_debug_build():
		print("[Gözde Rüyası] Gözde bayıldı → kazanıldı")
	# Gözde titreyip ekranın altına düşer (BossPhase.play_collapse) → collapse_delay → dream_exit
	# (beyaz ışık patlaması → final cutscene).
	phase_two.collapse_finished.connect(_on_collapse_fallen, CONNECT_ONE_SHOT)


func _on_collapse_fallen() -> void:
	get_tree().create_timer(maxf(collapse_delay, 0.01), false).timeout.connect(_release_document)


## İmzalı belge yukarıdan salınarak iner; masaya değdiği an rüyadan çıkılır (GDD §4.2).
func _release_document() -> void:
	if document == null or document_landing == null:
		_on_collapse_finished()
		return
	document.global_position = _document_start
	document.reset_physics_interpolation()
	document.visible = true
	document_released.emit()
	var tween: Tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(_set_document_fall, 0.0, 1.0, maxf(document_fall_time, 0.01)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_on_document_landed)


## Düz bir inişin üstüne giderek sönen sağa-sola salınma (kâğıt süzülmesi).
func _set_document_fall(progress: float) -> void:
	var point: Vector2 = _document_start.lerp(document_landing.global_position, progress)
	var sway: float = sin(progress * TAU * document_sway_count) * document_sway * (1.0 - progress)
	document.global_position = point + Vector2(sway, 0.0)
	document.rotation = deg_to_rad(sway * 0.3)


func _on_document_landed() -> void:
	document_landed.emit()
	if document_land_delay > 0.0:
		get_tree().create_timer(document_land_delay, false).timeout.connect(_on_collapse_finished)
	else:
		_on_collapse_finished()


func _on_collapse_finished() -> void:
	DreamExitTransition.finish(dream_exit)


func _on_lose_delay_finished() -> void:
	LevelManager.show_lose_screen()
