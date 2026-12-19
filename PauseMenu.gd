class_name PauseMenu
extends CanvasLayer
## Oyun içi duraklatma menüsü: Resume, Restart, Settings (sadece ses), Main Menu.
## LevelManager oyun başında bir kez oluşturur (PauseMenu.tscn varsa ondan, yoksa bu script kendi sade
## görünümünü kurar) ve Esc (ui_cancel) ile açıp kapatır; başka sahnelere eklenmez.
## Ana menüde, jenerikte, geçişlerde, cutscene'de ve lose screen açıkken açılmaz.
##
## UI ekibi kendi tasarımını yapmak isterse (PauseMenu.tscn), beklenen node yapısı:
##   PauseMenu (CanvasLayer, bu script)
##     └─ Control (tam ekran)                ← root
##          ├─ Button'lar                    ← resume_button, restart_button, settings_button, main_menu_button
##          └─ Settings paneli (Control)     ← settings_panel (gizli başlar)
##               ├─ CheckButton              ← sound_toggle
##               └─ Button                   ← settings_back_button
## Alanlar boş bırakılırsa script sade bir görünümü kendisi kurar.

signal resume_pressed
signal restart_pressed
signal main_menu_pressed

@export var root: Control
@export var resume_button: Button
@export var restart_button: Button
@export var settings_button: Button
@export var main_menu_button: Button
@export var settings_panel: Control
@export var sound_toggle: BaseButton
@export var settings_back_button: Button

var is_open: bool = false


func _ready() -> void:
	layer = 95 # Oyunun ve lose screen'in (90) üstünde, siyah geçişin (100) altında.
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	if root == null:
		_build_default()
	resume_button.pressed.connect(resume_pressed.emit)
	restart_button.pressed.connect(restart_pressed.emit)
	main_menu_button.pressed.connect(main_menu_pressed.emit)
	if settings_button != null:
		settings_button.pressed.connect(_show_settings.bind(true))
	if settings_back_button != null:
		settings_back_button.pressed.connect(_show_settings.bind(false))
	if sound_toggle != null:
		sound_toggle.toggle_mode = true
		sound_toggle.toggled.connect(GameSave.set_sound_on)


func open() -> void:
	is_open = true
	visible = true
	_show_settings(false)
	if sound_toggle != null:
		sound_toggle.set_pressed_no_signal(GameSave.sound_on)
	resume_button.grab_focus()


func close() -> void:
	is_open = false
	visible = false


## Settings açıkken Esc önce onu kapatır. true dönerse Esc burada kullanıldı.
func handle_back() -> bool:
	if settings_panel != null and settings_panel.visible:
		_show_settings(false)
		return true
	return false


func _show_settings(is_shown: bool) -> void:
	if settings_panel == null:
		return
	settings_panel.visible = is_shown
	if is_shown and sound_toggle != null:
		sound_toggle.grab_focus()
	elif not is_shown and settings_button != null:
		settings_button.grab_focus()


## Geçici görünüm (UI ekibi PauseMenu.tscn ile değiştirebilir).
## Yazılar tr() ile değil düz anahtar olarak verilir: Control'ler dil değişince kendilerini yeniden çevirir.
func _build_default() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)

	var main_box: VBoxContainer = _add_centered_box()
	_add_label(main_box, "Duraklatıldı", 56)
	resume_button = _add_button(main_box, "Devam Et")
	restart_button = _add_button(main_box, "Yeniden Başlat")
	settings_button = _add_button(main_box, "Ayarlar")
	main_menu_button = _add_button(main_box, "Ana Menü")

	var settings_box: VBoxContainer = _add_centered_box()
	settings_panel = settings_box.get_parent() as Control
	_add_label(settings_box, "Ayarlar", 48)
	var toggle: CheckButton = CheckButton.new()
	toggle.text = "Ses"
	toggle.add_theme_font_size_override("font_size", 32)
	toggle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	settings_box.add_child(toggle)
	sound_toggle = toggle
	settings_back_button = _add_button(settings_box, "Geri")
	settings_panel.visible = false
	# Ayarlar açıkken ana kutu görünmesin.
	settings_panel.visibility_changed.connect(func() -> void:
		main_box.get_parent().visible = not settings_panel.visible)


func _add_centered_box() -> VBoxContainer:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	center.add_child(box)
	return box


func _add_label(box: VBoxContainer, text: String, size: int) -> void:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	box.add_child(label)


func _add_button(box: VBoxContainer, text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 32)
	button.custom_minimum_size = Vector2(320.0, 60.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(button)
	return button
