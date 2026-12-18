# Nerede kaldık

Bu dosya, çalışma oturumları arasında devamlılık için tutulur.

## Durum (prototip 0.2 — Godot 4.8)
- [x] Unity'den Godot'ya geçildi (Unity lisansı bilgisayarsız alınamadı).
- [x] Mixamo modelleri: `assets/karakterler/` (paladin, knight = "sovalye", erika = "okcu").
- [x] Mixamo animasyonları: `assets/animasyon/` (kılıç-kalkan, iki elli, okçu).
- [x] Yönlü saldırı / blok sistemi (`kod/dovus/savasci.gd`), zamanlamalar animasyondan (`kod/anim_db.gd`).
  - Tepeden = "slash (4)", Sol = "attack (3)", Sağ = "slash (5)", Dürtme = "attack (4)"
    (el kemiğinin yolu ölçülerek seçildi).
- [x] Yapay zekâ askerler (`kod/dovus/asker.gd`), birinci/üçüncü şahıs oyuncu (`kod/oyuncu/oyuncu.gd`).
- [x] Dokunmatik kontroller, arayüz, 8'e 8 savaş, zafer/yenilgi. Masaüstü testte hatasız çalışıyor.
- [ ] GitHub Actions ile Android APK derlemesi (sıradaki adım).
- [ ] Telefonda performans testi (henüz yapılmadı).

## Bilinen sorunlar / yapılacaklar
- Okçular oyunda yok (animasyonlar ve yay hazır; yay eldeki açısı yanlış, düzeltilecek).
- "strafe" / "strafe (2)" / "walk (2)" yönleri doğrulanmadı (yan ve geri yürüme).
- Blok animasyonu tek; blok yönü sadece arayüzde görünüyor.
- Knight modelinde bacak arasında sarı kayış çizgisi.
- Çevre hâlâ basit (ağaç/çadır ilkel şekillerden).
- Sonraki büyük adımlar: krallıklar (8-10), kampanya haritası.

## Test
`godot --path . -- --otomatik=/klasor` oyunu kendi kendine oynatır ve ekran görüntüleri kaydeder.

## Web / iPhone sürümü (oyuncu iPhone 14 kullanıyor)
- Oyuncu iPhone kullandığı için APK değil **web sürümü** oynanıyor: https://ahmetemnn.github.io/ortacag-savas-oyna/
- Barındırma: herkese açık `ahmetemnn/ortacag-savas-oyna` reposu (yalnızca derlenmiş dosyalar, GitHub Pages, main / root).
- Güncelleme: `godot --headless --export-release "Web" build/web/index.html`, sonra build/web/* dosyalarını o repoya kopyala ve gönder.
- Web şablonları: Godot 4.8 export_templates.tpz içinden yalnızca `web_*.zip` (ağdan aralıklı indirme ile) ~/.local/share/godot/export_templates/4.8.stable/ altına.
- İlk test (iPhone 14, Safari): sorunsuz açıldı, 60 FPS, 15 asker.
