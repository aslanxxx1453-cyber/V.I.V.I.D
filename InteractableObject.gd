class_name InteractableObject
extends Area3D
## Etkileşilebilir nesne. Dilara yaklaşınca vurgulanır (üstünde "E" çıkar), E'ye basınca interact() çalışır.
## Gerekli sahne yapısı:
##   InteractableObject (Area3D, bu script) ← ÖLÇEKSİZ (scale 1,1,1) bir node altında olmalı
##     └─ CollisionShape3D  (Dilara'nın bu alana girince etkileşebileceği bölge)
## Akış: gereken bayraklardan biri yoksa locked_message → verilecek bayrak varsa ver + grant_message → yoksa empty_message.
## Mesajlar ekranın altında altyazı olarak çıkar (LevelManager.show_message); "E" yazısı nesnenin üstünde kalır.

signal interacted(object_id: String)

## Nesnenin kimliği (log ve ileride kayıt sistemi için). Örn: "atahan_dolap"
@export var object_id: String = ""
## Etkileşim için gereken bayrak. Boş = şart yok.
@export var required_flag: String = ""
## Ek şartlar: required_flag ile birlikte bunların HEPSİ true olmalı.
## Örn. Gözde'ye belge teslimi: required_flag = has_table_docs_1, required_flags = [has_table_docs_2, has_table_docs_3]
@export var required_flags: Array[String] = []
## Etkileşince verilecek bayrak. Boş = bayrak vermez. Bir kez verilir, sonra nesne "boş" olur.
@export var grants_flag: String = ""
## Açıksa bayrak verilirken gereken bayraklar harcanır (false olur). Örn. içki müşteriye dökülünce has_drink biter.
@export var consumes_required_flag: bool = false
## Bayrak verilince gizlenecek node'lar (ör. masadaki belge, ilaç kutusu). Liste boş değilse nesnenin
## etkileşimi de kapanır: eşya alınınca üstünde "E" çıkmaz, "boş" mesajı da verilmez.
@export var hide_on_grant: Array[Node3D] = []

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
## Mesajın ekranda kalma süresi (saniye). Mesaj ekrandayken aynı nesneye tekrar E basılırsa yok sayılır;
## böylece art arda E'ye basan oyuncu "eşyayı aldın" mesajını görmeden "boş" mesajıyla karşılaşmaz.
@export var message_duration: float = 2.0

@export_group("Sesler")
## E'ye basılınca duruma göre çalan sesler (nesnenin altına eklenen AudioStreamPlayer'lar). Boş olan çalmaz.
## Bayrak verildi / eylem yapıldı (ör. içki dökme, fotokopi, kâğıt hışırtısı).
@export var grant_sound: AudioStreamPlayer
## Şart sağlanmadı (locked_message ile birlikte).
@export var locked_sound: AudioStreamPlayer
## Zaten alınmış / verilecek bir şey yok (empty_message ile birlikte).
@export var empty_sound: AudioStreamPlayer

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
## Bu zamana kadar (ms) aynı nesneye tekrar etkileşim yok sayılır (mesaj ekranda).
var _busy_until_msec: int = 0
var _original_modulates: Array[Color] = []
var _prompt_label: Label3D


func _ready() -> void:
	add_to_group(&"interactable")
	# Inspector'da yanlışlıkla girilen baş/son boşluk bayrak adını bozmasın.
	required_flag = required_flag.strip_edges()
	grants_flag = grants_flag.strip_edges()
	for i: int in required_flags.size():
		required_flags[i] = required_flags[i].strip_edges()
	for sprite: SpriteBase3D in highlight_sprites:
		_original_modulates.append(sprite.modulate if sprite != null else Color.WHITE)
	_prompt_label = _make_label(prompt_text, 72)


## PlayerInteraction, E'ye basılınca çağırır. TargetNPC bunu override eder.
func interact(_player: PlayerInteraction) -> void:
	if Time.get_ticks_msec() < _busy_until_msec:
		return # Önceki mesaj hâlâ ekranda.
	if not has_requirements():
		play_sound(locked_sound)
		show_message(locked_message if not locked_message.is_empty() else empty_message)
	elif not grants_flag.is_empty() and not is_used:
		is_used = true
		if consumes_required_flag:
			_consume_requirements()
		play_sound(grant_sound)
		PlayerInventory.set_flag(grants_flag, true)
		show_message(grant_message)
		_remove_taken_item()
		# Bayrak verildiği an tekrar false olduysa eşya bir birleşmede tüketildi (ör. ıslak havlu oldu).
		if not combined_message.is_empty() and not PlayerInventory.get_flag(grants_flag):
			show_message(combined_message, true) # Sıradaki mesaj bitene kadar da beklenir.
	else:
		play_sound(empty_sound)
		show_message(empty_message)
	interacted.emit(object_id)


## hide_on_grant doluysa: eşyayı gizler, bu nesnenin etkileşim alanını kapatır.
func _remove_taken_item() -> void:
	if hide_on_grant.is_empty():
		return
	for node: Node3D in hide_on_grant:
		if node != null:
			node.visible = false
	hide_highlight()
	for child: Node in get_children():
		var shape: CollisionShape3D = child as CollisionShape3D
		if shape != null:
			shape.set_deferred("disabled", true)


func play_sound(player: AudioStreamPlayer) -> void:
	if player != null and player.stream != null:
		player.play()


## required_flag ve required_flags'in hepsi sağlanıyor mu? (Boş olanlar şart sayılmaz.)
func has_requirements() -> bool:
	if not PlayerInventory.check_requirement(required_flag):
		return false
	for flag_name: String in required_flags:
		if not PlayerInventory.check_requirement(flag_name):
			return false
	return true


func _consume_requirements() -> void:
	if not required_flag.is_empty():
		PlayerInventory.set_flag(required_flag, false)
	for flag_name: String in required_flags:
		if not flag_name.is_empty():
			PlayerInventory.set_flag(flag_name, false)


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
## Mesaj ekrandayken bu nesneye tekrar etkileşim yok sayılır.
## (Geçici görünüm: UI ekibi SubtitleBox.tscn ile kendi tasarımını yapabilir.)
func show_message(text: String, queued: bool = false) -> void:
	if text.is_empty():
		return
	LevelManager.show_message(text, message_duration, queued)
	if not queued:
		_busy_until_msec = 0
	_block_repeat(message_duration)


func _block_repeat(seconds: float) -> void:
	_busy_until_msec = maxi(_busy_until_msec, Time.get_ticks_msec()) + int(seconds * 1000.0)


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
