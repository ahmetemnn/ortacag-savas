# Ortaçağ Savaş

Godot 4.8 ile yapılan, telefonda (iPhone web) oynanan birinci şahıs ortaçağ savaş ve kampanya oyunu.
Deneyecekler için: [beta rehberi](BETA.md).
1.0 test sonuçları ve açık riskler: [kabul raporu](KABUL_1_0.md).
Gerçekçi Mixamo karakterleri ve animasyonları kullanır.

Güncel çalışma için [devam noktasını](DURUM.md) ve [çalışma talimatlarını](AGENTS.md) okuyun.

## İlk prototip (0.2)
- Birinci / üçüncü şahıs kamera, sol tarafta joystick, sağ tarafta bakış
- **Yönlü saldırı:** SALDIR düğmesine bas, kaydırarak yön seç (yukarı tepeden, sol, sağ,
  aşağı dürtme), basılı tut = güç topla, bırak = vur
- **Yönlü blok:** düşman kılıç kaldırınca ekranda kırmızı işaret çıkar; BLOK düğmesini
  o yöne kaydır
- 8'e 8 savaş, yapay zekâ askerler, zafer / yenilgi

Ayrıntılı durum ve yapılacaklar: [NOTLAR.md](NOTLAR.md)

## Klasörler
- `kod/dovus` – savaşçı durum makinesi, asker yapay zekâsı, görsel ve silahlar
- `kod/oyuncu` – dokunmatik girdi ve oyuncu
- `kod/oyun` – giriş noktası, savaş yöneticisi, arayüz, dünya
- `assets/` – Mixamo karakterleri ve animasyonları (yalnızca bu oyunda kullanım içindir,
  repo özel kalmalıdır)
