# Devam noktası

**0.29.0 · Godot 4.8 · `codex/0.29-optimizasyon`**

OC-0017 (PR #12) joystick hareketi oyuna bağlandı. Dokunma iptali, odak kaybı, ok çarpışması, silah ağı ve zırh malzemesi paylaşımı, yakınlık ve kalabalık animasyon hesapları güncellendi.

## Doğrulananlar

Joystikte 51, mobil giriş ve savaşta 19, animasyonda 10 kontrol geçti. Hedef, komutan, meydan, koçbaşı, garnizon, hanedan ve ekonomi testleri de geçti. 100/150/200 kişide iki karşılaştırmada da oynanış izleri aynı. Son statik bellek azaldı. CPU süreleri koşuya göre değişti. Fiziksel cihaz testi, derleme ve yayın yapılmadı.

## Sıradaki iş

`codex/0.30-atmosfer` üzerinde kampanya saati, ışık, gölge, hava ve gece-gündüz döngüsünü bağla. Köprüde OC-0018 varsa tekrarlama.
