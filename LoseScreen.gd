class_name LoseScreen
extends CanvasLayer
## Üç rüyanın ortak kaybetme ekranı. LevelManager kodla oluşturur ve yönetir; sahneye eklenmez.
## Açılınca oyun duraklar (LevelManager yapar), ekran kararır, "lose sting" çalar.
## "Tekrar Dene" (tık, Enter, Space veya E) → retry_pressed sinyali → LevelManager rüyayı yeniden başlatır.
## TODO (W15): UI ekibinin tasarımıyla değiştirilecek (font, arka plan, buton stili).

signal retry_pressed

## Ortak "lose sting" sesinin yolu. Dosya yoksa ses çalmaz (hata vermez).
const LOSE_STING_PATH: String = "res://Assets/Audio/LoseSting.ogg"

## Ekranın kararma süresi (saniye).
var fade_duration: float = 0.4
## Açıldıktan sonra butonun basılabilir olması için bekleme (saniye).
## Dövüşte Space'e basarken yanlışlıkla "Tekrar Dene"ye basılmasın diye.
var input_delay: float = 0.6
## Arka planın koyuluğu (0-1).
var background_alpha: float = 0.85

var is_open: bool = false

var _root: Control
var _retry_button: Button
var _sting_player: AudioStreamPlayer
var _accepts_input: bool = false


func _ready() -> void:
	layer = 90 # LevelManager'ın siyah geçişinin (100) altında, oyunun üstünde.
	process_mode = Node.PROCESS_MODE_ALWAYS # Oyun duraklatılmışken çalışsın.
	visible = false
	_build_ui()


func open() -> void:
	if is_open:
		return
	is_open = true
	_accepts_input = false
	_retry_button.disabled = true
	visible = true
	_root.modulate.a = 0.0
	if _sting_player.stream != null:
		_sting_player.play()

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

	var background: ColorRect = ColorRect.new()
	background.color = Color(0.0, 0.0, 0.0, background_alpha)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(background)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 32)
	center.add_child(box)

	var title: Label = Label.new()
	title.text = tr("Rüya dağıldı...")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	box.add_child(title)

	_retry_button = Button.new()
	_retry_button.text = tr("Tekrar Dene")
	_retry_button.add_theme_font_size_override("font_size", 32)
	_retry_button.custom_minimum_size = Vector2(280.0, 64.0)
	_retry_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_retry_button.pressed.connect(_on_retry_button_pressed)
	box.add_child(_retry_button)

	_sting_player = AudioStreamPlayer.new()
	if ResourceLoader.exists(LOSE_STING_PATH):
		_sting_player.stream = load(LOSE_STING_PATH)
	add_child(_sting_player)
