class_name HubController
extends Node3D
## Dilara'nın odası (hub). Oda kök node'una bağlanır.
## LevelManager.current_episode'a göre odayı kurar: kapının hedef sahnesi, panodaki kırmızı X'ler,
## çantanın mesajı ve bölüme özel görünen/gizlenen node'lar.
## Akış (her bölüm): V.I.V.I.D. masadan alınır (has_vivid_device) → kapı açılır. Pano ve çanta isteğe bağlı.

## Odanın kapısı.
@export var door: SceneDoor
## Çanta (Ep 2'de kapalı, "Nothing here").
@export var briefcase: InteractableObject

@export_group("Kapının hedef sahneleri")
@export_file("*.tscn") var ep1_target_scene: String = ""
@export_file("*.tscn") var ep2_target_scene: String = ""
@export_file("*.tscn") var ep3_target_scene: String = ""

@export_group("Çanta mesajları")
@export var ep1_briefcase_message: String = "Atahan'ın hisse devir belgeleri. Bu gece imzalanacak."
@export var ep2_briefcase_message: String = "Nothing here"
@export var ep3_briefcase_message: String = "V.I.V.I.D. yan etkiler formu..."
## Çantayla etkileşince çalan ses, bölüme göre (ör. Ep 1 kâğıt hışırtısı, Ep 3 hızlı karıştırma + iç çekme).
## Çantanın empty_sound'u olarak kurulur; boşsa çantanın kendi empty_sound'u kalır.
@export var ep1_briefcase_sound: AudioStreamPlayer
@export var ep2_briefcase_sound: AudioStreamPlayer
@export var ep3_briefcase_sound: AudioStreamPlayer

@export_group("Çanta görünümü")
## Masadaki kapalı çanta: sadece Ep 1'de, ilk etkileşime kadar görünür.
@export var briefcase_closed: Node3D
## Masadaki açık çanta: Ep 1'de ilk etkileşimde açılır, Ep 2-3'te baştan açık durur.
@export var briefcase_open: Node3D
## Çanta açılırken çalan ses (sadece Ep 1'deki ilk açılışta). Belge sesi ayrı: ep1-3_briefcase_sound.
@export var briefcase_open_sound: AudioStreamPlayer
## Çanta InspectObject ise E ile açılan belge görseli, bölüme göre. Boş olan bölümde çantanın kendi inspect_texture'ı kalır.
@export var ep1_briefcase_texture: Texture2D
@export var ep2_briefcase_texture: Texture2D
@export var ep3_briefcase_texture: Texture2D

@export_group("Pano")
## Panonun etkileşimi (InspectObject). E ile açılan görsel bölüme göre değişir.
@export var board: InspectObject
## Duvardaki panonun görseli (Sprite3D, ör. "Pano Ön"). Bölümün pano görseli buna da verilir, duvarda da değişir.
@export var board_sprite: Sprite3D
## E ile açılan pano görseli, bölüme göre. Boş olan bölümde panonun kendi inspect_texture'ı kalır.
@export var ep1_board_texture: Texture2D
@export var ep2_board_texture: Texture2D
@export var ep3_board_texture: Texture2D
## Atahan'ın fotoğrafındaki kırmızı X (Ep 2 ve 3'te görünür).
@export var atahan_red_x: Node3D
## Halil'in fotoğrafındaki kırmızı X (Ep 3'te görünür).
@export var halil_red_x: Node3D

@export_group("Bölüme özel node'lar")
## Sadece o bölümde görünür (örn. Ep 1'de açık çanta, Ep 2'de kapalı çanta, masadaki imzalı belgeler).
@export var ep1_only_nodes: Array[Node3D] = []
@export var ep2_only_nodes: Array[Node3D] = []
@export var ep3_only_nodes: Array[Node3D] = []


func _ready() -> void:
	setup_room(LevelManager.current_episode)


func setup_room(episode_id: int) -> void:
	if door != null:
		door.target_scene_path = _pick(episode_id, ep1_target_scene, ep2_target_scene, ep3_target_scene)
	else:
		push_error("HubController: door bağlı değil.")

	if briefcase != null:
		briefcase.empty_message = _pick(episode_id, ep1_briefcase_message, ep2_briefcase_message, ep3_briefcase_message)
		var sounds: Array[AudioStreamPlayer] = [ep1_briefcase_sound, ep2_briefcase_sound, ep3_briefcase_sound]
		var sound: AudioStreamPlayer = sounds[clampi(episode_id, 1, 3) - 1]
		if sound != null:
			# Çanta düz InteractableObject ise empty_sound, InspectObject ise (belge paneli) grant_sound çalar.
			briefcase.empty_sound = sound
			briefcase.grant_sound = sound

	_setup_briefcase_look(episode_id)
	if briefcase is InspectObject:
		var docs: Array[Texture2D] = [ep1_briefcase_texture, ep2_briefcase_texture, ep3_briefcase_texture]
		var doc: Texture2D = docs[clampi(episode_id, 1, 3) - 1]
		if doc != null:
			(briefcase as InspectObject).inspect_texture = doc

	if board != null:
		var textures: Array[Texture2D] = [ep1_board_texture, ep2_board_texture, ep3_board_texture]
		var texture: Texture2D = textures[clampi(episode_id, 1, 3) - 1]
		if texture != null:
			board.inspect_texture = texture
			if board_sprite != null:
				board_sprite.texture = texture

	_set_visible(atahan_red_x, episode_id >= 2)
	_set_visible(halil_red_x, episode_id >= 3)
	# Bir node birden fazla bölüm listesinde olabilir (ör. açık çanta Ep 2 ve Ep 3'te): o bölümün listesindeyse görünür.
	var lists: Array[Array] = [ep1_only_nodes, ep2_only_nodes, ep3_only_nodes]
	var current: Array = lists[clampi(episode_id, 1, 3) - 1]
	for list: Array in lists:
		for node: Node3D in list:
			_set_visible(node, current.has(node))

	if OS.is_debug_build():
		print("[HubController] Oda Ep %d için kuruldu" % episode_id)


func _pick(episode_id: int, ep1_value: String, ep2_value: String, ep3_value: String) -> String:
	match episode_id:
		2:
			return ep2_value
		3:
			return ep3_value
		_:
			return ep1_value


func _set_visible(node: Node3D, value: bool) -> void:
	if node != null:
		node.visible = value


## Ep 1: çanta kapalı başlar, ilk etkileşimde açılır (açılma sesi + belge paneli). Ep 2-3: baştan açık.
func _setup_briefcase_look(episode_id: int) -> void:
	var starts_closed: bool = episode_id == 1 and briefcase_closed != null
	_set_visible(briefcase_closed, starts_closed)
	_set_visible(briefcase_open, not starts_closed)
	if starts_closed and briefcase != null:
		briefcase.interacted.connect(_open_briefcase.unbind(1), CONNECT_ONE_SHOT)


func _open_briefcase() -> void:
	_set_visible(briefcase_closed, false)
	_set_visible(briefcase_open, true)
	if briefcase_open_sound != null and briefcase_open_sound.stream != null:
		briefcase_open_sound.play()
