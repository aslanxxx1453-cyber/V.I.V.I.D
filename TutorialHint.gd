class_name TutorialHint
extends CanvasLayer
## Öğretici kartı: kontrolleri ve hedefi anlatır (ör. her rüyanın başında, odada ilk açılışta).
## İki kullanım:
##   - pause_game açık (varsayılan): oyun durur, kart ekranın ortasında açılır; dismiss tuşlarıyla kapanır.
##   - pause_game kapalı: kart ekranın altında görünür, oyun sürer, auto_hide_time sonra kendiliğinden kaybolur.
## only_once açıksa kart oyuncuya bir kez gösterilir (GameSave'e yazılır; "Restart"ta ve tekrar oynamada çıkmaz).
## show_on_start kapalıysa kart kendiliğinden açılmaz: bir sinyale show_hint() bağla (ör. bir bayrak değişince).
## next_hint: bu kart kapanınca açılacak kart (ör. önce hareket, sonra etkileşim).
## Yazılar çeviri anahtarıdır: Translations.csv'ye satır ekle (Label'lar dil değişince kendileri çevrilir).
## Görünüm sade ve geçicidir; UI ekibi panel alanına kendi tasarımını bağlayabilir.
##
## Beklenen node yapısı (sahnede, yeri serbest):
##   TutorialHint (CanvasLayer, bu script)
##     └─ (isteğe bağlı) Control      ← panel: kendi tasarımın; boşsa script sade bir kart kurar.
##          ├─ Label                  ← title_label
##          ├─ Label                  ← body_label
##          └─ TextureRect            ← image_rect

signal hint_shown
signal hint_closed

## Kayıttaki adı; her kart için farklı olmalı (ör. "dream1_controls"). Boşsa only_once çalışmaz.
@export var tutorial_id: String = ""
@export var title: String = ""
@export_multiline var text: String = ""
## Kartta gösterilecek görsel (ör. tuş resmi). İsteğe bağlı.
@export var image: Texture2D

@export_group("Davranış")
## Sahne açılınca kendiliğinden gösterilsin mi (sahne geçişi bitince + show_delay).
@export var show_on_start: bool = true
## Sahne açıldıktan / geçiş bittikten sonra bekleme (saniye).
@export var show_delay: float = 0.5
## Oyuncuya sadece bir kez gösterilsin.
@export var only_once: bool = true
## Kart açıkken oyun dursun (durmazsa kart ekranın altında görünür, auto_hide_time sonra kaybolur).
@export var pause_game: bool = true
## pause_game kapalıyken kartın ekranda kalma süresi (saniye).
@export var auto_hide_time: float = 5.0
## Kartı kapatan Input Map aksiyonları.
@export var dismiss_actions: Array[StringName] = [&"ui_accept", &"interact", &"jump", &"ui_cancel"]
## Açıldıktan sonra kapatma tuşlarının çalışması için bekleme (saniye; yanlışlıkla geçilmesin).
@export var input_delay: float = 0.6
## Bu kart kapanınca açılacak kart.
@export var next_hint: TutorialHint

@export_group("Görünüm (isteğe bağlı)")
@export var panel: Control
@export var title_label: Label
@export var body_label: Label
@export var image_rect: TextureRect
## Sade kartın alt satırı (kapatma ipucu).
@export var continue_text: String = "Press E / Space to continue"

var is_open: bool = false

var _opened_msec: int = 0
var _hint_label: Label


func _ready() -> void:
	layer = 92 # Oyunun üstünde, pause menüsünün (95) ve siyah geçişin (100) altında.
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	if panel == null:
		_build_default()
	if show_on_start:
		if LevelManager.is_transitioning:
			LevelManager.transition_finished.connect(_schedule_show, CONNECT_ONE_SHOT)
		else:
			_schedule_show()


func _schedule_show() -> void:
	if show_delay > 0.0:
		get_tree().create_timer(show_delay, false).timeout.connect(show_hint)
	else:
		show_hint()


## Kartı açar (sinyale de bağlanabilir). Daha önce görüldüyse (only_once) hiçbir şey yapmaz.
func show_hint() -> void:
	if is_open:
		return
	if only_once and not tutorial_id.is_empty() and GameSave.has_seen_tutorial(tutorial_id):
		_open_next()
		return
	# Lose screen / pause menüsü açıkken (oyun durmuşken) üst üste binmesin: sonra tekrar denenir.
	if get_tree().paused or LevelManager.is_transitioning or LevelManager.is_cutscene_playing:
		get_tree().create_timer(0.5, false).timeout.connect(show_hint)
		return
	is_open = true
	_opened_msec = Time.get_ticks_msec()
	_apply_texts()
	visible = true
	if pause_game:
		get_tree().paused = true
	else:
		get_tree().create_timer(maxf(auto_hide_time, 0.5), false).timeout.connect(close_hint)
	hint_shown.emit()


func close_hint() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	if pause_game:
		get_tree().paused = false
	if only_once and not tutorial_id.is_empty():
		GameSave.mark_tutorial_seen(tutorial_id)
	hint_closed.emit()
	_open_next()


func _open_next() -> void:
	if next_hint != null and next_hint != self:
		next_hint.show_hint()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or not pause_game:
		return
	if Time.get_ticks_msec() - _opened_msec < int(input_delay * 1000.0):
		get_viewport().set_input_as_handled() # Kart açılır açılmaz basılan tuş oyuna da gitmesin.
		return
	var dismiss: bool = false
	for action: StringName in dismiss_actions:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			dismiss = true
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		dismiss = true
	if dismiss:
		get_viewport().set_input_as_handled()
		close_hint()


func _apply_texts() -> void:
	if title_label != null:
		title_label.text = title
		title_label.visible = not title.is_empty()
	if body_label != null:
		body_label.text = text
	if image_rect != null:
		image_rect.texture = image
		image_rect.visible = image != null
	if _hint_label != null:
		_hint_label.visible = pause_game


## Geçici sade kart (UI ekibi panel alanına kendi tasarımını bağlayabilir).
## Yazılar düz anahtar olarak verilir: Label'lar aktif dile göre kendileri çevirir.
func _build_default() -> void:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	panel = root

	if pause_game:
		var dim: ColorRect = ColorRect.new()
		dim.color = Color(0.0, 0.0, 0.0, 0.55)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		root.add_child(dim)

	var container: Container
	if pause_game:
		container = CenterContainer.new()
		container.set_anchors_preset(Control.PRESET_FULL_RECT)
	else:
		container = MarginContainer.new()
		container.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		container.add_theme_constant_override("margin_bottom", 120)
		container.grow_vertical = Control.GROW_DIRECTION_BEGIN
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(container)

	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.08, 0.92)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel", style)
	container.add_child(card)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	card.add_child(box)

	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 40)
	box.add_child(title_label)

	image_rect = TextureRect.new()
	image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image_rect.custom_minimum_size = Vector2(0.0, 180.0)
	box.add_child(image_rect)

	body_label = Label.new()
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_label.custom_minimum_size = Vector2(560.0, 0.0)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.add_theme_font_size_override("font_size", 26)
	box.add_child(body_label)

	_hint_label = Label.new()
	_hint_label.text = continue_text
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 18)
	_hint_label.modulate = Color(1.0, 1.0, 1.0, 0.6)
	box.add_child(_hint_label)
