class_name TargetNPC
extends InteractableObject
## Uyutulacak hedef karakter (Atahan, Halil, Gözde).
## Gereken bayrak (örn. has_soaked_towel) yoksa locked_message gösterilir ("(You can't do that.)").
## Bayrak varsa hedef uyutulur ve LevelManager üzerinden rüyaya geçilir.
## Sahne yapısı InteractableObject ile aynı: Area3D (bu script) + CollisionShape3D.

signal target_neutralized(target_name: String)

## Hedefin adı (log ve sinyal için). Örn: "Atahan"
@export var target_name: String = ""
## Rüya sahnesinin yolu. Örn: res://MetroDream.tscn
@export_file("*.tscn") var dream_scene_path: String = ""
## Uyanık mı? Uyutulunca false olur ve tekrar etkileşim olmaz.
@export var is_conscious: bool = true
## Uyuttuktan sonra rüyaya geçmeden önce bekleme süresi (saniye).
@export var transition_delay: float = 0.5
## Rüyaya giriş efekti (DreamEntryTransition, ayarları bölüme göre). Boşsa düz siyah geçiş.
@export var entry_transition: DreamEntryTransition


func _init() -> void:
	# NPC'ler için varsayılan mesaj (Inspector'dan değiştirilebilir).
	locked_message = "(You can't do that.)"


func interact(_player: PlayerInteraction) -> void:
	if not is_conscious:
		return
	if not has_requirements():
		play_sound(locked_sound)
		show_message(locked_message if not locked_message.is_empty() else empty_message)
		interacted.emit(object_id)
		return
	play_sound(grant_sound)
	interacted.emit(object_id)
	neutralize_target()


func neutralize_target() -> void:
	is_conscious = false
	hide_highlight()
	show_message(grant_message)
	if OS.is_debug_build():
		print("[TargetNPC] %s uyutuldu" % target_name)
	target_neutralized.emit(target_name)
	# Timer'a bağlanıyor (await değil): sahne bu arada kapanırsa (Pause → Restart) çağrı kendiliğinden düşer.
	get_tree().create_timer(transition_delay, false).timeout.connect(trigger_dream_transition)


## Uyutulmuş hedefin üstünde tekrar "E" çıkmasın.
func show_highlight() -> void:
	if is_conscious:
		super.show_highlight()


func trigger_dream_transition() -> void:
	if dream_scene_path.is_empty():
		push_error("TargetNPC (%s): dream_scene_path boş. Inspector'dan rüya sahnesini seç." % target_name)
		return
	if entry_transition != null:
		entry_transition.play(dream_scene_path)
	else:
		LevelManager.load_dream_scene(dream_scene_path)
