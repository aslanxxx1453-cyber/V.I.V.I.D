class_name Credits
extends Control
## Jenerik: içerik aşağıdan yukarı kayar; bitince (veya Esc / Enter / tık ile geçilince) ana menüye dönülür.
## Final cutscene'den sonra LevelManager açar (oyun bitti kaydedilir → menü arka planı taht sahnesi);
## ana menüdeki Credits butonu da aynı sahneyi açar.
## Sahne editörde kurulur; yazılar ve görseller content'in içine konur.
##
## Beklenen node yapısı:
##   Credits (Control, bu script, tam ekran)
##     ├─ Background (ColorRect / TextureRect, tam ekran)
##     ├─ Content (VBoxContainer vb.)       ← content: başlangıçta ekranın altında durur, yukarı kayar
##     │    └─ Label'lar / görseller (isimler, görevler)
##     └─ Music (AudioStreamPlayer, Autoplay) (isteğe bağlı)

## Kayan içerik.
@export var content: Control
## Kayma hızı (piksel/saniye).
@export var scroll_speed: float = 60.0
## İçerik ekrandan tamamen çıktıktan sonra bekleme (saniye).
@export var end_delay: float = 1.0
## Geçme tuşları basılabilir olmadan önce bekleme (saniye; cutscene'i geçerken yanlışlıkla jenerik de geçilmesin).
@export var skip_delay: float = 1.0

var _elapsed: float = 0.0
var _finished: bool = false


func _ready() -> void:
	add_to_group(LevelManager.MENU_SCENE_GROUP)
	if content == null:
		push_warning("Credits: content bağlı değil, jenerik hemen bitecek.")
		return
	# İçerik ekranın hemen altından başlar.
	content.position.y = size.y


func _process(delta: float) -> void:
	if _finished:
		return
	_elapsed += delta
	if content == null:
		_finish()
		return
	content.position.y -= scroll_speed * delta
	if content.position.y + content.size.y < 0.0:
		_finished = true
		get_tree().create_timer(maxf(end_delay, 0.01)).timeout.connect(_go_to_main_menu)


func _unhandled_input(event: InputEvent) -> void:
	if _finished or _elapsed < skip_delay:
		return
	var skip: bool = event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_accept")
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		skip = true
	if skip:
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	_finished = true
	_go_to_main_menu()


## Geçiş sürerken (jenerik daha açılıyorken) go_to_main_menu() yok sayılır: geçiş bitince tekrar denenir,
## yoksa jenerikte takılı kalınırdı.
func _go_to_main_menu() -> void:
	if LevelManager.is_transitioning:
		if not LevelManager.transition_finished.is_connected(_go_to_main_menu):
			LevelManager.transition_finished.connect(_go_to_main_menu, CONNECT_ONE_SHOT)
		return
	LevelManager.go_to_main_menu()
