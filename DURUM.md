# Devam noktası

**0.22.0 · Godot 4.8 · `codex/0.22-komutan`**

Son oyun değişikliği `09b25bc`. Düşman komutanı okçulara yaklaşan atlıları ve yayaları ayırt ediyor. Oyuncu ata binince karşı hücum tetiklenebiliyor. Boş at tehdit sayılmıyor. Ekonomi, mevzi seçimi ve süvari darbesi bu dalda birlikte bulunuyor.

## Sıradaki iş

Açık arazi savaşında dokunmatik komutlarla kanat manevrasını ve okçu korumasını doğrula. [Kontrol adımları](YOL_HARITASI.md) ilk bölümde. Fiziksel cihaz yoksa önce dokunma olaylarını otomatik testte sınayıp eksik senaryoları tamamla. Cihaz kontrolünü açık bırak.

## Doğrulananlar

`09b25bc` için komutan 39, meydan 764, ekonomi 7.560 kontrol geçti. Üç savaş planında da temas gerçekleşti ve simülasyon tutarlılık kontrolleri geçti. [Test komutları](PROJE.md) ile tekrarlanabilir.

## Dağıtım

Bu sürüm geliştirme dalında. Ana dala birleştirme, fiziksel cihaz testi ve 0.22.0 web yayını bu çalışmada yapılmadı. Eski 0.21.0 web arşivi güncel kaynak kodunu içermiyor.
