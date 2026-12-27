# Flutter şablonu

iOS, Android ve web. [Backend şablonuna](https://github.com/YunusEmreUgr/backend_template) bağlanır.

## Çalıştırma

Önce backend'i başlatın, sonra:

```powershell
flutter pub get
flutter run
```

Tarayıcıda çalıştırırken backend'in izin verdiği kapıyı kullanın: `flutter run -d chrome --web-port 8080`. Gerçek telefonda `--dart-define=API_URL=http://BILGISAYAR_IP:5212` ekleyin ve backend'i `--urls http://0.0.0.0:5212` ile başlatın.

## Uyarlama

- `lib/app_config.dart`: ad, renk, köşe yuvarlaklığı, tanıtım metinleri; giriş (`simple`, `hero`, `card`), ana sayfa (`dashboard`, `tiles`, `feed`) ve gezinme (`bottomBar`, `drawer`) düzenleri
- `lib/modules.dart`: modüller. Bir kayıt eklemek liste (`list`, `grid`, `feed`), detay ve form ekranlarını hazır getirir
- `lib/core/l10n.dart`: İngilizce metinler. Eksik çeviriyi test yakalar

Hazır ekranlar: tanıtım, giriş, kayıt, kodla giriş, iki adımlı doğrulama, şifre sıfırlama, profil, oturumlar, bildirimler, premium, tema ve dil, hesap silme, bakım, zorunlu güncelleme.

## Google ve Apple girişi

İstemci kimlikleri backend ayarlarından gelir. Ayrıca:

- **Google, Android:** Google Cloud'da paket adı ve SHA-1 ile Android istemcisi oluşturun.
- **Google, iOS:** iOS istemcisinin ters çevrilmiş kimliğini `ios/Runner/Info.plist` içinde `CFBundleURLTypes` olarak ekleyin.
- **Apple:** Xcode'da `Signing & Capabilities` altında `Sign in with Apple` ekleyin. Düğme yalnızca iOS ve macOS'ta görünür.

Ayarı eksik sağlayıcı geliştirmede "ayar eksik" yazısıyla görünür, yayında gizlenir.

## Yayın

1. `com.template.frontend_template` paket adını Android ve iOS'ta kendi adınızla değiştirin.
2. `android/key.properties` dosyasını oluşturun (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Bu dosya git'e girmez.
3. Derleyin:

```powershell
flutter build appbundle --dart-define=API_URL=https://api.alanadiniz.com
```

Yayın sürümü yalnızca HTTPS adresle çalışır.
