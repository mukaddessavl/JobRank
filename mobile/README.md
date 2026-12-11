# JobRank mobil

Flutter ile yazılmış Android uygulaması.

## Çalıştırma

Önce API'yi başlat (kök [README](../README.md)), ardından bu klasörde:

```bash
flutter emulators --launch jobrank_pixel
flutter run
```

Varsayılan API adresi `http://10.0.2.2:5133`; Android emülatöründen geliştirme bilgisayarına gider. Başka bir sunucu için:

```bash
flutter run --dart-define=API_BASE_URL=https://api.ornek.com
```

USB ile bağlı gerçek telefonda `adb reverse tcp:5133 tcp:5133` çalıştırıp `API_BASE_URL=http://localhost:5133` kullan.

## Yapı

| Klasör | Sorumluluk |
|---|---|
| `lib/api` | API istemcisi, oturum ve token yenileme, modeller |
| `lib/match` | Tur kuralları: geri sayım, süre dolması, cevapların toplanması |
| `lib/screens` | Giriş, meslek seçimi, ana sayfa, maç, sonuç, sıralama, şampiyonlar |
| `lib/admin` | Soru, meslek ve admin yönetimi; yalnızca yetkili hesaplarda görünür |
| `lib/widgets` | Ortak görsel parçalar: yarışma zemini, düğmeler, animasyonlar, listeler |

Puan uygulamada hesaplanmaz; yalnızca cevaplar ve süreler gönderilir.

## Test

```bash
flutter analyze
flutter test
```
