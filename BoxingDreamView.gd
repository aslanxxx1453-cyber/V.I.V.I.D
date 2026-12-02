class_name BoxingDreamView
extends Node2D
## Rüya 1 boksunun görüntüsü. BoxingDreamController'ın sinyallerini dinler; oyun kuralı içermez.
## Bütün görseller sahnede (MetroDream.tscn) durur; bu script sadece onları oynatır / tween'ler.
## Düzen (Punch-Out tarzı): Popsie Man önden, ortada; Dilara arkadan, alt ortada, hafif saydam.
##
## Sahne yapısı:
##   View (Node2D, bu script)          ← sarsıntıda bu node titrer
##     ├─ Background                    (metro vagonu; şimdilik ColorRect)
##     ├─ Popsie (Node2D)               ← popsie_root: konum/ölçek/renk tween'leri buna
##     │    ├─ Sprite (AnimatedSprite2D) ← popsie_sprite
##     │    ├─ LeftTelegraph / RightTelegraph (isteğe bağlı; windup'ta sararır)
##     ├─ Dilara (Node2D)               ← dilara_root
##     │    └─ Sprite (AnimatedSprite2D) ← dilara_sprite
##     └─ HUD (CanvasLayer)             ← sarsılmaz
##          ├─ PlayerHpBar, BossHpBar (ProgressBar)
##          ├─ StatusLabel (Label)
##          └─ FlashRect (ColorRect, tam ekran, şeffaf)
##
## Animasyon adları (SpriteFrames'te eksik olan atlanır, hata vermez):
##   Dilara: idle, dodge_left, dodge_right, jab, hurt, stunned, ko
##   Popsie: idle, windup_left, windup_right, windup_straight, punch_left, punch_right, punch_straight,
##           open, hurt, ko

@export var controller: BoxingDreamController

@export_group("Popsie Man")
@export var popsie_root: Node2D
@export var popsie_sprite: AnimatedSprite2D
## Windup'ta sol/sağ kroşenin geldiği tarafı gösteren işaret (placeholder eldiven vb.). İsteğe bağlı.
@export var left_telegraph: CanvasItem
@export var right_telegraph: CanvasItem

@export_group("Dilara")
@export var dilara_root: Node2D
@export var dilara_sprite: AnimatedSprite2D
## Dilara'nın saydamlığı (Popsie'nin görünmesi için).
@export_range(0.0, 1.0) var dilara_alpha: float = 0.85
## Kaçarken yana kayma mesafesi (piksel).
@export var dodge_offset: float = 180.0

@export_group("HUD")
@export var player_hp_bar: Range
@export var boss_hp_bar: Range
@export var status_label: Label
@export var flash_rect: ColorRect

@export_group("Efektler")
@export var hit_shake_strength: float = 18.0
@export var jab_shake_strength: float = 6.0
@export var shake_duration: float = 0.2
## Popsie yumruk atarken ne kadar büyüsün (ekrana doğru gelme hissi).
@export var punch_scale: float = 1.15
## Windup'ta işaretin yukarı çekilme mesafesi (piksel).
@export var telegraph_lift: float = 40.0
@export var windup_color: Color = Color(1.0, 0.85, 0.2)
@export var open_color: Color = Color(0.6, 0.75, 1.0)
@export var hurt_color: Color = Color(1.0, 0.35, 0.35)
@export var stun_color: Color = Color(0.55, 0.55, 0.55)

var _dilara_home: Vector2
var _popsie_home: Vector2
var _telegraph_rest_y: Dictionary = {} # CanvasItem → başlangıç y
var _shake_tween: Tween
var _dilara_tween: Tween
var _popsie_tween: Tween


func _ready() -> void:
	if not _check_references():
		return
	_popsie_home = popsie_root.position
	_dilara_home = dilara_root.position
	dilara_root.modulate.a = dilara_alpha
	for telegraph: CanvasItem in [left_telegraph, right_telegraph]:
		if telegraph != null:
			_telegraph_rest_y[telegraph] = _get_y(telegraph)
	if status_label != null:
		status_label.modulate.a = 0.0
	if flash_rect != null:
		flash_rect.color.a = 0.0
	_connect_signals()
	_play(popsie_sprite, &"idle")
	_play(dilara_sprite, &"idle")


func _check_references() -> bool:
	var missing: Array[String] = []
	if controller == null:
		missing.append("controller")
	if popsie_root == null:
		missing.append("popsie_root")
	if dilara_root == null:
		missing.append("dilara_root")
	if not missing.is_empty():
		push_error("BoxingDreamView: Inspector'da bağlı değil: %s" % ", ".join(missing))
		return false
	return true


func _connect_signals() -> void:
	controller.fight_started.connect(_on_fight_started)
	controller.player_hp_changed.connect(_on_player_hp_changed)
	controller.boss_hp_changed.connect(_on_boss_hp_changed)
	controller.boss_attack_started.connect(_on_boss_attack_started)
	controller.boss_punch_landed.connect(_on_boss_punch_landed)
	controller.boss_opened.connect(_on_boss_opened)
	controller.boss_recovered.connect(_on_boss_recovered)
	controller.player_dodged.connect(_on_player_dodged)
	controller.player_jabbed.connect(_on_player_jabbed)
	controller.player_stunned.connect(_on_player_stunned)
	controller.boss_knocked_out.connect(_on_boss_knocked_out)
	controller.player_defeated.connect(_on_player_defeated)


# --- Sinyal tepkileri ---

func _on_fight_started() -> void:
	_show_status(tr("DÖVÜŞ!"), 0.8)


func _on_player_hp_changed(current_hp: int, max_hp: int) -> void:
	_set_bar(player_hp_bar, current_hp, max_hp)


func _on_boss_hp_changed(current_hp: int, max_hp: int) -> void:
	_set_bar(boss_hp_bar, current_hp, max_hp)


func _on_boss_attack_started(attack: BoxingDreamController.Attack, windup_duration: float) -> void:
	_play(popsie_sprite, _attack_anim(&"windup", attack))
	popsie_root.modulate = Color.WHITE
	for telegraph: CanvasItem in _telegraphs_for(attack):
		telegraph.modulate = windup_color
		var tween: Tween = create_tween()
		tween.tween_property(telegraph, "position:y", _telegraph_rest_y[telegraph] - telegraph_lift, windup_duration * 0.8)


func _on_boss_punch_landed(attack: BoxingDreamController.Attack, was_hit: bool) -> void:
	_play(popsie_sprite, _attack_anim(&"punch", attack))
	_reset_telegraphs()
	# Ekrana doğru gelme hissi.
	_popsie_tween = _restart_tween(_popsie_tween)
	_popsie_tween.tween_property(popsie_root, "scale", Vector2.ONE * punch_scale, 0.06)
	_popsie_tween.tween_property(popsie_root, "scale", Vector2.ONE, 0.15)
	if was_hit:
		_play(dilara_sprite, &"hurt")
		_flash(Color(1.0, 1.0, 1.0, 0.6))
		_shake(hit_shake_strength)
		_tint(dilara_root, hurt_color, 0.3, dilara_alpha)
		_return_dilara_home(0.1)


func _on_boss_opened(_duration: float) -> void:
	_play(popsie_sprite, &"open")
	popsie_root.modulate = open_color
	_show_status("!", 0.5)


func _on_boss_recovered() -> void:
	_play(popsie_sprite, &"idle")
	popsie_root.modulate = Color.WHITE
	_reset_telegraphs()


func _on_player_dodged(direction: BoxingDreamController.DodgeState, duration: float) -> void:
	var side: float = -1.0 if direction == BoxingDreamController.DodgeState.LEFT else 1.0
	_play(dilara_sprite, &"dodge_left" if side < 0.0 else &"dodge_right")
	_dilara_tween = _restart_tween(_dilara_tween)
	_dilara_tween.tween_property(dilara_root, "position:x", _dilara_home.x + side * dodge_offset, duration * 0.3)
	_dilara_tween.tween_interval(duration * 0.4)
	_dilara_tween.tween_property(dilara_root, "position:x", _dilara_home.x, duration * 0.3)
	_dilara_tween.tween_callback(_play.bind(dilara_sprite, &"idle"))


func _on_player_jabbed(was_hit: bool) -> void:
	_play(dilara_sprite, &"jab")
	# Jab: Dilara öne (yukarı) atılır, sonra yerine döner.
	_dilara_tween = _restart_tween(_dilara_tween)
	_dilara_tween.tween_property(dilara_root, "position", _dilara_home + Vector2(0.0, -40.0), 0.05)
	_dilara_tween.tween_property(dilara_root, "position", _dilara_home, 0.1)
	_dilara_tween.tween_callback(_play.bind(dilara_sprite, &"idle"))
	if was_hit:
		_play(popsie_sprite, &"hurt")
		_shake(jab_shake_strength)
		_tint(popsie_root, Color(2.0, 2.0, 2.0), 0.08, 1.0, open_color)
		_popsie_tween = _restart_tween(_popsie_tween)
		_popsie_tween.tween_property(popsie_root, "scale", Vector2.ONE * 0.94, 0.05)
		_popsie_tween.tween_property(popsie_root, "scale", Vector2.ONE, 0.1)
	else:
		_show_status(tr("BLOK"), 0.5)


func _on_player_stunned(duration: float) -> void:
	_play(dilara_sprite, &"stunned")
	_tint(dilara_root, stun_color, duration, dilara_alpha)


func _on_boss_knocked_out() -> void:
	_play(popsie_sprite, &"ko")
	_reset_telegraphs()
	_show_status(tr("NAKAVT!"), 2.0)
	_popsie_tween = _restart_tween(_popsie_tween)
	_popsie_tween.set_parallel(true)
	_popsie_tween.tween_property(popsie_root, "rotation_degrees", 80.0, 0.8)
	_popsie_tween.tween_property(popsie_root, "position:y", _popsie_home.y + 160.0, 0.8)
	_popsie_tween.tween_property(popsie_root, "modulate:a", 0.3, 0.8)


func _on_player_defeated() -> void:
	_play(dilara_sprite, &"ko")
	_dilara_tween = _restart_tween(_dilara_tween)
	_dilara_tween.set_parallel(true)
	_dilara_tween.tween_property(dilara_root, "position:y", _dilara_home.y + 120.0, 0.6)
	_dilara_tween.tween_property(dilara_root, "modulate:a", 0.2, 0.6)


# --- Yardımcılar ---

func _play(sprite: AnimatedSprite2D, animation_name: StringName) -> void:
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(animation_name):
		sprite.play(animation_name)


func _attack_anim(prefix: StringName, attack: BoxingDreamController.Attack) -> StringName:
	match attack:
		BoxingDreamController.Attack.LEFT_HOOK:
			return StringName(prefix + "_left")
		BoxingDreamController.Attack.RIGHT_HOOK:
			return StringName(prefix + "_right")
		_:
			return StringName(prefix + "_straight")


## Sol kroşe → sol işaret, sağ kroşe → sağ işaret, düz → ikisi.
func _telegraphs_for(attack: BoxingDreamController.Attack) -> Array[CanvasItem]:
	var result: Array[CanvasItem] = []
	if attack != BoxingDreamController.Attack.RIGHT_HOOK and left_telegraph != null:
		result.append(left_telegraph)
	if attack != BoxingDreamController.Attack.LEFT_HOOK and right_telegraph != null:
		result.append(right_telegraph)
	return result


func _reset_telegraphs() -> void:
	for telegraph: CanvasItem in _telegraph_rest_y:
		telegraph.modulate = Color.WHITE
		_set_y(telegraph, _telegraph_rest_y[telegraph])


func _get_y(item: CanvasItem) -> float:
	if item is Node2D:
		return (item as Node2D).position.y
	if item is Control:
		return (item as Control).position.y
	return 0.0


func _set_y(item: CanvasItem, y: float) -> void:
	if item is Node2D:
		(item as Node2D).position.y = y
	elif item is Control:
		(item as Control).position.y = y


func _return_dilara_home(duration: float) -> void:
	_dilara_tween = _restart_tween(_dilara_tween)
	_dilara_tween.tween_property(dilara_root, "position", _dilara_home, duration)


## Kısa renk vurgusu, sonra end_color'a döner (varsayılan beyaz). alpha korunur.
func _tint(target: CanvasItem, color: Color, duration: float, alpha: float, end_color: Color = Color.WHITE) -> void:
	color.a = alpha
	end_color.a = alpha
	target.modulate = color
	var tween: Tween = create_tween()
	tween.tween_property(target, "modulate", end_color, duration)


func _flash(color: Color) -> void:
	if flash_rect == null:
		return
	flash_rect.color = color
	var tween: Tween = create_tween()
	tween.tween_property(flash_rect, "color:a", 0.0, 0.25)


## Tüm boks sahnesini sarsar (bu node'un konumu). HUD bir CanvasLayer olduğu için sarsılmaz.
func _shake(strength: float) -> void:
	_shake_tween = _restart_tween(_shake_tween)
	var steps: int = 6
	for i: int in steps:
		var falloff: float = 1.0 - float(i) / float(steps)
		var offset: Vector2 = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength * falloff
		_shake_tween.tween_property(self, "position", offset, shake_duration / steps)
	_shake_tween.tween_property(self, "position", Vector2.ZERO, shake_duration / steps)


func _restart_tween(tween: Tween) -> Tween:
	if tween != null and tween.is_valid():
		tween.kill()
	return create_tween()


func _show_status(text: String, duration: float) -> void:
	if status_label == null:
		return
	status_label.text = text
	status_label.modulate.a = 1.0
	var tween: Tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_property(status_label, "modulate:a", 0.0, 0.2)


func _set_bar(bar: Range, current_hp: int, max_hp: int) -> void:
	if bar == null:
		return
	bar.max_value = max_hp
	var tween: Tween = create_tween()
	tween.tween_property(bar, "value", float(current_hp), 0.2)
