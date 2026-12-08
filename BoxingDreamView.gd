class_name BoxingDreamView
extends Node2D
## Rüya 1 boksunun görüntüsü. BoxingDreamController'ın sinyallerini dinler; oyun kuralı içermez.
## Bütün görseller sahnede durur; bu script sadece onları oynatır / tween'ler.
## Düzen (Punch-Out tarzı): Popsie Man önden, ortada; Dilara arkadan, alt ortada, hafif saydam.
##
## Beklenen node yapısı:
##   (AnimatedSprite2D)                 ← background: hareketli arka plan (View'ın dışında olursa sarsılmaz)
##   View (Node2D, bu script)          ← sarsıntıda bu node titrer
##     ├─ Popsie (Node2D)               ← popsie_root: konum/ölçek/renk tween'leri buna
##     │    ├─ Sprite (AnimatedSprite2D) ← popsie_sprite (gövde)
##     │    ├─ sol eldiven (Sprite2D / AnimatedSprite2D)  ← left_glove
##     │    └─ sağ eldiven (Sprite2D / AnimatedSprite2D)  ← right_glove
##     │       Eldivenler: windup'ta renklenip yukarı çekilir, yumrukta Dilara'ya doğru fırlar.
##     │       Sol kroşe → sol eldiven, sağ kroşe → sağ, düz yumruk → ikisi.
##     ├─ Dilara (Node2D)               ← dilara_root
##     │    └─ Sprite (AnimatedSprite2D) ← dilara_sprite
##     └─ HUD (CanvasLayer)             ← sarsılmaz
##          ├─ PlayerHpBar, BossHpBar (ProgressBar)
##          ├─ StatusLabel (Label)
##          └─ FlashRect (ColorRect, tam ekran, şeffaf)
##
## Animasyonlar: hangi olayda hangi animasyonun oynayacağı Inspector'daki "Animasyonlar" alanlarına
## SpriteFrames'teki animasyon adı yazılarak seçilir (varsayılanlar aşağıdaki adlar). Boş bırakılan alan veya
## SpriteFrames'te olmayan ad atlanır, hata vermez; eksikler debug build'de Output'a bir kez yazılır.
## Loop: idle, open, stunned → AÇIK. Diğerleri → KAPALI (tek seferlik).
## Tek seferlik bir animasyon bitince karakter o anki temel duruşuna döner:
##   Dilara → idle (nakavtta ko'da kalır). Popsie → idle / open (açıkken) / ko. windup son karesinde bekler.

@export var controller: BoxingDreamController

@export_group("Arka Plan")
## Hareketli arka plan. Sahne açılınca background_animation oynar (Loop açık olmalı).
@export var background: AnimatedSprite2D
@export var background_animation: StringName = &"Background"

@export_group("Popsie Man")
@export var popsie_root: Node2D
@export var popsie_sprite: AnimatedSprite2D
## Popsie'nin ayrı eldivenleri (Popsie node'unun çocukları). İsteğe bağlı.
@export var left_glove: Node2D
@export var right_glove: Node2D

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

@export_group("Animasyonlar: Popsie")
## Bekleme duruşu (loop).
@export var popsie_idle: StringName = &"idle"
## Yumruğa hazırlanma (tek seferlik; son karesinde bekler).
@export var popsie_windup_left: StringName = &"windup_left"
@export var popsie_windup_right: StringName = &"windup_right"
@export var popsie_windup_straight: StringName = &"windup_straight"
## Yumruk (tek seferlik).
@export var popsie_punch_left: StringName = &"punch_left"
@export var popsie_punch_right: StringName = &"punch_right"
@export var popsie_punch_straight: StringName = &"punch_straight"
## Yumruktan sonra açık kaldığı an; jab'a açık (loop).
@export var popsie_open: StringName = &"open"
## Dilara'nın jab'ı isabet etti (tek seferlik).
@export var popsie_hurt: StringName = &"hurt"
## Nakavt (tek seferlik; son karesinde kalır).
@export var popsie_ko: StringName = &"ko"

@export_group("Animasyonlar: Dilara")
@export var dilara_idle: StringName = &"idle"
@export var dilara_dodge_left: StringName = &"dodge_left"
@export var dilara_dodge_right: StringName = &"dodge_right"
@export var dilara_jab: StringName = &"jab"
## Popsie'nin yumruğu isabet etti (tek seferlik).
@export var dilara_hurt: StringName = &"hurt"
## Jab bloklanınca sersemleme (loop; süre dolunca koddan biter).
@export var dilara_stunned: StringName = &"stunned"
@export var dilara_ko: StringName = &"ko"

@export_group("Efektler")
@export var hit_shake_strength: float = 18.0
@export var jab_shake_strength: float = 6.0
@export var shake_duration: float = 0.2
## Popsie yumruk atarken ne kadar büyüsün (ekrana doğru gelme hissi).
@export var punch_scale: float = 1.15
## Windup'ta eldivenin yukarı çekilme mesafesi (piksel).
@export var glove_windup_lift: float = 40.0
## Windup'ta eldivenin rengi (beyaz = renk değişmez).
@export var windup_color: Color = Color(1.0, 0.85, 0.2)
## Yumrukta eldivenin fırladığı yön ve mesafe (piksel; +y = aşağı, Dilara'ya doğru).
@export var glove_punch_offset: Vector2 = Vector2(0.0, 120.0)
## Yumrukta eldivenin büyüme katı (ekrana doğru gelme hissi).
@export var glove_punch_scale: float = 1.4
## Eldivenin fırlama / geri dönme süresi (saniye).
@export var glove_punch_time: float = 0.06
@export var glove_return_time: float = 0.18
@export var open_color: Color = Color(0.6, 0.75, 1.0)
@export var hurt_color: Color = Color(1.0, 0.35, 0.35)
@export var stun_color: Color = Color(0.55, 0.55, 0.55)

@export_group("Popsie Nakavt")
## Nakavtta Popsie'nin varacağı saydamlık (1 = hiç saydamlaşmaz, 0 = tamamen kaybolur).
@export_range(0.0, 1.0) var popsie_ko_alpha: float = 0.3
## Saydamlaşmanın süresi (saniye).
@export var popsie_ko_fade_time: float = 0.8
## Saydamlaşma başlamadan önce bekleme (saniye; ko animasyonu önce görünsün diye).
@export var popsie_ko_fade_delay: float = 0.0

var _dilara_home: Vector2
var _glove_rest_position: Dictionary[Node2D, Vector2] = {}
var _glove_rest_scale: Dictionary[Node2D, Vector2] = {}
var _glove_tweens: Dictionary[Node2D, Tween] = {}
var _shake_tween: Tween
var _dilara_tween: Tween
var _popsie_tween: Tween
## Tek seferlik animasyon bitince dönülecek duruş.
var _popsie_base: StringName
var _dilara_base: StringName


func _ready() -> void:
	if not _check_references():
		return
	_dilara_home = dilara_root.position
	dilara_root.modulate.a = dilara_alpha
	for glove: Node2D in [left_glove, right_glove]:
		if glove != null:
			_glove_rest_position[glove] = glove.position
			_glove_rest_scale[glove] = glove.scale
	if background != null and not background_animation.is_empty():
		_play(background, background_animation)
	if status_label != null:
		status_label.modulate.a = 0.0
	if flash_rect != null:
		flash_rect.color.a = 0.0
	_connect_signals()
	if popsie_sprite != null:
		popsie_sprite.animation_finished.connect(_on_popsie_animation_finished)
	if dilara_sprite != null:
		dilara_sprite.animation_finished.connect(_on_dilara_animation_finished)
	_popsie_base = popsie_idle
	_dilara_base = dilara_idle
	_play(popsie_sprite, popsie_idle)
	_play(dilara_sprite, dilara_idle)
	if OS.is_debug_build():
		_report_missing_animations()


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
	_play(popsie_sprite, _windup_anim(attack))
	popsie_root.modulate = Color.WHITE
	_reset_gloves()
	for glove: Node2D in _gloves_for(attack):
		glove.modulate = windup_color
		var tween: Tween = _restart_glove_tween(glove)
		tween.tween_property(glove, "position:y", _glove_rest_position[glove].y - glove_windup_lift, windup_duration * 0.8)


func _on_boss_punch_landed(attack: BoxingDreamController.Attack, was_hit: bool) -> void:
	_play(popsie_sprite, _punch_anim(attack))
	_reset_gloves()
	for glove: Node2D in _gloves_for(attack):
		_punch_glove(glove)
	# Ekrana doğru gelme hissi.
	_popsie_tween = _restart_tween(_popsie_tween)
	_popsie_tween.tween_property(popsie_root, "scale", Vector2.ONE * punch_scale, 0.06)
	_popsie_tween.tween_property(popsie_root, "scale", Vector2.ONE, 0.15)
	if was_hit:
		_play(dilara_sprite, dilara_hurt)
		_flash(Color(1.0, 1.0, 1.0, 0.6))
		_shake(hit_shake_strength)
		_tint(dilara_root, hurt_color, 0.3, dilara_alpha)
		_return_dilara_home(0.1)


func _on_boss_opened(_duration: float) -> void:
	_set_popsie_base(popsie_open)
	popsie_root.modulate = open_color
	_show_status("!", 0.5)


func _on_boss_recovered() -> void:
	_set_popsie_base(popsie_idle)
	popsie_root.modulate = Color.WHITE
	_reset_gloves()


func _on_player_dodged(direction: BoxingDreamController.DodgeState, duration: float) -> void:
	var side: float = -1.0 if direction == BoxingDreamController.DodgeState.LEFT else 1.0
	_play(dilara_sprite, dilara_dodge_left if side < 0.0 else dilara_dodge_right)
	_dilara_tween = _restart_tween(_dilara_tween)
	_dilara_tween.tween_property(dilara_root, "position:x", _dilara_home.x + side * dodge_offset, duration * 0.3)
	_dilara_tween.tween_interval(duration * 0.4)
	_dilara_tween.tween_property(dilara_root, "position:x", _dilara_home.x, duration * 0.3)
	_dilara_tween.tween_callback(_return_dilara_from_move)


func _on_player_jabbed(was_hit: bool) -> void:
	_play(dilara_sprite, dilara_jab)
	# Jab: Dilara öne (yukarı) atılır, sonra yerine döner.
	_dilara_tween = _restart_tween(_dilara_tween)
	_dilara_tween.tween_property(dilara_root, "position", _dilara_home + Vector2(0.0, -40.0), 0.05)
	_dilara_tween.tween_property(dilara_root, "position", _dilara_home, 0.1)
	_dilara_tween.tween_callback(_return_dilara_from_move)
	if was_hit:
		_play(popsie_sprite, popsie_hurt)
		_shake(jab_shake_strength)
		_tint(popsie_root, Color(2.0, 2.0, 2.0), 0.08, 1.0, open_color)
		_popsie_tween = _restart_tween(_popsie_tween)
		_popsie_tween.tween_property(popsie_root, "scale", Vector2.ONE * 0.94, 0.05)
		_popsie_tween.tween_property(popsie_root, "scale", Vector2.ONE, 0.1)
	else:
		_show_status(tr("BLOK"), 0.5)


func _on_player_stunned(duration: float) -> void:
	_play(dilara_sprite, dilara_stunned)
	_tint(dilara_root, stun_color, duration, dilara_alpha)
	# stunned döngüsel olduğu için kendiliğinden bitmez: süre dolunca duruşa dön.
	var tween: Tween = create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(_return_dilara_to_base)


func _on_boss_knocked_out() -> void:
	_popsie_base = popsie_ko
	_play(popsie_sprite, popsie_ko)
	_reset_gloves()
	_show_status(tr("NAKAVT!"), 2.0)
	# Düşme hareketi yok: nakavtı ko animasyonu gösterir. Sadece saydamlaşma (Inspector'dan).
	_popsie_tween = _restart_tween(_popsie_tween)
	_popsie_tween.tween_interval(popsie_ko_fade_delay)
	_popsie_tween.tween_property(popsie_root, "modulate:a", popsie_ko_alpha, maxf(popsie_ko_fade_time, 0.01))


func _on_player_defeated() -> void:
	_dilara_base = dilara_ko
	_play(dilara_sprite, dilara_ko)
	_dilara_tween = _restart_tween(_dilara_tween)
	_dilara_tween.set_parallel(true)
	_dilara_tween.tween_property(dilara_root, "position:y", _dilara_home.y + 120.0, 0.6)
	_dilara_tween.tween_property(dilara_root, "modulate:a", 0.2, 0.6)


## Popsie'nin duruşunu değiştirir. Yumruk animasyonu oynuyorsa yarıda kesmez; bitince bu duruşa geçer.
## (Controller darbe anında aynı karede boss_punch_landed + boss_opened/recovered yayar.)
func _set_popsie_base(base: StringName) -> void:
	_popsie_base = base
	if popsie_sprite != null and popsie_sprite.is_playing() and _is_punch(popsie_sprite.animation):
		return
	_play(popsie_sprite, base)


func _on_popsie_animation_finished() -> void:
	var current: StringName = popsie_sprite.animation
	if current == _popsie_base or _is_windup(current):
		return
	_play(popsie_sprite, _popsie_base)


func _on_dilara_animation_finished() -> void:
	if dilara_sprite.animation != _dilara_base:
		_play(dilara_sprite, _dilara_base)


## Kaçma/jab hareketi bitti: animasyon hâlâ o hareketinse duruşa dön (hurt/ko gibi araya girenleri ezme).
func _return_dilara_from_move() -> void:
	if dilara_sprite == null:
		return
	var current: StringName = dilara_sprite.animation
	if current == dilara_jab or current == dilara_dodge_left or current == dilara_dodge_right:
		_play(dilara_sprite, _dilara_base)


func _return_dilara_to_base() -> void:
	if dilara_sprite != null and dilara_sprite.animation == dilara_stunned:
		_play(dilara_sprite, _dilara_base)


# --- Yardımcılar ---

func _play(sprite: AnimatedSprite2D, animation_name: StringName) -> void:
	if animation_name.is_empty():
		return
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(animation_name):
		sprite.play(animation_name)


func _windup_anim(attack: BoxingDreamController.Attack) -> StringName:
	match attack:
		BoxingDreamController.Attack.LEFT_HOOK:
			return popsie_windup_left
		BoxingDreamController.Attack.RIGHT_HOOK:
			return popsie_windup_right
		_:
			return popsie_windup_straight


func _punch_anim(attack: BoxingDreamController.Attack) -> StringName:
	match attack:
		BoxingDreamController.Attack.LEFT_HOOK:
			return popsie_punch_left
		BoxingDreamController.Attack.RIGHT_HOOK:
			return popsie_punch_right
		_:
			return popsie_punch_straight


func _is_windup(animation_name: StringName) -> bool:
	return animation_name in [popsie_windup_left, popsie_windup_right, popsie_windup_straight]


func _is_punch(animation_name: StringName) -> bool:
	return animation_name in [popsie_punch_left, popsie_punch_right, popsie_punch_straight]


## Debug: Inspector'da adı yazılı ama SpriteFrames'te olmayan animasyonları Output'a bir kez yazar.
func _report_missing_animations() -> void:
	_report_missing(popsie_sprite, "Popsie", [popsie_idle, popsie_windup_left, popsie_windup_right,
			popsie_windup_straight, popsie_punch_left, popsie_punch_right, popsie_punch_straight,
			popsie_open, popsie_hurt, popsie_ko])
	_report_missing(dilara_sprite, "Dilara", [dilara_idle, dilara_dodge_left, dilara_dodge_right,
			dilara_jab, dilara_hurt, dilara_stunned, dilara_ko])


func _report_missing(sprite: AnimatedSprite2D, label: String, names: Array[StringName]) -> void:
	if sprite == null:
		return
	if sprite.sprite_frames == null:
		print("[BoxingView] %s: Sprite Frames boş, animasyon oynamayacak." % label)
		return
	var missing: PackedStringArray = []
	for animation_name: StringName in names:
		if not animation_name.is_empty() and not sprite.sprite_frames.has_animation(animation_name):
			missing.append(animation_name)
	if not missing.is_empty():
		print("[BoxingView] %s: SpriteFrames'te eksik animasyon: %s" % [label, ", ".join(missing)])


## Sol kroşe → sol eldiven, sağ kroşe → sağ eldiven, düz → ikisi.
func _gloves_for(attack: BoxingDreamController.Attack) -> Array[Node2D]:
	var result: Array[Node2D] = []
	if attack != BoxingDreamController.Attack.RIGHT_HOOK and left_glove != null:
		result.append(left_glove)
	if attack != BoxingDreamController.Attack.LEFT_HOOK and right_glove != null:
		result.append(right_glove)
	return result


## Eldiven Dilara'ya doğru fırlar ve büyür, sonra yerine döner.
func _punch_glove(glove: Node2D) -> void:
	var rest_position: Vector2 = _glove_rest_position[glove]
	var rest_scale: Vector2 = _glove_rest_scale[glove]
	var tween: Tween = _restart_glove_tween(glove)
	tween.set_parallel(true)
	tween.tween_property(glove, "position", rest_position + glove_punch_offset, glove_punch_time)
	tween.tween_property(glove, "scale", rest_scale * glove_punch_scale, glove_punch_time)
	tween.chain().tween_property(glove, "position", rest_position, glove_return_time)
	tween.tween_property(glove, "scale", rest_scale, glove_return_time)


## Eldivenleri hemen başlangıç konumuna/ölçeğine/rengine döndürür.
func _reset_gloves() -> void:
	for glove: Node2D in _glove_rest_position:
		var tween: Tween = _glove_tweens.get(glove)
		if tween != null and tween.is_valid():
			tween.kill()
		glove.modulate = Color.WHITE
		glove.position = _glove_rest_position[glove]
		glove.scale = _glove_rest_scale[glove]


func _restart_glove_tween(glove: Node2D) -> Tween:
	_glove_tweens[glove] = _restart_tween(_glove_tweens.get(glove))
	return _glove_tweens[glove]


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
