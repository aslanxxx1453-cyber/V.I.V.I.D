class_name FlagSwitch
extends Node
## Bir bayrak true olunca sahnedeki node'ları gizler ve çarpışmalarını kapatır (isteğe bağlı gecikmeyle).
## Örnek (Ep 2): is_guard_distracted → VIP kapısındaki güvenlik kaybolur, yolu kesen duvar ve
## güvenliğin "giremezsin" etkileşimi kapanır.
## Sahne açılırken bayrak zaten true ise (ör. rüyadan dönüş) hemen uygulanır.
##
## Beklenen node yapısı (yeri serbest, örnek):
##   GuardSwitch (Node, bu script)
##   Guard (Node3D)                         ← hide_nodes: güvenliğin sprite'ı
##     ├─ Blocker (StaticBody3D)            (Dilara'nın VIP'ye geçmesini engelleyen duvar)
##     │    └─ CollisionShape3D             ← disable_shapes
##     └─ GuardTalk (InteractableObject)    ("Burası VIP, giremezsin." mesajı)
##          └─ CollisionShape3D             ← disable_shapes

## Bu bayrak true olunca devreye girer. Örn: is_guard_distracted
@export var flag: StringName = &""
## Gizlenecek node'lar.
@export var hide_nodes: Array[Node3D] = []
## Kapatılacak çarpışma şekilleri (duvar, etkileşim alanı vb.).
@export var disable_shapes: Array[CollisionShape3D] = []
## Bayrak değiştikten kaç saniye sonra uygulanır (Dilara oraya varana kadar). 0 = hemen.
@export var delay: float = 0.0

var is_switched: bool = false


func _ready() -> void:
	if flag.is_empty():
		push_error("FlagSwitch (%s): flag boş. Inspector'dan bayrak adını yaz." % name)
		return
	if PlayerInventory.get_flag(flag):
		_apply()
		return
	PlayerInventory.flag_changed.connect(_on_flag_changed)


func _on_flag_changed(flag_name: StringName, value: bool) -> void:
	if flag_name != flag or not value or is_switched:
		return
	if delay <= 0.0:
		_apply()
	else:
		# Timer'a bağlanıyor (await değil): sahne kapanırsa çağrı kendiliğinden düşer.
		get_tree().create_timer(delay).timeout.connect(_apply)


func _apply() -> void:
	if is_switched:
		return
	is_switched = true
	for node: Node3D in hide_nodes:
		if node != null:
			node.visible = false
	for shape: CollisionShape3D in disable_shapes:
		if shape != null:
			shape.set_deferred("disabled", true)
	if OS.is_debug_build():
		print("[FlagSwitch] %s → %s uygulandı" % [flag, name])
