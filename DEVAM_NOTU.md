# EMU Mini Oyunlar (EMU Labs): Devam Notu

Yeni oturuma başlamadan önce bu dosyayı oku: yapılanlar, kararlar ve sıradaki işler burada.
Bu dosyada yazılı olan hiçbir şey silinmez; değişen durumlar güncellenir, yeni işler eklenir.

Son güncelleme: 18 Aralık 2026 (denge düzeltmeleri sonrası)

---

## Proje özeti

- **Motor:** Godot 4.5 (GL Compatibility), GDScript. Sahneler çalışırken koddan kurulur. Betikler `scripts/`, testler `tests/`.
- **Yön:** Yalnız yatay (sensör yatay). Görüntü alanı 1280x720, `canvas_items` + `expand`.
- **Marka:** EMU Labs. Krem örgü zemin; renkler: pembe `f56fae`, mavi `2aa5ee`, turuncu `f08a2e`, yeşil `22cc6e`, lacivert `322e4d`.
- **İçerik:** 18 mini oyun, 3 oyunluk parti modu, mağaza (kendi markalarımız), profil/rütbe/klan, Supabase online (kurulum bekliyor).
- **Kural (telif):** Başka oyunların adı, karakterleri, haritaları ve görselleri kopyalanmaz. Gerçek marka adı ve logosu kullanılmaz. Mağaza markaları bize özgüdür: MAISON YUMAK, CASA GOMITOLO, MAKARA, ILMEK ATELIER, DİKİŞ ROMA, PAMUK & CO, KEÇE TOKYO, TAÇ KRONOMETRE.
- **Gizli bilgi:** Supabase anahtarı yalnız git'e girmeyen `online_config.cfg` dosyasında durur, depoya konmaz.

## Çalıştırma ve test

```
tests/run.sh          # birim (160 kontrol) + fizik (20 kontrol) testleri, ekran gerekmez
tests/run.sh smoke    # 18 oyunu başlatıp bitiş akışını dener (xvfb gerekir)
```

Geliştirici modları (`-- --shot=<klasör> --mode=<mod>`):
- `smoke`: tüm oyunlar baştan sona.
- `previews`: her oyundan önizleme karesi (`SMOKE_ONLY=id1,id2` ile süzülür).
- `splash`: açılış ekranı kareleri.
- `layout`: menü, mağaza, tanıtım kartı ve oyun içi ekran. `--resolution 1560x720` uzun telefon, `--resolution 1280x960` tablet oranı içindir.
- `balance`: denge ölçümü. Oyuncu da bot oynar; kazanma ve madalya dağılımı yazılır.
  `BAL_ONLY=pasta,ip BAL_RUNS=8 godot --headless --fixed-fps 60 -- --shot=/tmp/x --mode=balance`
- Diğerleri: oyun kimliği, `party`, `winner`, `walk`, `shop`, `ui2`, `fx`, `online`, `polish`.

CI: `.github/workflows/godot-tests.yml`, `tests/run.sh` dosyasını çalıştırır.

---

## Yapılanlar (eskiden yeniye)

### İlk sürümler (Flutter denemesinden Godot'ya)
- Flutter denemesi kaldırıldı, Godot 4 projesi köke taşındı.
- Yün shader, pelüş karakterler, aktif ragdoll, 3D arena, dokunmatik kontroller kuruldu.
- Mini oyunlar sırayla eklendi: Mızrak Savaşı, Minder Kralı, Düğme Avı, Sökülen Karolar, Dönen Şiş, Makara Rallisi, Yumak Futbolu (2'ye 2), Yün Parkuru, Ponpon Savaşı, Makasçı Kim?, Yumak Kulesi, Kalkan Kapmaca.
- Parti modu: Online / Arkadaşlarla / Botlara Karşı, her turdan önce dönen oyun ruleti, oyun tanıtım ekranı, parti sonunda şampiyon ekranı (kürsü, taç, konfeti).
- Mağaza: EMU moda evleri; şapka, gözlük, kolye, saat ve ayakkabı; 3D dene-gör. Nadirlikler: NADİR, EPİK, EFSANE, İKON, MİTİK. Kıyafetler oyunda ve şampiyon ekranında görünür.
- Arayüz: Baloo 2 / Fredoka yazı tipleri, analog joystick (hassasiyet, boyut, ölü bölge, serbest konum ayarları), rütbe ve klan sistemi.

### Düzeltmeler ve online
- Mızrak atış balistiği, sünger ve karakter patlaması düzeltildi. Patlayan karakterin bedeni yerde kalır, içinden yün çıkmış gibi görünür.
- Futbol mekanikleri kolaylaştırıldı.
- Herkes yalnız satın aldığı ve kullandığı karakteri görür.
- "PATLADI" yazısı küçültüldü, skor tablosundan uzağa alındı.
- Online (Supabase): anonim giriş, hızlı eşleşme, arkadaşlarla oda kodu, klan, liderlik. Şema ve kurulum `backend/README.md` dosyasında.
- Premium arayüz cilası; klan amblemi düzeltildi.
- Tanıtım ekranı başka bir oyunun tasarımına benzemesin diye özgün tasarıma çevrildi.
- Saat markaları çeşitlendi: Rolex benzeri saat TAÇ KRONOMETRE, Seiko benzeri saat KEÇE TOKYO oldu; Patek benzeri saat MAKARA'da kaldı.
- Tanıtım ekranında "Oyuncular bekleniyor" yazısı ve sayaç sabit yere alındı, çakışma yok.

### 6 yeni oyun ve renkler
- Yumak Boling (`boling`), İp Atlama (`ip`), Pasta Yığma (`pasta`), Saklambaç (`saklambac`), Yumak Savaşı (`yumaksavasi`), Hafıza Düğmeleri (`hafiza`).
- Fizik testleri: `tests/physics_tests.gd`.
- Fizik dersleri: `continuous_cd` hızlı topları durduruyordu, kapatıldı. Fırlatılan toplarda `linear_damp_mode = REPLACE`, `linear_damp = 0`.
- Renkler canlandırıldı: ortam ışığı, pozlama ve doygunluk ayarlandı; çok beyaz yün yüzeyler renklendirildi.

### Açılış ekranı (splash)
- Kullanıcı isteğiyle birkaç tur değişti. Son hâl EMU Açık Artırma'nın açılış düzeni:
  - Krem örgü zemin.
  - Logo `assets/logo_mark.png` değiştirilmeden üç katmana ayrıldı (`assets/splash/logo_emu|arc|labs.png`). Sıra: EMU büyüyerek, LABS yükselerek, yeşil yay soldan sağa çizilerek gelir.
  - Logonun altında 5 karakter sırayla zıplar (ortadaki büyük), altında ince marka renkli yükleme çubuğu.
  - Çevrede çift çemberli, çentikli çark yavaşça döner; çarkta 12 oyun nesnesi var, simgeler bandın içinde kalacak kadar küçük.
- Referans alınan uygulamalar: emuezan, emumini, emuastro, emu-acik-arttirma. EmuFit'te çark yok.
- Kullanıcının reddettikleri: videodaki turuncu gradyanı ve halkayı birebir kopyalamak; logoyu kodla yeniden çizmek; yükleme çubuğunu kaldırmak (sonra geri istendi).

### 18 Aralık 2026: madalya, denge, ses, ekran oranı (main `605de3d`)
- **Madalyalar** (`scripts/medals.gd`):
  - Her oyun kendi üç koşulunu `_medal_tier()` içinde kontrol eder (koşul metinleri `minigames.gd` INTRO içinde).
  - Ödül: altın 60, gümüş 40, bronz 25 elmas. En iyi madalya `Profile.medals` içinde saklanır, tanıtım kartında yeşil onayla görünür.
  - Partide çift elmas verilmesi düzeltildi.
  - Eksik sayaçlar eklendi: mızrakta oyuncu isabeti, yumak savaşında oyuncu isabeti, kulede ulaşılan en yüksek basamak, rallide ve parkurda bitiş sırası.
- **Denge:**
  - Yumak savaşı: oyuncunun kusursuz otomatik nişanı kaldırıldı (artık az sapma var).
  - Pasta: eşit katta en düzgün dizen kazanır, bitiş yazısı bunu açıklar. Önceden beraberlik oyuncuya galibiyet sayılıyordu.
  - Saklambaç: avcı güçlendirildi.
  - Ralli: bir rakip oyuncu hızında.
- **Ses:**
  - Menü fon müziği `assets/audio/menu_loop.wav`, `python3 tool/make_music.py` ile üretilir (lisans yok). Menüde, lobide ve parti aralarında çalar; oyunda susar; ses ayarına uyar.
  - Açılışta çan ve karakter "pop" sesleri.
- **Ekran oranı:** Tablet (4:3) oranında menü kartı ve tanıtım kartı ortalanır. Uzun telefon (19.5:9) sorunsuz.
- **Doğrulama:** 18 oyunun genel testi 0 hata; birim 160 kontrol ve fizik 20 kontrol geçti.

---

## Son denge ölçümü (botlarla, 18 Aralık)

Oyuncu yerine bot oynar. Bu ölçüm gerçek oyuncunun zorluğunu değil, botların birbirine göre dengesini gösterir. Adil bir 4 kişilik oyunda bot oyuncu yaklaşık 4'te 1 kazanmalı (2'ye 2 oyunlarda 2'de 1).

| Oyun | Kazanma | Not |
|---|---|---|
| boling | 2/6 | iyi |
| ip | 2/6 | iyi |
| hafiza | 2/6 | iyi |
| karolar | 2/4 | iyi |
| sis | 0/4 | az ölçüm, büyük ihtimalle şans |
| yumaksavasi | 4/8 | düzeltmeden sonra dengeli |
| pasta | değişken | herkes 12 kata çıkıyor, kazananı düzgünlük belirliyor |
| saklambac | 5/8 | oyuncu hâlâ biraz fazla kurtuluyor. **Güncelleme:** avcı 2. kez güçlendirildi, yine 5/8 (3 saklanan var, hayatta kalma oyunu için kabul edilebilir) |
| ralli | 4/4 | **hâlâ kolay**, rakip hızı eşitlendi ama yine kazanıyor. **Güncelleme (düzeltildi):** sebep pole pozisyonu ve iç şerit avantajıydı. Oyuncu ortadan başlıyor, iç çizgi en arkadakinde: 4/6 (3 araçlı yarış) |
| mizrak | 4/4 | 1'e 1; otomatik oyuncu fazla güçlü olabilir (sonraki ölçümde de 4/4; izlenecek) |
| minder | 3/4 | 1'e 1 |
| dugme | 2/4 | 1'e 1, iyi |
| parkur | 0/4 | oyuncunun botu zayıf ya da rakipler güçlü. **Güncelleme (düzeltildi):** oyuncu kenar şeritten başlıyordu ve ikinci boşluktaki dar basamağı kaçırıyordu. Botlar o bölümde ortaya yöneliyor, şeritler içeri alındı: 2/6 |
| ponpon | 0/4 | hep gümüş; 8 patlatmaya kimse ulaşmıyor. **Güncelleme (düzeltildi):** oyuncunun otomatik nişanı kusursuzdu, küçük sapma eklendi: 2/6. Altın eşiği 8 kaldı (maçı kazanan zaten 8'e ulaşıyor) |
| makasci | 0/4 | otomatik oyuncu suçlama yapmıyor olabilir (ölçüm sınırı). **Güncelleme:** doğrulandı, otomatik oyuncu hiç suçlamıyordu. Ölçüm için ara ara suçlama eklendi: 4/6 |
| futbol, kule, kalkan | ölçülüyordu | sonuç bu nota eklenecek. **Güncelleme:** kule 3/4; kalkan 4/6 (altın için 30 sn tutmak gerekiyor, ölçümde kimse ulaşmadı); futbol ölçümü çok yavaş, hâlâ sonuç yok |

---

### 18 Aralık 2026 (devam): denge düzeltmeleri
- Ralli: oyuncu ortadan başlar; önde başlayan rakip dış çizgide, iç (kısa) çizgi en arkadakinde. Hızlar: oyuncu 1.0, rakipler 1.0 ve 0.96.
- Parkur: ikinci boşlukta yalnız ortada basamak olduğu için botlar orada ortaya yönelir; başlangıç şeritleri içeri alındı (oyuncu -1.5).
- Ponpon: oyuncunun otomatik nişanına küçük sapma (botlardan daha isabetli).
- Makasçı: yalnız otomatik oynarken (ölçüm, ekran görüntüsü) oyuncu ara ara suçlama yapar.
- Saklambaç: avcı yeni beliren eşyalara daha çok bakar ve daha hızlı kontrol eder.
- Not: ölçümde şerit ve başlangıç sırası sonucu çok etkiliyor. Gerçek oyuncu çizgisini kendi seçtiği için sonuçlar yalnız botların kendi aralarındaki dengesini gösterir.

## Sıradaki işler

### Kullanıcının yapacakları
- [ ] Supabase kurulumu (`backend/README.md` adımları). Kurulmadan online menüler kapalıdır, "Botlara karşı" çalışır.
- [ ] Telefonda deneme: dokunmatik kontroller, performans, açılış ekranı, müzik ve sesler.
- [ ] Mağaza: Android imzası ve Play Store; App Store için Mac, Xcode ve Apple geliştirici hesabı.

### Benim yapacaklarım (Claude)
- [x] Ralli: rakip hızı eşitlenmesine rağmen otomatik oyuncu 4'te 4 kazanıyor. Başlangıç sırası, turbo zamanlaması ve viraj çizgisine bakılacak. (18 Aralık: düzeltildi, pole ve iç şerit avantajı)
- [x] Parkur ve ponpon: otomatik oyuncu hiç kazanmıyor. Bot gücü ve madalya eşikleri gözden geçirilecek (ponpon altını 8 patlatma, kimse ulaşmıyor; eşik 6 olabilir). (18 Aralık: düzeltildi; ponpon eşiği 8 kaldı)
- [x] Makasçı: ölçüm aracında otomatik oyuncu suçlama yapmıyor olabilir; kontrol edilecek. (18 Aralık: doğrulandı ve ölçüm için düzeltildi)
- [ ] Futbol, kule, kalkan denge sonuçları alınacak ve bu nota yazılacak. (Kule ve kalkan alındı; futbol kaldı. Futbol ölçümü için `BAL_RUNS=2` bile çok uzun sürüyor, maç süresi 90 sn)
- [x] Saklambaç: avcı bir kademe daha güçlendirilebilir. (18 Aralık: yapıldı)
- [ ] Mızrak: otomatik oyuncu 1'e 1 düelloda hep kazanıyor; düello botunun gücü incelenecek.
- [ ] Kalkan: altın madalya (30 sn tutmak) ölçümde hiç alınmadı; eşik 20 sn olabilir. Gerçek oyunda bakılacak.
- [ ] Gerçek oyuncu geri bildirimi gelince zorluk ayarları buna göre güncellenecek.

### Büyük işler (ayrı karar gerektirir)
- [ ] Maç içi canlı çok oyunculu (hareket ve fizik eşitleme). Şu an online partide herkes aynı 3 oyunu ayrı oynar ve sonuçlar karşılaştırılır. Canlı oyun için ayrı bir sunucu katmanı gerekir.

---

## Oturum notları
- Çalışma dalı: `claude/emulabs-fixes-1797593318`. Kullanıcı onay verince main'e gönderilir.
- Commit sonuna Co-Authored-By ve Claude-Session satırları eklenir.
- Kullanıcı Türkçe yazar. Sade, canlı, premium görünüm ister; göze batan yazıları sevmez; telif konusunda hassastır.
