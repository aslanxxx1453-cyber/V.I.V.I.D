class_name DreamEntryTransition
extends Node
## Gerçek dünyadan rüyaya geçiş efektinin temeli. TargetNPC uyutulunca play() çağrılır.
## Bu sınıf tek başına düz siyah geçiş yapar; bölüme özel efektler bundan türer (Ep 1: TvDreamEntry).
## Alt sınıf _run()'ı yazar, efekt bitince _enter_dream() çağırır.
## Efekt boyunca oyuncu hareket/etkileşim yapamaz (LevelManager.is_input_locked).

signal started

var is_playing: bool = false

var _dream_path: String = ""


func play(dream_path: String) -> void:
	if is_playing or LevelManager.is_player_locked():
		return
	is_playing = true
	_dream_path = dream_path
	LevelManager.is_input_locked = true
	started.emit()
	_run()


## Alt sınıflar burada efektlerini başlatır.
func _run() -> void:
	_enter_dream()


## Rüya sahnesine geçer. color: geçiş ekranının rengi; süreler -1 ise LevelManager'ın varsayılanı.
func _enter_dream(color: Color = Color.BLACK, fade_out_time: float = -1.0, fade_in_time: float = -1.0) -> void:
	LevelManager.load_dream_scene(_dream_path, color, fade_out_time, fade_in_time)
