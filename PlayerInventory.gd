extends Node
## Görünmez boolean envanter (UI yok). Autoload adı: "PlayerInventory".
## class_name yok: autoload adı zaten global erişim sağlıyor.
## Diğer sistemler bayraklara set_flag() / get_flag() / check_requirement() ile erişir.

signal flag_changed(flag_name: StringName, value: bool)

const FLAG_NAMES: Array[StringName] = [
	# Hub (her bölüm)
	&"has_vivid_device",
	# Ep 1
	&"has_ether", &"has_towel", &"has_soaked_towel",
	# Ep 2
	&"has_drink", &"is_guard_distracted", &"has_vip_sedative",
	# Ep 3
	&"has_fake_pills", &"are_docs_requested", &"has_meeting_docs", &"are_docs_rejected",
	&"has_table_docs_1", &"has_table_docs_2", &"has_table_docs_3",
	&"are_docs_delivered", &"are_pills_swapped",
]

# --- Hub (her bölüm) ---
## V.I.V.I.D. masadan alındı mı? Almadan odanın kapısından çıkılamaz. Her bölüm başında sıfırlanır.
var has_vivid_device: bool = false

# --- Ep 1 ---
var has_ether: bool = false
var has_towel: bool = false
var has_soaked_towel: bool = false

# --- Ep 2 ---
var has_drink: bool = false
var is_guard_distracted: bool = false
var has_vip_sedative: bool = false

# --- Ep 3 --- (akış: Gözde belgeleri ister → sekreterden belgeler → Gözde reddeder → masalardan belgeler → Gözde'ye teslim →
#               ilaçlar alınıp değiştirilir → oturan Gözde'ye ilaç verilir → rüya)
var has_fake_pills: bool = false # Ep 3 başında reset_episode_flags(3) ile true olur.
## Kapıdaki Gözde ile ilk konuşuldu, toplantı belgelerini istedi (ofisteki diğer etkileşimler bundan sonra açılır).
var are_docs_requested: bool = false
## Sekreterin masasından toplantı belgeleri alındı.
var has_meeting_docs: bool = false
## Gözde belgeleri beğenmedi; masalardaki belgeler toplanabilir.
var are_docs_rejected: bool = false
## Toplantı masalarındaki belgeler (her masa bir bayrak).
var has_table_docs_1: bool = false
var has_table_docs_2: bool = false
var has_table_docs_3: bool = false
## Tüm belgeler Gözde'ye verildi; Gözde ilaçlarını istiyor.
var are_docs_delivered: bool = false
## İlaçlar sekreterden alındı ve etkisiz haplarla değiştirildi; Gözde toplantı masasına oturur.
var are_pills_swapped: bool = false


## Bayrağı değiştirir ve flag_changed sinyalini yayar.
## Eter ve havlu ikisi de alınınca arka planda otomatik olarak ıslak havluya dönüşür.
func set_flag(flag_name: StringName, value: bool) -> void:
	if not _is_valid_flag(flag_name):
		return
	if get(flag_name) == value:
		return
	set(flag_name, value)
	if OS.is_debug_build():
		print("[PlayerInventory] %s = %s" % [flag_name, value])
	flag_changed.emit(flag_name, value)

	if value and (flag_name == &"has_ether" or flag_name == &"has_towel"):
		combine_ep1_items()


func get_flag(flag_name: StringName) -> bool:
	if not _is_valid_flag(flag_name):
		return false
	return get(flag_name)


## InteractableObject.required_flag için. Boş anahtar = şart yok (true).
func check_requirement(req_key: String) -> bool:
	if req_key.is_empty():
		return true
	return get_flag(req_key)


## Ep 1: eter + havlu → ıslak havlu. Eter ve havlu tüketilir.
## Islak havlu elde edildiyse (veya zaten varsa) true döner.
func combine_ep1_items() -> bool:
	if has_soaked_towel:
		return true
	if not (has_ether and has_towel):
		return false
	set_flag(&"has_ether", false)
	set_flag(&"has_towel", false)
	set_flag(&"has_soaked_towel", true)
	return true


## Bölüm başında çağrılır: tüm bayrakları sıfırlar, bölüme özel başlangıç bayraklarını açar.
func reset_episode_flags(episode_id: int = 1) -> void:
	for flag_name: StringName in FLAG_NAMES:
		set(flag_name, false)
	if episode_id == 3:
		has_fake_pills = true # Dilara Ep 3'e etkisiz haplarla gelir (GDD §5.2).


func _is_valid_flag(flag_name: StringName) -> bool:
	if flag_name in FLAG_NAMES:
		return true
	push_error("PlayerInventory: Bilinmeyen bayrak '%s'. Adı CLAUDE.md'deki listeyle karşılaştır." % flag_name)
	return false
