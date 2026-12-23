# Fores Yönetim Paneli

Fores e-ticaret platformunun web yönetim paneli. **Aycom** tarafından geliştirilir ve sürdürülür.

Panel; ürün, sipariş, müşteri, fiyat ve ERP (1C) kaynaklarını tek yerden yönetir. Verileri `ecommerce-api` servisinden alır.

## Özellikler

- **Ürünler:** ürünler, varyant grupları, önerilen ürünler, satış birimi önerileri, toplu satış ve yorumlar
- **Siparişler:** sipariş listesi, detayları ve istatistikleri
- **Müşteriler:** hızlı kayıt, adresler, şirket bazında kredi limiti ve ayarlar, müşteriye özel ürün kuralları
- **ERP:** şirketler, depolar ve fiyat listeleri
- **Katalog verileri:** kategori, marka, birim ve özellikler
- **Promosyon:** banner, kupon ve bildirimler
- **Yetkilendirme:** yöneticiler, roller ve izinler, yönetici–şirket atamaları
- **Diğer:** canlı sohbet, medya kütüphanesi, banka bilgileri, çok dilli arayüz

## Teknolojiler

| Alan | Kullanılan |
| --- | --- |
| Arayüz | Flutter (web) |
| Durum yönetimi, yönlendirme, çeviri | GetX |
| API istemcisi | Dio (REST, Bearer token) |
| Canlı sohbet | SignalR |
| Yerel depolama | GetStorage, SharedPreferences |
| Grafikler | fl_chart |

## Kurulum

Dart 3.6.1 veya üzerini içeren bir Flutter SDK gerekir.

```bash
flutter pub get
flutter run -d chrome --web-port=8080
```

### API adresi

Adres iki dosyada tanımlıdır. Ortam değiştirirken ikisini de güncelleyin:

- `lib/data/abstract/dio_client.dart`
- `lib/data/repositories/authentication/api_authentication_repository.dart`

Sohbet bağlantısının adresi (`/chathub`) API adresinden türetilir.

## Proje yapısı

```text
lib/
├── main.dart        Giriş noktası ve repository kayıtları
├── app.dart         Uygulama kökü
├── bindings/        GetX bağımlılıkları
├── common/          Ortak bileşenler
├── data/            API istemcisi, repository'ler ve servisler
├── features/        Modüller (controllers, models, screens)
├── localization/    Dil dosyaları
├── routes/          Rotalar ve erişim denetimi
└── utils/           Sabitler, tema ve yardımcılar
```

Her repository bir arayüz ve onun `Api...` uygulamasından oluşur. Yeni bir repository eklerken uygulamasını `main.dart` içinde kaydedin.

`vendor/iconsax`, `iconsax` paketinin web derlemesini bozan hatalı ikonları çıkarılmış kopyasıdır; silmeyin.

## Yayınlama

Panel sunucuda `/admin/` altında çalışır:

```bash
flutter build web --release --base-href /admin/
```

`build/web/` içeriğini sunucudaki `/admin/` dizinine yükleyin. Gizli bir dosya olan `.htaccess` de yüklenmelidir: sayfa yenilemede 404 alınmasını önler ve önbellek ayarlarını içerir.

## Lisans

Fores'e özel geliştirmeler: © 2026 Aycom.
