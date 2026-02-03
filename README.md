# 📋 Dijital Denetim (Digital Audit)

İş sağlığı ve güvenliği (İSG) denetimlerini dijital ortamda yönetmek için geliştirilmiş Flutter tabanlı mobil uygulama.

## ✨ Özellikler

### 👤 Kullanıcı Özellikleri
- **Denetim Görüntüleme**: Atanan denetimleri listeleme ve detaylarını görme
- **Denetim Tamamlama**: Kontrol listesi sorularını cevaplama
- **Fotoğraf Ekleme**: Denetim maddelerine fotoğraf iliştirme
- **Açıklama Yazma**: Her madde için detaylı açıklama ekleme

### 🔐 Admin Özellikleri
- **Kullanıcı Yönetimi**: Kullanıcı ekleme, düzenleme, silme
- **Kontrol Listesi Yönetimi**: Excel'den kontrol listesi yükleme
- **Denetim Atama**: Kullanıcılara denetim atama
- **Rapor Oluşturma**: PDF formatında denetim raporları
- **E-posta Bildirimi**: Denetim ataması yapıldığında otomatik e-posta gönderme
- **SMTP Ayarları**: Admin panelinden e-posta ayarlarını yapılandırma

## 🛠️ Teknolojiler

| Teknoloji | Kullanım Alanı |
|-----------|----------------|
| Flutter | UI Framework |
| SQLite | Veritabanı |
| PDF | Rapor oluşturma |
| Excel | Kontrol listesi okuma |
| Mailer | E-posta gönderme |

## 📁 Proje Yapısı

```
lib/
├── main.dart              # Uygulama giriş noktası
├── models/
│   ├── audit.dart         # Denetim modeli
│   ├── checklist.dart     # Kontrol listesi modeli
│   └── user.dart          # Kullanıcı modeli
├── screens/
│   ├── admin_home_screen.dart    # Admin ana ekranı
│   ├── admin_login_screen.dart   # Admin giriş ekranı
│   ├── audit_screen.dart         # Denetim ekranı
│   ├── home_screen.dart          # Kullanıcı ana ekranı
│   ├── login_screen.dart         # Kullanıcı giriş ekranı
│   ├── role_selection_screen.dart # Rol seçim ekranı
│   └── summary_screen.dart       # Özet ekranı
└── services/
    ├── database_service.dart     # Veritabanı işlemleri
    ├── email_service.dart        # E-posta gönderme
    ├── excel_service.dart        # Excel okuma
    └── pdf_service.dart          # PDF oluşturma
```

## 🚀 Kurulum

### Gereksinimler
- Flutter SDK (^3.10.7)
- Android Studio / VS Code
- Android Emulator veya gerçek cihaz

### Adımlar

1. **Repoyu klonlayın**
   ```bash
   git clone https://github.com/alidonbaloglu/Dijital_Denetim.git
   cd Dijital_Denetim
   ```

2. **Bağımlılıkları yükleyin**
   ```bash
   flutter pub get
   ```

3. **Uygulamayı çalıştırın**
   ```bash
   flutter run
   ```

## 📱 Ekran Görüntüleri

*Ekran görüntüleri eklenecek*

## 📄 Kontrol Listesi Şablonu

Kontrol listesi yüklemek için `Denetim_Listesi_Sablonu.xlsx` dosyasını kullanabilirsiniz.

## 👨‍💻 Geliştirici

Ali Donbaloğlu

## 📝 Lisans

Bu proje özel kullanım içindir.
