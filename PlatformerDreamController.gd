class_name PlatformerDreamController
extends Node2D
## Rüya 2 (Halil): zikzak merdivenli dikey platformer. Oyunun kuralları burada.
##
## - Fıçılar: 4 atıcı da baştan itibaren bağımsız ve aynı anda çalışır (zamanlama/sınır BarrelThrower'da).
##   Fıçının rengini (Yeşil=1, Sarı=2, Kırmızı=3 basamak) ve hızını bu script seçer. Fıçıya değmek = ölüm.
## - Şekerler: candy_required kadar toplanınca sayaç dolar.
## - Köpük: aşağıdan hızlanarak yükselir. İçinde breath_time'dan uzun kalınırsa ölüm (ekran kararır).
## - Halil'e (goal) ulaşınca: sayaç doluysa köpük ekranı kaplar → ani siyah ekran (kalp atışı + kırılan cam
##   sesi, GDD §4.2) → complete_episode(); değilse ölüm.
## Ölümde: LevelManager.show_lose_screen() → rüya baştan.
##
## Beklenen node yapısı (bu script rüya sahnesinin kökünde):
##   HalilDream (Node2D, bu script)
##     ├─ Lanes (Node2D)        ← lanes_root: BarrelLane'ler (içlerinde BarrelThrower + basamaklar + çıkış)
##     ├─ Candies (Node2D)      ← candies_root: Candy'ler
##     ├─ Goal (Area2D)         ← goal: Halil'in olduğu final noktası
##     ├─ Player (DreamPlatformerPlayer, içinde Camera2D)
##     ├─ Foam (RisingFoam)
##     └─ HUD (CanvasLayer): ProgressBar ← candy_bar, tam ekran siyah ColorRect ← drown_overlay

signal candy_meter_changed(current: int, required: int)
## reason: "barrel", "foam" veya "meter"
signal player_died(reason: String)
signal dream_won
## Ses/görüntü için olaylar (oyun kuralı içermez).
signal candy_collected(current: int, required: int)
signal candy_meter_filled
signal barrel_thrown(tier: int, at: Vector2)
signal barrel_bounced(tier: int, at: Vector2)
## Dilara köpüğün altına girdi / üstüne çıktı.
signal foam_entered
signal foam_exited
## Kazanma: köpük ekranı kapladı, ekran aniden karardı (uyanış sesleri için).
signal wakeup_cut

@export var player: DreamPlatformerPlayer
@export var foam: RisingFoam
## Halil'in durduğu final alanı.
@export var goal: Area2D
## BarrelLane'lerin ebeveyni.
@export var lanes_root: Node
## Candy'lerin ebeveyni.
@export var candies_root: Node
## Fıçı kalıbı (kökünde Barrel.gd olan sahne dosyası). Atıcılar bundan kopya üretir.
@export var barrel_scene: PackedScene

@export_group("Şeker")
## Sayacın dolması için gereken şeker (sahnedeki toplam şekerden az olmalı).
@export var candy_required: int = 10

@export_group("Fıçılar")
## Renklere göre iniş hızı (saniyede basamak). Eşitken tüm renkler aynı hızda iner.
@export var green_barrel_speed: float = 2.2
@export var yellow_barrel_speed: float = 2.2
@export var red_barrel_speed: float = 2.2
## Renk olasılık ağırlıkları (x = yeşil, y = sarı, z = kırmızı).
@export var tier_weights: Vector3 = Vector3(1.0, 1.0, 1.0)

@export_group("Köpük")
## Köpüğün içinde kalınabilecek süre (saniye).
@export var breath_time: float = 1.5
## Nefes bitmek üzereyken ekranın en koyu hali (0-1).
@export_range(0.0, 1.0) var max_drown_darkness: float = 0.9
## Köpükten çıkınca nefesin geri dolma hızı (breath_time'ın katı).
@export var breath_recover_rate: float = 2.0

@export_group("HUD")
@export var candy_bar: Range
## Köpükte kararan tam ekran siyah ColorRect.
@export var drown_overlay: CanvasItem

@export_group("Bitiş")
## Ölünce lose screen'e kadar bekleme (saniye).
@export var lose_delay: float = 1.0
## Kazanınca köpüğün ekranı kaplama süresi (saniye).
@export var engulf_duration: float = 1.0
## Köpük ekranı kapladıktan sonra siyah ekranda bekleme (kalp atışı + cam sesi bu sırada çalar, saniye).
@export var wakeup_black_hold: float = 1.5
## Bu rüyanın kaybetme ekranı görseli. Boşsa düz karartma.
@export var lose_image: Texture2D

var candy_meter: int = 0
## Köpüğün başlangıçtan bu yana yükseldiği mesafe (piksel).
var foam_height: float = 0.0
var is_over: bool = false

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _lanes: Array[BarrelLane] = []
var _submerged_time: float = 0.0
var _is_submerged: bool = false


func _ready() -> void:
	LevelManager.debug_register_dream(scene_file_path)
	LevelManager.lose_image = lose_image
	_rng.randomize()
	if drown_overlay != null:
		drown_overlay.modulate.a = 0.0
	if not _check_references():
		# Eksik bağlantıyla oynanmaz; hata Output'ta.
		is_over = true
		set_physics_process(false)
		return
	goal.body_entered.connect(_on_goal_body_entered)
	_collect_lanes()
	_connect_candies()
	_update_candy_bar()
	for lane: BarrelLane in _lanes:
		lane.thrower.start()


func _physics_process(delta: float) -> void:
	if is_over:
		return
	foam_height = foam.get_height()
	for lane: BarrelLane in _lanes:
		if lane.thrower.update_timer(delta):
			spawn_barrel(lane)
	_update_breath(delta)


# --- UML fonksiyonları ---

## Kolun atıcısından rastgele renkte bir fıçı atar.
func spawn_barrel(lane: BarrelLane) -> void:
	var tier: int = _pick_random_tier()
	lane.spawn_barrel(barrel_scene, tier, _get_barrel_speed(tier))


func on_barrel_hit() -> void:
	_on_player_died("barrel")


## Halil'e ulaşıldı: sayaç doluysa kazan, değilse kaybet.
func check_top_reached() -> void:
	if is_over:
		return
	if candy_meter >= candy_required:
		trigger_abrupt_wakeup()
	else:
		_on_player_died("meter")


## Kazanma: köpük ekranı kaplar → ani siyah ekran (wakeup_cut) → sonraki bölüm.
func trigger_abrupt_wakeup() -> void:
	if is_over:
		return
	_end_dream()
	if drown_overlay != null:
		drown_overlay.modulate.a = 0.0
	dream_won.emit()
	if OS.is_debug_build():
		print("[Platformer] Halil'e ulaşıldı, sayaç dolu → kazanıldı")
	var tween: Tween = foam.engulf(_get_screen_top_y() - 50.0, engulf_duration)
	tween.finished.connect(_on_engulf_finished)


# --- İç akış ---

func _on_player_died(reason: String) -> void:
	if is_over:
		return
	_end_dream()
	player.die()
	player_died.emit(reason)
	if OS.is_debug_build():
		print("[Platformer] Dilara öldü: %s" % reason)
	# Timer'a bağlanıyor (await değil): sahne bu arada kapanırsa çağrı kendiliğinden düşer.
	get_tree().create_timer(lose_delay).timeout.connect(_on_lose_delay_finished)


## Rüya bitti (kazanma veya ölüm): her şeyi durdur.
func _end_dream() -> void:
	is_over = true
	player.freeze()
	foam.stop()
	for lane: BarrelLane in _lanes:
		lane.thrower.freeze_barrels()


func _on_lose_delay_finished() -> void:
	LevelManager.show_lose_screen()


func _on_engulf_finished() -> void:
	# Ani kesme: ekran bir anda kararır (yavaş kararma yok, GDD §4.2).
	if drown_overlay != null:
		drown_overlay.modulate.a = 1.0
	wakeup_cut.emit()
	get_tree().create_timer(maxf(wakeup_black_hold, 0.01)).timeout.connect(_on_wakeup_hold_finished)


func _on_wakeup_hold_finished() -> void:
	LevelManager.complete_episode()


## Dilara köpüğün altındaysa nefes azalır, ekran kararır; nefes biterse ölüm.
func _update_breath(delta: float) -> void:
	var submerged: bool = player.global_position.y > foam.get_surface_y()
	if submerged != _is_submerged:
		_is_submerged = submerged
		if submerged:
			foam_entered.emit()
		else:
			foam_exited.emit()
	if submerged:
		_submerged_time += delta
	else:
		_submerged_time = maxf(_submerged_time - delta * breath_recover_rate, 0.0)
	if drown_overlay != null:
		drown_overlay.modulate.a = clampf(_submerged_time / maxf(breath_time, 0.01), 0.0, 1.0) * max_drown_darkness
	if _submerged_time >= breath_time:
		_on_player_died("foam")


func _on_candy_collected(value: int) -> void:
	if is_over:
		return
	var was_full: bool = candy_meter >= candy_required
	candy_meter = mini(candy_meter + value, candy_required)
	_update_candy_bar()
	candy_collected.emit(candy_meter, candy_required)
	if not was_full and candy_meter >= candy_required:
		candy_meter_filled.emit()


func _on_goal_body_entered(body: Node2D) -> void:
	if body == player:
		check_top_reached()


func _update_candy_bar() -> void:
	candy_meter_changed.emit(candy_meter, candy_required)
	if candy_bar != null:
		candy_bar.max_value = candy_required
		candy_bar.value = candy_meter


func _pick_random_tier() -> int:
	var total: float = tier_weights.x + tier_weights.y + tier_weights.z
	if total <= 0.0:
		return 1
	var roll: float = _rng.randf() * total
	if roll < tier_weights.x:
		return 1
	if roll < tier_weights.x + tier_weights.y:
		return 2
	return 3


func _get_barrel_speed(tier: int) -> float:
	match tier:
		2:
			return yellow_barrel_speed
		3:
			return red_barrel_speed
		_:
			return green_barrel_speed


func _get_screen_top_y() -> float:
	var camera: Camera2D = get_viewport().get_camera_2d()
	var half_height: float = get_viewport_rect().size.y / 2.0
	if camera == null:
		return player.global_position.y - half_height
	return camera.get_screen_center_position().y - half_height / camera.zoom.y


## Sadece kurulumu doğru olan kollar oyuna girer; bozuk kol hata yazar ve fıçı atmaz.
func _collect_lanes() -> void:
	for child: Node in lanes_root.get_children():
		var lane: BarrelLane = child as BarrelLane
		if lane == null or not lane.is_valid():
			continue
		_lanes.append(lane)
		lane.barrel_hit_player.connect(on_barrel_hit)
		lane.barrel_bounced.connect(barrel_bounced.emit)
		lane.thrower.barrel_thrown.connect(barrel_thrown.emit)
	if _lanes.is_empty():
		push_warning("PlatformerDreamController: Çalışan hiç BarrelLane yok, fıçı atılmayacak.")


func _connect_candies() -> void:
	if candies_root == null:
		push_warning("PlatformerDreamController: candies_root bağlı değil, şeker sayacı dolmayacak.")
		return
	var total: int = 0
	for child: Node in candies_root.get_children():
		var candy: Candy = child as Candy
		if candy != null:
			candy.collected.connect(_on_candy_collected)
			total += candy.value
	if total < candy_required:
		push_warning("PlatformerDreamController: Sahnedeki şeker (%d) candy_required'dan (%d) az, kazanılamaz." % [total, candy_required])


func _check_references() -> bool:
	var missing: Array[String] = []
	if player == null:
		missing.append("player")
	if foam == null:
		missing.append("foam")
	if goal == null:
		missing.append("goal")
	if lanes_root == null:
		missing.append("lanes_root")
	if barrel_scene == null:
		missing.append("barrel_scene")
	if not missing.is_empty():
		push_error("PlatformerDreamController: Inspector'da bağlı değil: %s" % ", ".join(missing))
		return false
	return true
