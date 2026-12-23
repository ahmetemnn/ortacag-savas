# 1.0 kabul raporu

Bu rapor yalnız ölçülen ve denenenleri yazar. Oyun telefonda ölçülmedi.

## Kanıtlar
- Tam test turu: sonuç DURUM.md'nin 1.0 bölümünde. Çalıştırma: Godot 4.8 başsız, `araclar/*_test.tscn`.
- Eski kayıtlar: 0.28, 0.38, 0.50, 0.60, 0.70, 0.80 ve 0.90'ın kendi koduyla üretilen 21 kayıt açılıyor, ilerliyor ve yeniden kaydediliyor (`kayit_test`).
- Kayıt dayanıklılığı: 100 kayıt döngüsü, 200 bozuk bayt, yarıda kesilme, yedekten dönme ve dosyayla aktarma (`kayit_test`).
- Kendi kendine oynayan oyuncu, 300 denetim (`alfa_test`).
- Hata avı: 0.91'de 24, 0.99'da 6 hata düzeltildi; düzeltmelerin incelemesinde bulunan bir eksik de giderildi (`hata99_test`).
- İngilizce: görünen metinlerin hepsinin karşılığı var (`metin_cikar.py --eksik`).
- Web paketi Chromium'da dokunmatik benzetimle denendi.

## Açık riskler
- Telefonda kare hızı, ısınma, pil ve bellek ölçülmedi. 0.97 (cihaz ölçümü) yapılmadı; 60 FPS bir hedeftir, doğrulanmış sonuç değildir.
- iPhone'da çentik payı, kayıt dışa ve içe aktarma, paylaşma ekranı denenmedi.
- İngilizce çeviriyi anadili İngilizce olan biri okumadı.
- Mixamo koşulları mağaza başvurusundan önce yeniden okunmalı. Mağaza başvurusu yapılmadı.

## Bilinen eksikler
- Fenerler gece ışık vermez, atlar düz renktir.
- Birinci şahısta kalkan görüşün büyük bölümünü kapatabilir.
- Eşya ağırlığı etki etmez.
- Denizaşırı hedefi kovalayan ordu kıyıda gidip gelebilir.

## Sonrası
Hata bildirimi: Ayarlar → Sorun bildir. Kayıtlar 1.0'dan sonra da korunur.
