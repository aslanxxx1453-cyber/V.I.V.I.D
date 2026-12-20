# Project: V.I.V.I.D. — Dreamers

> Tam tasarım belgesi: `docs/GDD.md` (v4.2.2). Hikâye, sahne akışı, geçiş efektleri veya ses detayı gerektiğinde ÖNCE oraya bak.
> **Öncelik:** GDD'de eksik veya hatalı kısımlar var. CLAUDE.md ile GDD çelişirse **CLAUDE.md doğrudur**, ona göre ilerle. GDD'de eksik/belirsiz bir şey görürsen Aslan'a sor. (Örnek: Ep 3 Faz 2'de ölünce GDD "Faz 1'in başından" der, doğrusu CLAUDE.md'deki "Faz 2'nin başından".)
> Diyagramlar: `docs/images/uml_class_diagram.png`, `docs/images/flow_chart.png`, `docs/images/core_loop.png`, `docs/images/gantt_schema.png`

## Oyun Özeti
- **Tür:** 2.5D anlatı odaklı macera + gerçek zamanlı bulmaca + her rüyada değişen aksiyon türü. Tema: Dreamcore (liminal mekânlar, şirket entrikası, bilinçaltı sürrealizm).
- **Hikâye:** Dilara (28), annesi Gözde'nin holdingini ele geçirmek için kasadan bulduğu V.I.V.I.D. cihazıyla aile üyelerini gerçek dünyada bulmacalarla uyutur, rüyalarına girip içlerindeki tezahürleri yener ve devir belgelerini imzalatır.
- **Yapı:** 3 bölüm. Her bölüm: Hub (Dilara'nın odası) → Gerçek dünya bulmacası → Rüya → Çözüm (taksi + imzalı belgeler).
  - **Ep 1 — Atahan:** Daire → TV statiği → Metro rüyası, boks (Zenta Woman vs. Popsie Man)
  - **Ep 2 — Halil:** Gece kulübü → Dikey arcade platformer (fıçılar, ritim zıplama, şeker sayacı)
  - **Ep 3 — Gözde:** Holding ofisi → Steampunk kafa (Faz 1 bulmaca) + Makine-Ejderha Gözde (Faz 2 boss platformer) → Final cutscene
- **Platform:** PC (Windows). **Teslim:** 27 Aralık 2026.
- **Ekip:** Aslan Gül (yazılım; Claude ile çalışan kişi), Rüzgar Balcı (sanat/UI/cutscene), Ömer Osman Bağcı (oyun tasarımı/level/ses/PM).

## Teknoloji
- Godot 4, GDScript (statik tipli yaz: `var move_speed: float = 3.0`), Git/GitHub.
- Gerçek dünya: dokulu 3D ortam + pixel art karakterler `AnimatedSprite3D` (billboard/plane).
- Godot MCP bağlı (`.mcp.json`): projeyi çalıştırmak ve debug çıktısını okumak için kullan.

## Mimari (GDD'deki UML'e uy, sınıf adlarını değiştirme)
| Sınıf | Taban | Görev |
|---|---|---|
| `LevelManager` | Node — **Autoload** | Merkez. `current_episode`, `is_in_dream`, `current_dream_path`. `load_dream_scene()`, `play_transition()`, `show_lose_screen()`, `restart_dream()`, `return_to_reality()`. Dream controller'ları başlatır, lose/restart sinyallerini alır. |
| `PlayerInventory` | Node | GÖRÜNMEZ boolean envanter (UI yok). `combine_ep1_items()`, `check_requirement(req_key)`, `reset_episode_flags()`. Sahne değişince kaybolmamalı → autoload olarak tutulması önerilir (mevcut projede nasılsa onu koru, değilse sor). |
| `PlayerMovement25D` | CharacterBody3D | Path üzerinde hareket. `path_follow_ref: PathFollow3D`, `sprite_3d: AnimatedSprite3D`. `move_along_route(input_x)`, `set_dream_costume(episode_id)`. Z ekseni oyuncu kontrolünde DEĞİL. |
| `PlayerInteraction` | Node3D | `interact_area: Area3D` ile yakındaki `InteractableObject`'i bulur, `E` ile `try_interact()`. Envanter bayraklarını okur/yazar. |
| `InteractableObject` | Area3D | `object_id`, `required_flag`, `grants_flag`, `empty_message`. `interact()`, `show_highlight()`, `hide_highlight()`. Yaklaşınca vurgulanır. |
| `TargetNPC` | InteractableObject | `target_name`, `is_conscious`, `dream_scene_path`. `neutralize_target()` → `trigger_dream_transition()` → LevelManager. |
| `BoxingDreamController` | Node2D | Ep1. `player_hp`, `boss_hp`, `dodge_state`. `dodge_left/right()`, `counter_punch()`, `on_player_defeated()`. |
| `PlatformerDreamController` | Node2D | Ep2. `candy_meter`, `foam_height`. `spawn_barrel()`, `on_barrel_hit()`, `check_top_reached()`, `trigger_abrupt_wakeup()`. **UML'den sapma:** ritim tier'ı oyuncunun değil fıçının özelliği → `rhythm_jump_tier` ve `execute_rhythm_jump(tier)` `Barrel.gd`'de (bkz. Rüya 2 kuralları). |
| `BossDreamController` | Node2D | Ep3. `current_phase`, `boss_stamina`. `start_phase_two()`, `deplete_boss_stamina()`, `on_player_died()`. **UML'den sapma (14 Ara):** Faz 1 dişli sabotajı yerine mektup konveyörü oldu → `sabotaged_gears` / `interact_gear_mechanism()` yok; Faz 1 kuralları `MailPhase.gd`'de (`DepartmentMachine`, `DepartmentButton`, `Letter`). |

**İletişim kuralı:** Dream controller'lar, interaction ve inventory birbirini doğrudan çağırmaz; LevelManager ve sinyaller üzerinden haberleşir.

## Bayraklar (PlayerInventory) — isimler sabit
- **Hub (her bölüm):** `has_vivid_device` (V.I.V.I.D. masada durur; almadan odanın kapısı açılmaz, her bölüm başında sıfırlanır)
- **Ep 1:** `has_ether`, `has_towel`, `has_soaked_towel` (eter + havlu arka planda birleşir)
- **Ep 2:** `has_drink`, `is_guard_distracted`, `has_vip_sedative`
- **Ep 3:** `has_fake_pills` (**bölüm başında true**), `are_docs_requested` (19 Ara: kapıdaki Gözde ile ilk konuşma; ofisteki diğer etkileşimler bundan sonra açılır), `has_meeting_docs`, `are_docs_rejected`, `has_table_docs_1`, `has_table_docs_2`, `has_table_docs_3`, `are_docs_delivered`, `are_pills_swapped` (18 Ara: fotokopi çıktı, `are_docs_copied` kaldırıldı). Akış: sekreterden belgeler `has_meeting_docs` → kapıdaki Gözde beğenmez (`consumes_required_flag`) `are_docs_rejected` → toplantı masalarından belgeler `has_table_docs_1/2/3` → Gözde'ye teslim (`required_flags`) `are_docs_delivered`, ilaçlarını ister → sekreterden ilaçları alıp değiştir `are_pills_swapped` → `FlagSwitch` ayaktaki Gözde'yi gizler, masanın sonunda oturan Gözde'yi gösterir (`show_nodes`) → oturan Gözde `TargetNPC` (`are_pills_swapped`) → rüya.
- Yeni bayrak eklemeden önce GDD'yi kontrol et; gerekiyorsa ekle ve bu listeyi güncelle.

## Kontroller (Input Map aksiyon adlarıyla kullan, tuşu koda gömme)
- **Gerçek dünya:** A/D veya ok tuşları → path boyunca sol/sağ; `E` → etkileşim
- **Rüya 1 (boks):** A/D → sola/sağa kaçın; Space veya sol tık → counter jab
- **Rüya 2 (platformer):** A/D → yatay; Space → sabit yükseklikte zıplama (her basamak zıplanarak çıkılır, fıçı üstünden atlanır). Ritim göstergesi YOK; ritim fıçılarda.
- **Rüya 3 (boss):** Faz 1 A/D ile kafanın içinde yürüme + `E` basılı tutarak departman butonu; Faz 2 2D platform hareketi + zıplama, `move_down` (S, ↓) ile kırılabilir platformdan aşağı inme

## Kazanma / Kaybetme
- Her rüyada kaybedince **ortak lose screen + restart** akışı (Milestone 1 şartı: tek, yeniden kullanılabilir sistem). Ortak "lose sting" sesi çalar.
- Rüya 1: Dilara HP 0 → baştan. Popsie Man HP 0 → kazan.
- Rüya 2: fıçıya değerse (her yerde) VEYA köpükte nefes süresinden uzun kalırsa VEYA tepeye sayaç dolmadan ulaşırsa → baştan. Sayaç doluyken Halil'e ulaşırsa → köpük ekranı kaplar → kazan.
  - **Rüya 2 kuralları (GDD'yi düzelttik, 2 Ara):** Platform zikzak merdivenlerden oluşur (altta Start, tepede Halil). Her zikzak kolunun tepesinin dışında bir varil atıcı (`BarrelThrower`) var; atıcı kolun 0. basamağı sayılır. Fıçılar rastgele renkte gelir ve rengine göre seker: Yeşil=1, Sarı=2, Kırmızı=3 basamak; hız renk başına ayarlanır (saniyede basamak, eşitken hepsi aynı hızda iner). Atlanan basamaklarda duran Dilara'ya değmez. Kolun dibinde kenardan düşer, zararsız olur, solup kaybolur. Tüm atıcılar baştan itibaren bağımsız ve aynı anda çalışır; her atıcının kendi `max_barrels` sınırı var (varsayılan 2): sınır dolmamışken atışlar arası rastgele bekleme, doluyken bir fıçısı kaybolduğu an hemen yenisi. Basamaklar tek yönlü (alttan zıplayarak geçilir). (8 Ara) GDD'deki "drinks" = fıçılar (ayrı içki objesi yok).
  - Şekerler basamaklara dağılı; sayacı doldurmak için hepsi değil belli bir sayı yeter (`@export`). Köpük aşağıdan yükselir, hızı zamanla artar; içinde nefes süresi kadar kalınabilir (ekran kararır, ses yok), süre dolunca ölüm. Kamera Dilara'yı dikey takip eder.
- Rüya 3: Faz 2'de ölürse → **Faz 2'in başından** restart. Gözde stamina 0 → kazan.
  - **Rüya 3 Faz 1 kuralları (GDD'yi düzelttik, 14 Ara — GDD'deki "dişli/kol sabotajı" yerine bu geçerli):** Dilara Gözde'nin kafasının içinde yürür. Aşağıda mektupları ileri taşıyan bir konveyör makinesi var; başında renkli mühürlü mektupların düştüğü bir dağıtıcı, sonunda bir kâğıt öğütücü. Konveyörün üstünde sırayla 3 departman makinesi durur: **İletişim, Finans, Bilim**. Her departmanın bir rengi var ve sadece o renkteki mektubu içine çeker; çektiğinde üstündeki departman amblemi bir kez parlayıp söner. Mektuplar zamanla daha sık gönderilir.
  - Departman başına 1 buton var (toplam 3). Butona **basılı tutulduğu sürece** o makine çalışmaz, mektubu çekemez; bu sürede makinenin amblemi kırmızı yanıp söner.
  - **Sinir barı:** öğütücüye ulaşan her mektup barı artırır ve ekranı kısa titretir; bir makinenin çektiği her mektup barı düşürür. Bar dolunca Faz 2'ye geçilir. Faz 1'de kaybetme yok.
  - **Rüya 3 Faz 2 kuralları (15 Ara):** Kamera sabit, tüm arena tek ekranda. Altta boydan boya masa (kırılmaz zemin), sağda ve solda 1'er kırılabilir platform. Arkada Gözde'nin gövdesi, iki pençesi gövdeden ayrı hareket eder. Dilara saldıramaz, sadece kaçar (Rüya 2 zıplaması: Space erken bırakılınca kısalır). Her saldırıya değmek = anında ölüm.
  - Saldırılar rastgele, aynı saldırı art arda gelmez. Her saldırıdan önce uyarı var:
    - **Aşağı vurma:** pençe kendi tarafındaki rastgele bir sütunun üstüne yükselip titrer, sonra masaya iner. O sütundaki platformu kırar (sağ pençe sağdakini, sol pençe soldakini); platform bir süre sonra geri gelir. Masaya çarpınca saldırı biter.
    - **Yatay savurma:** pençe kendi tarafındaki ekran kenarına gidip 90° dönerek yatay durur, rastgele bir katın hemen üstünden diğer kenara savrulur. Platformlara çarpmaz. Zıplayarak veya kat değiştirerek kaçılır.
    - **Ateş topu:** ejderhanın başının yanında ünlem çıkar, ağzından masaya ateş topu atar. Masa boydan boya bir süre yanar, yanarken değen ölür. Ateş topunun kendisi de öldürür.
    - Pençeler zararsızken (yerinde beklerken, uyarı sırasında, dönerken) kararmış durur; saldırdığı an normal rengine döner.
  - **Stamina:** her saldırı Gözde'yi yorar (saldırı başına `@export` miktar), stamina barı ekranda. 0 → Gözde bayılır → kazan.
  - **3 aşama (16 Ara):** yorgunluğa göre aşama 1 → 2 → 3; her aşamanın saldırı aralığı, aynı anda en fazla saldırı sayısı ve pençe hız çarpanı `@export`.
  - **Adillik:** en az bir platform hep güvenli kalır. Ateş topu iki platform da kırıksa (veya kırılacaksa) gelmez; ateş varken pençe son güvenli platforma inmez. Ateş saldırısı top masaya çarpınca biter, masa yanarken diğer saldırılar sürer.

## Geçişler ve Cutscene'ler
- Temel geçiş: siyah ekran + zamanlı opaklık, kamera zoom, ışık flaşı, ses. (Beyin dalgası UI'ı yapılmayacak.)
- Her bölümün uyanma, rüyaya giriş ve rüyadan çıkış efekti FARKLI; detaylar `docs/GDD.md` §4.2'de. Uygularken oradaki sıraya birebir uy.
- İçsel monolog minimum; psikolojik bozulma seslerle anlatılır (etkileşim sesleri: `InteractableObject` grant/locked/empty_sound, çanta sesi `HubController` bölüme göre). Gölge gülümsemesi, el titremesi gibi süslemeler teslimden sonra (itch.io öncesi), şimdilik kapsam dışı.
- Hub'ın her bölümdeki farkları (Atahan fotoğrafında kırmızı X, kapalı çantada "Nothing here" vb.) `current_episode`'a göre kurulur.

## Takvim (Aslan — yazılım)
| Hafta | Tarih | İş |
|---|---|---|
| W9–W10 | 9–22 Kas | Gerçek dünya mekanikleri (path, etkileşim, bayraklar) — ✅ bitti (26 Kas) |
| W11 | 23–29 Kas | Rüya 1 (boks) — ✅ bitti (2 Ara) |
| W12 | 30 Kas–6 Ara | Rüya 2 (platformer) — ✅ bitti (8 Ara) |
| W13 | 7–13 Ara | Rüya 3 (boss) — ✅ kodu bitti (17 Ara) |
| W14 | 14–20 Ara | Cutscene render + motor entegrasyonu — ✅ kod tarafı bitti (17 Ara): ortak giriş/çıkış geçişleri, hub uyanışı, kapı çıkışı; videolar Rüzgar'da |
| W15 | 21–27 Ara | Ana menü, UI entegrasyonu, final build — ✅ menüler, kayıt, çeviri kodu bitti (17 Ara); görünüm Rüzgar'da |

Milestone 0 hedefi: Ep 1 gerçek dünyası (path → etkileşim → bayrak kontrolü → rüyaya geçiş) uçtan uca çalışmalı. ✅ **Tamamlandı (26 Kas 2026).**

## Durum (son güncelleme: 19 Ara 2026)
> **(17 Ara) Kod donduruldu:** final GDD teslim edildi, yeni özellik kodu yazılmıyor. Kalan işler editörde (sahne kurulumu, ses/görsel bağlama, Gözde'nin ofisi mevcut script'lerle). Kod değişikliği sadece hata düzeltmesi için.
**Bitenler (Milestone 0):**
- Input Map: `move_left` (A, ←), `move_right` (D, →), `interact` (E). Autoload: `PlayerInventory` (üstte), `LevelManager`.
- `PlayerInventory.gd`: 10 bayrak, `set_flag/get_flag/check_requirement`, eter + havlu → ıslak havlu otomatik birleşir. Debug build'de bayrak değişimlerini Output'a yazar.
- `LevelManager.gd`: `load_dream_scene`, `play_transition` (kodla oluşturulan siyah fade), `show_lose_screen`, `restart_dream`, `return_to_reality`, `start_episode`.
- `PlayerMovement25D.gd`: PathFollow3D üzerinde hareket + isteğe bağlı dönüş yolu (`return_path_follow`, sola giderken kullanılır). Dilara'nın odası ve Atahan'ın evinde bağlı.
- `InteractableObject.gd`: "E" yazısıyla vurgu, bayrak verir/kontrol eder, `grant/locked/empty_message` (geçici Label3D mesaj). Her nesne bayrağını bir kez verir. (17 Ara) `required_flags`: ek şartlar, hepsi true olmalı (ör. Gözde'ye belge teslimi: `has_table_docs_1` + `_2` + `_3`); `consumes_required_flag` hepsini harcar. `TargetNPC`, `SceneDoor`, `InspectObject` da `has_requirements()` kullanır.
- `PlayerInteraction.gd`: alandaki en yakın nesneyi seçer, `interact` ile etkileşir.
- `TargetNPC.gd`: bayrak yoksa "(You can't do that.)" (varsayılan locked_message), varsa uyutur → `LevelManager.load_dream_scene()`.
- Atahan'ın evi (`Atahan_s HouseFinal.tscn`): Dolap → `has_towel`, EczaDolabı → `has_ether`, Atahan (koltuk) → `has_soaked_towel` ister → `MetroDream.tscn`.
- Hub (Dilara'nın odası, 27 Kas): ana sahne. `HubController.gd` (kök node) bölüme göre kapı hedefi / çanta mesajı ve sesi / pano görseli (`ep1-3_board_texture`) / kırmızı X'leri kurar. Masadaki V.I.V.I.D. → `has_vivid_device`; `SceneDoor.gd` kapısı bu bayrak olmadan açılmaz ("Bir şey unuttum."), açılınca `LevelManager.change_reality_scene()` ile Atahan'ın evine geçer. Pano `InspectObject.gd`: görseli ekranın ortasında panel olarak açar (kamera hareket etmez). Ana sahne artık `MainMenu.tscn`; oda `LevelManager.start_game()` ile açılır.

**Bitenler (W11 — Rüya 1):**
- Input Map: `dodge_left` (A, ←), `dodge_right` (D, →), `counter_punch` (Space, sol tık).
- `LoseScreen.gd`: ortak kaybetme ekranı, LevelManager kodla oluşturur. `show_lose_screen()` oyunu duraklatır → "Tekrar Dene" → `restart_dream()`. LevelManager `res://LoseScreen.tscn`'yi yükler; lose sting o sahnedeki AudioStreamPlayer'da (`lose_sting`).
- `LevelManager`: `change_dream_scene()` (rüya içinde sahne değiştirir, `current_dream_path`'i günceller; Ep 3 Faz 1 → Faz 2), `complete_episode()` (rüya kazanılınca → sonraki bölüm → Dilara'nın odası; Ep 3 sonrası jenerik → ana menü), `debug_register_dream()` (rüya sahnesi F6 ile açılınca), debug build'de rüyadayken F9 → lose screen.
- `BoxingDreamController.gd` (kurallar) + `BoxingDreamView.gd` (görüntü) + `BoxingDreamAudio.gd` (ses); ikisi de controller sinyallerini dinler. `MetroDream.tscn` sahnesi editörde kuruldu (placeholder ColorRect'ler). Rüzgar'ın sprite'ları `Popsie/Sprite` ve `Dilara/Sprite` AnimatedSprite2D'lerine; animasyon adları `BoxingDreamView.gd` başında.
- Hub kapısı Ep 2'de `Halil_s NightClub.tscn`'ye, Ep 3'te ofis sahnesine açılır (`HubController` → `ep3_target_scene`, ofis kurulunca seçilecek).

**Bitenler (W12 — Rüya 2):**
- Input Map: `jump` (Space).
- `PlatformerDream.tscn` (kök `HalilDream`): 4 zikzak kolu (`BarrelLane`), her kolda `BarrelThrower`, tek yönlü basamaklar, şekerler, Goal (Halil), Player, Foam, HUD. Kalıplar: `Barrel.tscn`, `Step.tscn`, `Candy.tscn`.
- `PlatformerDreamController.gd` (kurallar, renk/hız seçimi, şeker, nefes/köpük, kazan/kaybet), `BarrelThrower.gd` (zamanlama + `max_barrels` sınırı), `BarrelLane.gd` (yol), `Barrel.gd` (tween'siz durum makinesi), `DreamPlatformerPlayer.gd`, `Candy.gd`, `RisingFoam.gd`.
- Rüyalardan gelen "beklemeli" çağrılar `await` yerine Timer/Tween sinyaline bağlanır (sahne kapanınca yarım kalan coroutine hatası olmasın).
- **(10 Ara) Rüzgar'ın 16×16 tileset'ine geçildi:** Dünya gerçek piksel (1 tile = 16 px), büyütmeyi `Player/Camera2D` zoom'u yapar (şu an 2.4); sprite Scale'leri 1. Basamaklar `Ground` TileMapLayer'ına boyanır, collision + tek yön TileSet'te. Fıçı yolu her `BarrelLane`'in doğrudan çocuğu olan Marker2D'lerden okunur (yüksekliğe göre sıralanır; `exit_point` hariç; atıcının `launch_point`'i atıcının içinde kalmalı). Eski StaticBody2D+"Landing" basamak yapısı hâlâ çalışır. Kol eklemek/silmek kod gerektirmez (`Lanes` altına BarrelLane). Köpük de TileMapLayer (Foam'un içinde, collision kapalı, saydamlık Modulate ile).
- `Candy.gd` görünümü: `texture` → `random_textures` → Sprite2D sprite sheet'i (Hframes/Vframes, `sheet_frame` / `sheet_frame_count`). Sahnedeki şekerler `Candy.tscn` instance'ı.
- (16 Ara) Sesler `PlatformerDreamAudio.gd`: köpük altında müzik/ambiyans kısılır, efektler çalmaz; kazanınca köpük ekranı kaplar → `wakeup_cut` (kalp atışı + kırılan cam) → `dream_exit` (ani siyah ekran).
- `DreamPlatformerPlayer.gd` zıplaması yükseklik + süreden hesaplanır (`jump_time_to_peak`, `jump_time_to_descent`, `max_fall_speed`); `variable_jump` kapalı (tasarım: sabit yükseklik).

**Bitenler (Ep 1 geçişleri + lose screen, 9 Ara):**
- `DreamEntryTransition.gd`: TÜM bölümler için ortak rüyaya giriş (17 Ara, `TvDreamEntry.gd` buna birleşti). Adımlar Inspector'dan: kamera zoom (`zoom_target`), `start_sound`, bozulan sesler (`distorted_sounds`), ışık yanıp sönmesi (`flicker_overlay`), `end_sound`, `flash_color`, `black_hold` (ekran kapalıyken bekleme, ör. Ep 3 metalik yankı). Ep 1: TV zoom + statik + kanal sesi + beyaz. `TargetNPC.entry_transition` doluysa onu oynatır. `SceneIntro.gd`: sahne açılışında fade-in + giriş sesleri.
- (17 Ara) `DreamExitTransition.gd`: TÜM rüyalar için ortak çıkış. Controller'ların `dream_exit` alanı (boks, platformer, boss); kazanınca `DreamExitTransition.finish(dream_exit)`: ekran `flash_color`'a döner (`flash_time`, 0 = ani kesme) → `sounds` çalar, `hold_time` bekler → `cutscene` videosu (varsa, `ui_cancel` ile geçilir) → sonraki bölüm, hub. `dream_exit` boşsa düz geçiş. `BoxingDreamController.exit_cutscene` ve `PlatformerDreamController.wakeup_black_hold` kaldırıldı.
- Her rüya controller'ı `lose_image` export'u ile kendi lose screen görselini `LevelManager.lose_image`'e verir; sahne değişince sıfırlanır.

**Bitenler (W13 — Rüya 3):**
- Faz 1 script'leri yazıldı: `BossDreamController.gd` (Faz 1→2 geçişi: sarsıntı → `TransitionCamera` göze zoom → kararma → Faz 2 sahnesi), `MailPhase.gd` (dağıtıcı, konveyör, zorluk artışı, sinir barı), `DepartmentMachine.gd`, `DepartmentButton.gd` (basılı tut + ısınma: `overheat_time`, `cooldown_time`), `Letter.gd` (kalıp sahne `Letter.tscn`), `ShakeCamera2D.gd`, `BossDreamAudio.gd`. `DreamPlatformerPlayer.can_jump` (Faz 1'de kapalı).
- (15 Ara) Faz 2 script'leri yazıldı: `BossPhase.gd` (saldırı seçimi, uyarılar, isabet kontrolü, adillik kuralları yukarıda "Rüya 3 Faz 2 kuralları"nda, 3 aşama, `slam_at_player_chance`), `BossClaw.gd`, `BreakablePlatform.gd`, `BurningFloor.gd`, `BossFireball.gd`. Stamina ve kazanma/kaybetme `BossDreamController`'da. (17 Ara) Kazanınca (GDD'deki altın paralar yok): Gözde titrer, gövde + pençeler ekranın altına düşer (`BossPhase` "Çöküş" grubu) → `collapse_delay` → imzalı belge salınarak `document_landing`'e iner → değdiği an `dream_exit` (beyaz patlama → final cutscene).
- (15 Ara) **Fazlar ayrı sahne:** Faz 1 `GozdeDream.tscn`, Faz 2 ayrı sahne (ör. `GozdeBossDream.tscn`); ikisinin kökünde de `BossDreamController` (Faz 1'de `phase_one` + `phase_two_scene`, Faz 2'de `phase_two` bağlı). Geçiş `LevelManager.change_dream_scene()` ile; `current_dream_path` Faz 2 olduğu için ölünce Faz 2 baştan açılır. `dream_checkpoint` kaldırıldı. Faz 2 sahnesi F6 ile doğrudan test edilir.

**Bilinen / ertelenenler:**
- Yol noktaları ve etkileşim alanlarının konum/boyutları Rüzgar ile düzeltilecek — bunlara takılma, sadece çalışıp çalışmadığını kontrol et.
- Geçiş sistemleri hazır; bölüm sonu videoları (.ogv) gelince `DreamExit` node'larının **Cutscene** alanına konacak. Lose screen ve pause menüsü görünümü geçici (UI ekibi `LoseScreen.tscn` / `PauseMenu.tscn`).
- Sahneler (oda, rüya) kodla değil editörde kurulur; script'ler sadece sahnedeki node'ları `@export` ile kullanır. Script açıklamalarında "beklenen node yapısı" yazılır, "X.tscn" varsayılmaz; bir yapıyı sahne dosyası yapmak sadece Aslan'a öneri olarak sunulur (istisna: oyun sırasında kopyalanan kalıplar, ör. `Barrel.tscn`).
- Projede **physics interpolation açık**: koddan konumu birden değiştirilen node'larda `reset_physics_interpolation()` çağır, hareket ettiren tween'leri `TWEEN_PROCESS_PHYSICS` yap; yoksa node kayarak/ışınlanarak çizilir.
- Ses dosyaları `Assets/Sounds/` altında (Ömer). **Ses ve animasyon seçimi koda yazılmaz:** script her olay için `@export` AudioStreamPlayer / animasyon adı alanı açar, hangi sesin/animasyonun gideceğini Aslan/Ömer editörde seçer (örnek: `BoxingDreamAudio.gd`, `BoxingDreamView.gd`). Bus'lar: Master, Music, SFX. Pixel art sprite'ları aynı Scale'de (boks: 3.6, viewport 1152×648; Rüya 2: Scale 1 + kamera zoom). Görseller rüyaya göre `Assets/Sprites/MetroDreamAssets/`, `Assets/Sprites/PlatformDreamAssets/`.
- **Pencere modu Fullscreen + FPS tavanı (13 Ara):** Kenarlıksız Fullscreen'de çift ekran kartlı laptoplarda yüksek FPS'te (240) kareler düzensiz gelip görüntü titriyor. Exclusive Fullscreen titremeyi çözüyor ama açılışta donduruyor. Çözüm: `LevelManager.frame_rate_limit` (120) açılışta FPS'i ekranın yenileme hızının tam bölenine çeker (240→120, 144→72, 60→60). Project Settings'teki Max FPS bunun yerine geçmez, 0 kalsın. (17 Ara) Karar: FPS tavanı sabit kalır, Settings'e taşınmaz. 3D pixel art sprite'ları `PixelArtSprites3D` + `PixelArt3D.gdshader` (sahne başına bir node; texture'larda Mipmaps açık), gerçek dünya kamerası `Camera.gd` (interpolasyonlu takip).
- Etkileşim mesajları ekranın altında altyazı: `LevelManager.show_message()` → `SubtitleBox.gd` (UI ekibi `SubtitleBox.tscn` yapabilir). "E" yazısı nesnenin üstünde Label3D. Birleşen eşyalar için `InteractableObject.combined_message`.
- (17 Ara) **Çeviri:** `Translations.csv` (keys, en, tr; anahtar = metnin kendisi, sahne/koddaki hali). Godot bunu `Translations.en/tr.translation` olarak içe aktarır; Project Settings → Localization'a eklenir. Dil `GameSave.language` (varsayılan en, 20 Ara). Yeni bir metin (mesaj, buton yazısı) eklenince CSV'ye satır eklenmeli; Control'lerin yazısına `tr()` değil düz anahtar verilir (dil değişince kendileri çevrilir), altyazılar `SubtitleBox`'ta çevrilir.
- (17 Ara) **Hub uyanışı + kapı çıkışı:** `HubWakeUp.gd` (odada; bölüme göre alarm, siyah ekran beklemesi `black_hold`, açılma süresi `open_time`, açılış anı sesi `open_sound`; Ep 1 yavaş, Ep 2 alarm → kırılma → ani, Ep 3 anında). `SceneDoor`: `departure_sounds` (sırayla çalar), `departure_fade_time`, `departure_hold`. `LevelManager.request_fade_in(duration, black_hold)` + `fade_in_started` sinyali.
- (17 Ara) **Menüler + kayıt:** `GameSave.gd` (static, autoload değil; `user://save.cfg`): kalınan bölüm, açık bölümler, oyun bitti mi, ses, dil. `MainMenu.gd` (ana menü, editörde kurulan `MainMenu.tscn`; Start/Resume, Chapters, Credits, Settings ses+dil, Help, Exit; oyun bitince `throne_background`). `PauseMenu.gd` (Esc; LevelManager kurar, `PauseMenu.tscn` varsa onu kullanır; Restart: rüyada rüya baştan, gerçek dünyada sahne baştan + bayraklar sıfır). `Credits.gd` (`Credits.tscn`, kayan jenerik). Ep 3 bitince: final cutscene → jenerik → ana menü. `LevelManager`: `start_game()`, `go_to_main_menu()`, `show_credits()`, `MENU_SCENE_GROUP` (bu sahnelerde pause yok).
- (17 Ara) **Halil'in kulübü** (`Halil_s NightClub.tscn`, Rüzgar'ın sahnesi, yollar düzeltildi): Dilara VIP girişinin başında başlar. Güvenlik VIP'ye sokmaz → bardan (Halil'in yanından) içki `has_drink` → müşteriye dök (`consumes_required_flag`, müşteri "Güvenlik yok mu?!" diye bağırır) `is_guard_distracted` → `FlagSwitch.gd` güvenliği gizler, yolu kesen duvarı ve konuşma alanını kapatır (18 Ara: `show_nodes` / `enable_shapes` ile bayrakla node gösterip çarpışma da açabilir) → VIP'den sakinleştirici `has_vip_sedative` → Halil (`TargetNPC`) → `PlatformerDream.tscn`. Kulüp kıyafeti: Dilara'nın SpriteFrames'inde `idle`/`walk` kulüp görselleriyle. `ShadowAnimation.gd` gölgelerin seçili animasyonunu döngüyle oynatır, `Drinks.gd` masa içeceklerini rastgele seçer.
- Eski `CharacterMovement.gd` / `CharacterPathMovement.gd` sadece eski `Gözde's Office.tscn` iskeletinde kullanılıyor (silinmedi; ofis `PlayerMovement25D` ile kurulmalı).
- (18 Ara) **Öğretici:** `TutorialHint.gd` (CanvasLayer, sahneye konur): başlık + metin (+ görsel), oyunu durdurur, E/Space/Enter/Esc/tık ile kapanır; `only_once` ise `GameSave.seen_tutorials`'a yazılır, bir daha çıkmaz. `pause_game` kapalıysa ekranın altında `auto_hide_time` kadar görünür. `next_hint` ile zincir, `show_on_start` kapalıysa `show_hint()` sinyale bağlanır. Önerilen metinler `Translations.csv`'de (oda, 3 rüya + Faz 2).
- (18 Ara) Ayak sesi animasyona bağlı: `PlayerMovement25D.walk_sound` + `walk_step_frames` ("walk" animasyonu bu karelere gelince tek adım sesi çalar), Rüya 2 aynısı `PlatformerDreamAudio.walk_step_frames` (koşu animasyonu). Perde değişimi yok.

**Kaldığımız yer (19 Ara):** Son commit `720d92b` (öğretici kartları + Ep 3 ofis bayrakları, pushlandı). GDD v5.0 Final güncel (Ep 3 ofis akışı ve öğretici dahil); GDD'de güncellenecek bir şey kalmadı. UML (§6) ve akış şeması (§7) görselleri eski, Aslan en son Claude Desktop'ta düzelttirecek.
- **Aslan'ın not aldığı buglar var:** bir sonraki oturumda birlikte üstünden geçilecek (önce listeyi sor).
- **Bilinen bug (öğretici metinleri):** oda, `MetroDream`, `PlatformerDream`, `GozdeDream`, `GozdeBossDream` sahnelerindeki `TutorialHint` (CanvasLayer) **Text** alanları `Translations.csv`'deki anahtarlarla eşleşmiyor (metne "⏎" harf olarak girmiş, satırlar yanlış yerden bölünmüş, satır başı/sonu boşluk var) → çeviri çalışmıyor. Metin CSV'deki haliyle birebir olmalı (3 satır, Faz 1 2 satır, `\n` ile ayrılmış, boşluksuz). `GozdeDream` ve `GozdeBossDream`'de `only_once` test için kapalı, teslimden önce açılacak.
- **Gözde'nin ofisi:** Rüzgar `.tscn`'yi atınca kurulacak; kurulum tablosu: kapıdaki Gözde (empty_message) / sekreter belgeler `has_meeting_docs` / Gözde reddeder (consume) `are_docs_rejected` / masa 1-3 `has_table_docs_1-3` / Gözde teslim (`required_flags`) `are_docs_delivered` / sekreter ilaçlar (`has_fake_pills` consume) `are_pills_swapped` / `FlagSwitch` (ayaktaki Gözde gizle, oturan göster) / oturan Gözde `TargetNPC` → `GozdeDream.tscn`. Aynı noktadaki Gözde etkileşimleri `FlagSwitch` ile sırayla açılıp kapanır.
- Teslimden önce: `GozdeBossDream` `max_boss_stamina` (test için 1) geri alınacak, PS5 yer tutucu belge görseli değişecek.

**Sıradaki adım (editör işleri, kod yok):**
1. Gözde'nin ofisi: mevcut script'lerle (`InteractableObject` + `required_flags`, `TargetNPC`, `DreamEntryTransition` siyah + metalik yankı, `SceneIntro` asansör zili + ofis uğultusu). Ep 3 akışı yukarıda "Bayraklar"da (masa sayısı 3; değişirse `PlayerInventory`'ye bayrak eklenir). Yeni mesajlar `Translations.csv`'ye eklenir.
2. Hub: `HubController.ep3_target_scene` = ofis sahnesi, `WakeUp` sesleri, kapı `departure_sounds`.
3. Her rüyada `DreamExit` ayarları + cutscene videoları; Ep 2 kulübünde `DreamEntry` (ışık yanıp sönmesi).
4. Project Settings → Localization → Translations: `Translations.en/tr.translation`.

## Kod Kuralları
- **Dosya/klasör adları:** Mevcut dosya ve klasörlerin adlarına dokunma (`Atahan_s House.tscn`, `Character PNG_s/` vb. olduğu gibi kalır). Yeni oluşturulan dosya/klasörler mevcut projedeki gibi `PascalCase` olur ama boşluk, alt çizgi ve özel karakter içermez (`PlayerInventory.gd`, `LevelManager.gd`, `MetroDream.tscn`).
- `class_name PascalCase` (dosya adıyla aynı). **İstisna:** autoload olarak eklenen script'lerde (`LevelManager`, `PlayerInventory` vb.) `class_name` kullanılmaz; autoload adı zaten global erişim sağlar ve aynı isimde `class_name` çakışma hatası verir. Değişken, fonksiyon ve sinyal adları `snake_case`; sinyaller geçmiş zaman (`target_neutralized`, `dream_lost`).
- Kod tanımlayıcılarında Türkçe karakter kullanma (`gozde`, `dilara`); oyundaki metinlerde kullan.
- `get_node("../../X")` ile uzak node erişimi yok; `@export`, grup veya sinyal kullan.
- Ayarlanabilir değerler (`move_speed`, HP, ritim süreleri) `@export`; Ömer dengeleme yapacak.
- `.tscn` dosyalarını Aslan açıkça istemedikçe düzenleme (bkz. **Çalışma Modu**). Sanat/ses dosyalarını silme, taşıma.
- Mevcut proje yapısı ile bu dosya çelişirse mevcut kodu bozma: farkı bildir ve sor.

## Çalışma Akışı
1. İşe başlamadan önce ilgili GDD bölümünü oku ve kısa plan sun.
2. Değişiklikten sonra projeyi MCP ile çalıştır, debug çıktısında hata kalmadığını kontrol et.
3. Çalışan her adımdan sonra açıklayıcı mesajla commit öner.

## Çalışma Modu
- **Kod dosyaları (`.gd`) senin işin:** Script'leri sen yaz ve düzenle.
- **Her değişiklikten sonra kısa açıklama:** Hangi dosya, ne eklendi, neden.
- **Editör işleri Aslan'ın:** Node ekleme, script bağlama, Inspector ayarları, Path3D çizme, sinyal bağlama ve Proje Ayarları (Input Map aksiyonları, Autoload kaydı) gibi işleri kendin YAPMA. Aslan'a numaralı adımlarla tarif et: hangi sahne, hangi node, hangi ayar, hangi değer.
- **"Yaptım, kontrol et" denince:** İlgili `.tscn` / `.gd` / `project.godot` dosyalarını oku. Tarif ettiğin adımlarla karşılaştır, hataları ve eksikleri tek tek söyle. Düzeltmeyi yine Aslan'a tarif et.
- **`.tscn` dosyaları:** Aslan açıkça istemedikçe düzenleme. Bu kural MCP araçlarıyla sahne/node oluşturma (`create_scene`, `add_node`, `save_scene` vb.) için de geçerli.
- **`project.godot`:** Sadece kontrol için oku. Godot editörü açıkken bu dosyayı ASLA düzenleme. Editör, açılışta yüklediği ayarları kaydederken dosyanın üzerine yazar ve senin değişikliğin kaybolur. Input Map ve Autoload değişikliklerini her zaman Aslan'a editör üzerinden tarif et.

## Açık Sorular
- [ ] `PlayerInventory` autoload mı, yoksa oyuncuya bağlı node mu? autoload
- [ ] Kayıt/yükleme sistemi olacak mı (bölüm seçimi, checkpoint)? olacak hangi bölümdeysek (bölüm seçimi olsun.)
- [ ] Rüyalardaki saldırılar her rüyada random mu çalışacak? evet boksörün vuruşları da, varillerin düşme sırası da, Faz 1 basmamız gerekenler, Faz 2 boss hareketleri de random olucak.
- [ ] Ana menü ve pause menü olucak mı? evet olucak. Ana menüde "Start/Resume, Chapters, Credits, Settings(Ses kapat/aç, dil(inglizce, türkçe)), Exit ve Help" buttonları olucak. Pause menüde "Resume, Restart, Settings(sadece ses), Main Menu" buttonları olucak.
- [ ] 3. Rüyanın Faz 1' inde kaybedebiliyor muyuz? Kaybedebiliyorsak kaybedince ne oluyor? Kaybetme yok; sinir barı tamamlanınca ikinci faza geçilir. (14 Ara) Bar artık öğütülen mektupla dolup çekilen mektupla düşüyor, ayrıntılar "Rüya 3 Faz 1 kuralları"nda.