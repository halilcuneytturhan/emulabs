# EmuLabs: Devam Notu

> İki bölüm var: **A** yayın, güvenlik, mağaza, reklam; **B** oyun geliştirme, denge, madalya. İkisini de oku.

# A. Yayın, güvenlik ve mağaza

Her oturumun başında bunu oku. Yapılanlar, açık işler ve kararlar burada. Bu dosyada yazılı olanı **silme**, güncelle
(biten işi "Yapılanlar"a taşı, tarih ekle).

## SONRAYA KALANLAR (kullanıcı hepsini istedi, 2026-12-22; UNUTMA)
- [ ] **Parayla alınan elmasın yedeği** (yayından sonraki ilk iş): elmas yalnız cihazda, oyun silinince gidiyor. Anonim hesap da silindiği için kimlik gerekir; aday: iPhone Anahtar Zinciri. Koşullar, gizlilik ve "Bütün verilerimi sil" de buna göre değişir.
- [ ] **App Store adresi** belli olunca `Native.STORE_URL` doldurulacak (davet yazısına eklenir).
- [ ] **Android sürümü:** Play Store hesabı, imza, Android reklam kimlikleri ve Google Play satın alma, Codemagic iş akışı.
- [ ] **Avrupa Birliği'nde satış:** Apple'ın satıcı (DSA) formu; kullanıcı doldurur, iletişim bilgileri herkese görünür.
- [ ] **Bedava elmas ayarı:** günde 410'a kadar bedava (250 oyun ve görev + 160 reklam), 500'lük paket ₺39,99. Satışlar görülünce ayarlanacak, önce dokunma.
- [x] **App Store görselleri yeniden yapıldı** (kullanıcı, 2026-12-22: "çok amatörce duruyor, diğerleri gibi yapalım"): kardeş EMU uygulamalarının mağaza görselleri örnek alınacak, oyunun son arayüzü ve yeni ikonla. Telefon denemesindeki düzeltmeler bitince, son build'den önce. TR/EN/ES. YAPILDI (2026-12-22): masaüstünde `EmuLabs App Store Görselleri 3` (3 dil x 8 görsel, 2868x1320 ve 2622x1206; toplu bakış `tum_gorseller_onizleme.png`). App Store Connect'e YÜKLENDİ (2026-12-22): TR/EN/ES, medium ve large, her birinde 8 görsel; eski görseller kaldırıldı.
- [x] **İnceleme videosu yeniden çekilecek** (son build, `ADMOB_TEST` silinmiş): 2026-12-22 videosu eski build'den; test reklamı, "Deneme" düğmesi, Apple hesabı e-postası ve ana ekran görünüyor. Küçültme: ffmpeg `transpose=2,scale=1280:-2,fps=30`, x264 crf 25 (318 MB → 20 MB). YAPILDI (2026-12-22): yeni video deneme build'iyle çekildi, küçültüldü (masaüstü `emulabsvideo-kucuk.mp4`, 9 MB; ana ekran kesildi, Apple e-postası bulanık) ve inceleme ekine kondu. Ayarlar'da turuncu "Deneme" düğmesi kısa süre görünüyor.
- [x] **Gönderimden önce App Store Connect sürüm sayfası** (2026-12-22'de bakıldı): seçili build eski (1), son build seçilecek (`ADMOB_TEST` silinmiş); Notes alanı boş (`store/inceleme-notu.md`); abonelikler, 4 elmas paketi ve 2 Game Center tablosu sürüme eklenecek. "Add for Review" kullanıcıda. YAPILDI (2026-12-22): `ADMOB_TEST` silindi, son build 263560446 (`9507524`) sürüme seçildi; inceleme notu (4000 karaktere kısaltıldı), 3 dilde açıklama ve Game Center kutusu kaydedildi. **İNCELEMEYE GÖNDERİLDİ (2026-12-22):** 11 kalem (sürüm 1.0 build 263560446, abonelik grubu + 3 abonelik, 4 elmas paketi, 2 tablo), durum "Waiting for Review"; onaylanınca kendiliğinden yayına girer. Ürünlerin inceleme görselleri videodan alındı (masaüstü `EmuLabs App Store Görselleri 3/Yukleme/urun-inceleme`). Son build telefonda denenmeden gönderildi.
- [ ] **Dolar fiyatı:** Apple'ın kuruyla 500 ve 1200 elmas ikisi de $0,99 (TRY 39,99 / 79,99 doğru); 500'lük yurt dışında satmaz. Kullanıcı karar verecek (ör. 1200 → $1,99).
- [x] **İnceleme notu** (`store/inceleme-notu.md`) gönderimden önce yeniden yapıştırılacak (bildirim bölümü eklendi).

- [ ] **Rakiplerde olup bizde olmayanlar** (web araştırması 2026-12-22; kullanıcı henüz karar vermedi): ~~Game Center ve haftalık sıralama~~ (yapıldı), Game Center başarımları (her birine görsel ister), sezon bileti, aynı telefonda 2-4 kişi (önce ip, boling, pasta), arkadaş listesi.

## Durum (son güncelleme 2026-12-22)

### Müzikler baştan yazıldı (2026-12-22; yeni build ister, telefonda HENÜZ dinlenmedi)
- Kullanıcı: "çocuk müziği gibi". Islık, marimba, "um-pa" bas kalktı; geri getirme. Üçü de modern elektronik: menü sakin (100 bpm, elektrikli piyano), çark/tanıtım gerilimli (124), oyun içi enerjik (124, Fa minör, 62 sn, dört bölüm).
- `tool/make_music.py` (numpy + ffmpeg, 20 sn). Telefon hoparlörü derin bası vermediği için `save` içinde ses dengesi (`tilt`) orta ve tizi öne çıkarır.

### Kamera her yöne çevrilir (2026-12-22; yeni build ister, telefonda HENÜZ denenmedi)
- Kullanıcı: "kamerayı aşağı indiremiyorum, aşağı düşünce kendimi göremiyorum, istediğim yöne çevirebileyim". `HUD.LookPad` artık dikey de sürüklenir (yukarı sürükle = kamera alçalır, aşağı sürükle = tepeden bakar) ve bıraktığın yerde KALIR; boş yere çift dokununca başa döner. Joystick çevrilen ekrana göre çalışır.
- Kamerası kendi dönen oyunlarda (mızrak oyunları, Ponpon, ralli, boling, pasta: `_look_stays()` false) bırakınca eskisi gibi kendi döner; dikey bakış orada da var.
- Çevrilen kamera duvara çarpınca yaklaşır (`MiniGame._cam_room`). Elenince izlenen kişinin etrafında döner.
- Sökülen Karolar: alt kattayken bakışı kapatan üst karolar küçülür (`_see_through`, yalnız görüntü).
- Test: `physics_tests._look`.

### Uzun parkurlar, yeni engeller, kamera, maç öncesi müzik (2026-12-22)
- Yün Parkuru uzadı (bitiş -112 → -172, süre 180 sn); yeni engeller: yürüyen bant (_belt, geri taşır) ve zıplama minderi (_pad, 6 m boşluğu uçarak geçirir).
- Yeni parkurlar: Şiş Ormanı (sisormani, game_course_forest.gd) ve Dar Köprüler (kopru, game_course_bridge.gd). İkisi de game_course.gd'den türer (_segs/_gaps/_cps/_narrow/finish_z + _build_course); online altyapı ortak. Oyun sayısı 22.
- Parkur kamerası: arkadan alçak (0, 6.2, 9), ileriye bakar (MiniGame._camera_look kancası), fov 72. Yel değirmenleri kenara alındı.
- Müzik: maç öncesi parçası hazir_loop.ogg (çark + tanıtım); oyun parçasına nefesli vuruşlar. tool/make_music.py.
- AÇIK: bot testinde (60 fps, 180 sn) Yün Parkuru'nda botlar zıplama minderinin boşluğunda zorlandı, Dar Köprüler'de ilk köprüde çok düştüler. Sonra minder güçlendirildi, köprüler 5 m'ye genişledi; bu son hali botla baştan sona denenmedi.

### Kollar, vitrin, logo, Pasta Yığma (2026-12-22)
- Kollar gövdenin içinde kayboluyordu: daha uzun (kapsül 0.15 x 0.62), omuz ±0.66'da, ucunda ponpon el. Saat bilekte buna göre.
- Ana menü vitrini kendi kendine dönmüyor; karakter yüzü bize dönük, ayakları minderin üstünde (DISPLAY_Y), minder de dönmüyor. Parmakla çevrilebiliyor.
- Sol üstteki EMU Labs logosu küçüldü (232x200 → 150x130).
- Pasta Yığma: arkadaki dönen yel değirmenleri kaldırıldı; yürüme olmadığı için joystick gizlendi.

### Mağaza zenginleşti, çakışmalar düzeltildi (2026-12-22)
- 20 yeni parça, 7 yeni şekil (92 → 112): kulaklık, çiçek taç (şapka); kar gözlüğü; çiçek kolye; akıllı saat; paten, terlik. 3D modeller yuvarlak parçalarla (kutu yok), mağaza çizimleri item_art.gd'de, EN/ES çevirileri tr.gd'de.
- Mağaza: aşağı kaydırma oku kartın fiyatını kapatıyordu → sağ alt köşeye, küçük (UI.MoreHint; Oyun Seç'te de). Seçili sekme artık ortalanıyor, sağdaki ok üstüne binmiyor.
- Saat sekmesi fiyata göre sıralanırken aynı fiyatlı (0) Plus saatleri karışıyordu → katalog sırası korunuyor.

### Kontroller, dalış, futbol ve peluş yürüyüşü (2026-12-22; yeni build ister, telefonda HENÜZ denenmedi)
- ZIPLA tuşu köşede: saldırı tuşu varsa onun solunda alt hizada, yoksa sağ alt köşede (`hud.gd` `_place_jump`). Emote Paketi küçük tek satır hap.
- **Dalış (bütün oyunlar):** havadayken tekrar ZIPLA → ileri atılır, karnının üstüne uçar, kollar öne; inince kısa toparlanma (`fighter.gd` `_start_dive`, `can_dive`). Botlar dalmaz; ortak maçta karşı telefonda dalış pozu görünmez (yalnız konum).
- **Futbol:** şut mesafesi 2,6 → 1,95 (uzaktan vurulmuyor; test 1,7 vurur / 2,6 vurmaz); tekme pozu (`play_kick`), yumak ezilip esner, halka dalgası, iz, ses ve titreşim (`_kick_fx`).
- **Ayakkabı tabanları oval** (kullanıcı: "taban hâlâ kare"): `Plush.shoe` içindeki bütün kutu tabanlar ölçeklenmiş silindir (elips); yalnız küçük bağcık süsleri kutu kaldı.
- **Beden (aynı videodan esinlenildi):** fasulye gövde (alt tarafa dolgun küre, `build_body`), kısa tombul kollar (0,135 x 0,44, uçta ayrı el yok), kısa tombul bacaklar (0,15 x 0,42, bedenin altından), biraz daha iri ayakkabı; vitrin ve mızraklı kol da aynı ölçüde.
- **Yürüyüş (kullanıcının gönderdiği parti oyunu videosundan esinlenildi, birebir değil):** daha zıplak ve yalpalı, kısa sık adımlar; kollar koşarken yana açılıp geriye savrulur, yayla geç gelip sekerek sallanır (`_spring`).

### Akıcılık / oyun hissi, bütün oyunlar (2026-12-22; yeni build ister, telefonda HENÜZ denenmedi)
- `fighter.gd`: hareket girdisi yumuşatılır (`_mi_s`: bot ve joystick ani yön kırmaz); zıplama tamponu (0,14 sn) ve kenar toleransı (0,12 sn); inişte ve zıplamada yün tozu (`_dust`), koşarken ara ara ayak tozu; yalnız oyuncuda iniş ve zıplama sesi (`Sfx` "land", "hop"; `is_player`).
- `minigame.gd`: kamera koşulan yöne hafif ileri bakar (`_lead`) ve kare hızından bağımsız yumuşak takip eder; `shake(>=0.3)` çok kısa ağır çekim yapar (`hitstop`, yalnız tek telefonda, ortak maçta kapalı).
- Denendi: tüm testler, 20 oyunluk smoke ve 4 oyunda ortak maç 0 hata.

### Yeni oyunlar, izleme ve döndürülebilir vitrin (2026-12-22; yeni build ister, telefonda HENÜZ denenmedi)
- **Elenince oyun bitmiyor:** `MiniGame.spectate(text)` oyuncu elenince küçük bir yazı gösterir, kontrolleri gizler, kamera kalanları izler. Oyun son kişi kalınca ya da süre bitince sonuçlanır (en çok 25 sn izleme). Sökülen Karolar, Dönen Şiş, Yumak Kulesi, İp Atlama ve iki yeni oyunda var. `elapsed()` elenme anını döner (madalya süreleri bozulmasın). Saklambaç, Makasçı Kim? ve Yumak Savaşı'nda oyuncu elenince oyun hâlâ biter (takım/avcı kuralı); sonra bakılabilir. YAPILDI (2026-12-22): Saklambaç (yakalanınca avcıyı izlersin), Makasçı Kim? (söküldükten sonra makasçı sürer) ve Yumak Savaşı (takım arkadaşın sürerse) da izlemeye geçti.
- **2 yeni oyun (20 oldu), "Hayatta Kal" türünde:** Sıcak Yumak (`game_hot.gd`, `sicakyumak`: fitilli ateşli yumak değerek geçer, sende patlarsa elenirsin) ve Renk Kapma (`game_color.gd`, `renk`: söylenen renk dışındaki karolar düşer, her tur süre kısalır). İkonlar `fire`, `palette`; önizlemeler `assets/previews/`.
- Bu iki oyun ortak online maça bağlı DEĞİL: `MiniGames.OFFLINE_MODES` ile online lobide ve online rastgele seçimde çıkmazlar; botlarla oynanır. YAPILDI (2026-12-22): ikisi de ortak maça bağlandı (Sıcak Yumak `_net_world`, Renk Kapma `call/drop/back` olayları), `OFFLINE_MODES` boş; `NET_ONLY=sicakyumak,renk` 2 ve 4 kişiyle aynı sonuç.
- **Ana sayfa vitrini:** karakter parmakla/fareyle sağa sola çevrilir (`menu.gd` `_unhandled_input`), bırakınca yavaşlar, 2,5 sn sonra kendi dönmeye devam eder.
- Denendi: tüm testler (birim, fizik, yerleşim, ortak maç) ve 20 oyunluk smoke 0 hata; 6 hayatta kalma oyununda oyuncu elenince oyunun sürdüğü ayrıca denendi.

### Mızrak kamerası (2026-12-22; yeni build ister, telefonda HENÜZ denenmedi)
- Kullanıcı: "sağa sola dönüyorum, kaçıyorum, başım dönüyor". Sebep: rakip 10 m'den uzaktayken kamera oyuncunun gittiği yöne dönüyordu (sağa basınca durmadan dönerdi), 10 m sınırında ve yakın dövüşte bir anda savruluyordu.
- Yeni kamera (`duel._update_camera`; Minder Kralı ve Düğme Avı da aynı kamerayı kullanır, orada `_cam_focus` minderi ya da peşindeki düğmeyi gösterir) hep rakibe bakar: küçük kaymada hiç dönmez (`CAM_FREE`), hızı sınırlı (`CAM_TURN`, `CAM_CHASE`). Ölçüm: ortalama 62-86 → 0-16 derece/sn; rakip artık hep ekranda.
- Yeni rauntta kamera kesmeyle geçer, vuruş sarsıntısı azaldı, araya blok ya da rampa girince kamera yükselir (`_blocked`). Test: `physics_tests._duel_cam`.

### Mağaza: 35 yeni Plus ürünü (2026-12-22; yeni build ister, telefonda HENÜZ denenmedi)
- "PLUS ÜYELERİNE ÖZEL" turuncu başlığı kaldırıldı (kullanıcı istedi). Plus ürünleri artık aynı listenin sonunda durur; kartlarda küçük "PLUS'A ÖZEL" yazar, emote kartlarında yıldızlı PLUS işareti var.
- Her türe 5 yeni Plus ürünü: 25 parça (`Shop.ITEMS`), 5 karakter (Safir, Yakut, Ametist, Zümrüt, Kristal; `Plush.LOOKS` sonunda, sıra numarası kayıtlı olduğu için araya karakter ekleme), 5 emote (Alev, Kupa, Yıldız Göz, Uyku, Şaşkın; `"plus": true`, liste `Pixel.plus_emotes()`).
- Yeni şekiller (3B `plush.gd`, ikon `item_art.gd`, ikon ölçüsü `shop_ui._ItemIcon.bounds`): sihir, silindir, boynuz, yildiz, vizor, papyon, atki, kanat.
- Maçta emote düğmeleri iki satır: üstte Plus emote'ları, altta paket ya da satın alma düğmesi.
- Eski sürümdeki oyuncu yeni ürünleri göremez: bilinmeyen parça ve emote yok sayılır, yeni karakter son bildiği karakterle görünür.
- Şartlar ve mağaza metinleri çoğul oldu ("members-only characters"); `store/` metinleri App Store Connect'e yeniden yapıştırılacak.

### Haftalık sıralama ve Game Center (2026-12-22; yeni build ister, telefonda HENÜZ denenmedi)
- [x] **`backend/schema.sql` Supabase'de çalıştırıldı** (kullanıcı söyledi, 2026-12-22; canlı sınama bekliyor): haftalık sütunlar ve `weekly_leaderboard`.
- [x] **Game Center tabloları açıldı** (kullanıcı, 2026-12-22; haftalık olan 28 Aralık 03:00'te başlar). Kalan: sürüm sayfasında iki tabloyu ekle (`store/game-center.md` 3. bölüm). İlk build TestFlight'ta (`41b830c`, eski ikonla).
- **Liderlik penceresi** (`menu._open_leaderboard`): BU HAFTA / TÜM ZAMANLAR sekmeleri, ilk 20 kaydırılır, kendi sıran ve sıfırlanmaya kalan süre. Hafta pazartesi 00:00 UTC (Türkiye 03:00). Haftalık puan = o hafta kazanılan kupa, kaybedilen düşülmez. Ödülü yok.
- **Kupa hilesi sınırı değişti:** 60 sn'de bir artış; geçen her 3 dakika için +30, en çok 300 (eskiden her çağrıda yalnız +30, botlarla oynayanın kupası geç yansıyordu).
- **Game Center:** `native/emu_native.mm` `gc_*`, köprü `Native.gc_*`. Açılışta sessiz giriş; giriş penceresi yalnız Liderlik'teki GAME CENTER düğmesiyle. Parti bitince en yüksek kupa ve haftanın kupası gider. Yetki (entitlement) yalnız imzalama profilinde varsa açılır, yoksa build durmaz.
- Eklenti artık GitHub'da da derlenir (`godot-tests` içinde `native` işi, `native/derle.sh`): Codemagic'ten önce oraya bak.
- Gizlilik sayfaları 1.5, inceleme notuna Game Center eklendi (yeniden yapıştırılacak).
- Sunucu SQL'i yerelde PGlite (npm `@electric-sql/pglite`) ile sınandı: eski şema üstüne kurulum, sınırlar, hafta dönüşü, izinler.

### Uygulama ikonu (2026-12-22; yeni build ister, telefonda HENÜZ görülmedi)
- `assets/icon_1024.png` değişti: turkuaz örgü zeminde ortada Pembiş (Plus Tacı, Plus Güneş, Plus Madalyonu, Altın Kronograf), solda Ateş (Kırmızı Kep, Gümüş Zincir), sağda Gece (Ekose Kasket, Pembe İnci); altta krem şeritte yeşil kalpli çizgisiyle EMU LABS. Kullanıcı bu düzeni seçti (düz örgü stil; ışıklı 3B taslakları seçmedi). Eski ikon git geçmişinde.

### Günlük görevler ve lig ödülleri (2026-12-22; yeni build ister, telefonda HENÜZ denenmedi)
- **Günlük 3 görev** (`scripts/quests.gd`): ana sayfada parti kartının üst satırında "GÖREVLER · 0/3"; ödül bekliyorsa yeşil "ÖDÜLÜN HAZIR". Görevler tarihe göre seçilir (`Quests.DAYS`, 6 günlük döngü), hepsi botlarla yapılabilir. Oyun sonunda "Görev tamam!" yazar.
- Ödüller 15 / 20 / 25 elmas (günde 60). **Günlük bedava elmas toplamı değişmedi:** tekrar elması sınırı `DAILY_EARN_CAP` 250'den 190'a indi, 190 + 60 = 250. Böylece sınır dolunca görev ödülü boşa gitmez.
- Alınmayan ödül ertesi gün oyuna girince kendiliğinden eklenir. Verileri silmek o günün görevlerini yenilemez.
- **Lig ödülleri** (`Rank.TIERS` gems / item, Kupa Yolu penceresi): Örgü Kalfası 50 elmas, İlmek Ustası 100 elmas, Yumak Elması "Elmas Madalyon" kolyesi, Efsane Makara "Efsane Tacı". Her lig bir kez; kupa düşse de hak kalır (`best_trophies`). Parçalar satılmaz, mağazada yalnız kazanana görünür. Ödül bekliyorsa kupa düğmesinde kırmızı nokta.
- Yeni `class_name` ekleyince testlerden önce bir kez `godot --headless --import` çalıştır.
- Test: `run_tests.gd` `_test_quests`, `_test_league`; `run_ui.gd` iki pencere ve parti kartının sığması.

### Oynanış incelemesi (2026-12-22; 18 oyunun kodu okundu, yeni build ister, telefonda HENÜZ denenmedi)
- **Karolar:** olduğu yerde zıplayan oyuncunun karosu düşmüyordu (30+ sn). Havada geçen süre de bekleme sayılır, artık ~5 sn.
- **Dönen Şiş:** ortadaki makaranın üstüne çıkan hiç vurulmuyordu; üstüne çıkılamaz.
- **Hafıza:** düğmeye zıplayarak inmek sayılmıyordu, artık sayılır. Tur başlarken üstünde durulan düğme basış sayılmaz (online'da haksız eleniyordu); online'da tur arasında yürünebilir.
- **Yumak Savaşı:** yere değen yumak can götürmez. Süre bitince eşitlikte "BERABERE" yazar.
- **Makasçı:** ip izi sökülenin renginde (eskiden makasçının rengindeydi, bakan hemen anlıyordu). Kurban seçiminde oyuncunun payı gerçekten daha az. İki yanlış suçlama artık bronz vermez.
- **Boling:** güç işe yarar: çok yavaş atış az lobut devirir, %80 üstü nişandaki kaymayı büyütür.
- **Madalya:** saklambaçta hiç saklanmayan bronz, kulede en geride kalan gümüş alamaz (gümüş "İlk 2'de ol").
- Değiştirilmeyenler: ralli, minder, düğme, mızrak, futbol, parkur, ponpon, kalkan, ip, pasta. Mızrakta iki oyuncu da hiç vurmazsa raunt sınırsız tekrarlanır (nadir, bırakıldı).
- Test: `physics_tests.gd` `_loopholes`.

### Gelir ve büyüme turu (2026-12-22; yeni build ister, telefonda HENÜZ denenmedi)
- **İndirim rozetleri:** yıllık Plus'ta "Aylığa göre %49 ucuz", elmas paketlerinde +%20 / +%33 / +%60. Yüzdeler App Store'dan gelen fiyattan hesaplanır (`Iap.yearly_saving`, `gem_bonus`).
- **"Elmas yetmiyor" penceresi** eksiği kapatan en küçük paketi satar (`UI._pack_button`); canlı maçta çıkmaz.
- **Plus teklifi** (`menu._moment`): 30 dakikalık Plus bitince, bir de geçiş reklamından sonra ana sayfada günde en çok 1 kez. Açık pencerenin üstüne çıkmaz.
- **Davet:** oda kodunun yanında "DAVET ET" (paylaşma penceresi; eklenti yoksa WhatsApp). App Store adresi belli olunca `Native.STORE_URL` doldurulacak.
- **Puan isteme:** altın madalyadan sonra ana sayfada, en az 5 oyun oynayana, 60 günde bir. TestFlight'ta Apple puan penceresini göstermez.
- **Bildirim:** can penceresinde "CANLARIM DOLUNCA HABER VER"; izin yalnız o düğmeyle sorulur, tek yerel bildirim. İnceleme notuna yazıldı (yeniden yapıştırılacak).
- Son üçü için kendi iPhone eklentimiz: `native/emu_native.mm`, köprü `scripts/native.gd`. Codemagic derler; **gerçek build'de HENÜZ derlenmedi.** Derlenemezse günlükte "UYARI: EmuNative derlenemedi" yazar, build durmaz, düğmeler çıkmaz.
- Online'da rakip gelmezse "BOTLARLA OYNA" 25 yerine 12 sn'de çıkar.
- Sonraya kalanlar: aşağıdaki "SONRAYA KALANLAR" listesi.

### Mağaza ve Plus turu (2026-12-21; yeni build ister, telefonda HENÜZ denenmedi)
- **30 dakikalık Plus** (2026-12-22'de 1 saatten indirildi, `Profile.PASS_SECS`): ana sayfanın en üstünde "30 DAKİKA PLUS OL" (`menu._plus_pass`); 1 ödüllü reklam, günde 1 kez, açıkken geri sayar. `Profile.member` = gerçek abone,
  `Profile.plus` = ayrıcalık açık (abone ya da 30 dakika), `pass_until`. Her günkü 50 elmas yalnız aboneye. Reklamın uzunluğunu Google seçer, biz ayarlayamayız.
- **Reklamla 24 saat deneme:** `Shop.TRY` (10 parça, 2 karakter), `Profile.trials`; süre bitince üstünden çıkar (`Profile.tick_passes`). Denerken "KALICI AL" düğmesi çıkar.
- **Plus'a özel bölüm** (ayrı bölüm ve başlık 2026-12-22'de kalktı, ürünler listenin sonunda) her kategorinin en altında: karakter Yıldız, Plus Tacı, Plus Güneş, Plus Madalyonu, Plus Saati, Plus Koşu, Plus emote'u.
- **"Bütün verilerimi sil":** sunucu + cihaz (satın alınan elmaslar dahil, iki dokunuşla). Sunucu silinemezse cihaza dokunulmaz. Abonelik Apple'da, silinmez; `txns` kalır ki elmas iki kez verilmesin.
- Elmas hakkı bitince ana sayfadaki düğme kaybolmaz, soluk durur, "Yarın yenilenir" yazar. Mağazada elmas sayısına dokununca elmas sekmesi açılır; sekme kenarları yumuşak; AL düğmesinde mavi elmas.
- `docs/` 1.4 oldu, canlı siteye 2026-12-21 kondu. Kullanım koşulları (3 dil) 30 dakika için 1.5 oldu, canlı siteye 2026-12-22 kondu; gizlilik 1.4'te. `store/` metinleri değişti: App Store Connect'teki açıklama (3 dil) ve inceleme notu gönderimden önce yeniden yapıştırılacak.
- Kullanıcının kendi TestFlight aboneliği açık (kendi Apple hesabı; Ayarlar'da iptal yeri çıkmıyor), bu yüzden telefonunda 8 can ve Plus görünür, "30 DAKİKA PLUS OL" gizli.
  Abonelik bizim sunucuda değil, Apple'da; "Bütün verilerimi sil" onu silemez (Apple kuralı, kullanıcıya anlatıldı). Deneme build'ine "aboneliği yok say" düğmesi
  önce istenmedi, sonra kullanıcı isteğiyle eklendi (2026-12-22, telefonda HENÜZ denenmedi): Ayarlar, sağ sütunun altı, "Deneme: aboneliği yok say" / "aboneliği geri aç".
  Yalnız `ADMOB_TEST=1` build'inde görünür (`Iap.testing`, ads_config.cfg'deki Google test kimliğinden anlaşılır); yayın build'inde kayıtlı işaret (`Profile.sub_off`) etkisizdir.
- Deneme build'i (`ADMOB_TEST=1`) artık HER AÇILIŞTA Plus'sız başlar (`Iap.start_free`, kullanıcı isteği 2026-12-22); "Abone ol" ya da "Geri yükle" üyeliği açar. Yayın build'i etkilenmez.
  Açılıştaki yanlış "Başarıyla satın alındı" düzeltildi: abonelik yenilemesi satın alma sayılıyordu. İnceleme videosu bu deneme build'iyle çekilir, App Store'a `ADMOB_TEST` silinmiş build gider.
- Build numarası artık tarih-saat (ör. 263560640): 2026-12-22'de yükleme "bundle version must be higher than 12" diye reddedildi. İki build aynı anda başlatılmamalı.
- Kullanıcı main'den (düğmeyi içeren commit push edildikten sonra) `ADMOB_TEST=1` ile tek build alıp deneyecek, sonra `ADMOB_TEST` silinip son build.
- Yerleşim testi ekran boyuna göre bölünür: `UI_RES=0|1|2` (üçü yan yana koşar).

### Telefon testi düzeltmeleri, 4. tur (2026-12-21; yeni build ister, telefonda HENÜZ denenmedi)
- Dünkü build (`d9f2bc5`, gerçek AdMob kimlikleri, `ADMOB_TEST` silinmiş) telefonda denendi: kullanıcı reklam dışında sorun görmedi.
  Reklam gelmiyor (düğme gizli); en olası sebep uygulamanın yayında olmaması. AdMob GDPR mesajı vardı, IDFA mesajı 2026-12-21'de EmuLabs için yayınlandı (3 dil; ATT penceresi buna bağlı, telefonda görülmedi). Sırada `ADMOB_TEST=1` ile deneme build'i, sonra silinip son build. Yayından sonra uygulama AdMob'da App Store kaydına bağlanacak.
- Can penceresinde iki yol var: 50 elmasa hepsi dolar (kaldı) ya da reklam +2 can verir (`Ads.HEARTS_PER_AD`, günde 5 reklam; 4/5 iken +1).
  Reklam hazır değilse can penceresinde bilgi yazısı çıkar. App Store Connect inceleme notuna en son, gönderimden önce bakılacak (kullanıcı kararı).
- Tanıtım ekranındaki sayaç dolgusu barın yuvarlak ucundan taşmıyor (`game_intro._Track.fill_shape`).
- **Plus üyesi reklam izlemeden elmas ALAMAZ (kullanıcı kararı 2026-12-21; eski "ödülleri reklamsız alır" kalktı):** ana sayfa, mağaza, parti sonu ve 2 katı düğmeleri herkese reklam ister.
  Üyeye kalanlar: geçiş reklamı yok, her gün 50 elmas, can hediyesi reklamsız (`Ads.reward_hearts`), 8 can, altın ad/ok, Plus Tacı. `docs/` 1.3 oldu, canlı siteye 2026-12-21 kondu.
- Reklam düğmesi geç geliyordu: reklam artık açılış ekranında istenir (izin penceresi yine ana sayfada), yedekte 2 ödüllü reklam durur, ilk yeniden deneme 5 sn.
  Yüklenirken düğme "Hazırlanıyor..." yazar (en çok 20 sn), reklam gelmezse gizlenir. AdMob kısmı yalnız iPhone'da denenebilir.
- Mağaza görselleri hazır ve onaylı: masaüstü "EmuLabs App Store Görselleri 2" (yeniden çekilmeyecek). **2026-12-22'de değişti: yeniden yapılacak, bkz. SONRAYA KALANLAR.**
- Uygulama boyutu 90 MB, kullanıcı "kalsın" dedi.

### Telefon testi düzeltmeleri, 3. tur (2026-12-20; telefonda HENÜZ denenmedi)
- Satın alma: ortada küçük "Başarıyla satın alındı" kartı (`UI.bought`; mağaza, can doldurma, `Iap.bought` ile elmas paketi ve Plus). Eski yazı pencerenin içine
  eklendiği için bütün ekranı kaplıyordu; mağazadan yazı gösterirken `_host_ui()` kullan.
- Açılış: iOS açılış resmi ve Godot boot splash aynı dosya, `assets/launch.png` (tam ekran örgü zemin + logo, 2868x2048, Scale to Fill).
- Reklam elması 50 → 20 (`Ads.FREE_GEMS`, günde 8; parti sonu `REWARD_OTHER` de aynı). Geri almak için tek sayı.
- Oyuncunun üstünde yarı saydam ok (`Fighter.mark_me`), bütün oyunlarda; ekranda hep aynı boyda, duvar arkasından görünür. Pasta yığmanın kendi oku var.
- Tanıtım ekranı 6 → 4 sn (son 3 sn sayım). Oyun içi "nasıl kazanılır" kartı yalnız 3-2-1 boyunca durur (`hud.hide_goal`); sayım artık gerçek 3 sn.
- Futbol: kameraya yakın duvar alçak çizilir (`NEAR_H`), kale tavanı saydam; çarpışma aynı.
- Oyun Seç 3 sütun büyük kart; mağaza sekmeleri büyük, yana kayar. Devamı varsa ok çıkar (`UI.MoreHint`).
- **Plus ayrıcalıkları (kullanıcı onayladı):** her gün 50 elmas (`Profile.claim_plus`, ana sayfa açılınca), 8 can (`heart_cap`), altın ad (`Fighter.gild`, üst tabela),
  altın ok, üyelere özel "Plus Tacı" (`shop.gd` `plustac`). Üyelik bitince hepsi kalkar (`Profile.set_plus`). Odadakilere `outfit.plus` işaretiyle gider. Hız avantajı bilerek yok.
- **Reklam ayarı (kullanıcı: "çok fazla reklam çıkmasın"):** geçiş reklamı 3 tek oyunda bir, en az 3 dk arayla; teklif penceresi 5 dönüşte bir; isteğe bağlı bedava elmas günde 8 x 20.
- Takip ve yerel ağ izni cümleleri TR/EN/ES: `tools/ios_izin_dilleri.py`, Codemagic'te dışa aktarmadan sonra çalışır (gerçek build'de henüz denenmedi). AdMob IDFA mesajının Türkçesi panelden, kullanıcıda.
- **Yalnız iPhone** (`targeted_device_family=0`; iPad denenmedi). Yasal sayfalar oyunun dilinde açılır (`Online.page`); destek sayfası `docs/support.html` (3 dil, canlıda).
- Paid Apps, banka, vergi bütün EMU uygulamaları için TAMAM. Ret dersleri kardeş projelerin hafızasında. Gönderimde 3 abonelik + abonelik grubu + 4 elmas paketi sürümle birlikte gider; ekran kaydı gerekir.
- **App Store Connect durumu (20 Aralık gece, kullanıcıyla tek tek yapıldı):**
  - TAMAM: kayıt, kategori, yaş 9+, App Privacy, 3 dilde ad; EmuLabs Plus grubu (3 abonelik, hepsi Level 1, grup adı 3 dilde);
    4 elmas paketi (Consumable); 3 dilde yeni açıklama (Plus bölümü + EULA linki); Support ve Marketing URL 3 dilde; Çin ve Vietnam kaldırıldı (AB zaten yok, DSA boş);
    inceleme notu (`store/inceleme-notu.md`) yapıştırıldı.
  - Copyright girildi mi teyit edilmedi. Hiçbir şeye "Add for Review" basılmadı (en sonda sürümle birlikte).
  - SIRADA: build (`d9f2bc5`, ADMOB_TEST silinmiş olmalı) → telefonda deneme → ekran kaydı (kullanıcı çekecek) → ürünlerin inceleme görselleri →
    mağaza görselleri (başka oturum üretiyor: masaüstü "EmuLabs App Store Görselleri 2", medium 2622x1206 + large 2868x1320) → yaş anketinde Reklam/Satın alma kontrolü →
    build seç → 3 abonelik + 4 paket + sürüm "Add for Review" → Submit.
- docs/ 1.2 oldu, canlı siteye 2026-12-20 kondu (Plus işareti ve IP paylaşımı yazıyor).

### Telefon testi düzeltmeleri, 2. tur (2026-12-20; telefonda HENÜZ denenmedi)
- Sol sütun (`menu._left_button`): can, envanter, Plus, "REKLAM İZLE / +50 elmas" aynı boyda ve hizada.
- Reklam teklifi: 5 oyun dönüşünde bir ana sayfada "Bedava elmas" penceresi (`Ads.offer_due`, `menu._offer_gems`); az önce tam ekran reklam çıktıysa,
  günlük hak bittiyse ya da Plus ise çıkmaz. "Elmas yetmiyor" penceresinde reklam düğmesi (`UI.watch_button`; canlı maçta yalnız bilgi yazar).
- Saklambaç: avcı oyunculardan biri (`game_hide._pick_hunter`; online'da bot değil gerçek oyuncu, tek kişilikte 4'te 1 ihtimalle sen). Saklananlar eşyanın
  üstünde birbirinin adını görür, avcı görmez. Avcının ekranı sayarken kapalı, YAKALA düğmesi var; gerçek eşyaya basarsa 2 sn bekler.
- Yarışlar (ralli, parkur): biri bitirince sağ üstte adı, tabelanın altında 10'dan geri sayım; süre de 10'a iner (`MiniGame.line_crossed`). Botlara karşı da geçerli.
- Klavye açılınca pencere yukarı kayar (`UI.KeyboardLift`, bütün pencerelerde); kod alanı ve KATIL görünür kalır.
- Açılıştaki İngilizce "Our app wants to stay free" penceresi AdMob panelindeki IDFA mesajıdır, ardından Apple'ın takip izni (ATT) gelir. Öneri: kalsın, AdMob mesajı Türkçeleştirilsin (kullanıcının son sözü bekleniyor).

### Ortak online maç (2026-12-20, bitti; telefonda ve gerçek sunucuda HENÜZ denenmedi)

Odadaki herkes aynı maçı canlı oynar. Parçalar: `net.gd` (kanal, Supabase Realtime Broadcast; ücretsiz plan saniyede 100, ayda 2 milyon
mesaj), `net_match.gd` (kadro, parti puanı), `minigame.gd`/`duel.gd` "Ortak maç" bölümleri, `main.gd` `_start_match`/`_show_results_match`.
Herkes kendi karakterini yollar; oda sahibinin telefonu ("baş") botları, topu, puanı ve bitişi yönetir. İtmelerde `fighter.shove` kullan.
- Lobi: oyunu ve botları oda sahibi seçer (rastgele 3 ya da tek oyun, BOT EKLE / çarpı). Online'da tek başına başlamaz; rakip gelince 20 sn.
  Arkadaş odasında "tekrar" aynı kişileri yeni odaya taşır (`Net.hand_over`).
- Can: online ve arkadaş maçı da 1 can ister (maç başlarken). İki kişilikte kazanan, kalabalıkta ilk iki canını korur; bağlantı koparsa geri gelir.
- Etrafa bakma: boş ekranı yana sürükle (`HUD.LookPad`), bırakınca döner; karakter yönünü korur. (2026-12-22'de değişti: bkz. "Kamera her yöne çevrilir")
- Reklam: ana sayfada elmas düğmesi (mağazayla aynı günlük hak), tek oyun sonunda madalya elmasını 2 katına çıkarma (`hud._offer_double`). **2026-12-22'de değişti:** düğme yalnız kazanana çıkar; kaybeden madalya elmasını alır ama reklam teklifi görmez (kullanıcı kararı).
- Futbolda golden sonra oyunu donduran hata çözüldü: silinen karakter sözlükte anahtar kalınca dolaşma sonsuz döngüye giriyordu.
- Denendi: 18 oyun 2 ve 4 kişiyle aynı sonuç (`tests/net_tests.gd`); iki ayrı oyun sahte sunucuyla oda kur, katıl, oyna, tekrar.
- Telefon denemesi için iki telefonda da yeni build olmalı. Bağlanmazsa Supabase Realtime ayarında herkese açık kanal izni açık mı bak.

**Doğrudan bağlantı (`net_direct.gd`, WebRTC):** Supabase'in ücretsiz mesaj sınırı (saniyede 100, ayda 2 milyon, bütün uygulama için) dolmasın diye
odadakiler tanıştıktan sonra maç verisini birbirine doğrudan yollar; sunucuya oyuncu başına saniyede ~0,1 mesaj kalır. Biri bağlanamazsa ya da hat 1,5 sn
susarsa hepsi sunucu yoluna döner (saniyede 6 konum). Eklenti repoda yok: Codemagic indirir (`WEBRTC_PLUGIN`, sha256). Bilgisayarda denemek için aynı zip'i
köke aç. iPhone build'inde ve mobil veride HENÜZ denenmedi. Aynı Wi-Fi'da iOS yerel ağ izni sorabilir. IP paylaşımı gizlilik metinlerine eklendi.

**Sıradaki adım:** Codemagic'ten main'in build'i alınıp telefonda şunlar denenecek (hiçbiri henüz telefonda görülmedi):
1. Online: oyuncu kartları ve geri sayım çıkıyor mu? Kullanıcı eski build'de "hiçbir şey çıkmıyor" dedi, sebebi bilinmiyor.
   Kırmızı hata çıkarsa altındaki küçük gri yazı sunucunun asıl mesajıdır.
2. Arkadaşlarla: iki telefonla oda kur / kodla katıl.
3. Müzik kapalı kalıyor mu, duraklatma perdesi tam ekran mı, mağaza ve Oyun Seç parmakla kayıyor mu, profil adı kalıcı mı?

4. Reklam ve satın alma (kod main'de, derleme ve telefon denemesi bekliyor). Build'den ÖNCE Codemagic `emulabs_yayin` grubuna
   `ADMOB_APP_ID`, `ADMOB_REWARDED_ID`, `ADMOB_INTERSTITIAL_ID` ya da deneme için `ADMOB_TEST=1` eklenmeli, yoksa build durur.
   App Store Connect'te 3 abonelik + 4 elmas paketi açılmalı (kimlikler aşağıda); fiyatlar ₺49,99 / 129,99 / 799,99 ve
   ₺39,99 / 79,99 / 179,99 / 349,99 (kullanıcı 2026-12-19 onayladı).

**Sonra:** mağaza görsellerinin yeni arayüzle yeniden çekilmesi
(oyunu açmak gerekir, önce kullanıcıya sor), yükleme, inceleme notu.
**Kullanıcının kararı bekleniyor:** oyun yatay; dikey ekran istendi, sonra "değiştirme" dendi (dikeyde menü, mağaza ve tanıtım bozuluyor).


- Çalışma dalı: **`main`** (2026-12-19'da `claude/wonderful-cerf-89j3go` main'e birleştirildi ve kaldırıldı; Codemagic build'i de main'den).
- Godot 4.7.2. `GODOT=godot bash tests/run.sh`: birim, fizik ve yerleşim testleri, 0 hata (2026-12-19).
  4.7 açınca `.import` dosyalarında satır sonu farkı çıkıyor, gerçek değişiklik değil; commit'leme.
- Supabase projesi: `algslhztwofywqsminqp` (https://algslhztwofywqsminqp.supabase.co).
  `online_config.cfg` yerelde var, `.gitignore`'da (anon anahtar gizli değil ama repoya girmiyor).
  Build alacak makinede bu dosya elle oluşturulmalı (`online_config.cfg.example`'dan).

## Yapılanlar

### 2026-12-18 — Supabase bağlantısı
- `online_config.cfg` oluşturuldu, anonim giriş ve RPC'ler canlıda denendi (çalışıyor).

### 2026-12-18 — Güvenlik ve mağaza uyumu (commit 449dd91)
Diğer EMU uygulamalarının retlerinden çıkan dersler (EmuMini 2.1(a)/1.4.1, EmuFit 2.1/4.3, EmuEzan 2.1b) esas alındı.
- **Açık kapatıldı:** `_enter_room`, `_room_json`, `_clan_json`, `_code`, `_me` dışarıdan RPC ile çağrılabiliyordu
  (anon anahtarla bile). `_enter_room` ile dolu/başlamış odaya girilebiliyordu. Hepsi `revoke`.
- `players` tablosuna doğrudan okuma kapatıldı; her şey RPC ile.
- Kupa hilesi: `upsert_player` ilk kayıtta en fazla 300, sonra çağrı başına +30 ve 60 sn'de bir artış (`trophy_at`).
- `start_room`: tam 3 oyun, kimlikler `^[a-z_]{1,24}$`. `create_clan`: ikon/renk doğrulaması.
- Ad filtresi `_clean_name` (oyuncu adı, klan adı/etiketi). Uygunsuz oyuncu adı → "Emuci"; uygunsuz klan → hata.
- Şikayet: `reports` tablosu, `report_player`; 3 farklı şikayetçi → `players.hidden = true`, ad "Emuci".
- Engelle: cihazda `Profile.blocked`; adı "Engellendi" görünür. Bayrak düğmesi liderlik, klan listesi, oda ekranında.
- Veri silme: `delete_my_data` (klan, oda, şikayet, oyuncu, `auth.users` dahil); Ayarlar → "Online verilerimi sil".
- Ayarlar'daki yanlış gizlilik metni düzeltildi (online'da ad/kupa sunucuya gidiyor). Gizlilik / Koşullar / Destek bağlantıları.
- Profilde ad uyarısı: "Online'da görünür, gerçek adını yazma".
- `docs/privacy.html`, `docs/terms.html` yazıldı ve **yayında**:
  https://halilcuneytturhan.github.io/emulabs/privacy.html , https://halilcuneytturhan.github.io/emulabs/terms.html
  (kaynak: `halilcuneytturhan.github.io` reposunda `emulabs/`). Veri sorumlusu Emrullah Memduhoğlu, m.oglu34@icloud.com.
- `backend/dev/mock_server.py` izin listesine yeni RPC'ler eklendi; `backend/README.md`'ye moderasyon bölümü.

### 2026-12-19 — Çoklu dil: Türkçe, İngilizce, İspanyolca
- `scripts/tr.gd`: kaynak metin Türkçe (anahtar), `TEXTS` içinde [İngilizce, İspanyolca]. Ayarlar → Dil; ilk açılışta
  cihaz dili, desteklenmiyorsa İngilizce. Seçim `Profile.lang` içinde.
- **Yeni metin eklerken:** düz yazı kendiliğinden çevrilir, değişkenli yazı `Tr.t("TUR %d") % n` olmalı ve karşılığı
  `TEXTS`'e yazılmalı. `tests/run.sh` eksik çeviriyi yakalar.
- Ekran görüntüsü: `--lang=en` / `--lang=es`. Almanca ve Fransızca kullanıcı isteğiyle yapılmadı.
- Çevrilmeyenler: karakter adları (Pamuk, Bal...), marka adları, EmuLabs.
- 2026-12-19 tamamlandı: gizlilik/koşullar İngilizce ve İspanyolca (`docs/en/`, `docs/es/`, canlıda `emulabs/en|es/`),
  Türkçe sayfalarda dil bağlantısı; `_clean_name`'e İngilizce/İspanyolca kelimeler (`backend/schema.sql`, Supabase'de
  SQL Editor'de yeniden çalıştırılmalı); App Store EN/ES metinlerinde gizlilik bağlantısı kendi dilinde.
  Kalan: uygulama içindeki Gizlilik/Koşullar bağlantıları (`Online.PRIVACY_URL`, `TERMS_URL`) hâlâ Türkçe sayfayı açıyor;
  seçili dile göre `en/` / `es/` açılmalı (menu.gd ve plus_ui.gd başka oturumda düzenlenirken yapılmadı).

### 2026-12-19 — Build öncesi inceleme: Godot 4.7.2'ye geçiş
- Codemagic `xcode: latest` = Xcode 27.2. iOS 27 SDK, UIScene desteklemeyen uygulamayı açmıyor (Apple TN3187);
  Godot 4.5.1 ve 4.6 desteklemiyor, 4.7.2 destekliyor. Codemagic, GitHub testleri ve proje 4.7.2'ye alındı.
- Xcode 16+ imzalama profillerini yeni klasöre koyuyor; takım kimliği adımı iki klasöre de bakıyor.
- ETC2/ASTC doku ayarı açıldı; Codemagic'te yalnız iOS şablonu açılıyor; mikrofon açıklaması eklendi (Godot içinde izin kodu var, oyun kullanmıyor); iOS paketinden `tests/` ve `assets/referans/` çıkarıldı.
- 4.7.2'de birim + fizik testleri ve 18 oyunluk smoke: 0 hata. iOS derlemesi henüz denenmedi.

### 2026-12-19 — App Store Connect formu
- Adlar: "EmuLabs: Mini Oyunlar / Mini Games / Minijuegos" (telefonda EmuLabs). Metinler: `store/app-store-metinleri.md`.
- Kullanıcının bitirdiğini söylediği adımlar: kayıt, kategori, yaş (9+), fiyat/ülkeler (öneri: AB, Çin, Vietnam hariç),
  App Privacy, açıklamalar. Sırada: görselleri yükleme, inceleme notu. "Add for Review" reklamlı build'den sonra.
- Görseller: `STORE_SIZE=2868x1320 godot -- --shot=<klasör> --mode=store --lang=en` (iPad 2752x2064). Önce
  `user://profile.cfg` yedeklenmeli. Seçilenler kullanıcının masaüstünde "EmuLabs App Store Görselleri".
- Düzeltildi: şampiyon ekranında yazı, üst yerine sağ çentik payı kadar aşağı iniyordu (iPhone'da karakteri örtüyordu).

### 2026-12-19 — Telefon testi düzeltmeleri (1. tur)
- Ana sayfa: minder ile isim kartı ayrıldı (`menu.gd` `_place_showcase`), logo büyüdü, sağ kart alta yapışmıyor.
- Ayarlar anahtarları telefonda çift tetikleniyordu (dokunma + fare olayı): `Switch` yalnız fare olayını dinler.
- "Online verilerimi sil" sonucu pencerede kalıyor. `--notch` argümanı iPhone çentik payını taklit eder.
- Ana sayfa kartlarında ikon/yazı ortalandı, mağaza ikonu alışveriş arabası oldu (`Icons` "bag").
- Mağaza: karakter ve minder önizlemeye sığıyor, ürün ikonları büyük, arkada daire var ve ikon dışına çıkabilir (`_ItemIcon.card_scale`; kullanıcı kararı),
  fiyat kartın altına değmiyor. `tests/run_ui.gd` bunları pencere açmadan ölçer (3 ekran boyu x 3 dil).
- Kupa kartı artık ayrı "Kupa Yolu" penceresini açar (`_open_rank`), elmas kartı mağazayı açar.
- Profil adı onay düğmesiyle kaydedilir; klan adı 3-14, etiket 2-4 harf, sayaçlı, yalnız harf/rakam (`_limit`).
- Oyun Seç: fotoğraflı kartlar, 5 tür filtresi (`GAME_KINDS`), kaydırmalı. Yeni oyun eklenince bir türe de yaz.
- Oyun içi oyuncu kartları büyütüldü (`hud.gd` `_chip`).
- Müzik ayrı ayar oldu (`Profile.music`); kapalıyken hiçbir ekran geri açamaz (test: `_test_music`).
- Lobi yenilendi (`lobby.gd`): oyuncu kartları, geri sayım, kod kutuları + kopyala, hata ekranı (tekrar dene / botlarla oyna),
  sahibi kaybolan odadan 25 sn sonra kendi odasına geçer. Testler sahte sunucuyla; **canlı sunucuda denenmedi**.
- Oyunlarda oyuncu her zaman MAVİ, rakip KIRMIZI; baş üstünde "SEN" yazar (`Fighter.tag`), skor altında kim olduğu (`hud.set_sides`).
- Mağaza ürünleri artık `scripts/item_art.gd` içinde SVG olarak yazılıyor ve yüksek çözünürlükte resme çevriliyor (eski çizimin kenarları
  yumuşatılmıyordu; Compatibility çizicide 2B MSAA yok). Yeni ürün türü: `_hat/_glasses/...` içine şekil, `_ItemIcon.bounds` içine ölçü.
- Ana sayfa: karakter %18 büyüdü (`SHOW_SCALE`), minder indi. "Nasıl oynamak istersin" üç büyük kart (`_mode_card`).
- Botlara karşı: Oyun Seç penceresi açılır; ilk kart "Rastgele" (3 oyunluk parti), üstte bot seviyesi Kolay/Orta/Zor (`Profile.bot_level`).
  Oyunlar `Profile.bot(kolay, orta, zor)` ile okur; orta = eski denge. Online ve arkadaş odalarında hep orta (`Profile.play_level`).
  **Kolay/Zor değerleri oynanarak denenmedi.**
- Elmas yetmezse `UI.gem_short` penceresi: oyunda duraklatıp mağazaya, mağazada oynama ekranına götürür.
- Ayarlar: gizlilik kartı dokununca açılır; "Online verilerimi sil" artık online kapalıyken de görünür (silinecek veri olmadığını söyler).
- Oyun içi üst çubuk yenilendi: tek tabela, süre çubuğu içinde, ek bilgi altta hap. Karşılıklı skor olmayan oyunlar `hud.set_stats` kullanır
  (TUR 2/3 · SIRA 3/3 gibi adlı kutular).
- Can sistemi (`Profile.spend_heart / settle_heart / tick_hearts`): 5 can, 15 dakikada 1 dolar, 50 elmasa hepsi dolar. Yalnız botlara karşı
  oyunlar 1 can harcar (3 oyunluk parti toplam 1); madalya ya da partide ilk iki canı geri verir. Online/arkadaş odası harcamaz.
  Can oyun başında alınır, yarıda çıkınca geri gelmez. Can penceresinde "Reklam izle · 1 can" düğmesi var (`Ads.take_heart`, günde 5; Plus üyesi reklamsız alır;
  reklam hazır değilse düğme görünmez).
- Elmas ekonomisi (karar 2026-12-19, satın alımlara hazırlık): madalya o oyunda rekor olunca tam (60/40/25, sınırsız),
  tekrarında 12/8/5 (`MEDAL_REPEAT`). Tekrar madalya, isabet (+5), raunt (+20), parti şampiyonu (+50, eskiden 100)
  `Profile.earn_diamonds` ile verilir; günlük sınır `DAILY_EARN_CAP` = 190 (2026-12-22'ye kadar 250; 60'ı günlük görevlere ayrıldı). Satın alma ve başlangıç elması `add_diamonds`.
  Reklam ödülleri (ads.gd: mağazada bedava 50 elmas günde 5, parti sonu ödüllü reklam) sınıra sayılmaz.
  **Fiyat kararı (kullanıcı 2026-12-19): koddakiler kalır** — paketler 500/1200/3000/7000 elmas = 39,99/79,99/179,99/349,99 ₺,
  Plus (yalnız reklamsız) 49,99/129,99/799,99 ₺. Reddedilen öneri: 5 paket + başlangıç paketi + Plus'a can/elmas, 7 günlük giriş ödülü.
- Mekanik düzeltmeleri (2026-12-19, kullanıcı: "duvarın içinden geçiyor, çok uzaktan topa vuruyor"; **telefonda denenmedi**):
  sebep, alçak duvarların üstünden zıplanabilmesiydi. Artık `Fighter.LAYER_FENCE` katmanında yalnız karakteri durduran yüksek görünmez
  sınır var (`fence`, `fence_rect`, `Arena.fence_ring`); yeni arena eklerken bunu da koy. Futbolda şut mesafesi 5 → 2,6 m (`KICK_RANGE`).
  Duvara dayanıp atılan mızrak/ponpon duvarı geçmez. Saklambaçta avcı uzaktan yakalamaz, koşup yanına gelir (`CATCH_RANGE`).
  Makasçı'da duvar arkasından suçlama/kesme yok. Parkurda makara ve kayan blok, ipte ve kalede direkler katı; rallide arabalar iç içe geçmez.
  Testler: `physics_tests.gd` `_walls`, `_reach`, `_shots`.
- LOD ve culling (2026-12-19, **telefonda denenmedi**): `scripts/lod.gd` küre/kapsül/silindir/halkayı uzaklığa göre sadeleşen modele
  çevirir, `Plush.add_mesh` bunu kendiliğinden kullanır (elle `mi.mesh =` yazarsan `Lod.of(...)` ile sar). 1 pikselin altındaki parça
  çizilmez, uzak süs gölge düşürmez (`Plush.no_shadow`), boncuk dizileri kümelenir (`Plush.many`), güneş gölgesi 2 bölmeli.
  `Plush.wool` artık ORTAK malzeme verir; sonradan rengi değişecekse `Plush.own_wool`. Örtme (occlusion) culling eklenmedi:
  kamera tepeden bakıyor, arkada saklanan az şey var.
- Kullanıcı testi turu (2026-12-19, **telefonda denenmedi**): sol üst çarpı önce sorar (`hud._ask_leave`). Oyun başında "NASIL KAZANILIR?"
  kartı 8 sn durur, duraklatınca da okunur (`MiniGames.GOALS`; yeni oyun eklenince buraya da yaz). Minder'de halkanın üstünde ne
  yapılacağı yazar. Üst tabelada bütün oyuncular var (`hud.set_players`, oyunlarda `_crew_*`).
  Mağaza ürünleri kutu içinde, 2x3 tam görünür. Envanter aynı pencerenin `owned = true` hali (`menu._open_inventory`).
  Elmas sekmesi ve ana sayfadaki PLUS artık her cihazda görünür; satış olmayan cihazda (bilgisayar) fiyat yerine "App Store" yazar.
  Ana sayfa vitrini boş alana göre kendini büyütür (`_place_showcase`). Kolyenin önü ağzın altında (test: `_test_necklace`).
- Ayaklar zemine girmez (2026-12-19): inişte gövde yay gibi çöker, bacak gövdeye doğru kısalır (`Fighter._foot_lift`). Zeminden kabarık
  süs (halı, düğme, çizgi) eklerken `Fighter.step_on(Plush.add_mesh(...))` ile sar, yoksa ayak içine gömülür. Test: `physics_tests.gd` `_feet`.
- Duraklatma perdesi bütün ekranı kaplar; içinde ses ve müzik düğmeleri kayıtlı ayarı gösterir.
- Otomatik nişan bilerek aynen bırakıldı (kullanıcı kararı).
- Kullanıcı isteği: oyunu görsel kontrol için açma (limit yiyor); yalnız penceresiz testleri çalıştır.

### 2026-12-19 — Reklam, üyelik, elmas satışı (telefonda DENENMEDİ)
- `scripts/ads.gd` (AdMob, Poing eklentisi 5.1.0 `addons/admob`): ödüllü = parti sonu (birinci +100, diğer +50) ve mağazada
  bedava 50 elmas (günde 5). Geçiş = parti bitince ve 3 tek oyunda bir, en az 3 dk arayla; ilk partide, oyun içinde, lobide yok.
- `scripts/iap.gd` (StoreKit 2, hrk4649/godot_ios_plugin_iap 0.5.0): ürün kimlikleri `emulabs_plus_weekly|monthly|yearly`,
  `emulabs_gems_500|1200|3000|7000`. Fiyatlar App Store'dan okunur. `scripts/plus_ui.gd` üyelik penceresi. Mağazada "Elmas" sekmesi
  her cihazda görünür, satın alma yalnız iPhone'da çalışır. Plus üyesi ödülleri reklamsız alır.
- Elmaslar yalnız cihazda: uygulama silinirse parayla alınan da gider (mağazada ve koşullarda yazıyor).
- Codemagic: `emulabs_yayin` grubuna `ADMOB_APP_ID`, `ADMOB_REWARDED_ID`, `ADMOB_INTERSTITIAL_ID` **zorunlu**, yoksa build durur.
  Kimlikler gelmeden deneme için `ADMOB_TEST=1` (App Store'a gönderirken silinir). Satın alma eklentisi Godot 4.7.2 ile kaynaktan derlenir
  (hazır paketi 4.8 için). Bu adımlar Codemagic'te henüz çalıştırılmadı.
- AdMob panelinde GDPR ve IDFA mesajları yayınlanmazsa izin durumu belli olmaz, reklam çıkmaz.
- `docs/privacy.html` ve `docs/terms.html` güncellendi; canlı siteye 2026-12-19 kondu (sürüm 1.1).
- App Store Connect: Paid Apps sözleşmesi + banka/vergi, 3 abonelik (tek grup) ve 4 sarf malzemesi (consumable), ilk gönderimde sürüme eklenmeli.

## Açık işler (sırayla)

1. **Yeni `backend/schema.sql`: kullanıcı 2026-12-19'da çalıştırdığını söyledi; canlı sınama bekliyor** (bu makinede
   `online_config.cfg` yok, anon anahtar gerekiyor). 2026-12-18 kontrolünde canlıda hâlâ eski şema vardı
   (küfürlü ad ve 99999 kupa kabul ediliyordu, `delete_my_data` yoktu). Claude canlıda tekrar sınayacak: `_code` çağrısı reddedilmeli, "orospu" adı "Emuci" olmalı,
   kupa +30 ile sınırlanmalı, `delete_my_data` çalışmalı.
2. **Test artığı temizlenecek** (eski şemayı sınarken oluştu):
   ```sql
   delete from public.clan_members where clan_id in (select id from public.clans where code = '76DEPN');
   delete from public.clans where code = '76DEPN';
   delete from public.players where id = 'c9137504-6c3e-4e05-9b56-a32436fc3fa7';
   delete from auth.users where id = 'c9137504-6c3e-4e05-9b56-a32436fc3fa7';
   ```
   Ayrıca Authentication → Users'ta denemelerden kalan birkaç anonim kullanıcı var; silinebilir.
3. Şikayetleri 24 saat içinde inceleme alışkanlığı (Table Editor → `reports`; geri almak: `hidden = false`).
   Koşullarda "24 saat" sözü verildi.
4. Gerçek cihazda deneme: bayrak düğmesi, şikayet/engelle, "Online verilerimi sil", gizlilik bağlantıları.
5. App Store Connect (gönderimde):
   - Age Rating: User-Generated Content = Evet (adlar diğerlerine görünüyor), Advertising = Evet.
   - App Privacy: User ID, Other User Content (oyuncu/klan adı), Gameplay Content → App Functionality, bağlı, takip yok.
   - Privacy URL: https://halilcuneytturhan.github.io/emulabs/privacy.html
   - İnceleme notuna: hesap yok (anonim), şikayet/engelle yerleri, veri silme yeri, online'ın arkadaşla nasıl deneneceği.
   - iOS Takım Kimliği `export_presets.cfg`'de hâlâ boş.
6. Google Play Data Safety formu aynı bilgilerle.
7. (İsteğe bağlı) Supabase Auth'ta anonim kayıt kötüye kullanımına karşı CAPTCHA / oran sınırı.
8. README'deki eski "Sıradaki işler" hâlâ geçerli (canlı çok oyunculu, madalyalar, iPhone denemesi).

## Kurallar / kararlar

- **Uygulama adı: EmuLabs** (karar 2026-12-19; eski ad "EMU Mini Oyunlar"). Paket kimliği aynı: `com.emulabs.minioyunlar`.

- Push yalnızca kullanıcı isteyince. Gizli anahtarları (service_role, Apple, imza) kullanıcı girer.
- **Gerçek parayla satış (karar 2026-12-19, eski "satış yok" kararının yerine):** elmas paketleri + EmuLabs Plus (haftalık/aylık/yıllık, reklamsız). Analitik yok.
- **Reklam (karar 2026-12-18): Google AdMob, kişiselleştirilmiş (ATT izniyle), ödüllü + geçiş reklamı.**
  Metinler buna göre güncellendi (docs/privacy.html, docs/terms.html, menu.gd Ayarlar gizlilik yazısı).
  Kod 2026-12-19'da yazıldı (bkz. Yapılanlar, "Reklam, üyelik, elmas satışı"). İlk plandaki gerekenler: Godot AdMob eklentisi, ATT penceresi (NSUserTrackingUsageDescription),
  GADApplicationIdentifier + SKAdNetworkItems Info.plist, Google UMP (AB/UK izni), Codemagic'e gerçek
  AdMob kimlikleri (emulabs_yayin), test kimliğiyle yayına çıkmama kontrolü (EmuAstro yaml'ı gibi).
  App Privacy: Device ID + Advertising Data = Third-Party Advertising, takip EVET; Coarse Location,
  Crash/Performance = reklam, bağlı değil. Age Rating: Advertising = Evet.
- docs/ değişince canlı site (halilcuneytturhan.github.io reposu, emulabs/) ayrıca güncellenmeli.
- Telif: başka oyunların adı/karakteri/görseli kullanılmaz; markalar EMU'ya özgü.

---

# B. Oyun geliştirme (EMU Labs)

Yeni oturuma başlamadan önce bu dosyayı oku: yapılanlar, kararlar ve sıradaki işler burada.
Bu dosyada yazılı olan hiçbir şey silinmez; değişen durumlar güncellenir, yeni işler eklenir.

Son güncelleme: 18 Aralık 2026 (mızrak, kalkan, Codemagic)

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

### 18 Aralık 2026 (devam 2): mızrak, kalkan, Codemagic
- Mızrak: oyuncunun yardımlı nişanına küçük sapma (botlar 0.8, oyuncu 0.5).
- Kalkan: hedef 30 → 20 sn; madalyalar 20 / 10 sn / bir kez al. Yerden alma ve çalmada en yakın oyuncu alır.
- `codemagic.yaml`: bu oturumda ayrı bir sürüm yazıldı, ama main'de başka oturumun eklediği iş akışı zaten vardı (Godot 4.5.1, Supabase zorunlu, ekip kimliği imzalama profilinden). Main'deki korundu, benimki atıldı. Adımlar o dosyanın başında.

## Sıradaki işler

### Kullanıcının yapacakları
- [ ] Supabase kurulumu (`backend/README.md` adımları). Kurulmadan online menüler kapalıdır, "Botlara karşı" çalışır.
- [ ] Telefonda deneme: dokunmatik kontroller, performans, açılış ekranı, müzik ve sesler.
- [ ] Mağaza: Android imzası ve Play Store; App Store için Mac, Xcode ve Apple geliştirici hesabı. (Güncelleme: App Store için Mac gerekmez; Codemagic iş akışı hazır. Codemagic'te uygulamayı ekle, `codemagic.yaml` başındaki adımları yap, "iOS App Store (TestFlight)" iş akışını başlat)

### Benim yapacaklarım (Claude)
- [x] Ralli: rakip hızı eşitlenmesine rağmen otomatik oyuncu 4'te 4 kazanıyor. Başlangıç sırası, turbo zamanlaması ve viraj çizgisine bakılacak. (18 Aralık: düzeltildi, pole ve iç şerit avantajı)
- [x] Parkur ve ponpon: otomatik oyuncu hiç kazanmıyor. Bot gücü ve madalya eşikleri gözden geçirilecek (ponpon altını 8 patlatma, kimse ulaşmıyor; eşik 6 olabilir). (18 Aralık: düzeltildi; ponpon eşiği 8 kaldı)
- [x] Makasçı: ölçüm aracında otomatik oyuncu suçlama yapmıyor olabilir; kontrol edilecek. (18 Aralık: doğrulandı ve ölçüm için düzeltildi)
- [ ] Futbol, kule, kalkan denge sonuçları alınacak ve bu nota yazılacak. (Kule ve kalkan alındı; futbol kaldı. Futbol ölçümü için `BAL_RUNS=2` bile çok uzun sürüyor, maç süresi 90 sn)
- [x] Saklambaç: avcı bir kademe daha güçlendirilebilir. (18 Aralık: yapıldı)
- [x] Mızrak: otomatik oyuncu 1'e 1 düelloda hep kazanıyor; düello botunun gücü incelenecek. (18 Aralık: 10 turluk ölçümde 4/10, dengeli; önceki 4/4 şanstı. Oyuncunun kusursuz yardımlı nişanına küçük sapma eklendi)
- [x] Kalkan: altın madalya (30 sn tutmak) ölçümde hiç alınmadı; eşik 20 sn olabilir. Gerçek oyunda bakılacak. (18 Aralık: hedef 20 sn, gümüş 10 sn. Ayrıca kalkanı yerden alma ve çalmada liste sırası oyuncuya avantaj veriyordu, artık en yakın alır: 5/6 → 3/8)
- [ ] Codemagic iOS derlemesi çalıştırılacak (main'deki `codemagic.yaml`). Godot'nun iOS dışa aktarımı bu ortamda denenemedi (macOS ve 1 GB'lık şablon gerekiyor); hata çıkarsa günlüğe göre düzeltilecek.
- [ ] Android: Codemagic'e Android iş akışı (imza anahtarı ve Play Store) henüz eklenmedi.
- [ ] Gerçek oyuncu geri bildirimi gelince zorluk ayarları buna göre güncellenecek.

### Büyük işler (ayrı karar gerektirir)
- [ ] Maç içi canlı çok oyunculu (hareket ve fizik eşitleme). Şu an online partide herkes aynı 3 oyunu ayrı oynar ve sonuçlar karşılaştırılır. Canlı oyun için ayrı bir sunucu katmanı gerekir.

---

## Oturum notları
- Çalışma dalı: `main` (eskiden `claude/emulabs-fixes-1797593318`). Push kullanıcı onayıyla.
- Commit sonuna Co-Authored-By ve Claude-Session satırları eklenir.
- Kullanıcı Türkçe yazar. Sade, canlı, premium görünüm ister; göze batan yazıları sevmez; telif konusunda hassastır.
