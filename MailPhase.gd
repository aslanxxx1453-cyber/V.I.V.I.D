class_name MailPhase
extends Node2D
## Rüya 3 Faz 1 (Gözde'nin kafasının içi): mektup konveyörü + departman makineleri + sinir barı. Kurallar burada.
##
## - Dağıtıcıdan rastgele departman renginde mühürlü mektuplar konveyöre düşer; konveyör onları öğütücüye taşır.
##   Mektuplar zamanla daha sık düşer ve konveyör hızlanır (ramp_duration içinde başlangıç → bitiş değerine).
## - Her departman makinesi sadece kendi rengindeki mektubu, tam altından geçerken içine çeker → sinir barı düşer.
## - Butonu basılı tutulan makine çalışmaz; mektup altından geçip gider.
## - Öğütücüye ulaşan her mektup sinir barını artırır ve ekranı titretir. Bar dolunca nerve_filled → Faz 2'ye geçiş
##   (geçişi BossDreamController yapar). Bu fazda kaybetme yok; bar 0'da kalabilir.
## BossDreamController start() ile başlatır.
##
## Beklenen node yapısı:
##   PhaseOne (Node2D, bu script)
##     ├─ Machines (Node2D)      ← machines_root: DepartmentMachine'ler (sırası önemli değil)
##     ├─ Buttons (Node2D)       ← buttons_root: DepartmentButton'lar (her biri kendi makinesine bağlı)
##     ├─ Dispenser (Marker2D)   ← dispenser_point: mektupların düştüğü yer (konveyörün başının üstü)
##     ├─ BeltStart (Marker2D)   ← belt_start: mektubun konveyöre indiği nokta
##     ├─ BeltEnd (Marker2D)     ← belt_end: öğütücünün ağzı (mektup buraya varınca öğütülür)
##     ├─ Belt (AnimatedSprite2D, isteğe bağlı) ← belt_sprite: konveyör hızlandıkça animasyonu hızlanır
##     ├─ Letters (Node2D)       ← letters_root: üretilen mektuplar buraya eklenir (boşsa bu node)
##     ├─ (zemin / duvarlar: TileMapLayer veya StaticBody2D)
##     └─ Player (DreamPlatformerPlayer, Can Jump kapalı)
##          └─ Camera2D (ShakeCamera2D) ← camera
##   HUD (CanvasLayer)
##     └─ NerveBar (ProgressBar)  ← nerve_bar; hud ← bu faz bitince gizlenecek Control

## Sinir barı değişti (ses / görüntü için).
signal nerve_changed(value: float, max_value: float)
## Sinir barı doldu → Faz 2'ye geçiş.
signal nerve_filled
## Ses / görüntü için olaylar (oyun kuralı içermez). department: makine listesindeki sıra.
signal letter_dropped(department: int)
signal letter_landed(department: int)
signal letter_caught(department: int)
signal letter_shredded(department: int)
signal machine_blocked_changed(department: int, is_blocked: bool)
signal button_overheated(department: int)
signal button_cooled_down(department: int)

@export var player: DreamPlatformerPlayer
@export var camera: ShakeCamera2D
## Mektup kalıbı (kökünde Letter.gd olan sahne dosyası).
@export var letter_scene: PackedScene
@export var machines_root: Node
@export var buttons_root: Node
@export var letters_root: Node
@export var dispenser_point: Node2D
@export var belt_start: Node2D
@export var belt_end: Node2D
@export var belt_sprite: AnimatedSprite2D

@export_group("Sinir Barı")
@export var max_nerve: float = 100.0
## Öğütülen her mektupta artış.
@export var nerve_per_shred: float = 8.0
## Makinenin çektiği her mektupta düşüş.
@export var nerve_per_catch: float = 5.0
@export var nerve_bar: Range
## Faz bitince gizlenecek HUD parçası (isteğe bağlı, ör. barın kendisi veya kutusu).
@export var hud: CanvasItem

@export_group("Zorluk")
## Faz başladıktan sonra ilk mektuba kadar bekleme (saniye).
@export var start_delay: float = 1.5
## Mektuplar arası süre: başta / ramp_duration sonunda (saniye).
@export var spawn_interval_start: float = 3.0
@export var spawn_interval_end: float = 1.0
## Mektuplar arası süreye eklenen rastgelelik (± saniye).
@export var spawn_interval_jitter: float = 0.3
## Konveyör hızı: başta / ramp_duration sonunda (piksel/saniye).
@export var belt_speed_start: float = 40.0
@export var belt_speed_end: float = 90.0
## Başlangıç değerlerinden bitiş değerlerine geçiş süresi (saniye). Sonrasında bitiş değerinde kalır.
@export var ramp_duration: float = 120.0

@export_group("Mektup Animasyonu")
## Dağıtıcıdan konveyöre düşme süresi (saniye).
@export var drop_time: float = 0.35
## Makineye çekilme süresi (saniye).
@export var catch_time: float = 0.25
## Öğütücüye girme süresi (saniye).
@export var shred_time: float = 0.3

@export_group("Titreme")
## Her öğütülen mektupta ekran titremesi (piksel / saniye).
@export var shred_shake_strength: float = 3.0
@export var shred_shake_duration: float = 0.2

var nerve: float = 0.0
var letters_shredded: int = 0
var letters_caught: int = 0
var is_running: bool = false

var _machines: Array[DepartmentMachine] = []
## Her makinenin ağzının konveyör boyunca uzaklığı (piksel), _machines ile aynı sırada.
var _machine_belt_distances: PackedFloat32Array = PackedFloat32Array()
var _letters: Array[Letter] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _elapsed: float = 0.0
var _spawn_timer: float = 0.0
var _belt_direction: Vector2 = Vector2.RIGHT
var _belt_length: float = 0.0


func _ready() -> void:
	_rng.randomize()
	if letters_root == null:
		letters_root = self
	_collect_machines()
	_connect_buttons()
	_update_nerve_bar()


## BossDreamController Faz 1'i başlatınca çağırır.
func start() -> void:
	if not _check_references():
		return
	_belt_direction = (belt_end.global_position - belt_start.global_position).normalized()
	_belt_length = belt_start.global_position.distance_to(belt_end.global_position)
	_machine_belt_distances.clear()
	for machine: DepartmentMachine in _machines:
		_machine_belt_distances.append(_distance_along_belt(machine.get_intake_position()))
	_elapsed = 0.0
	_spawn_timer = start_delay
	is_running = true
	if hud != null:
		hud.visible = true


## Faz bitince: mektup üretimi ve konveyör durur, butonlar bırakılır.
func stop() -> void:
	is_running = false
	if belt_sprite != null:
		belt_sprite.pause()
	if buttons_root != null:
		for child: Node in buttons_root.get_children():
			if child is DepartmentButton:
				(child as DepartmentButton).disable()


## Faz 2'ye geçince HUD'u gizler.
func hide_hud() -> void:
	if hud != null:
		hud.visible = false


func _physics_process(delta: float) -> void:
	if not is_running:
		return
	_elapsed += delta
	var belt_speed: float = _current_belt_speed()
	if belt_sprite != null and belt_speed_start > 0.0:
		belt_sprite.speed_scale = belt_speed / belt_speed_start

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_letter()
		_spawn_timer = maxf(_current_spawn_interval() + _rng.randf_range(-spawn_interval_jitter, spawn_interval_jitter), 0.1)

	# Tersten dolaşılıyor: mektup listeden çıkarılabilir.
	for i: int in range(_letters.size() - 1, -1, -1):
		var letter: Letter = _letters[i]
		if not is_instance_valid(letter):
			_letters.remove_at(i)
			continue
		if letter.state != Letter.State.ON_BELT:
			continue
		var previous: float = letter.belt_distance
		letter.belt_distance += belt_speed * delta
		if letter.belt_distance >= _belt_length:
			_letters.remove_at(i)
			_shred_letter(letter)
			continue
		letter.global_position = belt_start.global_position + _belt_direction * letter.belt_distance
		var machine_index: int = _find_catching_machine(letter, previous)
		if machine_index >= 0:
			_letters.remove_at(i)
			_catch_letter(letter, machine_index)


# --- Mektuplar ---

func _spawn_letter() -> void:
	if _machines.is_empty():
		return
	var index: int = _rng.randi_range(0, _machines.size() - 1)
	var machine: DepartmentMachine = _machines[index]
	var letter: Letter = letter_scene.instantiate() as Letter
	if letter == null:
		push_error("MailPhase: letter_scene'in kökünde Letter.gd yok.")
		is_running = false
		return
	letters_root.add_child(letter)
	letter.global_position = dispenser_point.global_position
	letter.reset_physics_interpolation()
	letter.setup(index, machine.seal_color, machine.letter_texture)
	letter.drop_to(belt_start.global_position, drop_time)
	letter.landed.connect(_on_letter_landed)
	_letters.append(letter)
	letter_dropped.emit(index)


func _on_letter_landed(letter: Letter) -> void:
	letter_landed.emit(letter.department_index)


## Mektup bu karede hangi makinenin ağzının altında? (aynı renk + makine çalışıyor)
## Hızlı konveyörde ağzın üstünden atlamasın diye önceki ve şimdiki konum arası da sayılır.
func _find_catching_machine(letter: Letter, previous_distance: float) -> int:
	for i: int in _machines.size():
		var machine: DepartmentMachine = _machines[i]
		if not machine.can_catch(letter.department_index, i):
			continue
		var mouth: float = _machine_belt_distances[i]
		var low: float = previous_distance - machine.catch_half_width
		var high: float = letter.belt_distance + machine.catch_half_width
		if mouth >= low and mouth <= high:
			return i
	return -1


func _catch_letter(letter: Letter, machine_index: int) -> void:
	var machine: DepartmentMachine = _machines[machine_index]
	letters_caught += 1
	letter.leave_to(machine.get_intake_position(), catch_time)
	machine.play_catch()
	_change_nerve(-nerve_per_catch)
	letter_caught.emit(machine_index)
	if OS.is_debug_build():
		print("[Faz 1] %s mektubu çekti → sinir %.0f" % [machine.department_name, nerve])


func _shred_letter(letter: Letter) -> void:
	letters_shredded += 1
	letter.leave_to(belt_end.global_position, shred_time)
	if camera != null:
		camera.shake(shred_shake_strength, shred_shake_duration)
	letter_shredded.emit(letter.department_index)
	_change_nerve(nerve_per_shred)
	if OS.is_debug_build():
		print("[Faz 1] Mektup öğütüldü → sinir %.0f" % nerve)


# --- Sinir barı ---

func _change_nerve(amount: float) -> void:
	if not is_running:
		return
	nerve = clampf(nerve + amount, 0.0, max_nerve)
	_update_nerve_bar()
	nerve_changed.emit(nerve, max_nerve)
	if nerve >= max_nerve:
		stop()
		nerve_filled.emit()


func _update_nerve_bar() -> void:
	if nerve_bar == null:
		return
	nerve_bar.max_value = max_nerve
	nerve_bar.value = nerve


# --- Zorluk ---

## 0 → 1: faz başından ramp_duration'a kadar ilerleme.
func _ramp() -> float:
	if ramp_duration <= 0.0:
		return 1.0
	return clampf(_elapsed / ramp_duration, 0.0, 1.0)


func _current_spawn_interval() -> float:
	return lerpf(spawn_interval_start, spawn_interval_end, _ramp())


func _current_belt_speed() -> float:
	return lerpf(belt_speed_start, belt_speed_end, _ramp())


# --- Kurulum ---

func _collect_machines() -> void:
	_machines.clear()
	if machines_root == null:
		return
	for child: Node in machines_root.get_children():
		if child is DepartmentMachine:
			_machines.append(child as DepartmentMachine)


func _connect_buttons() -> void:
	if buttons_root == null:
		return
	for child: Node in buttons_root.get_children():
		var button: DepartmentButton = child as DepartmentButton
		if button == null:
			continue
		var index: int = _machines.find(button.machine)
		if index < 0:
			push_error("MailPhase: %s butonunun makinesi Machines altında değil." % button.name)
			continue
		button.hold_changed.connect(_on_button_hold_changed.bind(index))
		button.overheated.connect(_on_button_overheated.bind(index))
		button.cooled_down.connect(_on_button_cooled_down.bind(index))


func _on_button_hold_changed(is_holding: bool, index: int) -> void:
	machine_blocked_changed.emit(index, is_holding)


func _on_button_overheated(index: int) -> void:
	button_overheated.emit(index)


func _on_button_cooled_down(index: int) -> void:
	button_cooled_down.emit(index)


## Bir noktanın konveyör boyunca başlangıçtan uzaklığı (konveyör çizgisine iz düşümü).
func _distance_along_belt(point: Vector2) -> float:
	return (point - belt_start.global_position).dot(_belt_direction)


func _check_references() -> bool:
	var ok: bool = true
	for pair: Array in [["letter_scene", letter_scene], ["machines_root", machines_root],
			["dispenser_point", dispenser_point], ["belt_start", belt_start], ["belt_end", belt_end]]:
		if pair[1] == null:
			push_error("MailPhase: %s bağlı değil. Inspector'dan seç." % pair[0])
			ok = false
	if ok and belt_start.global_position.distance_to(belt_end.global_position) < 1.0:
		push_error("MailPhase: BeltStart ile BeltEnd aynı yerde. Konveyörün başına ve sonuna taşı.")
		ok = false
	if ok and _machines.is_empty():
		push_error("MailPhase: Machines altında DepartmentMachine yok.")
		ok = false
	return ok
