# Ortam ve müzik lisans kaydı (OC-0042)

> 1.3 notu: buradaki altı akıştan yalnız `ortam_kamp.wav` kullanılıyor. Şehir, pazar ve müzik gerçek kayıtlarla değişti, bkz. [KAYNAK.md](KAYNAK.md). Aşağıdaki metin 0.49 sentezini anlatır.

- Kaynak: `kod/oyun/ortam_muzik.gd`. Tüm ortam (şehir, pazar, kamp) ve müzik (sakin, savaş, gerilim) akışı çevrimdışı bu dosyadaki özgün matematiksel sentezle üretilir (sinüs/armonik toplamı, süzülmüş gürültü, bozunan çan tınıları, formant benzeri nidalar, sentetik davul).
- Dış ses dosyası, örnek, kütüphane, servis, model çıktısı veya üçüncü taraf melodi kullanılmadı; hiçbir şey kopyalanmadı. Melodiler bu depo için yazılmış kısa özgün motiflerdir.
- Üretim belirlenimcidir: yerel sabit seed'ler (4201-4203, 4212-4213), global RNG kullanılmaz. Altı önceden sentezlenmiş WAV dosyası depoya eklendi; araclar/ortam_muzik_uret.gd ile yeniden üretilebilir.
- Lisans: proje için özgün sentez; ek üçüncü taraf kaynak/lisans kullanılmadı. Projenin lisans koşulları geçerlidir.
- Biçim: 16 bit mono, 16 kHz, 6-10 sn, ileri döngü.
