class_name SceneDoor
extends InteractableObject
## Başka bir gerçek dünya sahnesine açılan kapı (örn. Dilara'nın odası → Atahan'ın evi).
## required_flag yoksa locked_message gösterilir, varsa LevelManager üzerinden target_scene_path'e geçilir.
## Sahne yapısı InteractableObject ile aynı: Area3D (bu script) + CollisionShape3D.
## Dilara'nın odasında hedef sahneyi HubController bölüme göre ayarlar.

signal door_used(target_scene_path: String)

## Kapıdan geçince yüklenecek sahne.
@export_file("*.tscn") var target_scene_path: String = ""

@export_group("Çıkış (GDD §4.2)")
## Ekranın kararma süresi (saniye; -1 = LevelManager varsayılanı).
@export var departure_fade_time: float = -1.0
## Ekran karardıktan sonra yeni sahne yüklenmeden bekleme (saniye). departure_sounds bu sırada duyulur.
@export var departure_hold: float = 0.0
## Kapıdan çıkarken SIRAYLA çalan sesler (ör. kıyafet hışırtısı → kapı kapanma → araba motoru).
## Her biri bir öncekinin bitince başlar; ilki kararma başlarken çalar. departure_hold hepsine yetecek kadar olmalı.
@export var departure_sounds: Array[AudioStreamPlayer] = []

var _is_opening: bool = false


func _init() -> void:
	# Kapılar için varsayılan değerler (Inspector'dan değiştirilebilir).
	required_flag = "has_vivid_device"
	locked_message = "Bir şey unuttum."
	prompt_text = "E"


func interact(_player: PlayerInteraction) -> void:
	if _is_opening:
		return
	interacted.emit(object_id)
	if not has_requirements():
		play_sound(locked_sound)
		show_message(locked_message if not locked_message.is_empty() else empty_message)
		return
	if target_scene_path.is_empty():
		push_error("SceneDoor (%s): target_scene_path boş. Inspector'dan hedef sahneyi seç." % object_id)
		return
	_is_opening = true
	hide_highlight()
	door_used.emit(target_scene_path)
	_play_departure_sound(0)
	LevelManager.change_reality_scene(target_scene_path, departure_fade_time, departure_hold)


func _play_departure_sound(index: int) -> void:
	while index < departure_sounds.size():
		var player: AudioStreamPlayer = departure_sounds[index]
		if player != null and player.stream != null:
			player.finished.connect(_play_departure_sound.bind(index + 1), CONNECT_ONE_SHOT)
			player.play()
			return
		index += 1


func show_highlight() -> void:
	if not _is_opening:
		super.show_highlight()
