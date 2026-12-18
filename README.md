# Ortaçağ Savaş

Mobil (Android) için Unity 6 ile yapılan, birinci şahıs ortaçağ savaş oyunu.
Bilgisayar gerekmez: kod bu repoda, APK GitHub Actions'ta bulutta derlenir.

## Şu anki sürüm (prototip 0.1)
- Birinci şahıs kamera, sol tarafta yüzen joystick, sağ tarafta sürükleyerek bakış
- **Yönlü kılıç dövüşü:** SALDIR düğmesine bas, parmağını kaydırarak yön seç
  (yukarı = tepeden, sol, sağ, aşağı = dürtme), basılı tut = güç topla, bırak = vur
- **Yönlü blok:** BLOK düğmesini basılı tut, kaydırarak blok yönünü seç.
  Düşman kılıç kaldırınca ekranda kırmızı işaret çıkar: o yöne blok yap.
- Bloklanan saldırgan sendeler, kılıç kaldırırken darbe yiyen saldırısını kaybeder
- 10'a 10 meydan savaşı (sen + 9 müttefik), yapay zekâ askerler
- Zafer / yenilgi ekranı, yeniden savaş

Sahneler ve modeller editörde değil koddan kurulur (`Assets/Scripts/Game/GameBootstrap.cs`).

## APK nasıl alınır?
1. **Lisans (bir kerelik):** aşağıdaki "Unity lisansı" bölümü.
2. `main` dalına her gönderimde **Actions > Android APK** otomatik çalışır (~20-40 dk).
3. Bitince çalıştırmanın sayfasında **Artifacts > OrtacagSavas-apk** indir,
   zip'i aç, APK'yı telefona kur (bilinmeyen kaynaklara izin vermen gerekir).

## Unity lisansı (bir kerelik)
Repo **Settings > Secrets and variables > Actions** altına şunları ekle:
- `UNITY_EMAIL`, `UNITY_PASSWORD` (Unity hesabın; iki adımlı doğrulama kapalı olmalı)

Sonra **Actions > Unity Lisans > Run workflow**:
- **Yol 2** başarılı olursa `Unity-lisans-ulf` dosyasını indir, içeriğini
  `UNITY_LICENSE` gizli anahtarı olarak ekle, sonra çalıştırmayı sil.
- Olmazsa **Yol 1**: `Unity-etkinlestirme-istegi-alf` dosyasını indir,
  https://license.unity3d.com/manual adresine yükle, "Personal" seç,
  gelen `.ulf` dosyasının içeriğini `UNITY_LICENSE` olarak ekle.

## Klasörler
- `Assets/Scripts/Combat` – dövüş sistemi (durum makinesi, isabet, blok)
- `Assets/Scripts/Player` – dokunmatik girdi ve birinci şahıs oyuncu
- `Assets/Scripts/AI` – asker yapay zekâsı
- `Assets/Scripts/Visual` – ilkel şekillerden asker ve kılıç, kod ile animasyon
- `Assets/Scripts/Game` – savaş yöneticisi, arayüz, dünya kurulumu
- `Assets/Editor/BuildScript.cs` – bulutta derleme betiği
