class_name PlayerInteraction
extends Node3D
## Dilara'nın etkileşim sistemi. interact_area içine giren InteractableObject'lerden
## en yakınını vurgular; "interact" aksiyonuna (E) basılınca onunla etkileşir.
## Gerekli sahne yapısı:
##   CharacterBody3D (PlayerMovement25D)
##     └─ PlayerInteraction (Node3D, bu script)
##          └─ Area3D   ← interact_area
##               └─ CollisionShape3D (Dilara'nın erişim mesafesi, örn. küre r = 1)

signal target_changed(target: InteractableObject)

## Dilara'nın erişim alanı.
@export var interact_area: Area3D
## false iken etkileşim kapalı (cutscene vb.).
@export var can_interact: bool = true

var current_target: InteractableObject

var _candidates: Array[InteractableObject] = []


func _ready() -> void:
	if interact_area == null:
		push_error("PlayerInteraction: interact_area bağlı değil. Inspector'dan Area3D'yi seç.")
		return
	interact_area.area_entered.connect(_on_area_entered)
	interact_area.area_exited.connect(_on_area_exited)


func _physics_process(_delta: float) -> void:
	_update_current_target()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and not event.is_echo():
		try_interact()


func try_interact() -> void:
	if not can_interact or LevelManager.is_player_locked() or current_target == null:
		return
	current_target.interact(self)
	get_viewport().set_input_as_handled()


func _on_area_entered(area: Area3D) -> void:
	var interactable: InteractableObject = area as InteractableObject
	if interactable != null and not _candidates.has(interactable):
		_candidates.append(interactable)


func _on_area_exited(area: Area3D) -> void:
	var interactable: InteractableObject = area as InteractableObject
	if interactable != null:
		_candidates.erase(interactable)


## Alandaki nesnelerden Dilara'ya en yakın olanı hedef yapar ve vurguyu günceller.
func _update_current_target() -> void:
	var nearest: InteractableObject = null
	var nearest_distance: float = INF
	for candidate: InteractableObject in _candidates:
		# Gizli nesne (ör. FlagSwitch'in henüz göstermediği oturan Gözde) aynı yerdeki görünür nesnenin önüne geçmesin.
		if not is_instance_valid(candidate) or not candidate.is_visible_in_tree():
			continue
		var distance: float = global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate

	if nearest == current_target:
		return
	if current_target != null and is_instance_valid(current_target):
		current_target.hide_highlight()
	current_target = nearest
	if current_target != null:
		current_target.show_highlight()
	target_changed.emit(current_target)
