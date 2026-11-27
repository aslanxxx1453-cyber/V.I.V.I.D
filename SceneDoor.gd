class_name SceneDoor
extends InteractableObject
## Başka bir gerçek dünya sahnesine açılan kapı (örn. Dilara'nın odası → Atahan'ın evi).
## required_flag yoksa locked_message gösterilir, varsa LevelManager üzerinden target_scene_path'e geçilir.
## Sahne yapısı InteractableObject ile aynı: Area3D (bu script) + CollisionShape3D.
## Dilara'nın odasında hedef sahneyi HubController bölüme göre ayarlar.

signal door_used(target_scene_path: String)

## Kapıdan geçince yüklenecek sahne.
@export_file("*.tscn") var target_scene_path: String = ""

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
	if not PlayerInventory.check_requirement(required_flag):
		show_message(locked_message if not locked_message.is_empty() else empty_message)
		return
	if target_scene_path.is_empty():
		push_error("SceneDoor (%s): target_scene_path boş. Inspector'dan hedef sahneyi seç." % object_id)
		return
	_is_opening = true
	hide_highlight()
	door_used.emit(target_scene_path)
	LevelManager.change_reality_scene(target_scene_path)


func show_highlight() -> void:
	if not _is_opening:
		super.show_highlight()
