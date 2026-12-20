# Ortaçağ Savaş · 1.0 geliştirme sırası

İlk dal `codex/0.39-performans`. Güncel aşama, eksikler ve test kanıtları DURUM.md ve NOTLAR.md içinde. Bu listedeki sayılar hedef, ölçüm sonucu değil. Önceden çalışan özellikleri koru. Her aşamada oynanabilir bir değişiklik, uygun regresyon, GitHub kaydı ve dal doğrulaması yap. Codex ana mantığı, entegrasyonu ve kaliteyi üstlenir. Claude ayrı dalda bağımsız özellik ve test teslim eder. Açık PR'ı incelemeden ve Godot 4.8 ile doğrulamadan aşamayı kapatma. İlk eksikten ilerle. Ana dala ve yayına dokunma.

## Savaş ve sunum

- 0.39 · OC-0027 ızgara, 28 HUD, 29 ceset ve 30 geçit entegrasyonu. Sur hedefleri. 31 animasyon ve darbe geçişi. Ardından dört mobil profil, 30/45/60 sınırları, dinamik çözünürlük, pil ve ısınma, arka plan ve dokunma. Uzak animasyon, nesne ve ok havuzları, başlangıç takılmaları. Tam regresyon. Aynı tohum ve donanımda 50/100/150/200, deneysel 250, tekrarlı önce/sonra medyan, p95, bellek ve oyun izi. Art arda 10 savaş ve 30 dakika dayanıklılık.
- 0.40 · Silah ağırlığı, uzunluğu, hız, hareket ve duvar teması. Baş, gövde, kol ve bacak hasarı. Zırh, yön, kalkan, balta, topuz, mızrak ve süvari. Savuşturma, karşılık, dayanıklılık ve gard kırılması. Ayarlanabilir titreşim, kan, kamera sarsıntısı, ses, kıvılcım ve hasar yönü. Düello ve toplu savaş.
- 0.41 · Ok düşüşü, rüzgâr, germe, nefes, saplanma, hasar, isteğe bağlı dost ateşi ve mühimmat toplama. Atlı atış, kısa, uzun, kompozit, av ve savaş yayı, hafif ve ağır arbalet, cirit ve fırlatma baltası. Okçu önceliği ve ateş hattı.
- 0.42 · 10 binek türü, hızlanma, dönüş, yorgunluk, çamur, eğim, çarpma, mızrak karşılığı, düşme, yaralanma, yeniden binme ve zırh.
- 0.43 · Beş zorlukta tehdit, kalabalık, yaralı geri çekilişi, okçu koruması, tekrar hücum, moral, lider kaybı ve tecrübe.
- 0.44 · 20 emir ve 12 düzen. Tut, takip, ilerle, çekil, odaklan, kanat, koruma, kuşatma. Çember, kare, hilal, kaplumbağa, mızrak ve bölme. Üstten dokunarak sürükleme ve isteğe bağlı yavaşlatma.
- 0.45 · Bitki, arazi, akarsu, köprü, patika, çiftlik, harabe ve mesafeye göre görsel ayrıntı.
- 0.46 · Gece ve gündüz, dört mevsim, 10 hava durumu, sis, yağmur, kar, toz, yıldırım, izler, kaynak ve görüş etkileri.
- 0.47 · Model, beden, yara izi, yaş, saç, sakal, ifade, rütbe ve kültüre uygun ekipman önizlemesi ve çakışma kontrolü.
- 0.48 · Koşu, geri adım, silah çekme, darbe, düşüş, kalkış, biniş, jest, ters kinematik ve geçişler.
- 0.49 · Malzemeye göre temas sesleri, şehir, pazar ve kamp ortamı, lisans kaydıyla dinamik müzik.

## Dünya ve ordular

- 0.50 · Harita, biyom, köprü, sınır, ticaret, filtre ve yakınlaştırma. 8 krallık, 32 şehir, 48 kale, 120 köy, 12 bağımsız yerleşim ve en az 100 lord.
- 0.51 · Batı ağır süvari ve demir, kuzey balta ve maden, çöl hafif süvari ve baharat, bozkır atlı okçu ve at, orman yay ve kereste, kıyı kalkan ve balık, volkanik bölge ağır piyade ve silah, merkez karma ordu ve ticaret. Mimari, arma ve aileler.
- 0.52 · Gezilebilir örnek şehirden kültürlere yayıl. Kapı, pazar, silahçı, zırhçı, demirci, han, ahır, arena, saray, kışla, liman, yoksul mahalle, zindan ve karakter etkileşimi.
- 0.53 · Gezilebilir köy, muhtar, çiftçi, sürü, tarla, hasat, kuraklık, baskın, savunma, onarım, nakliye ve güven.
- 0.54 · Keşif sisi, iz, gözcü, kamp, pusu, kalıntı ve sonuçları süren kervan kararları. 60 keşif noktası, 30 haydut kampı, 100 olay.
- 0.55 · Kültürel terfi yollarında 80 birlik, deneyim, teçhizat, maliyet, gazi, paralı asker, seçkin ve komutan.
- 0.56 · Yiyecek çeşitleri, bozulma seçeneği, maaş, cephane, araba, binek, ikmal, yorgunluk ve moral.
- 0.57 · Yaralanma, hekim, hastane, esir lord, zindan, fidye, salıverme, askere alma ve ganimet.
- 0.58 · 25 yoldaş, öykü ve sadakat. Mareşal, kaptan, süvari, okçu, hekim, mühendis, izci, levazım, hazinedar ve elçi.
- 0.59 · Araziye göre komutan kişilikleri, dar geçit, yüksek mevzi, yedek, sahte ricat ve pusu.

## Ekonomi ve iktidar

- 0.60 · 30 mal, arz, talep, fiyat geçmişi, rota, ambargo ve tekel.
- 0.61 · 15 işletme, işçi, maden, kömür, demir, alet ve pazar üretim zincirleri.
- 0.62 · 20 yapının görsel aşamaları, sadakat, nüfus ve güvenlik.
- 0.63 · Halk, soylu, işçi, vergi, hoşnutsuzluk, suç, göç ve ayaklanma.
- 0.64 · Haftalık bütçe, borç, ayrı hazineler, kervan kârı ve ticaret zaferi.
- 0.65 · Krallık kurma, başkent, taç, kanun ve mutlak, feodal, seçimli, kabile yönetimi. Cumhuriyet seçeneğini değerlendir.
- 0.66 · Konsey ataması, vergi, veraset, soylular ve yasa oylaması.
- 0.67 · Savunma ve saldırmazlık anlaşmaları, haraç, takas, evlilik, savaş nedeni ve güven.
- 0.68 · Kurgu dünyasında casus, haber, karşı istihbarat ve entrika.
- 0.69 · İç savaş, kopuş, lord hizipleri, taht iddiası, sürgün ve yeniden birleşme.

## Karakter ve kuşatma

- 0.70 · Kültür ve geçmiş seçimi. Köylü, avcı, tüccar, paralı asker, haydut, demirci, soylu, sürgün prens, yoksul şövalye ve göçebe.
- 0.71 · 18 beceri ve 120 yetenek. Seçimlerin savaş ve kampanyadaki etkisini göster.
- 0.72 · Evlilik, çocuk, soy ağacı, yaşlanma, eğitim, emeklilik, isteğe bağlı kalıcı ölüm ve miras.
- 0.73 · Karakter hafızası, saygı, korku, söz, güven, rekabet ve diyalog.
- 0.74 · Atlı, okçuluk ve düello turnuvaları, şampiyona, sıralama, seyirci ve ödüller.
- 0.75 · Kuşatma süresi, kamp, kaynak, ikmal, teslim ve yardım ordusu.
- 0.76 · Altı kuşatma aracı, hareketli kule, mancınık, balista, koç, merdiven ve ağır atış. Mürettebat, onarım ve oyuncu kontrolü.
- 0.77 · Yıkılan sur, kule, sokak, iç kapı ve onarım.
- 0.78 · Savunma mevzisi, sektör, yedek, yardım, tahliye ve geri alma.
- 0.79 · Takviye ve kayıp hesabıyla 500'e 500. Etkin asker bütçeleri 40–60, 80–120, 150–200 ve deneysel 250.

## Kampanya

- 0.80 · İsteğe bağlı Kırık Tahtın Varisleri. Küller Arasında, İlk Sancak, Kaybolan Mühür, Sekiz Taht, Kan ve Sadakat, Kışın Kuşatması, İhanet Gecesi, İmparatorun Mirası, Son İttifak, Yeni Çağ. Altı son ve serbest oyun.
- 0.81 · 30 görev şablonu ve 100 farklı oynanabilir görev.
- 0.82 · Oyuncusuz 100, 365, 1000, 3650 ve 10000 günlük dünya simülasyonu.
- 0.83 · Haberler, tarihçe, ansiklopedi ve harita bağlantıları.
- 0.84 · Gezilebilir kamp, talim, tedavi ve konsey.
- 0.85 · Demircilik, tasarım, nitelikler, adlandırma ve nadir malzeme.
- 0.86 · Altı kalitede 250 eşya. 40 kılıç, 20 balta, 15 topuz, 20 mızrak, 15 yay veya arbalet, 25 kalkan, 40 zırh, 30 miğfer, 20 eldiven ve çizme seti, 15 at donanımı, 10 yadigâr.
- 0.87 · Haydutluk, aranma, sığınak, ödül, paralı askerlik ve af.
- 0.88 · İmparatorluk, valiler, eyalet ve istikrar.
- 0.89 · Fetih, ekonomi, diplomasi, hanedan, şöhret ve hikâye zaferi. Zafer sonrası devam.

## Doğrulama

- 0.90 · Alfa. Yeni oyundan zafer ve devamına tam akış.
- 0.91 · P0–P4 hata öncelikleri ve tekrar testleri.
- 0.92 · Ekonomi, savaş ve kampanya dengesi.
- 0.93 · Sağ ve sol el, çentik, tablet, özelleştirilebilir HUD ve mini harita.
- 0.94 · Büyük yazı, renk körlüğü, rehberli eğitim ve erişilebilirlik.
- 0.95 · Android, iOS ve web kapalı beta hazırlığı. Dağıtım için ayrıca izin gerekir.
- 0.96 · Türkçe ve İngilizce arayüz, taşma ve eksik metin denetimi.
- 0.97 · Fiziksel cihazda 30–60 dakika CPU, GPU, sıcaklık, pil ve kesintiler. Düşük 30, orta 30–45, yüksek 60 ve deneysel ultra 60 FPS hedefleri.
- 0.98 · Otomatik ve elle kayıt, yedek, 0.28/0.38/0.50 geçişi, 100 döngü, kesinti, bozulma ve aktarım. Bulut isteğe bağlı.
- 0.99 · Özellik dondurma, RC1–RC3, lisans, gizlilik ve mağaza hazırlık kontrolü.
- 1.0 · Son kabul, kanıtlı test raporu, açık riskler ve otomasyonun durdurulması. Yayın ayrı kullanıcı kararıdır.
