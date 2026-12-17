class_name InspectObject
extends InteractableObject
## İncelenebilir nesne (örn. hedef panosu). E'ye basınca arka plan kararır ve nesnenin görseli
## ekranın ortasında bir panel gibi büyüyerek açılır; Dilara'nın hareketi kilitlenir.
## Tekrar E veya Esc (ui_cancel) ile panel kapanır. Kamera hareket etmez.
## İstenirse grants_flag ile bayrak da verebilir (ilk incelemede).
## Sahne yapısı InteractableObject ile aynı: Area3D (bu script) + CollisionShape3D.
## Panel arayüzü kodla oluşturulur, sahneye ekstra node gerekmez.
## Bölüme göre farklı görsel (örn. kırmızı X'li pano) gerekirse inspect_texture değiştirilir.

signal inspect_started(object_id: String)
signal inspect_ended(object_id: String)

## Ortada gösterilecek görsel (örn. "Dilara Odası Pano.png").
@export var inspect_texture: Texture2D
## Görselin ekran yüksekliğine oranı (0-1). Genişlik en-boy oranına göre ayarlanır.
@export_range(0.1, 1.0) var screen_height_ratio: float = 0.8
## Açılma / kapanma süresi (saniye).
@export var open_duration: float = 0.25
## Arka planın kararma miktarı (0 = yok, 1 = tamamen siyah).
@export_range(0.0, 1.0) var background_dim: float = 0.6
## Panel açılırken başladığı boyut (1 = tam boy).
@export_range(0.1, 1.0) var open_start_scale: float = 0.7

var is_inspecting: bool = false

var _is_animating: bool = false
var _player_movement: PlayerMovement25D
var _panel_layer: CanvasLayer
var _dim_rect: ColorRect
var _texture_rect: TextureRect


func _ready() -> void:
	super._ready()
	_create_panel()


func interact(player: PlayerInteraction) -> void:
	if _is_animating:
		return
	if is_inspecting:
		end_inspect()
		return
	if not has_requirements():
		play_sound(locked_sound)
		show_message(locked_message if not locked_message.is_empty() else empty_message)
		interacted.emit(object_id)
		return
	play_sound(grant_sound)
	if not grants_flag.is_empty() and not is_used:
		is_used = true
		PlayerInventory.set_flag(grants_flag, true)
	interacted.emit(object_id)
	_player_movement = player.get_parent() as PlayerMovement25D
	start_inspect()


func start_inspect() -> void:
	if inspect_texture == null:
		push_error("InspectObject (%s): inspect_texture atanmamış." % object_id)
		return
	is_inspecting = true
	_is_animating = true
	hide_highlight()
	if _player_movement != null:
		_player_movement.can_move = false
	_texture_rect.texture = inspect_texture
	_layout_panel()
	_panel_layer.visible = true
	inspect_started.emit(object_id)
	await _animate_panel(true)
	_is_animating = false


func end_inspect() -> void:
	if not is_inspecting or _is_animating:
		return
	_is_animating = true
	await _animate_panel(false)
	_panel_layer.visible = false
	if _player_movement != null:
		_player_movement.can_move = true
	_is_animating = false
	is_inspecting = false
	show_highlight() # Dilara hâlâ nesnenin önünde (hareket kilitliydi).
	inspect_ended.emit(object_id)


## İnceleme sırasında "E" yazısı çıkmasın.
func show_highlight() -> void:
	if not is_inspecting:
		super.show_highlight()


func _unhandled_input(event: InputEvent) -> void:
	if is_inspecting and event.is_action_pressed(&"ui_cancel"):
		end_inspect()
		get_viewport().set_input_as_handled()


func _animate_panel(opening: bool) -> void:
	var from_scale: Vector2 = Vector2.ONE * (open_start_scale if opening else 1.0)
	var to_scale: Vector2 = Vector2.ONE * (1.0 if opening else open_start_scale)
	_texture_rect.scale = from_scale
	_texture_rect.modulate.a = 0.0 if opening else 1.0
	_dim_rect.color.a = 0.0 if opening else background_dim

	var tween: Tween = create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_BACK if opening else Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT if opening else Tween.EASE_IN)
	tween.tween_property(_texture_rect, "scale", to_scale, open_duration)
	tween.tween_property(_texture_rect, "modulate:a", 1.0 if opening else 0.0, open_duration)
	tween.tween_property(_dim_rect, "color:a", background_dim if opening else 0.0, open_duration)
	await tween.finished


## Görseli ekranın ortasına, screen_height_ratio yüksekliğinde ve en-boy oranını koruyarak yerleştirir.
func _layout_panel() -> void:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var texture_size: Vector2 = inspect_texture.get_size()
	var height: float = viewport_size.y * screen_height_ratio
	var width: float = height * texture_size.x / texture_size.y
	if width > viewport_size.x * 0.95: # Çok genişse ekrana sığdır.
		width = viewport_size.x * 0.95
		height = width * texture_size.y / texture_size.x
	var panel_size: Vector2 = Vector2(width, height)
	_texture_rect.size = panel_size
	_texture_rect.position = (viewport_size - panel_size) / 2.0
	_texture_rect.pivot_offset = panel_size / 2.0 # Ortadan büyüsün.


## Panel arayüzü kodla oluşturulur (LevelManager'ın siyah geçişinin altında kalır).
func _create_panel() -> void:
	_panel_layer = CanvasLayer.new()
	_panel_layer.layer = 50
	_panel_layer.visible = false
	add_child(_panel_layer)

	_dim_rect = ColorRect.new()
	_dim_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_dim_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_layer.add_child(_dim_rect)

	_texture_rect = TextureRect.new()
	_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_texture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # Pixel art bulanıklaşmasın.
	_texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_layer.add_child(_texture_rect)
