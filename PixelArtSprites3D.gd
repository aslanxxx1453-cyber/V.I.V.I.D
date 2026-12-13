class_name PixelArtSprites3D
extends Node
## Sahnedeki bütün Sprite3D / AnimatedSprite3D'lere oyun başında PixelArt3D shader'ını uygular
## (kayarken piksel titremesini giderir). Her sprite'a tek tek materyal vermek gerekmez.
## Editörde sprite'lar eski (shader'sız) haliyle görünür; fark sadece oyunda.
## Kendi Material Override'ı olan sprite'lara dokunulmaz.
##
## Beklenen node yapısı: sahnede herhangi bir yerde tek bir Node (bu script). root boşsa sahnenin tamamı taranır.

## Taranacak node (altındaki tüm sprite'lar). Boşsa bu sahnenin kökü.
@export var root: Node
## PixelArt3D.gdshader
@export var shader: Shader
## Bu saydamlığın altı kesilir (Sprite3D'deki Alpha Cut = Discard gibi).
@export_range(0.0, 1.0) var alpha_scissor_threshold: float = 0.5
## Büyük = daha keskin piksel kenarı.
@export_range(0.5, 4.0) var sharpness: float = 1.0
## Kapatınca shader uygulanmaz (karşılaştırma için).
@export var enabled: bool = true

const TEXTURE_PARAM: StringName = &"texture_albedo"


func _ready() -> void:
	if not enabled:
		return
	if shader == null:
		push_warning("PixelArtSprites3D: shader bağlı değil (PixelArt3D.gdshader).")
		return
	var search_root: Node = root
	if search_root == null:
		search_root = owner if owner != null else get_parent()
	_apply_recursive(search_root)


func _apply_recursive(node: Node) -> void:
	var sprite: SpriteBase3D = node as SpriteBase3D
	if sprite != null:
		_apply(sprite)
	for child: Node in node.get_children():
		_apply_recursive(child)


func _apply(sprite: SpriteBase3D) -> void:
	if sprite.material_override != null:
		return
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"alpha_scissor_threshold", alpha_scissor_threshold)
	material.set_shader_parameter(&"sharpness", sharpness)
	sprite.material_override = material
	_update_texture(sprite)
	var update: Callable = _update_texture.bind(sprite)
	var animated: AnimatedSprite3D = sprite as AnimatedSprite3D
	if animated != null:
		animated.frame_changed.connect(update)
		animated.animation_changed.connect(update)
		animated.sprite_frames_changed.connect(update)
	var still: Sprite3D = sprite as Sprite3D
	if still != null:
		still.texture_changed.connect(update)


func _update_texture(sprite: SpriteBase3D) -> void:
	var material: ShaderMaterial = sprite.material_override as ShaderMaterial
	if material == null:
		return
	var texture: Texture2D = _current_texture(sprite)
	# Sprite sheet karesiyse (AtlasTexture) mesh'in UV'leri büyük sheet'e göredir.
	var atlas: AtlasTexture = texture as AtlasTexture
	if atlas != null:
		texture = atlas.atlas
	material.set_shader_parameter(TEXTURE_PARAM, texture)


func _current_texture(sprite: SpriteBase3D) -> Texture2D:
	var still: Sprite3D = sprite as Sprite3D
	if still != null:
		return still.texture
	var animated: AnimatedSprite3D = sprite as AnimatedSprite3D
	if animated != null and animated.sprite_frames != null \
			and animated.sprite_frames.has_animation(animated.animation):
		return animated.sprite_frames.get_frame_texture(animated.animation, animated.frame)
	return null
