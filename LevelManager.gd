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

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect


func _ready() -> void:
	_create_fade_overlay()
	PlayerInventory.reset_episode_flags(current_episode)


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
	is_in_dream = true # Yeni sahnenin _ready'si doğru değeri görsün diye geçişten önce.
	await _change_scene_with_fade(scene_path)
	dream_entered.emit(scene_path)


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


## Rüya kontrolcüleri kaybedince çağırır.
## TODO (W11): Ortak lose screen UI + "lose sting" sesi. Şimdilik doğrudan yeniden başlatır.
func show_lose_screen() -> void:
	if not is_in_dream or is_transitioning:
		return
	dream_lost.emit()
	restart_dream()


## Rüya sahnesini baştan yükler.
## Ep 3 Faz 2'den başlatma kararını BossDreamController kendi içinde verir.
func restart_dream() -> void:
	if current_dream_path.is_empty() or is_transitioning:
		return
	await _change_scene_with_fade(current_dream_path)
	dream_restarted.emit()


## Rüya kazanılınca çağrılır: kaydedilen gerçek dünya sahnesine döner.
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
