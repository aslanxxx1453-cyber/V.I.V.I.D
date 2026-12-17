class_name InteractableObject
extends Area3D
## Etkileşilebilir nesne. Dilara yaklaşınca vurgulanır (üstünde "E" çıkar), E'ye basınca interact() çalışır.
## Gerekli sahne yapısı:
##   InteractableObject (Area3D, bu script) ← ÖLÇEKSİZ (scale 1,1,1) bir node altında olmalı
##     └─ CollisionShape3D  (Dilara'nın bu alana girince etkileşebileceği bölge)
## Akış: gereken bayrak yoksa locked_message → verilecek bayrak varsa ver + grant_message → yoksa empty_message.
## Mesajlar ekranın altında altyazı olarak çıkar (LevelManager.show_message); "E" yazısı nesnenin üstünde kalır.

signal interacted(object_id: String)

## Nesnenin kimliği (log ve ileride kayıt sistemi için). Örn: "atahan_dolap"
@export var object_id: String = ""
## Etkileşim için gereken bayrak. Boş = şart yok.
@export var required_flag: String = ""
## Etkileşince verilecek bayrak. Boş = bayrak vermez. Bir kez verilir, sonra nesne "boş" olur.
@export var grants_flag: String = ""
## Açıksa bayrak verilirken gereken bayrak harcanır (false olur). Örn. içki müşteriye dökülünce has_drink biter.
@export var consumes_required_flag: bool = false

@export_group("Mesajlar")
## Bayrak verilince gösterilir. Örn: "Bir havlu aldın."
@export var grant_message: String = ""
## Gereken bayrak yoksa gösterilir. Boşsa empty_message kullanılır.
@export var locked_message: String = ""
## Verilecek bir şey kalmadıysa gösterilir.
@export var empty_message: String = "Nothing here"
## Verilen eşya hemen başka bir eşyayla birleşirse grant_message'dan sonra gösterilir.
## Örn. eter + havlu → ıslak havlu: "Eteri havluya döktün. Islak bir bez elde ettin."
## İkinci alınan eşya birleşmeyi tetikler; bu yüzden birleşen eşyaların hepsine aynı metni yaz.
@export_multiline var combined_message: String = ""
## Mesajın ekranda kalma süresi (saniye).
@export var message_duration: float = 2.0

@export_group("Vurgu")
## Yaklaşınca renklenecek sprite'lar (isteğe bağlı).
@export var highlight_sprites: Array[SpriteBase3D] = []
@export var highlight_color: Color = Color(1.0, 0.9, 0.6)
## Vurgu sırasında nesnenin üstünde görünen yazı.
@export var prompt_text: String = "E"
## Yazının bu Area3D'ye göre konumu.
@export var prompt_offset: Vector3 = Vector3(0.0, 2.0, 0.0)

## Bayrağı verdi mi? (Bayrak sonradan tüketilse bile nesne tekrar vermez.)
var is_used: bool = false

var _is_highlighted: bool = false
var _original_modulates: Array[Color] = []
var _prompt_label: Label3D


func _ready() -> void:
	add_to_group(&"interactable")
	for sprite: SpriteBase3D in highlight_sprites:
		_original_modulates.append(sprite.modulate if sprite != null else Color.WHITE)
	_prompt_label = _make_label(prompt_text, 72)


## PlayerInteraction, E'ye basılınca çağırır. TargetNPC bunu override eder.
func interact(_player: PlayerInteraction) -> void:
	if not PlayerInventory.check_requirement(required_flag):
		show_message(locked_message if not locked_message.is_empty() else empty_message)
	elif not grants_flag.is_empty() and not is_used:
		is_used = true
		if consumes_required_flag and not required_flag.is_empty():
			PlayerInventory.set_flag(required_flag, false)
		PlayerInventory.set_flag(grants_flag, true)
		show_message(grant_message)
		# Bayrak verildiği an tekrar false olduysa eşya bir birleşmede tüketildi (ör. ıslak havlu oldu).
		if not combined_message.is_empty() and not PlayerInventory.get_flag(grants_flag):
			show_message(combined_message, true)
	else:
		show_message(empty_message)
	interacted.emit(object_id)


func show_highlight() -> void:
	_is_highlighted = true
	_prompt_label.visible = true
	for sprite: SpriteBase3D in highlight_sprites:
		if sprite != null:
			sprite.modulate = highlight_color


func hide_highlight() -> void:
	_is_highlighted = false
	_prompt_label.visible = false
	for i: int in highlight_sprites.size():
		if highlight_sprites[i] != null:
			highlight_sprites[i].modulate = _original_modulates[i]


## Ekranın altında altyazı olarak mesaj gösterir. queued = true: o anki mesaj bitince gösterilir.
## (Geçici görünüm: UI ekibi SubtitleBox.tscn ile kendi tasarımını yapabilir.)
func show_message(text: String, queued: bool = false) -> void:
	LevelManager.show_message(text, message_duration, queued)


func _make_label(text: String, font_size: int) -> Label3D:
	var label: Label3D = Label3D.new()
	label.text = text
	label.font_size = font_size
	label.outline_size = 12
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true # Duvar/eşya arkasında kalsa da görünsün.
	label.position = prompt_offset
	label.visible = false
	add_child(label)
	return label
