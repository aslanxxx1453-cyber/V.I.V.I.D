class_name LoseScreen
extends CanvasLayer
## Üç rüyanın ortak kaybetme ekranı. LevelManager oyun başında LoseScreen.tscn'den bir kez oluşturur ve yönetir;
## başka sahnelere eklenmez. Açılınca oyun duraklar (LevelManager yapar), ekran kararır, kaybetme sesi çalar.
## Her rüyanın kendi görseli olur: rüya kontrolcüsü Inspector'daki lose_image'i LevelManager'a bildirir,
## ekran açılırken o görsel image_rect'te gösterilir. Görseli olmayan rüyada düz karartma kullanılır.
## Beklenen node yapısı (LoseScreen.tscn):
##   LoseScreen (CanvasLayer, bu script)
##     ├─ AudioStreamPlayer  ← lose_sting (sesi editörde seçilir; boşsa sessiz)
##     └─ TextureRect        ← image_rect (tam ekran; Texture boş bırakılır, koddan gelir)
## "Tekrar Dene" (tık, Enter, Space veya E) → retry_pressed sinyali → LevelManager rüyayı yeniden başlatır.
## TODO (W15): UI ekibinin tasarımıyla değiştirilecek (font, arka plan, buton stili).

signal retry_pressed

## Ekran açılınca çalan kaybetme sesi.
@export var lose_sting: AudioStreamPlayer
## Rüyanın kaybetme görselinin gösterildiği tam ekran TextureRect.
@export var image_rect: TextureRect

## Ekranın kararma süresi (saniye).
@export var fade_duration: float = 0.4
## Açıldıktan sonra butonun basılabilir olması için bekleme (saniye).
## Dövüşte Space'e basarken yanlışlıkla "Tekrar Dene"ye basılmasın diye.
@export var input_delay: float = 0.6
## Görsel yokken arka planın koyuluğu (0-1).
@export_range(0.0, 1.0) var background_alpha: float = 0.85
## Görsel varken üstündeki karartma (0 = görsel olduğu gibi; yazı okunmuyorsa artır).
@export_range(0.0, 1.0) var image_dim_alpha: float = 0.0
## Görsel varken "Rüya dağıldı..." yazısı gösterilsin mi (görselin kendi yazısı varsa kapat).
@export var show_title_with_image: bool = true

var is_open: bool = false

var _root: Control
var _dim: ColorRect
var _title: Label
var _retry_button: Button
var _accepts_input: bool = false


func _ready() -> void:
	layer = 90 # LevelManager'ın siyah geçişinin (100) altında, oyunun üstünde.
	process_mode = Node.PROCESS_MODE_ALWAYS # Oyun duraklatılmışken çalışsın.
	visible = false
	_build_ui()


## image: rüyanın kaybetme görseli (null → düz karartma).
func open(image: Texture2D = null) -> void:
	if is_open:
		return
	is_open = true
	_apply_image(image)
	_accepts_input = false
	_retry_button.disabled = true
	visible = true
	_root.modulate.a = 0.0
	if lose_sting != null and lose_sting.stream != null:
		lose_sting.play()

	var tween: Tween = create_tween()
	tween.tween_property(_root, "modulate:a", 1.0, fade_duration)
	await get_tree().create_timer(input_delay, true).timeout
	if not is_open:
		return
	_accepts_input = true
	_retry_button.disabled = false
	_retry_button.grab_focus()


func close() -> void:
	is_open = false
	_accepts_input = false
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or not _accepts_input:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_on_retry_button_pressed()


func _apply_image(image: Texture2D) -> void:
	var has_image: bool = image != null and image_rect != null
	if image_rect != null:
		image_rect.texture = image
		image_rect.visible = has_image
	_dim.color.a = image_dim_alpha if has_image else background_alpha
	_title.visible = show_title_with_image or not has_image


func _on_retry_button_pressed() -> void:
	if not _accepts_input:
		return
	_accepts_input = false
	retry_pressed.emit()


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP # Arkadaki oyuna tık geçmesin.
	add_child(_root)

	# Editörde eklenen görsel kararma efektine dahil olsun diye _root'un altına (en arkaya) alınır.
	if image_rect != null:
		image_rect.reparent(_root, false)
		# Sadece anchor değil, offset'ler de sıfırlanmalı; yoksa editördeki küçük boyutunda kalır.
		image_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image_rect.visible = false

	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.0, 0.0, background_alpha)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 32)
	center.add_child(box)

	_title = Label.new()
	_title.text = tr("Rüya dağıldı...")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 64)
	box.add_child(_title)

	_retry_button = Button.new()
	_retry_button.text = tr("Tekrar Dene")
	_retry_button.add_theme_font_size_override("font_size", 32)
	_retry_button.custom_minimum_size = Vector2(280.0, 64.0)
	_retry_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_retry_button.pressed.connect(_on_retry_button_pressed)
	box.add_child(_retry_button)
