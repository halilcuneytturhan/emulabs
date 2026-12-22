# EmuLabs

EMU karakterleriyle (Emo) yün/peluş temalı 3D parti mini oyunları. Mobil uygulama; ilk hedef iOS (App Store).

- Motor: **Godot 4.7.2** (GL Compatibility). Bütün sahneler `scripts/` içindeki GDScript ile çalışma anında kurulur; giriş `main.tscn` → `scripts/main.gd`.
- Dışa aktarma ayarları: `export_presets.cfg` — iOS (paket `com.emulabs.minioyunlar`, iOS 15+, Takım Kimliği henüz girilmedi) ve Android (imzalama anahtarı sende).
- Yazı tipi: Baloo 2 (`fonts/`, OFL lisansı).

## Çalıştırma

```
godot --headless --import          # ilk açılışta / yeni class_name sonrası
godot                              # oyunu aç
godot --headless --check-only -s scripts/X.gd   # derleme kontrolü
```

Ekran görüntüsü testi (sanal ekranla):

```
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --resolution 1280x720 -- --shot=<klasör> --mode=<mod>
```

`--mode`: oyun kimliği (ör. `mizrak`, `makasci`, `futbol`), `party`, `winner`, `walk`, `shop`, `ui2`, `previews`.

## İçerik

- **20 mini oyun** (`scripts/game_*.gd`, liste ve tanıtım metinleri `scripts/minigames.gd`): Mızrak Savaşı, Sökülen Karolar, Dönen Şiş, Makara Rallisi, Minder Kralı, Düğme Avı, Yumak Futbolu, Yün Parkuru, Ponpon Savaşı, Makasçı Kim?, Yumak Kulesi, Kalkan Kapmaca, Yumak Boling, İp Atlama, Pasta Yığma, Saklambaç, Yumak Savaşı, Hafıza Düğmeleri, Sıcak Yumak, Renk Kapma.
- **Parti modu**: dönen oyun çarkı (`roulette.gd`) → tanıtım ekranı (`game_intro.gd`) → oyun; 3 tur; sonunda şampiyon ekranı (`winner.gd`).
- **Karakter**: `fighter.gd` (gövde fizikli, uzuvlar animasyonlu, nakavtta bez bebek), görünüm `plush.gd`.
- **Mağaza**: `shop.gd` (katalog, kendi markalarımız), `shop_ui.gd`. Nadirlik: NADİR, EPİK, EFSANE, İKON, MİTİK.
- **Profil / rütbe / klan**: `profile.gd` (user://profile.cfg), `rank.gd`; klan ve liderlik online (Supabase) ya da, kurulu değilse, yerel.
- **Arayüz**: `ui.gd` (marka renkleri), `hud.gd` (oyun içi skor, joystick, butonlar).
- **Madalyalar**: her oyunun üç koşulu (`minigames.gd` INTRO) oyun sonunda o oyunun `_medal_tier()` işleviyle kontrol edilir (`medals.gd`). Altın 60, gümüş 40, bronz 25 elmas; her oyunun en iyi madalyası profilde saklanır ve tanıtım kartında yeşil onayla gösterilir.
- **Açılış**: `splash.gd`. Logo `assets/logo_mark.png` değiştirilmeden üç katmana ayrılmıştır (`assets/splash/`): EMU, yeşil yay, LABS. Etrafında oyun nesneleriyle dönen çark, altında karakterler ve yükleme çubuğu var (EMU uygulamalarının ortak düzeni).
- **Ses**: efektler kodla üretilir (`sfx.gd`). Müzik `assets/audio/menu_loop.ogg` (menü) ve `oyun_loop.ogg` (oyun), `python3 tool/make_music.py` ile üretilir (dış ses dosyası/lisans yok).

## Kurallar

- Telif: başka oyunların adı, karakterleri, haritaları, görselleri kopyalanmaz. Mağaza markaları bize özgüdür (MAISON YUMAK, CASA GOMITOLO, MAKARA, ILMEK ATELIER, DİKİŞ ROMA, PAMUK & CO, KEÇE TOKYO, TAÇ KRONOMETRE); gerçek marka adı/logosu kullanılmaz.
- Gerçek parayla satış yok; elmaslar oyunla kazanılır.

## Online

Supabase tabanlı: anonim giriş, hızlı eşleşme, arkadaşlarla oda kodu, klan, liderlik. Şema ve kurulum adımları: [`backend/README.md`](backend/README.md). Ayar dosyası yoksa online kapalıdır ve "Botlara karşı" çalışır.
Online partide herkes sunucunun seçtiği aynı 3 oyunu oynar ve sonuçlar karşılaştırılır; maç içi canlı hareket eşitlemesi yoktur.

## Test

```
tests/run.sh          # birim testleri (ekran gerekmez)
tests/run.sh smoke    # 20 oyunu başlatıp bitiş akışını dener (xvfb gerekir)
```

`GODOT=/yol/godot` ile Godot yolu verilebilir. `--mode=smoke`, `--mode=online`, `--mode=polish`, `--mode=splash`, `--mode=layout` ekran görüntüsü modlarıdır (`layout`, `--resolution 1560x720` / `1280x960` ile uzun telefon ve tablet oranlarını dener).

Denge ölçümü (oyuncu da bot oynar; kazanma ve madalya dağılımı):

```
BAL_ONLY=pasta,ip BAL_RUNS=8 godot --headless --fixed-fps 60 -- --shot=/tmp/x --mode=balance
```

## Sıradaki işler

- Online: maç içi canlı çok oyunculu (fizik/durum eşitleme) için sunucu katmanı.
- Gerçek iPhone'da deneme ve App Store gönderimi: Codemagic ile (Mac gerekmez), adımlar `codemagic.yaml` başında.

`assets/referans/`: mağazadaki orijinal karakter tabloları (referans görseller).
