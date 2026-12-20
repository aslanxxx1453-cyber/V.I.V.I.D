class_name GameSave
extends RefCounted
## Kayıt ve ayarlar (user://save.cfg). Autoload değil: her şey static, GameSave.xxx diye her yerden erişilir.
## Kaydedilenler: hangi bölümde kalındığı, açılmış en son bölüm (Chapters), oyunun bitip bitmediği
## (ana menü arka planı), ses açık/kapalı ve dil.
## LevelManager açılışta load() + apply_settings() çağırır; bölüm başladıkça / ayar değiştikçe save() edilir.

const SAVE_PATH: String = "user://save.cfg"
const LANGUAGES: PackedStringArray = ["tr", "en"]

## Oyuncu bir bölüme hiç başladı mı (ana menüde "Start" yerine "Resume").
static var has_progress: bool = false
## Kalınan bölüm (Resume bu bölümün başından, Dilara'nın odasından açar).
static var current_episode: int = 1
## Chapters ekranında açık olan en son bölüm.
static var unlocked_episode: int = 1
## Final cutscene + jenerik görüldü mü (ana menü arka planı taht sahnesine döner, tüm bölümler açılır).
static var game_completed: bool = false
static var sound_on: bool = true
## "tr" veya "en".
static var language: String = "en"
## Görülmüş öğretici kartlarının tutorial_id'leri (TutorialHint, only_once).
static var seen_tutorials: PackedStringArray = []

static var _loaded: bool = false


static func load_save() -> void:
	_loaded = true
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	has_progress = config.get_value("progress", "has_progress", false)
	current_episode = config.get_value("progress", "current_episode", 1)
	unlocked_episode = config.get_value("progress", "unlocked_episode", 1)
	game_completed = config.get_value("progress", "game_completed", false)
	sound_on = config.get_value("settings", "sound_on", true)
	language = config.get_value("settings", "language", "en")
	seen_tutorials = config.get_value("progress", "seen_tutorials", PackedStringArray())
	if not language in LANGUAGES:
		language = "en"


static func save() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("progress", "has_progress", has_progress)
	config.set_value("progress", "current_episode", current_episode)
	config.set_value("progress", "unlocked_episode", unlocked_episode)
	config.set_value("progress", "game_completed", game_completed)
	config.set_value("settings", "sound_on", sound_on)
	config.set_value("settings", "language", language)
	config.set_value("progress", "seen_tutorials", seen_tutorials)
	var error: Error = config.save(SAVE_PATH)
	if error != OK:
		push_error("GameSave: Kayıt yazılamadı (%s)." % error_string(error))


## Ses ve dili uygular (açılışta ve ayar değişince).
static func apply_settings() -> void:
	var master: int = AudioServer.get_bus_index(&"Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, not sound_on)
	TranslationServer.set_locale(language)


## Bir bölüme başlandı (yeni oyun, Resume, Chapters veya önceki bölüm bitti).
static func record_episode(episode_id: int) -> void:
	has_progress = true
	current_episode = episode_id
	unlocked_episode = maxi(unlocked_episode, episode_id)
	save()


## Final cutscene + jenerik görüldü: tüm bölümler açılır, ana menü arka planı değişir, Resume yerine Start.
static func record_game_completed(last_episode: int) -> void:
	game_completed = true
	has_progress = false
	current_episode = 1
	unlocked_episode = maxi(unlocked_episode, last_episode)
	save()


static func set_sound_on(value: bool) -> void:
	sound_on = value
	apply_settings()
	save()


static func set_language(value: String) -> void:
	if not value in LANGUAGES:
		return
	language = value
	apply_settings()
	save()


static func has_seen_tutorial(tutorial_id: String) -> bool:
	return tutorial_id in seen_tutorials


static func mark_tutorial_seen(tutorial_id: String) -> void:
	if tutorial_id.is_empty() or tutorial_id in seen_tutorials:
		return
	seen_tutorials.append(tutorial_id)
	save()
