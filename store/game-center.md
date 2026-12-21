# Game Center kurulumu (bir kez, kullanıcı yapar)

Bunlar yapılmadan da build çıkar ve oyun çalışır; yalnız Game Center tabloları boş kalır.

## 1. Uygulama kimliğinde Game Center açık mı? (build'den önce)
1. <https://developer.apple.com/account/resources/identifiers/list> → `com.emulabs.minioyunlar`.
2. Listede **Game Center** işaretli olmalı. İşaretliyse 2. bölüme geç.
3. Değilse işaretle, **Save**. Eski profil geçersiz olur: **Profiles** bölümünde `com.emulabs.minioyunlar` App Store profilini aç,
   **Edit → Save** ile yenile, sonra Codemagic'te Code signing identities → **Fetch profiles** ile yeniden al.

Codemagic günlüğünde "Takım kimliği ve sürüm" adımı `Game Center: true` yazmalı. "UYARI: profilde Game Center yok" yazarsa 3. adım eksiktir.

## 2. Tablolar (App Store Connect → EmuLabs → Growth & Marketing → Game Center)
**Leaderboards → +** ile iki tablo. Kimlikler harfi harfine aynı olmalı:

| | Tüm zamanlar | Haftalık |
|---|---|---|
| Tür | Classic | Recurring |
| Reference Name | Kupa | Haftalık kupa |
| Leaderboard ID | `emulabs.kupa` | `emulabs.haftalik` |
| Score Format | Integer | Integer |
| Submission Type | Best Score | Best Score |
| Sort Order | High to Low | High to Low |
| Score Range | 1 - 100000 | 1 - 100000 |
| Başlangıç | yok | gelecek pazartesi 00:00 UTC (Türkiye 03:00) |
| Süre / tekrar | yok | 7 gün / 7 gün |

Diller (Add Language):

| Dil | Tüm zamanlar | Haftalık | Suffix |
|---|---|---|---|
| Türkçe | Kupa | Haftanın Kupaları | kupa |
| İngilizce | Trophies | Weekly Trophies | trophies |
| İspanyolca | Trofeos | Trofeos de la semana | trofeos |

## 3. Sürüme ekle
App Store sürüm sayfasında **Game Center** kutusunu işaretle, iki tabloyu ekle (incelemeye uygulamayla birlikte gider).
