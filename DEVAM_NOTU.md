# EmuLabs — devam notu

Her oturumun başında bunu oku. Yapılanlar, açık işler ve kararlar burada. Bu dosyada yazılı olanı **silme**, güncelle
(biten işi "Yapılanlar"a taşı, tarih ekle).

## Durum (2026-12-18)

- Varsayılan dal: `claude/wonderful-cerf-89j3go` (repo varsayılanı bu; `main` eski).
- Godot: proje 4.5.1 ile yazıldı; bu makinede 4.7.2 var, testler onunla geçiyor (104 kontrol, 0 hata).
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

## Açık işler (sırayla)

1. **Yeni `backend/schema.sql` Supabase'de çalıştırılmadı.** 2026-12-18 kontrolünde canlıda hâlâ eski şema vardı
   (küfürlü ad ve 99999 kupa kabul ediliyordu, `delete_my_data` yoktu). Kullanıcı dosyanın tamamını SQL Editor'de
   çalıştıracak. Sonra Claude canlıda tekrar sınayacak: `_code` çağrısı reddedilmeli, "orospu" adı "Emuci" olmalı,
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
   - Age Rating: User-Generated Content = Evet (adlar diğerlerine görünüyor). Reklam yok.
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
- Gerçek parayla satış yok; elmaslar oyunla kazanılır. Analitik yok.
- **Reklam (karar 2026-12-18): Google AdMob, kişiselleştirilmiş (ATT izniyle), ödüllü + geçiş reklamı.**
  Metinler buna göre güncellendi (docs/privacy.html, docs/terms.html, menu.gd Ayarlar gizlilik yazısı).
  Kod henüz yazılmadı. Gerekenler: Godot AdMob eklentisi, ATT penceresi (NSUserTrackingUsageDescription),
  GADApplicationIdentifier + SKAdNetworkItems Info.plist, Google UMP (AB/UK izni), Codemagic'e gerçek
  AdMob kimlikleri (emulabs_yayin), test kimliğiyle yayına çıkmama kontrolü (EmuAstro yaml'ı gibi).
  App Privacy: Device ID + Advertising Data = Third-Party Advertising, takip EVET; Coarse Location,
  Crash/Performance = reklam, bağlı değil. Age Rating: Advertising = Evet.
- docs/ değişince canlı site (halilcuneytturhan.github.io reposu, emulabs/) ayrıca güncellenmeli.
- Telif: başka oyunların adı/karakteri/görseli kullanılmaz; markalar EMU'ya özgü.
