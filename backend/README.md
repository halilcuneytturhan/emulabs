# Online kurulumu (Supabase)

Oyun, online için ücretsiz katmanı yeterli olan **Supabase** kullanır. Sunucu kodu yazmana gerek yok:
tüm mantık `schema.sql` içindeki veritabanı fonksiyonlarında.

## Senin yapacakların (tek seferlik, ~5 dakika)

1. <https://supabase.com> -> **New project** (bölge: sana yakın olan, ör. Frankfurt).
2. **Authentication -> Sign In / Providers -> Anonymous Sign-Ins** seçeneğini **aç**.
   (Oyuncular hesap açmadan, cihazda saklanan anonim kimlikle girer.)
3. **SQL Editor -> New query**. `backend/schema.sql` dosyasının **tamamını** yapıştır, **Run**'a bas.
   Hata vermemeli; tekrar çalıştırmak da güvenlidir.
4. **Project Settings -> API** sayfasından iki değeri kopyala:
   - **Project URL**
   - **anon public** anahtarı
5. `online_config.cfg.example` dosyasını `online_config.cfg` olarak kopyalayıp bu iki değeri yaz.
   (Geliştirirken `user://online.cfg` de olur; oyun önce onu, sonra bunu okur.)
6. Oyunu aç: **OYNA -> ONLINE / ARKADAŞLARLA** artık çalışır. Ayar yoksa menüde
   "Online henüz kurulmadı" uyarısı çıkar ve BOTLARA KARŞI modu çalışmaya devam eder.

`anon public` anahtarı gizli değildir (istemciye gömülmek için tasarlanmıştır). Güvenlik,
veritabanındaki RLS kuralları ve fonksiyonlardadır: tablolara doğrudan yazılamaz.

## Ne yapıyor?

| Özellik | Nasıl |
|---|---|
| ONLINE | `quick_match`: bekleyen odaya girer, yoksa oda açar. Oda sahibi dolunca ya da 10 sn sonra başlatır. |
| ARKADAŞLARLA | `create_room` 5 harfli kod üretir, `join_room` ile katılınır. Sahibi BAŞLAT der. |
| Parti | Sunucu 3 oyunu seçer (`start_room`); odadakiler canlı kanaldan (Realtime Broadcast, `scripts/net.gd`) **aynı maçı birlikte** oynar; liste oyunu ve bot sayısını taşır (`futbol_bb`, boş yer `tek`). Sonuç `submit_result` ile gönderilir, sıralama galibiyet sayısı, eşitlikte toplam süre ile belirlenir. |
| Klan | `create_clan`, `join_clan` (6 harfli kod), `my_clan`, `leave_clan`. Üyeler ve klan kupası sunucudan gelir. |
| Liderlik | `weekly_leaderboard`: bu hafta (pazartesi 00:00 UTC'den beri) en çok kupa kazanan 20 oyuncu ve kendi sıran. `leaderboard`: tüm zamanlar, ilk 20. |

### Önemli sınır
Online partide oyuncular **aynı anda aynı oyunları oynar ve sonuçları karşılaştırılır**; maç içinde
birbirlerinin hareketini canlı **görmezler** (rakipler botlardır, odadaki gerçek oyuncuların
karakterini taşırlar). Canlı çok oyunculu fizik senkronu ayrı bir ağ katmanı gerektirir
(sunucu + durum eşitleme) ve bu sürümde yoktur.

## Yerelde deneme (Supabase olmadan)

`backend/dev/mock_server.py`, `schema.sql`'i yerel PostgreSQL'de çalıştırıp Supabase'in
HTTP arayüzünü taklit eder. Üretimde kullanılmaz.

```bash
# PostgreSQL'de bir veritabanı hazırla (auth şeması için dev/auth_stub.sql)
createdb emutest
psql emutest -f backend/dev/auth_stub.sql
psql emutest -f backend/schema.sql
python3 backend/dev/mock_server.py --port 8765 --db emutest
```

Sonra `user://online.cfg` içine `url = "http://127.0.0.1:8765"` ve herhangi bir `anon_key` yaz.

## Moderasyon ve mağaza uyumu

- **Ad filtresi:** oyuncu, klan adı ve klan etiketi sunucuda `_clean_name` ile süzülür. Uygunsuz oyuncu adı "Emuci" olur, uygunsuz klan adıyla klan kurulamaz.
- **Şikayet / engelle:** liderlikte, klan listesinde ve odada her adın yanında bayrak düğmesi var. Şikayetler `reports` tablosuna düşer. 3 farklı oyuncu şikayet edince ad otomatik gizlenir (`players.hidden`). Panelden **24 saat içinde** bak (Table Editor → `reports`). Gizlemeyi geri almak için `hidden = false` yap.
- **Veri silme:** Ayarlar → "Online verilerimi sil" `delete_my_data` çağırır. Anonim kullanıcı dahil her şey silinir.
- **Kupa hilesi:** `upsert_player` artışı 60 sn'de bir kabul eder; geçen her 3 dakika için +30, en çok 300.
- Gizlilik ve koşul sayfaları: `docs/privacy.html`, `docs/terms.html`. Bunlar `halilcuneytturhan.github.io/emulabs/` altına konmalıdır, çünkü oyun bu adrese bağlanıyor.
