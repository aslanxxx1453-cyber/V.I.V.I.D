class_name DepartmentButton
extends Area2D
## Rüya 3 Faz 1: bir departman makinesini durduran buton. Dilara alanın içindeyken `interact` (E)
## basılı tutulduğu sürece bağlı makine çalışmaz.
## Isınma: buton basılı tutuldukça ısınır; overheat_time dolunca kendiliğinden bırakır ve tamamen
## soğuyana kadar kullanılamaz. Böylece oyuncu erkenden basıp sonsuza kadar tutamaz.
##
## Beklenen node yapısı:
##   IletisimButton (Area2D, bu script)
##     ├─ CollisionShape2D                       (Dilara'nın durması gereken alan)
##     ├─ Sprite (Sprite2D / AnimatedSprite2D)   ← sprite (isteğe bağlı, AnimatedSprite2D ise animasyonlar oynar)
##     ├─ Prompt (Label "E")                      ← prompt (isteğe bağlı): Dilara alandayken görünür
##     └─ HeatBar (ProgressBar / TextureProgressBar) ← heat_bar (isteğe bağlı): ısınma göstergesi
## Input Map: interact.

## Hangi makineyi durduruyor.
@export var machine: DepartmentMachine
@export var prompt: CanvasItem

@export_group("Isınma")
## Kesintisiz basılı tutulabilecek en uzun süre (saniye). 0 = ısınma yok, sınırsız tutulur.
@export var overheat_time: float = 3.0
## Tam ısınmış butonun tamamen soğuma süresi (saniye). Bırakınca ısı bu hızla düşer.
@export var cooldown_time: float = 2.0
@export var heat_bar: Range

@export_group("Animasyonlar")
## sprite AnimatedSprite2D ise oynatılacak animasyon adları. Boş veya bulunamayan ad atlanır.
@export var sprite: CanvasItem
@export var anim_idle: StringName = &"idle"
@export var anim_pressed: StringName = &"pressed"
@export var anim_overheated: StringName = &"overheated"

## Basılı tutma başladı (true) / bitti (false).
signal hold_changed(is_holding: bool)
## Isınıp kendiliğinden bıraktı.
signal overheated
## Soğudu, yeniden kullanılabilir.
signal cooled_down

## false iken (faz bitti) basılamaz.
var enabled: bool = true
var is_holding: bool = false
var is_overheated: bool = false
## 0 = soğuk, 1 = tam ısınmış.
var heat: float = 0.0
var _player_inside: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if machine == null:
		push_error("DepartmentButton (%s): machine bağlı değil." % name)
	_update_visuals()


func _physics_process(delta: float) -> void:
	var wants_hold: bool = enabled and _player_inside and not is_overheated \
			and not LevelManager.is_player_locked() and Input.is_action_pressed(&"interact")
	if wants_hold:
		if overheat_time > 0.0:
			heat = minf(heat + delta / overheat_time, 1.0)
			if heat >= 1.0:
				is_overheated = true
				wants_hold = false
				overheated.emit()
	elif heat > 0.0:
		heat = maxf(heat - delta / cooldown_time, 0.0) if cooldown_time > 0.0 else 0.0
		if is_overheated and heat <= 0.0:
			is_overheated = false
			cooled_down.emit()
	_set_holding(wants_hold)
	_update_visuals()


## Faz bitince MailPhase çağırır: buton bırakılır, makine yeniden serbest kalır.
func disable() -> void:
	enabled = false
	_set_holding(false)
	_update_visuals()


func _set_holding(holding: bool) -> void:
	if holding == is_holding:
		return
	is_holding = holding
	if machine != null:
		machine.set_blocked(holding)
	hold_changed.emit(holding)


func _update_visuals() -> void:
	if prompt != null:
		prompt.visible = enabled and _player_inside and not is_overheated
	if heat_bar != null:
		heat_bar.value = heat * heat_bar.max_value
	if is_overheated:
		_play(anim_overheated)
	elif is_holding:
		_play(anim_pressed)
	else:
		_play(anim_idle)


func _on_body_entered(body: Node2D) -> void:
	if body is DreamPlatformerPlayer:
		_player_inside = true


func _on_body_exited(body: Node2D) -> void:
	if body is DreamPlatformerPlayer:
		_player_inside = false


func _play(animation_name: StringName) -> void:
	var animated: AnimatedSprite2D = sprite as AnimatedSprite2D
	if animation_name.is_empty() or animated == null or animated.sprite_frames == null:
		return
	if animated.animation != animation_name and animated.sprite_frames.has_animation(animation_name):
		animated.play(animation_name)
