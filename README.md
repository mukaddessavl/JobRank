# JobRank API

Yazılım geliştirme bilgi yarışmasının backend'i: 10 soruluk turlar, haftalık puan tablosu ve "Haftanın Yazılım Mühendisi" vitrini.
.NET 10, ASP.NET Core Web API, EF Core, SQL Server, ASP.NET Core Identity, JWT.

## Kurulum

Bağlantı dizesi ve imza anahtarı depoya yazılmaz. Depo kökündeki `.env` dosyasından okunur; bu dosya Git'e girmez.

```bash
cp .env.example .env
```

`.env` içindeki değerleri doldur (`Jwt__SigningKey` için: `openssl rand -base64 48`), ardından:

```bash
dotnet tool restore
dotnet ef database update -p src/JobRank.Infrastructure -s src/JobRank.Api
dotnet run --project src/JobRank.Api
```

`database update` şemayı kurar ve soru tablosu boşsa 50 başlangıç sorusunu ekler. `TrustServerCertificate=True` sunucunun kimliğini doğrulamayı kapatır; yalnızca yerel veritabanında kullan.
Swagger arayüzü: `http://localhost:5133/swagger` (yalnızca Development ortamında). `register` veya `login` çağırınca token kendiliğinden tanınır ve korumalı endpoint'ler kullanılabilir. Örnek istekler: [JobRank.Api.http](src/JobRank.Api/JobRank.Api.http).

Üretimde aynı adlar (`ConnectionStrings__Default`, `Jwt__SigningKey`) barındırma panelinde ortam değişkeni olarak tanımlanır. Gerçek ortam değişkenleri `.env` dosyasından önceliklidir.

Android uygulaması [mobile](mobile/README.md) klasöründedir.

## Projeler

| Proje | Sorumluluk |
|---|---|
| `JobRank.Domain` | Entity'ler, enum'lar, tur kuralları |
| `JobRank.Application` | DTO'lar, puanlama, soru seçimi, maç, sıralama ve arşivleme servisleri |
| `JobRank.Infrastructure` | EF Core, migration'lar, Identity, token üretimi, arka plan işi, soru havuzu |
| `JobRank.Api` | Controller'lar, JWT doğrulama, hata yanıtları, oran sınırlama |
| `JobRank.Tests` | Kural, veritabanı (SQLite) ve HTTP testleri |

## Endpoint'ler

`/api/auth/*` dışındakiler `Authorization: Bearer <accessToken>` ister.

| Metot | Yol | Açıklama |
|---|---|---|
| POST | `/api/auth/register`, `/login` | Access ve refresh token döner |
| POST | `/api/auth/refresh`, `/logout` | Token'ı yeniler / oturumu iptal eder |
| GET | `/api/home/showcase` | Haftanın lideri ve kullanıcının puanı, sırası |
| POST | `/api/matches/start` | 10 soru verir; açık maç varsa onu döndürür |
| POST | `/api/matches/{matchId}/submit` | Cevapları puanlar, haftalık toplamı günceller |
| GET | `/api/leaderboard/weekly?page=1&pageSize=20` | Haftalık sıralama ve kullanıcının sırası |
| GET | `/api/leaderboard/champions?page=1&pageSize=20` | Geçmiş haftaların birincileri |

Hatalar `ProblemDetails` biçimindedir. İş kuralı hatalarında sabit bir `code` alanı bulunur:
`daily_limit_reached`, `match_already_submitted`, `match_expired`, `match_not_found`, `invalid_answers`, `inconsistent_timing`, `insufficient_questions`, `invalid_credentials`, `invalid_refresh_token`, `email_taken`, `registration_failed`.

## Kurallar

- **Puan:** 100 / 130 / 160 temel puan, `(20 - saniye) * 2` hız bonusu, üst üste 3. doğrudan itibaren her doğruya +25. En yüksek maç puanı 1820.
- **Süre:** `responseTimeSeconds` aşağı yuvarlanmış tam saniyedir. Süresi dolan soruda `selectedOption: null` gönderilir. Maç, başladıktan 260 saniye sonra kapanır.
- **Hafta:** Pazartesi 00:00, Europe/Istanbul. Puan, maçın gönderildiği haftaya yazılır.
- **Günlük limit:** 5 maç. Yarıda bırakılan maçlar da sayılır.
- **Eşitlik:** Puana önce ulaşan önde olur.
- **Şampiyon arşivi:** Hafta kapandıktan 5 dakika sonra kayda uygun olur; iş 15 dakikada bir çalışır ve kaçırılan haftaları tamamlar.

Limit ve süreler `appsettings.json` içindeki `Game` bölümünden değiştirilir.

## Test

```bash
dotnet test
```
