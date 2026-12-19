class_name SubtitleBox
extends CanvasLayer
## Ekranın altında altyazı gibi duran mesaj kutusu (etkileşim mesajları: "Bir havlu aldın." vb.).
## LevelManager oyun başında bir kez oluşturur; diğer sistemler LevelManager.show_message() çağırır.
## res://SubtitleBox.tscn varsa o kullanılır (UI ekibi kendi tasarımını yapabilir); yoksa kod sade bir
## altyazı kurar (kenarlıklı beyaz yazı, ekranın altında ortada).
## Beklenen node yapısı (sahne yapılırsa):
##   SubtitleBox (CanvasLayer, bu script)
##     └─ Control (kök; görünür/gizlenen ve solan kısım)   ← box
##          └─ ... Label                                    ← label (metin buraya yazılır)

## Metnin yazıldığı Label. Boşsa kod kendi altyazısını kurar.
@export var label: Label
## Açılıp solan kök Control. Boşsa label kullanılır.
@export var box: Control
## Açılma / kapanma solma süresi (saniye).
@export var fade_time: float = 0.15

@export_group("Kodla kurulan görünüm")
## Sadece SubtitleBox.tscn yoksa kullanılır.
@export var font_size: int = 26
@export var outline_size: int = 8
## Yazının ekranın altından uzaklığı (piksel).
@export var bottom_margin: float = 40.0

var _queued_texts: PackedStringArray = PackedStringArray()
var _queued_durations: PackedFloat32Array = PackedFloat32Array()
var _timer: Timer
var _tween: Tween
var _is_showing: bool = false


func _ready() -> void:
	if label == null:
		layer = 80 # Oyun UI'ının üstünde, lose screen (90) ve siyah geçişin (100) altında.
		_build_default()
	if box == null:
		box = label
	box.visible = false
	box.modulate.a = 0.0
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)


## Mesajı duration saniye gösterir. queued = false: o anki mesajın yerine geçer.
## queued = true: o an bir mesaj görünüyorsa onun bitmesini bekler (art arda iki mesaj için).
func show_message(text: String, duration: float = 2.0, queued: bool = false) -> void:
	if text.is_empty():
		return
	if queued and _is_showing:
		_queued_texts.append(text)
		_queued_durations.append(duration)
		return
	_queued_texts.clear()
	_queued_durations.clear()
	_display(text, duration)


## Mesajı ve sıradakileri hemen kaldırır (sahne değişince LevelManager çağırır).
func clear() -> void:
	_queued_texts.clear()
	_queued_durations.clear()
	_timer.stop()
	_kill_tween()
	_is_showing = false
	box.modulate.a = 0.0
	box.visible = false


func _display(text: String, duration: float) -> void:
	label.text = tr(text.strip_edges()) # Baş/son boşluk çeviri anahtarını bozmasın.
	_is_showing = true
	box.visible = true
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(box, "modulate:a", 1.0, fade_time)
	_timer.start(maxf(duration, 0.1))


func _on_timer_timeout() -> void:
	if not _queued_texts.is_empty():
		var text: String = _queued_texts[0]
		var duration: float = _queued_durations[0]
		_queued_texts.remove_at(0)
		_queued_durations.remove_at(0)
		_display(text, duration)
		return
	_is_showing = false
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(box, "modulate:a", 0.0, fade_time)
	_tween.finished.connect(_on_fade_out_finished)


func _on_fade_out_finished() -> void:
	if not _is_showing:
		box.visible = false


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _build_default() -> void:
	label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_constant_override(&"outline_size", outline_size)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	# Ekranın alt kısmında, yanlardan %10 boşluklu bir şerit; yazı aşağıdan yukarı büyür.
	label.anchor_left = 0.1
	label.anchor_right = 0.9
	label.anchor_top = 1.0
	label.anchor_bottom = 1.0
	label.offset_top = -bottom_margin
	label.offset_bottom = -bottom_margin
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(label)
