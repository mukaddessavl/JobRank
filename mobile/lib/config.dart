/// API adresi derleme sırasında verilir:
/// `flutter run --dart-define=API_BASE_URL=https://ornek.com`
///
/// Varsayılan, Android emülatöründen geliştirme bilgisayarına giden adrestir.
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:5133');
