// 3D'deki pixel art sprite'lar için yumuşak kenarlı "nearest" filtre.
// Nearest filtre perspektifte kayarken piksel kenarlarını zıplatır (titreme). Bu shader her çizim pikselinin
// içini keskin bırakır, sadece pikseller arasındaki sınırı ~1 ekran pikseli genişliğinde yumuşatır.
// Sonuç: görüntü keskin kalır, kayarken kenarlar zıplamaz. Texture'ı PixelArtSprites3D.gd verir.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// Mipmap'li filtre: yandan/açılı görülen yüzeylerde (yan duvar, zemin, tavan) çizim pikselleri ekran
// pikselinden küçülür; mipmap yoksa bu yüzeyler kayarken kıpırdar. Texture'ın Import ayarında
// Mipmaps → Generate açık olmalı (kapalıysa bu filtre düz linear gibi davranır, zararı yok).
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Bu değerin altındaki saydamlık kesilir (Sprite3D'deki Alpha Cut = Discard gibi).
uniform float alpha_scissor_threshold : hint_range(0.0, 1.0) = 0.5;
// Büyük = daha keskin kenar (1 = tam bir ekran pikseli yumuşatma).
uniform float sharpness : hint_range(0.5, 4.0) = 1.0;

void fragment() {
	vec2 size = vec2(textureSize(texture_albedo, 0));
	vec2 texel = UV * size;
	vec2 seam = floor(texel + 0.5);
	vec2 width = max(fwidth(texel), vec2(0.00001)) / sharpness;
	texel = seam + clamp((texel - seam) / width, -0.5, 0.5);
	vec4 color = textureGrad(texture_albedo, texel / size, dFdx(UV), dFdy(UV));
	ALBEDO = color.rgb * COLOR.rgb;
	ALPHA = color.a * COLOR.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor_threshold;
}
