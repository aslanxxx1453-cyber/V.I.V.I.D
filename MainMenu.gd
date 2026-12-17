class_name MainMenu
extends Control
## Ana menü: Start/Resume, Chapters, Credits, Settings (ses aç/kapa, dil TR/EN), Help, Exit.
## Sahne editörde kurulur (görünüm UI ekibinin); bu script sadece node'ları @export ile kullanır.
## Projenin ana sahnesi (Project Settings → Application → Run → Main Scene) bu sahne olmalı.
##
## - Start/Resume: kayıt yoksa (veya oyun bittiyse) "Start" → Bölüm 1; varsa "Resume" → kalınan bölümün başı
##   (Dilara'nın odası). Buton yazısı koddan değişir: start_text / resume_text.
## - Chapters: chapter_buttons[0] = Bölüm 1, [1] = Bölüm 2, [2] = Bölüm 3. Açılmamış bölümler kilitli (disabled).
## - Credits: Credits sahnesini açar (LevelManager.CREDITS_SCENE_PATH); yoksa credits_panel'i gösterir.
## - Oyun bittiyse (final + jenerik görüldü) arka plan throne_background olur (GDD §4.2).
##
## Beklenen node yapısı (yeri ve görünümü serbest):
##   MainMenu (Control, bu script, tam ekran)
##     ├─ NormalBackground (TextureRect vb.)   ← normal_background
##     ├─ ThroneBackground (TextureRect vb.)   ← throne_background (taht sahnesi)
##     ├─ Buttons (VBoxContainer)              ← main_panel
##     │    └─ Start, Chapters, Credits, Settings, Help, Exit (Button)
##     ├─ ChaptersPanel (Control, gizli)       ← chapters_panel: Chapter1/2/3 (Button) + Back (Button)
##     ├─ SettingsPanel (Control, gizli)       ← settings_panel: Sound (CheckButton), Türkçe / English (Button) + Back
##     ├─ HelpPanel (Control, gizli)           ← help_panel: kontroller yazısı/görseli + Back
##     ├─ CreditsPanel (Control, gizli)        ← credits_panel (isteğe bağlı; Credits sahnesi yoksa)
##     └─ Music (AudioStreamPlayer, Autoplay)  (isteğe bağlı)
## Panellerdeki "Back" butonlarının hepsi back_buttons listesine eklenir. Esc de paneli kapatır.

@export_group("Arka Plan")
@export var normal_background: CanvasItem
## Oyun bitince gösterilen taht sahnesi.
@export var throne_background: CanvasItem

@export_group("Ana Butonlar")
@export var main_panel: Control
@export var start_button: Button
@export var chapters_button: Button
@export var credits_button: Button
@export var settings_button: Button
@export var help_button: Button
@export var exit_button: Button
## Start butonunun yazısı (kayıt yokken / oyun bittiyse). Çeviri dosyasındaki anahtar.
@export var start_text: String = "Start"
## Start butonunun yazısı (yarım kalmış oyun varken).
@export var resume_text: String = "Resume"

@export_group("Paneller")
@export var chapters_panel: Control
## Sırayla Bölüm 1, 2, 3.
@export var chapter_buttons: Array[Button] = []
@export var settings_panel: Control
@export var sound_toggle: BaseButton
@export var turkish_button: Button
@export var english_button: Button
@export var help_panel: Control
@export var credits_panel: Control
## Panellerdeki geri butonları (hepsi ana menüye döner).
@export var back_buttons: Array[Button] = []

var _panels: Array[Control] = []


func _ready() -> void:
	add_to_group(LevelManager.MENU_SCENE_GROUP)
	LevelManager.enter_main_menu()
	_panels = [chapters_panel, settings_panel, help_panel, credits_panel]
	_connect(start_button, _on_start_pressed)
	_connect(chapters_button, _open_panel.bind(chapters_panel))
	_connect(credits_button, _on_credits_pressed)
	_connect(settings_button, _open_panel.bind(settings_panel))
	_connect(help_button, _open_panel.bind(help_panel))
	_connect(exit_button, _on_exit_pressed)
	_connect(turkish_button, GameSave.set_language.bind("tr"))
	_connect(english_button, GameSave.set_language.bind("en"))
	for i: int in chapter_buttons.size():
		_connect(chapter_buttons[i], _on_chapter_pressed.bind(i + 1))
	for button: Button in back_buttons:
		_connect(button, _close_panels)
	if sound_toggle != null:
		sound_toggle.toggle_mode = true
		sound_toggle.set_pressed_no_signal(GameSave.sound_on)
		sound_toggle.toggled.connect(GameSave.set_sound_on)
	_refresh()
	_close_panels()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and _is_panel_open():
		get_viewport().set_input_as_handled()
		_close_panels()


## Kayda göre buton yazısı, kilitli bölümler ve arka plan.
func _refresh() -> void:
	if start_button != null:
		# Çeviri: Button kendi yazısını aktif dile göre çevirir (auto translate), dil değişince de güncellenir.
		start_button.text = resume_text if _can_resume() else start_text
	var unlocked: int = LevelManager.LAST_EPISODE if GameSave.game_completed else GameSave.unlocked_episode
	for i: int in chapter_buttons.size():
		if chapter_buttons[i] != null:
			chapter_buttons[i].disabled = i + 1 > unlocked
	if normal_background != null:
		normal_background.visible = not GameSave.game_completed
	if throne_background != null:
		throne_background.visible = GameSave.game_completed


func _can_resume() -> bool:
	return GameSave.has_progress and not GameSave.game_completed


func _on_start_pressed() -> void:
	LevelManager.start_game(GameSave.current_episode if _can_resume() else 1)


func _on_chapter_pressed(episode_id: int) -> void:
	LevelManager.start_game(episode_id)


func _on_credits_pressed() -> void:
	if ResourceLoader.exists(LevelManager.CREDITS_SCENE_PATH):
		LevelManager.show_credits()
	else:
		_open_panel(credits_panel)


func _on_exit_pressed() -> void:
	get_tree().quit()


func _open_panel(panel: Control) -> void:
	if panel == null:
		return
	for other: Control in _panels:
		if other != null:
			other.visible = other == panel
	if main_panel != null:
		main_panel.visible = false
	_focus_first_button(panel)


func _close_panels() -> void:
	for panel: Control in _panels:
		if panel != null:
			panel.visible = false
	if main_panel != null:
		main_panel.visible = true
	if start_button != null:
		start_button.grab_focus()


func _is_panel_open() -> bool:
	for panel: Control in _panels:
		if panel != null and panel.visible:
			return true
	return false


func _focus_first_button(panel: Control) -> void:
	for node: Node in panel.find_children("*", "BaseButton", true, false):
		var button: BaseButton = node as BaseButton
		if button.is_visible_in_tree() and not button.disabled:
			button.grab_focus()
			return


func _connect(button: BaseButton, callable: Callable) -> void:
	if button != null:
		button.pressed.connect(callable)
