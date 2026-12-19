class_name BoxingDreamController
extends Node2D
## Rüya 1 (Atahan): Zenta Woman (Dilara) vs. Popsie Man — kaç ve karşı vur boksu.
## Sadece kurallar ve zamanlama burada; görüntü BoxingDreamView'da (bu script'in sinyallerini dinler).
##
## Akış:
##   Popsie bekler (rastgele süre) → rastgele saldırı seçer → windup (oyuncu yönü okur) → darbe anı.
##   Darbe anında Dilara doğru yöne kaçmışsa ıska → Popsie counter_window süresince AÇIK kalır.
##   Açıkken counter_punch → hasar (en fazla max_jabs_per_window). Açık değilken jab → blok + Dilara sersemler.
##   Kaçmadıysa / yanlış yöne kaçtıysa → Dilara hasar alır.
##   Dilara HP 0 → LevelManager.show_lose_screen(). Popsie HP 0 → dream_exit (DreamExitTransition: siyah ekran + sesler + taksi videosu).
##
## Saldırı yönü, saldırının geldiği taraftır: sol kroşe soldan gelir → SAĞA kaç. Düz yumruk → iki yön de olur.
## Gerekli Input Map aksiyonları: dodge_left, dodge_right, counter_punch.

signal fight_started
signal player_hp_changed(current_hp: int, max_hp: int)
signal boss_hp_changed(current_hp: int, max_hp: int)
## Popsie saldırıya hazırlanıyor. windup_duration: darbeye kalan süre.
signal boss_attack_started(attack: Attack, windup_duration: float)
## Darbe anı. was_hit: Dilara vuruldu mu.
signal boss_punch_landed(attack: Attack, was_hit: bool)
signal boss_opened(duration: float)
signal boss_recovered
signal player_dodged(direction: DodgeState, duration: float)
## was_hit: jab Popsie'ye isabet etti mi (false = bloklandı).
signal player_jabbed(was_hit: bool)
signal player_stunned(duration: float)
signal boss_knocked_out
signal player_defeated

enum Attack { LEFT_HOOK, RIGHT_HOOK, STRAIGHT }
enum DodgeState { NONE, LEFT, RIGHT }
enum BossState { WAITING, IDLE, WINDUP, OPEN, RECOVER, KO }

@export_group("Can")
@export var player_max_hp: int = 100
@export var boss_max_hp: int = 100
## Popsie'nin her isabetli yumruğu.
@export var boss_punch_damage: int = 20
## Dilara'nın her isabetli jab'ı.
@export var jab_damage: int = 10

@export_group("Popsie zamanlaması (saniye)")
## Dövüş başlamadan önceki bekleme.
@export var start_delay: float = 1.5
## Saldırılar arası rastgele bekleme aralığı.
@export var idle_time_min: float = 0.8
@export var idle_time_max: float = 1.8
## Windup süreleri: Popsie HP'si yüksekken / %66 altında / %33 altında.
@export var windup_time: float = 0.9
@export var windup_time_phase2: float = 0.7
@export var windup_time_phase3: float = 0.5
@export_range(0.0, 1.0) var phase2_hp_ratio: float = 0.66
@export_range(0.0, 1.0) var phase3_hp_ratio: float = 0.33
## Başarılı kaçıştan sonra Popsie'nin açık kaldığı süre.
@export var counter_window: float = 1.2
## Açıklık bittikten / darbe sonrası toparlanma süresi.
@export var recover_time: float = 0.4
## Rastgele saldırı ağırlıkları (sol kroşe, sağ kroşe, düz).
@export var attack_weights: Vector3 = Vector3(1.0, 1.0, 1.0)

@export_group("Dilara zamanlaması (saniye)")
## Kaçışın sürdüğü süre (darbe anı bu süre içindeyse kaçış sayılır).
@export var dodge_duration: float = 0.4
## Kaçış bittikten sonra yeniden kaçabilmek için bekleme.
@export var dodge_cooldown: float = 0.25
## Bir açıklıkta en fazla atılabilecek jab.
@export var max_jabs_per_window: int = 3
## İki jab arası en kısa süre.
@export var jab_cooldown: float = 0.2
## Açık değilken atılan jab'dan sonra sersemleme (kaçamaz, vuramaz).
@export var whiff_stun_time: float = 0.6
## Vurulduktan sonra Dilara'nın hareket edemediği süre.
@export var player_hurt_time: float = 0.4

@export_group("Bitiş (saniye)")
## Dilara yenilince lose screen'e kadar bekleme.
@export var lose_delay: float = 1.2
## Popsie nakavt olunca bölüm bitişine kadar bekleme.
@export var win_delay: float = 2.0
## Bu rüyanın kaybetme ekranı görseli. Boşsa düz karartma.
@export var lose_image: Texture2D
## Kazanınca oynayan bölüm sonu videosu (taksi; .ogv). Boşsa normal kararmayla odaya dönülür.
@export var dream_exit: DreamExitTransition

var player_hp: int
var boss_hp: int
var dodge_state: DodgeState = DodgeState.NONE
var boss_state: BossState = BossState.WAITING
var current_attack: Attack = Attack.STRAIGHT
var is_fight_over: bool = false

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _boss_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _jab_cooldown_timer: float = 0.0
var _player_lock_timer: float = 0.0 # Sersemleme / vurulma sırasında girdi kilidi.
var _jabs_this_window: int = 0


func _ready() -> void:
	# Bu script rüya sahnesinin kök node'unda olmalı (scene_file_path = rüya sahnesi).
	LevelManager.debug_register_dream(scene_file_path)
	LevelManager.lose_image = lose_image
	_rng.randomize()
	player_hp = player_max_hp
	boss_hp = boss_max_hp
	boss_state = BossState.WAITING
	_boss_timer = start_delay
	# View'ın sinyallere bağlanması için bir kare bekle, sonra başlangıç değerlerini yay.
	await get_tree().process_frame
	player_hp_changed.emit(player_hp, player_max_hp)
	boss_hp_changed.emit(boss_hp, boss_max_hp)


func _physics_process(delta: float) -> void:
	if is_fight_over:
		return
	_update_player_timers(delta)
	_update_boss(delta)


func _unhandled_input(event: InputEvent) -> void:
	if is_fight_over or LevelManager.is_transitioning:
		return
	if event.is_action_pressed(&"dodge_left") and not event.is_echo():
		dodge_left()
	elif event.is_action_pressed(&"dodge_right") and not event.is_echo():
		dodge_right()
	elif event.is_action_pressed(&"counter_punch") and not event.is_echo():
		counter_punch()


# --- Dilara ---

func dodge_left() -> void:
	_try_dodge(DodgeState.LEFT)


func dodge_right() -> void:
	_try_dodge(DodgeState.RIGHT)


func counter_punch() -> void:
	if not _can_player_act() or _jab_cooldown_timer > 0.0:
		return
	if boss_state == BossState.WAITING:
		return
	if dodge_state != DodgeState.NONE:
		if boss_state != BossState.OPEN:
			return # Kaçarken (açıklık yokken) vuramaz.
		dodge_state = DodgeState.NONE # Başarılı kaçıştan hemen sonra jab kaçışı keser.
		_dodge_cooldown_timer = dodge_cooldown
	_jab_cooldown_timer = jab_cooldown

	if boss_state != BossState.OPEN:
		# Açık değilken vurmak cezalandırılır.
		player_jabbed.emit(false)
		_player_lock_timer = whiff_stun_time
		player_stunned.emit(whiff_stun_time)
		return

	_jabs_this_window += 1
	boss_hp = maxi(boss_hp - jab_damage, 0)
	player_jabbed.emit(true)
	boss_hp_changed.emit(boss_hp, boss_max_hp)
	if boss_hp <= 0:
		_on_boss_defeated()
	elif _jabs_this_window >= max_jabs_per_window:
		_enter_recover()


func on_player_defeated() -> void:
	if is_fight_over:
		return
	is_fight_over = true
	dodge_state = DodgeState.NONE
	player_defeated.emit()
	if OS.is_debug_build():
		print("[Boxing] Dilara yenildi")
	# Timer'a bağlanıyor (await değil): sahne bu arada kapanırsa (Pause → Restart) çağrı kendiliğinden düşer.
	get_tree().create_timer(lose_delay, false).timeout.connect(_on_lose_delay_finished)


func _on_lose_delay_finished() -> void:
	LevelManager.show_lose_screen()


func _try_dodge(direction: DodgeState) -> void:
	if not _can_player_act() or dodge_state != DodgeState.NONE or _dodge_cooldown_timer > 0.0:
		return
	if boss_state == BossState.WAITING:
		return
	dodge_state = direction
	_dodge_timer = dodge_duration
	player_dodged.emit(direction, dodge_duration)


func _can_player_act() -> bool:
	return not is_fight_over and _player_lock_timer <= 0.0


func _update_player_timers(delta: float) -> void:
	_player_lock_timer = maxf(_player_lock_timer - delta, 0.0)
	_jab_cooldown_timer = maxf(_jab_cooldown_timer - delta, 0.0)
	_dodge_cooldown_timer = maxf(_dodge_cooldown_timer - delta, 0.0)
	if dodge_state != DodgeState.NONE:
		_dodge_timer -= delta
		if _dodge_timer <= 0.0:
			dodge_state = DodgeState.NONE
			_dodge_cooldown_timer = dodge_cooldown


func _damage_player(amount: int) -> void:
	player_hp = maxi(player_hp - amount, 0)
	player_hp_changed.emit(player_hp, player_max_hp)
	if player_hp <= 0:
		on_player_defeated()
	else:
		_player_lock_timer = player_hurt_time


# --- Popsie Man ---

func _update_boss(delta: float) -> void:
	_boss_timer -= delta
	if _boss_timer > 0.0:
		return
	match boss_state:
		BossState.WAITING:
			fight_started.emit()
			_enter_idle()
		BossState.IDLE:
			_start_attack()
		BossState.WINDUP:
			_resolve_punch()
		BossState.OPEN:
			_enter_recover()
		BossState.RECOVER:
			_enter_idle()


func _enter_idle() -> void:
	boss_state = BossState.IDLE
	_boss_timer = _rng.randf_range(idle_time_min, idle_time_max)


func _start_attack() -> void:
	current_attack = _pick_random_attack()
	boss_state = BossState.WINDUP
	_boss_timer = _get_windup_time()
	boss_attack_started.emit(current_attack, _boss_timer)


func _resolve_punch() -> void:
	var dodged: bool = _is_correct_dodge(current_attack, dodge_state)
	boss_punch_landed.emit(current_attack, not dodged)
	if dodged:
		_jabs_this_window = 0
		boss_state = BossState.OPEN
		_boss_timer = counter_window
		boss_opened.emit(counter_window)
	else:
		_enter_recover()
		_damage_player(boss_punch_damage)


func _enter_recover() -> void:
	boss_state = BossState.RECOVER
	_boss_timer = recover_time
	boss_recovered.emit()


func _on_boss_defeated() -> void:
	is_fight_over = true
	boss_state = BossState.KO
	dodge_state = DodgeState.NONE
	boss_knocked_out.emit()
	if OS.is_debug_build():
		print("[Boxing] Popsie Man nakavt")
	# Timer'a bağlanıyor (await değil): sahne bu arada kapanırsa çağrı kendiliğinden düşer.
	get_tree().create_timer(win_delay, false).timeout.connect(_on_win_delay_finished)


func _on_win_delay_finished() -> void:
	DreamExitTransition.finish(dream_exit)


## Sol kroşe soldan gelir → sağa kaçılır; sağ kroşe → sola; düz → herhangi bir yön.
func _is_correct_dodge(attack: Attack, dodge: DodgeState) -> bool:
	match attack:
		Attack.LEFT_HOOK:
			return dodge == DodgeState.RIGHT
		Attack.RIGHT_HOOK:
			return dodge == DodgeState.LEFT
		_:
			return dodge != DodgeState.NONE


func _get_windup_time() -> float:
	var ratio: float = float(boss_hp) / float(maxi(boss_max_hp, 1))
	if ratio <= phase3_hp_ratio:
		return windup_time_phase3
	if ratio <= phase2_hp_ratio:
		return windup_time_phase2
	return windup_time


func _pick_random_attack() -> Attack:
	var total: float = attack_weights.x + attack_weights.y + attack_weights.z
	if total <= 0.0:
		return Attack.STRAIGHT
	var roll: float = _rng.randf() * total
	if roll < attack_weights.x:
		return Attack.LEFT_HOOK
	if roll < attack_weights.x + attack_weights.y:
		return Attack.RIGHT_HOOK
	return Attack.STRAIGHT
