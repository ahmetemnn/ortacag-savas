# Ortaçağ Savaş

Mobil oyuncu hem kendi karakteriyle savaşır hem de birliklerini yönetir. Tasarımın odağı dokunmatik ekranda yönlü dövüş, okunabilir birlik emirleri ve sefer haritasında sonuçları görülen kararlardır. Oyun özgün karakterler ve içeriklerle geliştirilir.

| Sistem | Başlangıç noktası |
| --- | --- |
| Sürüm ve sahne geçişleri | [ana.gd](kod/oyun/ana.gd) |
| Mevzi, düşman komutanı ve savaş akışı | [savas.gd](kod/oyun/savas.gd) |
| Emirler, kanat ve koruma | [birlik.gd](kod/oyun/birlik.gd) |
| Dokunmatik giriş | [dokunmatik.gd](kod/oyuncu/dokunmatik.gd) |
| Dövüş ve binek durumu | [savasci.gd](kod/dovus/savasci.gd) |
| Sefer ve ekonomi | [kampanya.gd](kod/kampanya/kampanya.gd) |

## Godot 4.8 ile yerel doğrulama

Proje kökünde Bash ile çalıştır. İlk komut varlıkları içe aktarır. Geçici veri dizini kişisel kayıtları testlerden ayırır.

```bash
(
  set -e
  export XDG_DATA_HOME="$(mktemp -d)"
  godot --headless --editor --import
  for test in komutan meydan ekonomi; do
    godot --headless --fixed-fps 60 "araclar/${test}_test.tscn"
  done
  for plan in 0 1 2; do
    godot --headless --fixed-fps 60 araclar/hucum_test.tscn -- "--plan=$plan"
  done
)
```

Planlar sırasıyla hücum, savunma ve kanat manevrasıdır. Testlerin çıkış kodunu ve hata satırlarını kontrol et. Grafik performansı ve fiziksel dokunma hissi için gerçek cihaz gerekir.
