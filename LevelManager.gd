extends Node
## Merkez yönetici. Autoload adı: "LevelManager".
## class_name yok: autoload adı zaten global erişim sağlıyor.
## Rüyaya giriş/çıkış, lose/restart akışı ve bölüm durumu burada tutulur.
## Diğer sistemler birbirini değil, LevelManager'ı çağırır veya sinyallerini dinler.
## NOT: Autoload'ı PlayerInventory'nin ALTINA ekle (önce o yüklenmeli).

signal dream_entered(dream_path: String)
signal dream_lost
signal dream_restarted
signal reality_returned
signal transition_finished
signal episode_completed(episode_id: int)
signal cutscene_finished

## Hub sahnesi (Dilara'nın odası). Bölüm bitince buraya dönülür.
const HUB_SCENE_PATH: String = "res://Dilara_s Room.tscn"
const LAST_EPISODE: int = 3
## preload: autoload, global sınıf listesi güncellenmeden de LoseScreen'i bulabilsin.
const LoseScreenScript = preload("res://LoseScreen.gd")
## Ortak kaybetme ekranı sahnesi (kaybetme sesi bunun içindeki AudioStreamPlayer'da seçilir).
const LOSE_SCREEN_SCENE_PATH: String = "res://LoseScreen.tscn"
const SubtitleBoxScript = preload("res://SubtitleBox.gd")
## Ekranın altındaki mesaj kutusu sahnesi (isteğe bağlı; yoksa kod sade bir altyazı kurar).
const SUBTITLE_SCENE_PATH: String = "res://SubtitleBox.tscn"
## Cutscene videosunu geçme tuşu (Input Map aksiyonu).
const CUTSCENE_SKIP_ACTION: StringName = &"ui_cancel"

## Siyah ekrana kararma / açılma süresi (saniye).
@export var fade_duration: float = 0.6
## Ekran tamamen siyahken bekleme süresi (saniye).
@export var hold_duration: float = 0.3
## FPS tavanı. Oyun açılışta bunu ekranın yenileme hızına tam bölünen en yakın değere çeker
## (240 Hz → 120, 144 Hz → 72, 120 Hz → 120, 60 Hz → 60). 0 = sınırsız.
## Neden: kenarlıksız Fullscreen'de çift ekran kartlı laptoplarda yüksek FPS'te kareler düzensiz gelip
## görüntü titriyor; Exclusive Fullscreen bunu çözüyor ama açılışta donduruyor.
@export var frame_rate_limit: int = 120

var current_episode: int = 1
var is_in_dream: bool = false
var current_dream_path: String = ""
## Rüyadan dönülecek gerçek dünya sahnesi (rüyaya girerken kaydedilir).
var reality_scene_path: String = ""
var is_transitioning: bool = false
## Geçiş efekti (ör. TV'ye zoom) oynarken oyuncu hareket/etkileşim yapamasın. Sahne değişince sıfırlanır.
var is_input_locked: bool = false
var is_cutscene_playing: bool = false
## Şu anki rüyanın kaybetme görseli. Rüya kontrolcüsü _ready'de ayarlar; sahne değişince sıfırlanır.
var lose_image: Texture2D

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _lose_screen: LoseScreenScript
var _subtitles: SubtitleBoxScript
## Yeni sahnenin istediği açılış süresi (SceneIntro ayarlar). -1 = varsayılan fade_duration.
var _next_fade_in: float = -1.0
var _cutscene_layer: CanvasLayer
var _video_player: VideoStreamPlayer


func _ready() -> void:
	# Lose screen açıkken oyun duraklatılır; geçiş efektleri yine de çalışsın.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_frame_rate_limit()
	_create_fade_overlay()
	_create_cutscene_overlay()
	_lose_screen = _create_lose_screen()
	_lose_screen.retry_pressed.connect(_on_lose_screen_retry_pressed)
	add_child(_lose_screen)
	_subtitles = _create_subtitle_box()
	add_child(_subtitles)
	PlayerInventory.reset_episode_flags(current_episode)


## LoseScreen.tscn'den oluşturur. Sahne yoksa/bozuksa sessiz bir yedek ekran kurar (oyun çökmesin).
func _create_lose_screen() -> LoseScreenScript:
	if ResourceLoader.exists(LOSE_SCREEN_SCENE_PATH):
		var scene: PackedScene = load(LOSE_SCREEN_SCENE_PATH) as PackedScene
		if scene != null:
			var node: Node = scene.instantiate()
			if node is LoseScreenScript:
				return node as LoseScreenScript
			node.free()
	push_warning("LevelManager: %s bulunamadı veya kökünde LoseScreen.gd yok; sessiz yedek ekran kullanılıyor." % LOSE_SCREEN_SCENE_PATH)
	return LoseScreenScript.new()


## FPS'i ekranın yenileme hızının tam bölenine sınırlar: her kare ekranda eşit sayıda yenileme kalır.
func _apply_frame_rate_limit() -> void:
	if frame_rate_limit <= 0:
		return
	var refresh: float = DisplayServer.screen_get_refresh_rate()
	if refresh <= 0.0: # Bazı sistemlerde okunamıyor.
		Engine.max_fps = frame_rate_limit
		return
	var divisor: int = maxi(ceili(refresh / float(frame_rate_limit) - 0.01), 1)
	Engine.max_fps = roundi(refresh / float(divisor))
	if OS.is_debug_build():
		print("[LevelManager] Ekran %.0f Hz → FPS tavanı %d" % [refresh, Engine.max_fps])


## SubtitleBox.tscn'den oluşturur; yoksa kodla kurulan sade altyazı.
func _create_subtitle_box() -> SubtitleBoxScript:
	if ResourceLoader.exists(SUBTITLE_SCENE_PATH):
		var scene: PackedScene = load(SUBTITLE_SCENE_PATH) as PackedScene
		if scene != null:
			var node: Node = scene.instantiate()
			if node is SubtitleBoxScript:
				return node as SubtitleBoxScript
			node.free()
		push_warning("LevelManager: %s kökünde SubtitleBox.gd yok; kodla kurulan altyazı kullanılıyor." % SUBTITLE_SCENE_PATH)
	return SubtitleBoxScript.new()


## Ekranın altında altyazı gibi mesaj gösterir (etkileşim mesajları vb.).
## queued = true: o an görünen mesaj bitince gösterilir (art arda iki mesaj için).
func show_message(text: String, duration: float = 2.0, queued: bool = false) -> void:
	_subtitles.show_message(text, duration, queued)


## Sadece debug build: rüyadayken F9 → lose screen (test kısayolu, oyunda yok).
func _unhandled_input(event: InputEvent) -> void:
	if is_cutscene_playing and event.is_action_pressed(CUTSCENE_SKIP_ACTION):
		get_viewport().set_input_as_handled()
		_end_cutscene()
		return
	if not OS.is_debug_build() or not is_in_dream:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event != null and key_event.pressed and not key_event.echo and key_event.keycode == KEY_F9:
		show_lose_screen()


## Yeni bölüme başlarken çağrılır (hub / bölüm seçimi).
func start_episode(episode_id: int) -> void:
	current_episode = episode_id
	is_in_dream = false
	current_dream_path = ""
	reality_scene_path = ""
	PlayerInventory.reset_episode_flags(episode_id)


## Gerçek dünya sahneleri arası geçiş (örn. Dilara'nın odası → Atahan'ın evi). SceneDoor çağırır.
## TODO (W14): Kıyafet hışırtısı, kapı kapanma ve araba motoru sesleri (GDD §4.2).
func change_reality_scene(scene_path: String) -> void:
	if is_transitioning or is_in_dream:
		return
	if not ResourceLoader.exists(scene_path):
		push_error("LevelManager: Sahne bulunamadı: %s" % scene_path)
		return
	await _change_scene_with_fade(scene_path)


## Oyuncu şu an hareket/etkileşim yapamaz mı (geçiş, geçiş efekti veya cutscene).
func is_player_locked() -> bool:
	return is_transitioning or is_input_locked or is_cutscene_playing


## Yeni açılan sahne, siyah ekranın ne kadar sürede açılacağını ister (SceneIntro, kendi _ready'sinde).
## Sadece bir sahne geçişi sürerken geçerlidir.
func request_fade_in(duration: float) -> void:
	if is_transitioning:
		_next_fade_in = duration


## TargetNPC uyutulunca (veya DreamEntryTransition efektinin sonunda) çağırır.
## Gerçek dünya sahnesini kaydeder, rüya sahnesine geçer.
## flash_color: geçiş ekranının rengi (Ep 1: beyaz). fade_out_time / fade_in_time: -1 = fade_duration.
func load_dream_scene(scene_path: String, flash_color: Color = Color.BLACK,
		fade_out_time: float = -1.0, fade_in_time: float = -1.0) -> void:
	if is_transitioning:
		return
	if not ResourceLoader.exists(scene_path):
		push_error("LevelManager: Rüya sahnesi bulunamadı: %s" % scene_path)
		return

	var current_scene: Node = get_tree().current_scene
	if current_scene != null and not is_in_dream:
		reality_scene_path = current_scene.scene_file_path

	current_dream_path = scene_path
	is_in_dream = true # Yeni sahnenin _ready'si doğru değeri görsün diye geçişten önce.
	await _change_scene_with_fade(scene_path, flash_color, fade_out_time, fade_in_time)
	dream_entered.emit(scene_path)


## Rüyanın içinde bir sonraki sahneye geçer (Ep 3: Faz 1 → Faz 2). Rüyada kalınır; current_dream_path
## yeni sahne olur, böylece kaybedince "Tekrar Dene" bu sahneden başlar.
## fade_out_time 0: ekran zaten karartıldıysa (rüyanın kendi geçiş efekti) hemen geçer.
func change_dream_scene(scene_path: String, fade_out_time: float = -1.0, fade_in_time: float = -1.0) -> void:
	if not is_in_dream or is_transitioning:
		return
	if not ResourceLoader.exists(scene_path):
		push_error("LevelManager: Rüya sahnesi bulunamadı: %s" % scene_path)
		return
	current_dream_path = scene_path
	await _change_scene_with_fade(scene_path, Color.BLACK, fade_out_time, fade_in_time)


## Sadece debug build: rüya sahnesi editörden doğrudan (F6) açıldıysa onu rüya olarak kaydeder,
## böylece lose screen / restart / complete_episode test edilebilir. Dream controller'lar _ready'de çağırır.
func debug_register_dream(scene_path: String) -> void:
	if not OS.is_debug_build() or is_in_dream:
		return
	is_in_dream = true
	current_dream_path = scene_path
	print("[LevelManager] DEBUG: Rüya sahnesi doğrudan açıldı, rüya olarak kaydedildi: %s" % scene_path)


## Temel geçiş: siyaha karar, bekle, aç. Sahne değiştirmez.
## TODO (W14): Bölüme özel efektler (zoom, flaş, ses) — GDD §4.2 sırasına göre.
func play_transition() -> void:
	if is_transitioning:
		return
	is_transitioning = true
	await _fade_to(1.0)
	await get_tree().create_timer(hold_duration).timeout
	await _fade_to(0.0)
	is_transitioning = false
	transition_finished.emit()


## Rüya kontrolcüleri kaybedince çağırır: oyunu duraklatır, ortak lose screen'i açar.
## "Tekrar Dene" → restart_dream().
func show_lose_screen() -> void:
	if not is_in_dream or is_transitioning or _lose_screen.is_open:
		return
	get_tree().paused = true
	dream_lost.emit()
	_lose_screen.open(lose_image)


func _on_lose_screen_retry_pressed() -> void:
	_lose_screen.close()
	get_tree().paused = false
	restart_dream()


## Rüya sahnesini (current_dream_path) baştan yükler.
## Ep 3'te Faz 2'ye geçilince current_dream_path Faz 2 sahnesi olur → restart Faz 2'den başlar.
func restart_dream() -> void:
	if current_dream_path.is_empty() or is_transitioning:
		return
	await _change_scene_with_fade(current_dream_path)
	dream_restarted.emit()


## Rüya kazanılınca dream controller çağırır: (cutscene) → sonraki bölüm → Dilara'nın odası.
## cutscene verilirse: ekran anında kararır, video oynar (CUTSCENE_SKIP_ACTION ile geçilir), sonra oda açılır.
## cutscene null ise normal kararma ile odaya geçilir.
## TODO (W15): Ep 3 sonrası jenerik → ana menü.
func complete_episode(cutscene: VideoStream = null) -> void:
	if not is_in_dream or is_transitioning:
		return
	var finished_episode: int = current_episode
	is_in_dream = false
	current_dream_path = ""
	episode_completed.emit(finished_episode)
	if finished_episode >= LAST_EPISODE:
		push_warning("LevelManager: Final cutscene ve ana menü henüz yok, hub'a dönülüyor.")
	else:
		start_episode(finished_episode + 1)
	if cutscene == null:
		await _change_scene_with_fade(HUB_SCENE_PATH)
		return
	# Ani kesme: siyah ekran, rüya sahnesi kapanır, video oynar.
	is_transitioning = true
	_fade_rect.color = Color.BLACK
	var dream_scene: Node = get_tree().current_scene
	if dream_scene != null:
		dream_scene.queue_free()
	await _play_cutscene(cutscene)
	await _change_scene_with_fade(HUB_SCENE_PATH)


## Rüyadan kaydedilen gerçek dünya sahnesine döner (şu an bölüm akışında kullanılmıyor).
func return_to_reality() -> void:
	if not is_in_dream or is_transitioning:
		return
	if reality_scene_path.is_empty():
		push_error("LevelManager: Dönülecek gerçek dünya sahnesi kayıtlı değil.")
		return
	is_in_dream = false
	current_dream_path = ""
	await _change_scene_with_fade(reality_scene_path)
	reality_returned.emit()


# --- İç yardımcılar ---

## Ekranı color'a karartır, sahneyi değiştirir, açar. Süreler -1 ise fade_duration kullanılır.
## Yeni sahne request_fade_in() ile açılış süresini değiştirebilir.
func _change_scene_with_fade(scene_path: String, color: Color = Color.BLACK,
		fade_out_time: float = -1.0, fade_in_time: float = -1.0) -> void:
	is_transitioning = true
	_next_fade_in = -1.0
	if _fade_rect.color.a <= 0.0:
		_fade_rect.color = Color(color, 0.0)
	await _fade_to(1.0, fade_out_time)
	is_input_locked = false
	lose_image = null
	_subtitles.clear()
	var error: Error = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("LevelManager: Sahne yüklenemedi (%s): %s" % [error_string(error), scene_path])
	await get_tree().create_timer(hold_duration).timeout
	var open_time: float = _next_fade_in if _next_fade_in >= 0.0 else fade_in_time
	_next_fade_in = -1.0
	await _fade_to(0.0, open_time)
	is_transitioning = false
	transition_finished.emit()


func _fade_to(target_alpha: float, duration: float = -1.0) -> void:
	var time: float = fade_duration if duration < 0.0 else duration
	if time <= 0.0:
		_fade_rect.color.a = target_alpha
		return
	var tween: Tween = create_tween()
	tween.tween_property(_fade_rect, "color:a", target_alpha, time)
	await tween.finished


## Videoyu tam ekran oynatır; bitince veya geçilince döner.
func _play_cutscene(stream: VideoStream) -> void:
	is_cutscene_playing = true
	_video_player.stream = stream
	_cutscene_layer.visible = true
	_video_player.play()
	if not _video_player.is_playing():
		push_warning("LevelManager: Cutscene videosu oynatılamadı (Godot sadece .ogv oynatır).")
		_end_cutscene()
		return
	await cutscene_finished


func _end_cutscene() -> void:
	if not is_cutscene_playing:
		return
	is_cutscene_playing = false
	_video_player.stop()
	_cutscene_layer.visible = false
	cutscene_finished.emit()


func _on_video_finished() -> void:
	_end_cutscene()


## Cutscene katmanı siyah ekranın üstünde durur: video biterken arkada siyah kalır.
func _create_cutscene_overlay() -> void:
	_cutscene_layer = CanvasLayer.new()
	_cutscene_layer.layer = 101
	_cutscene_layer.visible = false
	add_child(_cutscene_layer)

	_video_player = VideoStreamPlayer.new()
	_video_player.expand = true
	_video_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_video_player.finished.connect(_on_video_finished)
	_cutscene_layer.add_child(_video_player)


## Siyah geçiş katmanı kodla oluşturulur; autoload'ın çocuğu olduğu için sahne değişince kaybolmaz.
func _create_fade_overlay() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)
