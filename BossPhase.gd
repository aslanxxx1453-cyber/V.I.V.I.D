class_name BossPhase
extends Node2D
## Rüya 3 Faz 2: Makine-Ejderha Gözde'ye karşı hayatta kalma. Saldırıları seçip başlatır, Dilara'ya değeni bulur.
## Stamina ve kazanma/kaybetme kararı BossDreamController'da; bu script olayları sinyalle bildirir.
##
## Saldırılar (rastgele, aynı saldırı art arda gelmez):
## - SLAM: bir pençe kendi tarafındaki rastgele sütuna yükselip titrer → masaya iner, yoldaki platformu kırar.
## - SWEEP: bir pençe kendi kenarına gidip yatay durur → rastgele bir katın hemen üstünden diğer kenara savrulur.
## - FIREBALL: ejderhanın başının yanında ünlem çıkar → ağzından ateş topu masaya iner → masa boydan boya yanar.
## 3 aşama: Gözde yoruldukça (tiredness 0 → 1) aşama 1 → 2 → 3. Her aşamanın kendi saldırı aralığı, aynı anda
## en fazla kaç saldırı olabileceği ve pençe hızı var (Inspector → Aşamalar).
## Adil olsun diye en az bir platform her zaman "güvenli" kalır (kırık değil, ona inen pençe yok):
## - Ateş topu sadece güvenli platform varken gelir (ikisi de kırıksa / kırılacaksa gelmez).
## - Ateş varken (uyarı, yolda veya masa yanarken) pençe son güvenli platforma inmez; öbür sütuna iner.
## Ateş topu saldırısı topun masaya çarpmasıyla biter; masa yanarken diğer saldırılar devam eder.
##
## Beklenen node yapısı:
##   PhaseTwo (Node2D, bu script)
##     ├─ Camera (Camera2D, ShakeCamera2D)  ← camera: sabit, tüm arena tek ekranda
##     ├─ Body (Sprite2D / AnimatedSprite2D) ← boss_body: arkadaki gövde
##     │    ├─ MouthPoint (Marker2D)          ← mouth_point: ateş topunun çıktığı yer
##     │    └─ Exclamation (Sprite2D / Label) ← exclamation: ateş uyarısı
##     ├─ Desk (StaticBody2D veya TileMapLayer)  (masa: boydan boya zemin, kırılmaz)
##     ├─ FloorFire (BurningFloor)           ← burning_floor
##     ├─ Platforms (Node2D)                 ← platforms_root: BreakablePlatform'lar (sol + sağ)
##     ├─ LeftClaw, RightClaw (BossClaw)     ← left_claw, right_claw (her birinin slam_points'i)
##     ├─ SlamPoints (Node2D): Marker2D'ler (pençelere bağlanır)
##     ├─ ArenaLeft, ArenaRight (Marker2D)   ← arena_left / arena_right: savurmanın başladığı/bittiği kenarlar
##     ├─ SweepLanes (Node2D): Marker2D'ler  ← sweep_lanes: savurma yükseklikleri (masanın ve platformların hemen üstü)
##     ├─ Fireball (BossFireball)            ← fireball
##     └─ Player (DreamPlatformerPlayer)     ← player: masanın yukarısında başlar, açılışta masaya düşer
##   HUD (CanvasLayer)
##     └─ StaminaBar (ProgressBar)           ← stamina_bar; hud ← Faz 2'de görünen HUD parçası

enum Attack { SLAM, SWEEP, FIREBALL }

## Dilara bir saldırıya değdi.
signal player_hit
## Saldırının tehlikeli kısmı bitti; stamina_cost kadar yorulur.
signal attack_finished(attack: int, stamina_cost: float)
## Ses / görüntü için olaylar (oyun kuralı içermez).
signal attack_telegraphed(attack: int)
signal claw_slammed
signal sweep_started
signal platform_broken
signal fireball_launched
signal fireball_impacted
signal floor_ignited
signal floor_extinguished
## Gözde yeni aşamaya geçti (2 veya 3; ses / görüntü için).
signal stage_changed(stage: int)
## Gözde bayılıp ekranın altına düşmeye başladı / düşüşü bitti (ses için / rüyadan çıkış için).
signal collapse_started
signal collapse_finished

@export var player: DreamPlatformerPlayer
@export var camera: Camera2D
@export var left_claw: BossClaw
@export var right_claw: BossClaw
@export var platforms_root: Node
@export var fireball: BossFireball
@export var burning_floor: BurningFloor
@export var mouth_point: Node2D
@export var exclamation: CanvasItem
@export var arena_left: Node2D
@export var arena_right: Node2D
@export var sweep_lanes: Array[Node2D] = []
@export var boss_body: CanvasItem
## Gövdeden ayrı çizilmiş kafa (AnimatedSprite2D, gövdenin çocuğu olabilir). Doluysa idle/fire/collapse
## animasyonları kafada da oynatılır (gövde düz Sprite2D olsa bile).
@export var boss_head: AnimatedSprite2D

@export_group("Stamina")
## Her saldırı bitince Gözde'nin staminasından düşen miktar.
@export var slam_cost: float = 10.0
@export var sweep_cost: float = 10.0
@export var fireball_cost: float = 15.0
@export var stamina_bar: Range
## Faz 2'de görünen HUD parçası (isteğe bağlı, ör. stamina barı veya kutusu).
@export var hud: CanvasItem

@export_group("Zamanlama")
## Faz başladıktan sonra ilk saldırıya kadar bekleme (Dilara masaya düşüp döner).
@export var start_delay: float = 2.0

@export_group("Aşamalar")
## Yorgunluk (0 = dinç, 1 = bayılmak üzere) bu değeri geçince aşama 2 / aşama 3 başlar.
@export_range(0.0, 1.0) var stage_two_from_tiredness: float = 0.33
@export_range(0.0, 1.0) var stage_three_from_tiredness: float = 0.66
@export_subgroup("Aşama 1")
## Saldırılar arası süre (saniye).
@export var stage_one_interval: float = 1.0
## Aynı anda en fazla kaç saldırı olabilir (1 = biri bitmeden yenisi gelmez).
@export_range(1, 3) var stage_one_max_attacks: int = 1
## Pençe hareketlerinin hız çarpanı (1 = Inspector'daki süreler aynen).
@export var stage_one_claw_speed: float = 1.0
@export_subgroup("Aşama 2")
@export var stage_two_interval: float = 0.75
@export_range(1, 3) var stage_two_max_attacks: int = 2
@export var stage_two_claw_speed: float = 1.15
@export_subgroup("Aşama 3")
@export var stage_three_interval: float = 0.5
@export_range(1, 3) var stage_three_max_attacks: int = 3
@export var stage_three_claw_speed: float = 1.3

@export_group("Aşağı Vurma")
## Pençenin Dilara'nın bulunduğu sütuna inme olasılığı (0-1). 1 = her zaman, 0 = tamamen rastgele sütun.
## Ateş varken son güvenli platform kuralı yine geçerli (o zaman öbür sütuna iner).
@export_range(0.0, 1.0) var slam_at_player_chance: float = 1.0

@export_group("Ateş Topu")
## Ünlemin görünme (uyarı) süresi (saniye).
@export var fireball_telegraph_time: float = 0.8
## Masanın yanma süresi (saniye).
@export var burn_duration: float = 3.0
## Açıksa ateş topu Dilara'nın o anki x'ine atılır, kapalıysa masanın ortasına.
@export var aim_at_player: bool = true

@export_group("Titreme")
## Pençe masaya inince / ateş topu çarpınca ekran titremesi (piksel / saniye).
@export var slam_shake_strength: float = 4.0
@export var slam_shake_duration: float = 0.25
@export var fireball_shake_strength: float = 3.0
@export var fireball_shake_duration: float = 0.2

@export_group("Çöküş")
## Stamina bitince düşecek node'lar. Boşsa gövde + iki pençe düşer (birbirinin çocuğu olanlar bir kez taşınır).
@export var collapse_nodes: Array[Node2D] = []
## Düşmeden önce titreme süresi (saniye).
@export var collapse_tremble_time: float = 0.6
## Titreme genişliği (piksel).
@export var collapse_tremble_strength: float = 6.0
## Düşüş mesafesi (piksel, aşağı). Ekranın altından tamamen çıkacak kadar büyük olmalı.
@export var collapse_fall_distance: float = 1200.0
## Düşüş süresi (saniye; giderek hızlanır).
@export var collapse_fall_time: float = 1.2
## Düşerken dönme (derece; 0 = düz düşer).
@export var collapse_rotation_degrees: float = 8.0
## Düşüş başında ekran sarsıntısı.
@export var collapse_shake_strength: float = 8.0
@export var collapse_shake_duration: float = 0.5

@export_group("Gövde Animasyonları")
## boss_body AnimatedSprite2D ise oynatılacak animasyon adları. Boş veya bulunamayan ad atlanır.
@export var anim_idle: StringName = &"idle"
@export var anim_fire: StringName = &"fire"
@export var anim_collapse: StringName = &"collapse"

## 0 = dinç, 1 = tamamen yorgun. BossDreamController staminaya göre ayarlar; aşamayı da bu belirler.
var tiredness: float = 0.0:
	set = _set_tiredness
## 1, 2 veya 3.
var current_stage: int = 1
var is_running: bool = false

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _platforms: Array[BreakablePlatform] = []
var _last_attack: int = -1
## Pençenin aşağı vurarak ineceği platform (vuruş bitene kadar "güvenli" sayılmaz).
var _slam_targets: Dictionary = {}
## Henüz tamamen bitmemiş saldırı sayısı (pençe yerine dönene / ateş topu masaya çarpana kadar).
var _active_attacks: int = 0
var _attack_timer: float = 0.0
## Pençenin şu an hangi saldırıyı yaptığı (BossClaw → Attack).
var _claw_attacks: Dictionary = {}
var _fireball_pending: bool = false


func _ready() -> void:
	_rng.randomize()
	if exclamation != null:
		exclamation.visible = false
	if hud != null:
		hud.visible = false
	_collect_platforms()
	for claw: BossClaw in _claws():
		claw.slam_landed.connect(_on_claw_slam_landed)
		claw.sweep_started.connect(_on_claw_sweep_started)
		claw.attack_finished.connect(_on_claw_attack_finished.bind(claw))
		claw.returned.connect(_on_claw_returned)
	if fireball != null:
		fireball.impacted.connect(_on_fireball_impacted)
	if burning_floor != null:
		burning_floor.extinguished.connect(_on_floor_extinguished)


## BossDreamController Faz 2'yi başlatınca çağırır.
func start() -> void:
	if not _check_references():
		return
	if camera != null:
		camera.make_current()
	if hud != null:
		hud.visible = true
	_play_body(anim_idle)
	_apply_stage()
	_attack_timer = start_delay
	is_running = true


## Kazanma / ölüm: yeni saldırı başlamaz, hareket eden her şey olduğu yerde durur.
func stop() -> void:
	is_running = false
	for claw: BossClaw in _claws():
		claw.stop()
	if fireball != null:
		fireball.stop()
	if exclamation != null:
		exclamation.visible = false
	if player != null:
		player.freeze()


func update_stamina(value: float, max_value: float) -> void:
	if stamina_bar == null:
		return
	stamina_bar.max_value = max_value
	stamina_bar.value = value


## Gözde bayılınca (kazanma).
## Gözde bayılır: titrer, sonra gövde ve pençeler ekranın altından düşüp kaybolur → collapse_finished.
func play_collapse() -> void:
	if burning_floor != null:
		burning_floor.extinguish()
	_play_body(anim_collapse)
	collapse_started.emit()
	var nodes: Array[Node2D] = _collapse_targets()
	var tween: Tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if nodes.is_empty():
		tween.tween_interval(maxf(collapse_tremble_time + collapse_fall_time, 0.01))
	# Titreme: her adımda tüm node'lar aynı rastgele ofsete gider (adımlar sırayla, node'lar paralel).
	var steps: int = maxi(int(collapse_tremble_time / 0.05), 0)
	for i: int in steps + 1:
		var offset: Vector2 = Vector2.ZERO
		if i < steps:
			offset = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * collapse_tremble_strength
		for n: int in nodes.size():
			var step: Tween = tween.parallel() if n > 0 else tween.chain()
			step.tween_property(nodes[n], "position", nodes[n].position + offset, 0.05)
	tween.chain().tween_callback(_shake.bind(collapse_shake_strength, collapse_shake_duration))
	# Düşüş: aşağı, giderek hızlanarak.
	var fall_time: float = maxf(collapse_fall_time, 0.01)
	for n: int in nodes.size():
		var node: Node2D = nodes[n]
		var first: Tween = tween.parallel() if n > 0 else tween.chain()
		first.tween_property(node, "position:y", node.position.y + collapse_fall_distance, fall_time) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(node, "rotation", node.rotation + deg_to_rad(collapse_rotation_degrees), fall_time)
	tween.chain().tween_callback(collapse_finished.emit)


func _collapse_targets() -> Array[Node2D]:
	var candidates: Array[Node2D] = []
	if not collapse_nodes.is_empty():
		candidates = collapse_nodes.duplicate()
	else:
		var body_2d: Node2D = boss_body as Node2D
		for node: Node2D in [body_2d, left_claw, right_claw]:
			if node != null:
				candidates.append(node)
	# Başka bir adayın çocuğu olan node, ebeveyniyle zaten taşınır; iki kez kaydırılmasın.
	var result: Array[Node2D] = []
	for node: Node2D in candidates:
		if node == null:
			continue
		var nested: bool = false
		for other: Node2D in candidates:
			if other != null and other != node and other.is_ancestor_of(node):
				nested = true
				break
		if not nested:
			result.append(node)
	return result


func _physics_process(delta: float) -> void:
	if not is_running:
		return
	if _is_player_hit():
		is_running = false
		player_hit.emit()
		return
	_update_scheduler(delta)


# --- Saldırı seçimi ---

func _update_scheduler(delta: float) -> void:
	# Aşamanın izin verdiğinden fazla saldırı aynı anda olmaz.
	if _active_attacks >= _stage_value(stage_one_max_attacks, stage_two_max_attacks, stage_three_max_attacks):
		return
	_attack_timer -= delta
	if _attack_timer > 0.0:
		return
	var attack: int = _pick_attack()
	if attack < 0:
		return # Uygun saldırı yok; bir sonraki karede tekrar denenir.
	_start_attack(attack)
	_attack_timer = _stage_value(stage_one_interval, stage_two_interval, stage_three_interval)


func _pick_attack() -> int:
	var options: Array[int] = []
	for attack: int in [Attack.SLAM, Attack.SWEEP, Attack.FIREBALL]:
		if attack != _last_attack and _can_start(attack):
			options.append(attack)
	if options.is_empty():
		return -1
	return options[_rng.randi_range(0, options.size() - 1)]


func _can_start(attack: int) -> bool:
	match attack:
		Attack.SLAM:
			return not _slam_options().is_empty()
		Attack.SWEEP:
			return not sweep_lanes.is_empty() and not _free_claws(false).is_empty()
		Attack.FIREBALL:
			if fireball == null or burning_floor == null or mouth_point == null:
				return false
			if _is_fire_active():
				return false
			return _safe_platform_count() > 0
	return false


func _start_attack(attack: int) -> void:
	_last_attack = attack
	_active_attacks += 1
	attack_telegraphed.emit(attack)
	match attack:
		Attack.SLAM:
			var option: Array = _choose_slam(_slam_options())
			var claw: BossClaw = option[0]
			var point: Node2D = option[1]
			_claw_attacks[claw] = Attack.SLAM
			var target_platform: BreakablePlatform = _platform_under(point.global_position.x)
			if target_platform != null:
				_slam_targets[claw] = target_platform
			claw.slam(point.global_position)
		Attack.SWEEP:
			var claws: Array[BossClaw] = _free_claws(false)
			var claw: BossClaw = claws[_rng.randi_range(0, claws.size() - 1)]
			var lane: Node2D = sweep_lanes[_rng.randi_range(0, sweep_lanes.size() - 1)]
			var from_left: bool = claw == left_claw
			var left_x: float = arena_left.global_position.x
			var right_x: float = arena_right.global_position.x
			_claw_attacks[claw] = Attack.SWEEP
			claw.sweep(left_x if from_left else right_x, right_x if from_left else left_x, lane.global_position.y)
		Attack.FIREBALL:
			_fireball_pending = true
			if exclamation != null:
				exclamation.visible = true
			_play_body(anim_fire)
			# Timer'a bağlanıyor (await değil): sahne kapanırsa çağrı kendiliğinden düşer.
			get_tree().create_timer(maxf(fireball_telegraph_time, 0.01), false, true).timeout.connect(_launch_fireball)
	if OS.is_debug_build():
		print("[Faz 2] Saldırı: %s (yorgunluk %.2f)" % [Attack.keys()[attack], tiredness])


func _launch_fireball() -> void:
	_fireball_pending = false
	if exclamation != null:
		exclamation.visible = false
	if not is_running:
		return
	var target_x: float = (arena_left.global_position.x + arena_right.global_position.x) * 0.5
	if aim_at_player and player != null:
		target_x = clampf(player.global_position.x, arena_left.global_position.x, arena_right.global_position.x)
	fireball.launch(mouth_point.global_position, Vector2(target_x, burning_floor.global_position.y))
	fireball_launched.emit()


# --- Olaylar ---

func _on_claw_slam_landed() -> void:
	_shake(slam_shake_strength, slam_shake_duration)
	claw_slammed.emit()


func _on_claw_sweep_started() -> void:
	sweep_started.emit()


func _on_claw_attack_finished(claw: BossClaw) -> void:
	_slam_targets.erase(claw)
	var attack: int = _claw_attacks.get(claw, Attack.SLAM)
	if is_running:
		attack_finished.emit(attack, slam_cost if attack == Attack.SLAM else sweep_cost)


func _on_claw_returned() -> void:
	_active_attacks = maxi(_active_attacks - 1, 0)


func _on_fireball_impacted() -> void:
	if not is_running:
		return
	_shake(fireball_shake_strength, fireball_shake_duration)
	_play_body(anim_idle)
	fireball_impacted.emit()
	burning_floor.ignite(burn_duration)
	floor_ignited.emit()
	_active_attacks = maxi(_active_attacks - 1, 0)
	attack_finished.emit(Attack.FIREBALL, fireball_cost)


func _on_floor_extinguished() -> void:
	floor_extinguished.emit()


func _on_platform_broken() -> void:
	platform_broken.emit()


# --- Yardımcılar ---

func _is_player_hit() -> bool:
	if player == null or player.is_dead:
		return false
	for claw: BossClaw in _claws():
		if claw.hits(player):
			return true
	if fireball != null and fireball.hits(player):
		return true
	return burning_floor != null and burning_floor.hits(player)


## Ateş topu uyarıda, yolda veya masa yanıyor.
func _is_fire_active() -> bool:
	if _fireball_pending:
		return true
	if fireball != null and fireball.is_flying:
		return true
	return burning_floor != null and burning_floor.is_burning


## Kırık olmayan ve üstüne pençe inmeyen platform sayısı.
func _safe_platform_count() -> int:
	var count: int = 0
	for platform: BreakablePlatform in _platforms:
		if not platform.is_broken and not _slam_targets.values().has(platform):
			count += 1
	return count


## x'e en yakın platform (her sütunda bir platform var). Platform yoksa null.
func _platform_under(x: float) -> BreakablePlatform:
	var best: BreakablePlatform = null
	var best_distance: float = INF
	for platform: BreakablePlatform in _platforms:
		var distance: float = absf(platform.global_position.x - x)
		if distance < best_distance:
			best_distance = distance
			best = platform
	return best


## Şu an yapılabilecek aşağı vuruşlar: [pençe, vuruş noktası] listesi.
## Ateş varken son güvenli platformu kıracak vuruşlar çıkarılır.
func _slam_options() -> Array:
	var result: Array = []
	var fire_active: bool = _is_fire_active()
	var safe_count: int = _safe_platform_count()
	for claw: BossClaw in _free_claws(true):
		for point: Node2D in claw.slam_points:
			if point == null:
				continue
			if fire_active:
				var platform: BreakablePlatform = _platform_under(point.global_position.x)
				var is_safe: bool = platform != null and not platform.is_broken \
						and not _slam_targets.values().has(platform)
				if is_safe and safe_count <= 1:
					continue
			result.append([claw, point])
	return result


## slam_at_player_chance olasılıkla Dilara'nın x'ine en yakın vuruş noktası, yoksa rastgele biri.
func _choose_slam(options: Array) -> Array:
	if player == null or _rng.randf() >= slam_at_player_chance:
		return options[_rng.randi_range(0, options.size() - 1)]
	var best: Array = options[0]
	var best_distance: float = INF
	for option: Array in options:
		var point: Node2D = option[1]
		var distance: float = absf(point.global_position.x - player.global_position.x)
		if distance < best_distance:
			best_distance = distance
			best = option
	return best


func _set_tiredness(value: float) -> void:
	tiredness = clampf(value, 0.0, 1.0)
	var stage: int = 1
	if tiredness >= stage_three_from_tiredness:
		stage = 3
	elif tiredness >= stage_two_from_tiredness:
		stage = 2
	if stage == current_stage:
		return
	current_stage = stage
	_apply_stage()
	stage_changed.emit(stage)
	if OS.is_debug_build():
		print("[Faz 2] Aşama %d" % stage)


## Aşamanın pençe hızını pençelere verir.
func _apply_stage() -> void:
	var claw_speed: float = _stage_value(stage_one_claw_speed, stage_two_claw_speed, stage_three_claw_speed)
	for claw: BossClaw in _claws():
		claw.speed_scale = claw_speed


func _stage_value(stage_one: Variant, stage_two: Variant, stage_three: Variant) -> Variant:
	match current_stage:
		2:
			return stage_two
		3:
			return stage_three
	return stage_one


func _claws() -> Array[BossClaw]:
	var result: Array[BossClaw] = []
	for claw: BossClaw in [left_claw, right_claw]:
		if claw != null:
			result.append(claw)
	return result


## Boştaki pençeler. for_slam: sadece vuruş noktası olanlar.
func _free_claws(for_slam: bool) -> Array[BossClaw]:
	var result: Array[BossClaw] = []
	for claw: BossClaw in _claws():
		if claw.is_busy:
			continue
		if for_slam and claw.slam_points.is_empty():
			continue
		result.append(claw)
	return result


func _collect_platforms() -> void:
	_platforms.clear()
	if platforms_root == null:
		return
	for child: Node in platforms_root.get_children():
		var platform: BreakablePlatform = child as BreakablePlatform
		if platform != null:
			_platforms.append(platform)
			platform.broken.connect(_on_platform_broken)


func _shake(strength: float, duration: float) -> void:
	var shaker: ShakeCamera2D = camera as ShakeCamera2D
	if shaker != null:
		shaker.shake(strength, duration)


func _play_body(animation_name: StringName) -> void:
	if animation_name.is_empty():
		return
	for animated: AnimatedSprite2D in [boss_body as AnimatedSprite2D, boss_head]:
		if animated != null and animated.sprite_frames != null and animated.sprite_frames.has_animation(animation_name):
			animated.play(animation_name)


func _check_references() -> bool:
	var ok: bool = true
	for pair: Array in [["player", player], ["left_claw", left_claw], ["right_claw", right_claw],
			["arena_left", arena_left], ["arena_right", arena_right]]:
		if pair[1] == null:
			push_error("BossPhase: %s bağlı değil. Inspector'dan seç." % pair[0])
			ok = false
	if sweep_lanes.is_empty():
		push_warning("BossPhase: sweep_lanes boş, yatay savurma olmayacak.")
	if fireball == null or burning_floor == null or mouth_point == null:
		push_warning("BossPhase: fireball / burning_floor / mouth_point eksik, ateş topu olmayacak.")
	return ok
