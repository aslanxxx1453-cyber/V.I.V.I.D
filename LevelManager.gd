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

## Hub sahnesi (Dilara'nın odası). Bölüm bitince buraya dönülür.
const HUB_SCENE_PATH: String = "res://Dilara_s Room.tscn"
const LAST_EPISODE: int = 3
## preload: autoload, global sınıf listesi güncellenmeden de LoseScreen'i bulabilsin.
const LoseScreenScript = preload("res://LoseScreen.gd")
## Ortak kaybetme ekranı sahnesi (kaybetme sesi bunun içindeki AudioStreamPlayer'da seçilir).
const LOSE_SCREEN_SCENE_PATH: String = "res://LoseScreen.tscn"

## Siyah ekrana kararma / açılma süresi (saniye).
@export var fade_duration: float = 0.6
## Ekran tamamen siyahken bekleme süresi (saniye).
@export var hold_duration: float = 0.3

var current_episode: int = 1
var is_in_dream: bool = false
var current_dream_path: String = ""
## Rüyadan dönülecek gerçek dünya sahnesi (rüyaya girerken kaydedilir).
var reality_scene_path: String = ""
var is_transitioning: bool = false
## Rüya içi kayıt noktası. 0 = baştan. Ep 3'te Faz 2'ye geçince BossDreamController 2 yapar;
## restart_dream() sonrası yeni sahne bunu okuyup Faz 2'den başlar.
var dream_checkpoint: int = 0

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _lose_screen: LoseScreenScript


func _ready() -> void:
	# Lose screen açıkken oyun duraklatılır; geçiş efektleri yine de çalışsın.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_fade_overlay()
	_lose_screen = _create_lose_screen()
	_lose_screen.retry_pressed.connect(_on_lose_screen_retry_pressed)
	add_child(_lose_screen)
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


## Sadece debug build: rüyadayken F9 → lose screen (test kısayolu, oyunda yok).
func _unhandled_input(event: InputEvent) -> void:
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
	dream_checkpoint = 0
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


## TargetNPC uyutulunca çağırır. Gerçek dünya sahnesini kaydeder, rüya sahnesine geçer.
func load_dream_scene(scene_path: String) -> void:
	if is_transitioning:
		return
	if not ResourceLoader.exists(scene_path):
		push_error("LevelManager: Rüya sahnesi bulunamadı: %s" % scene_path)
		return

	var current_scene: Node = get_tree().current_scene
	if current_scene != null and not is_in_dream:
		reality_scene_path = current_scene.scene_file_path

	current_dream_path = scene_path
	dream_checkpoint = 0
	is_in_dream = true # Yeni sahnenin _ready'si doğru değeri görsün diye geçişten önce.
	await _change_scene_with_fade(scene_path)
	dream_entered.emit(scene_path)


## Sadece debug build: rüya sahnesi editörden doğrudan (F6) açıldıysa onu rüya olarak kaydeder,
## böylece lose screen / restart / complete_episode test edilebilir. Dream controller'lar _ready'de çağırır.
func debug_register_dream(scene_path: String) -> void:
	if not OS.is_debug_build() or is_in_dream:
		return
	is_in_dream = true
	current_dream_path = scene_path
	dream_checkpoint = 0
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
	_lose_screen.open()


func _on_lose_screen_retry_pressed() -> void:
	_lose_screen.close()
	get_tree().paused = false
	restart_dream()


## Rüya sahnesini baştan yükler.
## Ep 3 Faz 2'den başlatma kararını BossDreamController kendi içinde verir.
func restart_dream() -> void:
	if current_dream_path.is_empty() or is_transitioning:
		return
	await _change_scene_with_fade(current_dream_path)
	dream_restarted.emit()


## Rüya kazanılınca dream controller çağırır: (cutscene) → sonraki bölüm → Dilara'nın odası.
## TODO (W14): Bölüm sonu cutscene'i (Ep 1/2 taksi, Ep 3 final) burada oynatılacak.
## TODO (W15): Ep 3 sonrası jenerik → ana menü.
func complete_episode() -> void:
	if not is_in_dream or is_transitioning:
		return
	var finished_episode: int = current_episode
	is_in_dream = false
	current_dream_path = ""
	dream_checkpoint = 0
	episode_completed.emit(finished_episode)
	if finished_episode >= LAST_EPISODE:
		push_warning("LevelManager: Final cutscene ve ana menü henüz yok, hub'a dönülüyor.")
	else:
		start_episode(finished_episode + 1)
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

func _change_scene_with_fade(scene_path: String) -> void:
	is_transitioning = true
	await _fade_to(1.0)
	var error: Error = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("LevelManager: Sahne yüklenemedi (%s): %s" % [error_string(error), scene_path])
	await get_tree().create_timer(hold_duration).timeout
	await _fade_to(0.0)
	is_transitioning = false
	transition_finished.emit()


func _fade_to(target_alpha: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_fade_rect, "color:a", target_alpha, fade_duration)
	await tween.finished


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
