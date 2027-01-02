# Devam noktası

## 1.7.1 · Şehir kuleleri ve kapılar · 2 Ocak 2027

- Tek sorumlu Codex. Kaynak `codex/0.50-dunya-haritasi` @ `61f572ddcb2aabe5c67c32f1707c62d906d0af9d`. Kullanıcının son talebiyle saatlik iş yalnız 3B modelleme. 1.8 ikmal ve diğer oyun sistemleri beklemede. Dış görev, APK ve yayın yok.
- `assets/hisar` içindeki 12 özgün GLB, şehir surları ile iç ve dış kuşatma kapılarına bağlandı. `araclar/bob_model.py` gemilerin ve hisarların ortak üreticisi. `araclar/hisarlar.py` için Bob araç dizini PYTHONPATH içine eklenir. Oyun Bob kurulumuna ihtiyaç duymaz.
- Godot 4.8 başsız kontrollerinde hisar 564, şehir gezisi 992, sur 36, koçbaşı 15, mimari ve aile 3556 geçti. Hisar ve gemi üretiminde 5 Python testi geçti. Yerel Web kaynak paketi sağlam ve 12 model içeriyor. Gerçek iPhone ve canlı yayın kontrolü yapılmadı.
- Bu bölümde açık dosya yok. Sırada `kod/sehir/sehir_gorsel.gd` içindeki saray girişi ve çatısı var. Mevcut kapı eksenini, sancak renklerini ve çarpışma kutularını koru. Sonra han ve pazar modellerine geç.

## 1.7.1 · Kadırga donanımı · 2 Ocak 2027

- Tek sorumlu Codex. Taban `codex/0.50-dunya-haritasi` @ `acc5b3dc8fd28075bc551d4df9abefaae2fdc847`. Dış görev ve yayın yok.
- `araclar/gemiler.py` kadırganın sancak halatlarını artık yelkenin içinden geçirmiyor. Üç model testi eski çakışmayı yakaladı, köşeye bağlanmayı kabul etti ve kaynaklardan iki GLB'yi birebir üretti. Yerel Web paketi ve 94 Godot gemi denetimi geçti. Fiziksel iPhone denenmedi.
- Modelde açık iş yok. Sonraki adım 1.8'de `kod/kampanya/ikmal.gd` ile `sefer.gd` arasındaki bağlantı, kara ikmalinin denizi aşmaması ve gerçek güzergâhta baskın testi. Devam ayrıntıları aşağıda.

## 1.7.1 · Liman gemileri ve inceleme kamerası · 2 Ocak 2027

- Tek sorumlu Codex. Kaynak `codex/0.50-dunya-haritasi` @ `8728cdd27227f5c26cbec1135c664947eb277dc3`. Dış görev yok. Web kaynak paketi yerelde kontrol edildi. Canlı yayın yapılmadı.
- Kıyı şehirlerinde yük yelkenlisi ve kadırga gerçek 3B modellerdir. Liman görevlisinden iki gemiye bakıp sürükleyerek açıyı değiştirebilir, limana veya seferlere dönebilirsin. Kaynaklar `araclar/gemiler.py`, `assets/gemi` ve `kod/sehir/rihtim.gd`. Son düzeltmede yelkenliyi tutan halatlar bezin gerisine alındı.
- Godot 4.8 başsız çalıştırmada gemi 94, deniz 137, şehir 992 ve telefon arayüzü 74 denetimi geçti. Gemiler temiz projede de yüklendi. Gerçek iPhone ve Safari'de kaplama, akıcılık ve sürükleme ayrıca doğrulanmalı.
- Sıradaki iş 1.8. `kod/kampanya/ikmal.gd` içindeki `us_engeli` ve `us_yol_kesen` düz çizgiyle çalışıyor. `sefer.gd` ile gerçek kara yolunu denetle. Denizdeki oyuncuya kara ikmalini engelle. Kamp, konvoy ve baskınları entegre edip `araclar/ikmal_test.gd` ile eski kayıtları dene. 1.9–2.4 sırası 1.5 kaydında.

## 1.7.0 · Açık deniz seferleri · 2 Ocak 2027

- Tek sorumlu Codex. Kaynak `codex/0.50-dunya-haritasi` @ `ca41d16faf39f2980639b74165ad628b1c4c2d3f`. Dış görev ve canlı yayın yok.
- Harita ve şehirden deniz seferleri açıldı. Harita ızgarasından kıyı değerleri alınır. İki gemi tarifesi, risk, yol boyunca keşif, varışta durma ve kayıt denendi. Godot 4.8'de deniz 137, sefer 507 ve kayıt 248 denetimi geçti. Fiziksel telefon denenmedi.
- Kullanıcı önceliği limanlardaki basit tekneleri Bob araçlarıyla hazırlanan yük yelkenlisi ve kadırga modelleriyle değiştirmek. `kod/sehir/sehir_gorsel.gd` içindeki `_liman` ve `araclar/deniz_test.gd` üzerinden devam et. Ardından 1.8 ikmal yolları, kamp ve baskınlar. 1.9–2.4 sırası 1.5 kaydında.

## 1.6.0 · Yollar ve yol üstü durakları · 1 Ocak 2027

- Tek sorumlu Codex. Taban `codex/0.50-dunya-haritasi` @ `3d0d69d37cef87a75657bccd5a53776fc342ef57`. Dış görev yok. Canlı yayın değişmedi.
- 41 ana yol ve 135 patika yürüyüş hızını değiştirir. 17 han, 9 çiftlik, 8 ocak keşfedilip dokunarak kullanılabilir. Son testte yol ağı 156, kamp 870, şehir gezisi 992, kayıt 248 denetimi geçti. Dört ölçekli savaşta simülasyon sonuçları aynı, zamanlar değişken. 200 katılımcı p95 ve iPhone Safari çizimi açık risk.
- Sonraki aşama 1.7. Mevcut `Yapi.kiyi` ve şehir limanlarını incele, geçerli deniz güzergâhlarını, gemileri ve korsan riskini kampanyaya ekle. Açık dosyalar `kod/kampanya/{kampanya,harita_arayuz,yapi}.gd` ve `kod/sehir/sehir_sahnesi.gd`. Önce deniz rotalarını, sonra ücret, zaman, kayıt ve arayüzü test et. 1.8–2.4 sırası aşağıdaki kayıtta.

## 1.5.0 · Üç Kıta seferleri · 1 Ocak 2027

- Tek sorumlu Codex. Kaynak `codex/0.50-dunya-haritasi` @ `391ecdfc9b2b16153de23fb337a079f5d1b1f6c5`. Dış görev yok. Yayın değişmedi.
- Son değişiklik yeni dünyada kervan, pazar, görev, kuşatma ve erzak mesafelerini yürünebilir yola bağladı. Eski haritanın menzilleri ayrı. Haritada yere ya da hedefe dokununca süre ve erzak açığı gösterilir.
- Godot 4.8 başsız testlerinde 32 şehri bağlayan 79 hat, 135 köyün pazarı ve 507 sefer denetimi doğrulandı. Pazar günü 120 gün boyunca ortalama 13,16 ms. Kayıt, lord, kuşatma ve telefon arayüzü ayrıntıları NOTLAR.md'de. Fiziksel iPhone ölçümü yok.
- Sonraki iş 1.6'da aynı yollara bağlı ana yol, patika, çalışan han, çiftlik ve ocakları haritada göstermek. `kod/kampanya/{harita,harita_etiket,kampanya,sefer}.gd` ve arazi gölgelendiricisi ile başla. 1.7 limanlar ve deniz seferleri, 1.8 ikmal hatları, 1.9 mevsimler, 2.0 görüntü ve animasyon, 2.1 bölgesel ekonomi, 2.2 entrikalar ve veraset, 2.3 serbest yerleşim inşası, 2.4 kıtalararası savaş ve imparatorluk yönetimi. Her aşamada mevcut sistemleri ve gerçek dal ucunu kontrol et.

## Üç Kıta · 1.5 geliştirmesi · 31 Aralık 2026

- Tek sorumlu Codex. Kaynak `codex/0.50-dunya-haritasi` @ `43101577a7ab5c25b9974521507edf75f130dd05`. Dış görev yok.
- Yeni kampanyada [Üç Kıta](belgeler/Uc-Kita.jpg) açılır. 1.4.3 ve eski kayıtlar eski koordinatlarıyla devam eder. Sürüm numarası ve canlı yayın değişmedi.
- Godot 4.8 başsız testleri geçti. Kıta yolları, 2.553 dünya üretimi, 2.002 keşif, 83 gösterim, 74 telefon arayüzü ve 223 kayıt denetimi. Kayıt testi çıkış kodu 0 olsa da eski sahneler kaldırılırken başsız çizicide dört boş malzeme hatası görüldü.
- Sonraki iş bu hata ile büyük haritanın açılış süresi ve mobil kare sürelerini incelemek. İlgili dosyalar `kod/kampanya/{kitalar,kampanya,harita,kesif}.gd` ve `araclar/kayit_test.gd`. iPhone Safari henüz denenmedi.

## Önceki sorumluluk — 31 Aralık 2026

- Tek sorumlu: Codex/ChatGPT. Claude ve Gemini görev paylaşımı sona erdi; yeni OC/GM yok, eski köprüler kullanılmayacak. Eski 1.0 otomasyonu duraklatılmıştır.
- Kaynak dal: `codex/0.50-dunya-haritasi`; devir tabanı `a45a5ea8028ce3bf03947ba279d31d62ecb91bdd` (1.4.3). Eski OC-0044 dış görevine devam etme veya tekrar gönderme; dış oturumun iptali doğrulanmadı. Önceki katkılar ve PR geçmişi korundu.
- Bu kayıt yalnız çalışma kurallarını değiştirir; oyun kodu, sürüm ve yayın değişmedi. Yeni oyun testi gerektiren değişiklik yok.
- Sıradaki geliştirme: 1.5 rota/kıyı takılması düzeltmesi, mobil performans ve regresyonlar; Codex üstlenecek. Fiziksel iPhone ölçümü hâlâ bekleniyor. Atlanan Faz 4/5 kullanıcı istemeden başlatılmayacak.


**1.4.3 · claude/1.4.3-dovus → geliştirme dalı** (5 fazlık plan, Faz 3)

- Sahte hamle (`Savasci.sahte_hamle`): SALDIR basılıyken BLOK'a yeni basmak vuruşu bozar; becerisiz asker 0,7 sn eski yöne gard alır (`aldandi`).
- Kargılı süvari (`Atli._kargi`): süvarilerin yaklaşık %45'i; kalkan darbeyi keser, duran mızraklı piyade atı durdurur. Oyuncuyla ortak hedef seçimi `kargi_hedefi`, hasar `SilahDengesi.kargi_hasari`.
- Duraksama yalnız tam güçte, kritik, öldüren ve kalkan kıran vuruşta. Karşı vuruş fırsatında SALDIR parlar. Kırılan kalkan parçalanır.
- Sesler (`ses_topla.py`, 43 KB): kalkan kırılması, kalkan duvarı, dur, çekil, ok yağmuru.
- Klavye: F1-F4 emir, 1-2 silah, 3 at, H liste; komut penceresi açıkken 1-4 emir. Fare kilidi çözülünce basılı girdiler bırakılır.
- Eğitim dokuz adım. Test: `dovus143_test`, `talim_test`; denge `savas_olc`. Telefonda denenmedi.
- 1.4.3 web'de yayında. Kullanıcı Faz 4 (dosya bölme, çeviri mimarisi, denge testi) ve Faz 5'i (şehir olayları, karakter modeli altyapısı) atladı: istenmeden başlama. Sıradaki iş kullanıcıdan gelecek; telefonda deneme ve ölçüm bekleniyor.

## Önceki devam noktası

**1.4.2 · claude/1.4.2-derinlik → geliştirme dalı** (5 fazlık plan, Faz 2)

- Temas gölgesi (`temas_golgesi.gd`): gerçek gölgesi olmayan asker ve atın altında yumuşak leke; bütün ordu tek çizim çağrısı.
- Şehir ve köy: duvar dibi ve saçak altı köşe rengiyle kararır, bina dibinde zemine karartı düşer; saçak genişledi, alt yüzü ve kenar tahtası var; pencerelerde altlık ve kepenk.
- `HaritaSahne._yuz` köşe sırası düzeldi: harita ve şehir yapıları güneşi ters yönden alıyordu.
- Zemin: 90-260 m dalga boylu ton farkı (köşede hesaplanır), ikinci doku ölçeği döndürülür; düşük kalitede kabartma tek ölçekte okunur.
- Test: `derinlik_test`. Telefonda denenmedi. Sıradaki: Faz 3 (dövüş hissi, yeni hareketler, ses, PC). Kullanıcı onayı gerekir.

**1.4.1 · claude/1.4.1-web → geliştirme dalı** (kullanıcının 5 fazlık planı, Faz 1)

- Web paketi 41,7 → 17,4 MB (gzip'li; açılmış hâli 21,5). 22 doku 512'ye, okçunun iki göz dokusu 256'ya indi; `ceviri/` ve kullanılmayan iki doku pakete girmez.
- Motor, oyun ve müzik ayrı ayrı gzip'lenip içerik özetiyle adlandırılır: değişmeyen dosya yeni sürümde yeniden inmez. Müzik (4,7 MB) oyun açıldıktan sonra iner (`Ses.muzik_paketi_ac`).
- `araclar/web/yukle.js`: parçaları tarayıcıda saklar (Cache API), kopan parçayı yineler, bozuk ve eski parçayı siler. `ekran.js`: MB, yüzde, ipuçları.
- Test: `node araclar/web_yukle_test.js <klasör>`, `ses_ortam_test`. Telefonda denenmedi.
- Sıradaki: Faz 2 (temas gölgesi, mimari derinliği, zemin tekrarı). Her fazdan önce kullanıcı onayı gerekir.

**1.4.0 · claude/1.4-gorunum → geliştirme dalı**

- Atlar (`at_gorunum.gd`): sekiz don, nişaneler, benek ve tüy izi köşe renginde; dokuz yüzey tek yüzeye indi. Gövde kesitinden örülen, omurgayla bükülen koşum: hafif atta eyer örtüsü, savaş atında yarım, ağır atta tam örtü. Kampanyada oyuncunun atı hep aynı renk.
- Şövalyenin kumaşı krallık renginde (`karakter_doku.kumas_ayir`, ORM'nin R kanalı maske). Kültüre göre altı giysi biçimi (`Kiyafet` `giysi`), gövdeyi saran önlük, etek, kürk yaka ve kıvrımlı pelerin. İskelet ve animasyonlara dokunulmadı.
- Sivri kalkanlar ters duruyordu, düzeldi (`KALKAN_Z`).
- Yeni kampanya: "Hızlı başla" hazır karakterle doğrudan haritaya, "Karakterini yarat" eski on adıma gider.
- Test: `gorunum14_test`. Telefonda denenmedi.

**1.3.0 · claude/1.3-sesler → geliştirme dalı**

- Gerçek kayıtlar (OpenGameArt, CC0; liste `assets/ses/KAYNAK.md`): 7 ortaçağ parçası (79-236 sn), kılıç, darbe, zırh, at, bağırış, acı, ölüm, hücum narası, kalabalık, han, alkış.
- `Ses`: tür başına parça sırası, kaldığı yerden sürme, şehirde ayrı müzik (`sehirde`), turnuvada şenlik ve kalabalık. `Ses.insan` insan seslerini seyrek tutar. Ayarlar'da Müzik düzeyi.
- Çıkış `--write-movie` ile kaydedilip ölçüldü: savaş -21,5 LUFS. Sesler kulakla dinlenmedi, telefonda denenmedi.
- Test: `ses_ortam_test`. Sıradaki 1.4: modeller ve hızlı başlangıç.

**1.2.0 · claude/1.2-telefon → geliştirme dalı**

- Arayüz birimi telefonda %11 büyüdü (`GuvenliAlan.arayuz_birimi`), en küçük yazı `Tema.EN_KUCUK` (iPhone yatayda yaklaşık 10,5 nokta).
- Harita etiketleri üst üste binmez, panellerin altına yazılmaz; garnizon ve refah satırı yalnız yakında. Girilmemiş yer "?" yerine soluk yazılır.
- Şehir ve köy menüsü iki sütun. Alt çubukta Ansiklopedi düğmesinin adı "Dünya".
- Çizim (aynı görüntü, üçgen): harita 815 bin → 236 bin, çizim çağrısı 834 → 493; 60 kişilik savaş başlangıcı 772 bin → 466 bin. Ağaçlar 45 birimlik bölgelerde, telefonda gölgesiz; 16 m'den uzak askerin gölgesi yok; `mesh_lod_threshold` kaliteye bağlı.
- Test: `telefon_test`. Telefonda kare hızı ölçülmedi.
- Sıradaki 1.3: gerçek sesler ve müzik. 1.4: modeller ve hızlı başlangıç.

**1.1.0 · claude/1.1-denge → geliştirme dalı**

- Savaş: tutan yaya siperdedir (önden daha az yara, sert vuruş), uzun koşan yorulur, saf 6 m içindeki komşusuna yardım eder. Düşman toplu hücumu kalkan duvarıyla karşılar (atılgan, kurnaz ve kolay zorluklar hariç). Emirsiz piyade düşman yaklaşınca kalkan duvarı kurar.
- Ölçü (`savas_olc`, eşit 16'ya 16, kahraman kıpırdamaz): saldır 6/16, bekle-saldır 8/16, tut 9/16, duvar 11/16, emirsiz 10/16. 30'a 30: saldır 8/14, duvar 9/14.
- Kampanya: vasaldan taca 120 ün, 1500 altın, 40 asker; vasalın payı 2 + ün/75 yer, fazlası altın ve ilişki; dibe vurana 30 günde bir eski askerler döner (`toparlanma.gd`).
- Test: `tempo_test`, `hata101_test`. Telefonda denenmedi.
- Sıradaki 1.2: telefonda okunurluk ve çizim yükü. 1.3 gerçek sesler, 1.4 modeller ve hızlı başlangıç.

**1.0.1 · claude/1.0.1-duzeltme → geliştirme dalı**

- Yüzü kapatan kukuleta ve zincir perde önden açıldı, miğfer kubbeleri başa oturdu (yarım küre iki kat yüksek çiziliyordu).
- Haritada gece okunur; sis pozlamaya göre kısılır, alacakaranlıkta parlamaz.
- Birinci şahısta blok yokken kalkan iner (yalnız görüntü).
- Açık alanda hiç emir almamış birlikler düşman 8 m'ye girince saldırır; elle verilen emir, düzen ve seçilen mevzi korunur. Eşit 16'ya 16'da emirsiz savaş 0/10 → 10/10.
- Test: `hata101_test`. Telefonda denenmedi.
- Sıradaki 1.1: savaş dengesi (düz "Saldır" 25/25 kazanıyor, savunma yetersiz), kampanya temposu (lord başlangıcı 22. günde kral, sonra çöküyor). Sonra 1.2 telefon kullanımı ve çizim yükü (haritada 1.333 ağaç hep çiziliyor), 1.3 gerçek sesler, 1.4 modeller ve hızlı başlangıç.

**1.0.0 · claude/1.0-son-kabul → geliştirme dalı**

- Son kabul: kanıtlar, açık riskler ve bilinen eksikler [KABUL_1_0.md](KABUL_1_0.md) içinde.
- Tam test turu: 130 test ve `alfa_test` (300 denetim) hatasız, betik hatası yok.
- Web yayını `ahmetemnn/ortacag-savas-oyna` deposundan yapılır; yayının durumu o deponun son kaydından okunur. `main` güncellenmedi.
- Sıradaki: kullanıcının iPhone'dan göndereceği Sorun bildir raporuna göre hata düzeltmesi (1.0.x).

**0.99.0 · claude/0.99-surum-adayi → geliştirme dalı**

- Özellikler donduruldu: 1.0'a kadar yalnız hata düzeltmesi.
- Ayarlar → Hakkında: atıflar (simgeler CC BY 3.0), motor lisansı, gizlilik. Belgeler: [LISANSLAR.md](LISANSLAR.md), [GIZLILIK.md](GIZLILIK.md).
- Web paketi Chromium'da: İngilizce, kayıt dışa ve içe aktarma çalıştı. iPhone'da denenmedi.
- Açık riskler: telefonda kare hızı, ısınma ve pil ölçülmedi (0.97 yapılmadı); Mixamo koşulları mağaza başvurusundan önce yeniden okunmalı. Sıradaki: 1.0 son kabul ve web yayını.

Sürüm adayı hata avında 6 gerçek hata bulundu ve düzeltildi (ayrıntı HATALAR.md, test `araclar/hata99_test.tscn`).

**0.98.0 · claude/0.98-kayit → geliştirme dalı**

- Kayıt dosyasının sonunda sha256 imzası var; tek bit bozulsa ana dosya reddedilir ve yedek açılır. İmzasız eski kayıtlar da okunur.
- Başka kayda dönünce, dosyadan alınca ya da aynı yuvada yeni kampanya başlayınca bırakılan ilerleme `.onceki` (ve bir eskisi `.onceki2`) olarak kalır; otomatik kayıt bunlara dokunmaz.
- Yedekler: bir önceki kayıt, birkaç gün öncesi (5 oyun gününde bir) ve menüden elle kaydedilen. Kampanya yükle → Yedek sayfasından dönülür.
- Dosyaya aktarma ve dosyadan alma (`KayitAktar`); web'de tarayıcının kendi indirme ve dosya seçme yolu. iPhone'da denenmedi.
- `araclar/kayitlar`: 0.28, 0.38, 0.50, 0.60, 0.70, 0.80 ve 0.90'ın kendi koduyla 45 gün oynanıp kaydedilmiş 21 gerçek kayıt.
- Test: `kayit_test` (100 döngü, 200 bozuk bayt, yarıda kesilme, yedek, aktarma, eski sürümler). 0.97 (cihaz ölçümü) telefon gerektirdiği için yapılmadı. Sıradaki: 0.99 dondurma, lisans, gizlilik.

**0.96.0 · claude/0.96-ingilizce → geliştirme dalı**

- İngilizce arayüz: ana menünün köşesinde ve Ayarlar'da dil seçimi. Oyun Türkçe başlar.
- Kod, adlar ve kayıtlar Türkçe kalır; `Ceviri` (kod/ceviri.gd) yalnız ekrana yazılırken çevirir. Label ve Button kendiliğinden, elle çizilen yazı `Ceviri.y()` ile.
- Metin ekleyince: `python3 araclar/metin_cikar.py --eksik` çevrilmeyenleri yazar, karşılığı `ceviri/en.json`'a girer, `--derle` oyunun okuduğu `assets/ceviri_en.json`'ı üretir. Kılavuz: `ceviri/SOZLUK.md`.
- Test: `ceviri_test` (pencereler), `ceviri_sahne_test` (menü, karakter, savaş, haberler). Çeviriyi anadili İngilizce olan biri okumadı. Sıradaki: 0.97 cihaz ölçümü (telefon gerekir), 0.98 kayıt dayanıklılığı.

**0.95.0 · claude/0.95-beta → geliştirme dalı**

- `Tani` (kod/tani.gd): hatalar (Logger), sahne başına kare akışı ve beklenmedik kapanışlar yalnız cihazda, `user://tani.cfg` içinde. Hiçbir şey gönderilmez; raporda ad ve kayıt içeriği yok.
- Ayarlar → Sorun bildir: raporu gösterir, kopyalar, dosyaya kaydeder (`SorunBildir`).
- Web: kayıtlar için kalıcı alan istenir (`navigator.storage.persist`), tarayıcı uyumsuzluk iletisi Türkçe.
- [BETA.md](BETA.md): deneme adımları, sorun bildirme, bilinen eksikler. Dağıtım yapılmadı, APK çıkarılmadı.
- Test: `tani_test`. Sıradaki: 0.96 Türkçe ve İngilizce arayüz.

**0.94.0 · claude/0.94-erisim → geliştirme dalı**

- Ayarlar → Görme ve kolaylık: yazı boyu (%100-130), iki renk körlüğü paleti, taraf işaretleri (dost halka, düşman üçgen), tek dokunuşla blok, ekran kızarmasını kapatma.
- Yazı boyu `Tema.boy()` üstünden geçer: küçük yazı büyür, başlık büyümez. Sığmayan pencere `_sigdir` ile küçülür. Yeni ekran yazılarında `int(u * …)` yerine `Tema.boy(u * …)` kullanılmalı.
- Renkler `Tema.PALETLER`: KIRMIZI, YESIL, taraf_rengi, harita_rengi, can_rengi.
- Eğitim 7 adım (`Talim`), basılacak düğmeyi parlak halkayla gösterir. Haritada ilk günlerin rehberi (`Rehber`, 6 iş); ilerleme Ayarlar'da, eski oyuncuya kendiliğinden açılmaz.
- Test: `erisim_test`, `talim_test`. Telefonda ve renk körü bir oyuncuyla denenmedi. Sıradaki: 0.95 beta hazırlığı.

**0.93.0 · claude/0.93-duzen → geliştirme dalı**

- Savaş düğmelerinin yeri tek yerden gelir: `kod/oyuncu/dugme_duzeni.gd`. Solak ayna, düğme boyu (%80-120), mini harita boyu (kapalı/normal/büyük) ve sürüklenen yerler dokunma ile çizimde aynıdır.
- `DugmeYerlesimi`: Ayarlar → Düğmelerin yeri. Dolu yere ve ekran dışına bırakılamaz; el değişince yerler aynalanır, boy yüzünden binen düzen sıfırlanır.
- `GuvenliAlan`: çentik payı. Web'de `viewport-fit=cover` ve `env(safe-area-inset-*)`, telefonda `get_display_safe_area`. Savaş, harita, şehir, ana menü ve karakter ekranı kullanır. Elle ek boşluk ayarı var.
- Tablet: düğme ve pencere birimi genişlikle sınırlı.
- Test: `duzen_test` (5 ekran, 3 çentik, 2 el, 3 boy, 3 mini harita). iPhone'da çentik payı denenmedi. Sıradaki: 0.94 erişilebilirlik ve rehberli eğitim.

**0.92.0 · claude/0.92-denge → geliştirme dalı**

- Oyuncu botuyla (`alfa_oyun`) ölçülen erken oyun dengesi: hızlı çözümde küçük savaşların yuvarlama kaybı kalktı, çete ganimeti er başına 6'dan 11'e çıktı, paralı ücretin sabit payı 10'dan 25'e çıktı, toprağı az lorda kral ödenek verir (45-70; toprağın olağan vergisinin yarısı düşer).
- İnceleme düzeltmeleri: hızlı çözüm ganimeti savaştan önceki mevcuda göre öder (önce kalana göre, beşte biri kadardı); kervan koruması, milis, avcı ve isyancı çete ganimeti vermez; çete payı ilk 20 kişiyle sınırlı; sur savunması ve garnizonla dağıtmada da kesir birikir.
- Test: `denge_test` 29 denetim, 0 hata. Lordlar arası savaş ve pazar değişmedi. Telefonda denenmedi. Sıradaki: 0.93 sağ/sol el, çentik, tablet, özelleştirilebilir HUD.

**0.91.0 · claude/0.91-hatalar → geliştirme dalı**

- Oyunun tamamında dört açıdan hata avı: 24 hata doğrulandı ve düzeltildi ([HATALAR.md](HATALAR.md)). En önemlisi: eşya ve yetenekler artık kampanya savaşlarında da işler.
- Ortak yazım yardımcısı `kod/turkce.gd`: büyük harf ve özel ad ekleri.
- Test: `hata91_test` 47 denetim, 0 hata. Telefonda denenmedi. Sıradaki: 0.92 ekonomi, savaş ve kampanya dengesi (oyuncunun savaştaki gücü 0.91 ile arttı).

## Önceki devam noktası

**0.90.0 · claude/0.90-alfa → geliştirme dalı → web**

- Alfa: `alfa_test` dört başlangıçta yeni oyundan krallığa, eyaletlere, imparatorluğa, fetih zaferine ve sonrasına kadar gerçek işlevlerle ilerler; altı durakta kayıt/yükleme ve ana pencereler denenir. 300 denetim, 0 hata. Asker ve altın testte hızlandırılır.
- Düzeltme: haritada bir lord kuşatma sürdürürken sıradan bir düşmandan "Kaç" düğmesi çalışmıyordu (0.78'den beri).
- Adamsız kalan haydut reisine haydut kampında yedi kişi katılır.
- 0.80 koduyla üretilen üç kayıt (kral, paralı asker, haydut) birebir açıldı, 20 gün oynandı. Telefonda denenmedi.
- Sıradaki: 0.91 hata öncelikleri ve tekrar testleri. 0.92 dengesi için `alfa_oyun` botu hazır.

## Önceki devam noktası

**0.89.0 · claude/0.89-zafer → geliştirme dalı**

- Altı zafer yolu (`zafer.gd`, `Kampanya.zafer`): fetih, ticaret, barış, hanedan, şöhret, hikâye. Kazanınca kutlama açılır, kalıcı küçük bir ödül gelir, dünya sürer.
- Zaferden sonra isteğe bağlı Fırtına Çağı: saraylar sırayla savaş açar, ganimet %25 artar; istenince biter. Klan > Üyeler > "Zafer yolları".
- Test: `zafer_test`. Telefonda denenmedi. Sıradaki: 0.90 alfa (yeni oyundan zafere tam akış) ve web yayını.

## Önceki devam noktası

**0.88.0 · claude/0.88-imparatorluk → geliştirme dalı**

- Kral, bir ülkede üç yer tutunca eyalet kurar (`imparatorluk.gd`, `Kampanya.imparator`): vali, siyaset, istikrar. İstikrar 8 gün 25'in altında kalırsa eyalet talep açar: özerklik, ihsan ya da bastırma; yanıtsız kalırsa surlu bir yer kopar.
- Üç eyalet, 14 yer, 60 meşruiyet ve 4000 altınla imparatorluk ilanı; 45 günde bir ferman. Pencere `imparatorluk_arayuz.gd`, Klan > Krallık.
- Test: `imparatorluk_test`. Telefonda denenmedi. Sıradaki: 0.89 zafer yolları.

## Önceki devam noktası

**0.87.0 · claude/0.87-kanun → geliştirme dalı**

- Suç ve aranma (`kanun.gd`, `Kampanya.kanun`): köyden haraç, yağma, pusuda kervan baskını. Aranana şehir kapısı kapanır (ceza ya da rüşvet), azılıya ülkenin orduları düşman olur, ödül avcıları çıkar.
- Sığınak (kasa, adam, aracı, bekçi baskını), kefaret, haydut reisine genel af, şehirlerde kelle ilanı, 30 günlük paralı asker sözleşmesi (peşinat, prim, itibar).
- Pencereler `kanun_arayuz.gd`; Klan > Üyeler > "Kanun ve namın". Test: `kanun_test`. Telefonda denenmedi. Sıradaki: 0.88 imparatorluk, valiler, eyalet ve istikrar.

## Önceki devam noktası

**0.86.0 · claude/0.86-esyalar → geliştirme dalı**

- Katalog 250 eşyaya çıktı (`esya_katalogu.gd`), sekiz kültürün kendi işi var. Altı nitelik: kimliğin sonundaki "#n" eki. Dükkân ve ganimette yörenin işi öne çıkar.
- On yadigâr ve yeni "Yadigâr" yuvası: kalıntıda, haydut kampında, lord yenince ve büyük şampiyonada bulunur; satılmaz, etkisi `Kampanya.perk()` toplamına girer.
- Silahçı penceresinde Al düğmesi 16:9 ekranda dışarı taşıyordu, düzeldi.
- Test: `esya_test` 6375 denetim, 0 hata. Telefonda denenmedi. Sıradaki: 0.87 haydutluk, aranma, sığınak, ödül, paralı askerlik ve af.

## Önceki devam noktası

**0.85.0 · claude/0.85-demircilik → geliştirme dalı**

- Şehirlerde demirci ocağı: dokuz tür, demir, çelik ve beş nadir malzeme, denge, süs; altı nitelik zanaat becerisine göre çıkar. Eşyaya ad verilir, zaferle nam kazanır, metal eşya eritilir.
- Kod: `demirci.gd` (kurallar, `Kampanya.ozel_esya`), `demirci_arayuz.gd`. `Esyalar` işlevleri özel eşyayı katalog satırı gibi okur.
- Test: `demirci_test` 506 denetim, 0 hata. Telefonda denenmedi. Sıradaki: 0.86 altı kalitede 250 eşya.

## Önceki devam noktası

**0.84.0 · claude/0.84-kamp → geliştirme dalı**

- Haritada kamp kurunca "Kampta dolaş": otağda konsey ve günün buyruğu, şifa çadırında yaralı ziyareti, talim alanı, ateş başı, ağırlıklar, nöbet yeri. Kurallar `kod/kampanya/kamp.gd`, sahne `kod/sehir/kamp_sahnesi.gd` (şehir gezisinin alt sınıfı).
- Test: `kamp_test` 868 denetim, 0 hata. Kampta çizim çağrısı 90-125 (sunucu, yazılımsal çizim). Telefonda denenmedi. Sıradaki: 0.85 demircilik.

## Önceki devam noktası

**0.83.0 · claude/0.83-tarihce → geliştirme dalı**

- Günlük'te haber süzgeci; haberde geçen yer, lord ve krallık adları ansiklopediyi, "Harita" düğmesi yeri açar. Yinelenen haberler tek satırda toplanır.
- Kalıcı dünya tarihçesi (`tarihce.gd`, `Kampanya.tarih`): Ansiklopedi > Tarihçe'de yıl ve mevsime göre; krallık, lord ve yerleşim sayfalarında kendi geçmişi. Ansiklopedide "Geri" düğmesi.
- Test: `tarihce_test` 45 denetim, 0 hata. Sıradaki: 0.84 gezilebilir kamp, talim, tedavi ve konsey.

## Önceki devam noktası

**0.82.0 · claude/0.82-simulasyon → geliştirme dalı**

- Oyuncusuz dünya simülasyonu: `araclar/dunya_sim.tscn -- gun=3650 t=1`. Kontrol günlerinde özet ve tutarlılık hataları yazar.
- `dunya_dengesi.gd`: kalesiz krallık 20 gün sonra yıkılır, köyleri komşusuna geçer; yıkılan krallık uzun süre sonra eski başkentinde yeniden doğabilir; boşalan lord yerleri dolar.
- Ordular artık haritanın dışına yürümez.
- Test: `dunya_sim_test` 26 denetim, 0 hata. Sıradaki: 0.83 haberler, tarihçe, ansiklopedi ve harita bağlantıları.

## Önceki devam noktası

**0.81.0 · claude/0.81-gorevler → geliştirme dalı**

- Köy, kale ve şehirlerde "İş ilanları": 30 şablon, 100 görev. Görevler adımlardan kurulur (getir, götür, git, dön, ara, avla, devriye, asker, koru, zafer, karar). En çok dört iş taşınır, ilanlar altı günde bir değişir.
- Kod: `is_listesi.gd` (metin ve şablonlar), `isler.gd` (kurallar), `isler_arayuz.gd` (pencereler).
- Test: `isler_test` 1984 denetim, 0 hata; 100 görevi baştan sona oynar. Telefonda denenmedi. Sıradaki: 0.82 oyuncusuz uzun dünya simülasyonu.

## Önceki devam noktası

**0.80.0 · claude/0.80-hikaye → geliştirme dalı · web yayını**

- İsteğe bağlı ana hikâye "Kırık Tahtın Varisleri": on bölüm, her bölümün sonunda üç yollu karar, altı son, ardından serbest oyun. Davet üçüncü günden sonra gelir, reddedilirse Günlük > Hikâye sayfasından başlatılır. Eski kayıtlarda da çalışır.
- Kod: `hikaye.gd` (durum), `hikaye_bolumleri.gd` (metin ve kararlar), `hikaye_arayuz.gd` (pencereler).
- Test: `hikaye_test` 792 denetim, 0 hata; altı sonu baştan sona oynar. Telefonda denenmedi. Sıradaki: `PLAN_1_0.md` içindeki 0.81.

## Önceki devam noktası

**0.79.0 · claude/0.79-buyuk-savas → geliştirme dalı**

- Büyük savaşta sahaya sığmayan askerler kampta bekler (`Savas.havuz`), saf seyrelince dalga dalga gelir. Kayıp oranı bütün katılanlara göre hesaplanır. Bozgunda yedekler dağılır, eski cesetler kalkar.
- Ayarlar: sahadaki asker 30, 45, 60, 100, 180 ve deneysel 250. Özel savaşta iki yan 500'e kadar.
- Test: `takviye_test` 101 denetim, 0 hata. Telefonda kare hızı ölçülmedi. Sıradaki: 0.80 isteğe bağlı Kırık Tahtın Varisleri, sonra web yayını.

**0.78.0 · claude/0.78-savunma → geliştirme dalı**

- Kuşatılan dost şehir ya da kalenin içindeyken "Savunmaya katıl": sektörlere asker dağıtma, ulakla dost lord çağırma, halkı tahliye, huruç (kayıt: `savunma`, yerleşimde `tahliye` ve `dost_halk`).
- Düşman hücuma kalkınca oyuncu surların üstünde savaşır (`Dunya.savunma`, `Savas._savunma_kur`): sol sur, sağ sur, kapı ve yedek bölükleri, kızgın yağ, iki sur balistası. Kaybedilen yeri yirmi gün içinde geri almak daha kolaydır.
- Test: `savunma_test` 53 denetim, 0 hata. Telefon yok. Sıradaki: 0.79 takviye ve kayıp hesabıyla 500'e 500, etkin asker bütçeleri.

**0.77.0 · claude/0.77-surlar → geliştirme dalı**

- Kampanya kuşatmasında (`Dunya.ic_duzen`) iki sur parçası ve iki köşe kulesi yıkılabilir, surun ardında evler ve ana sokak, sonunda iç sur ve iç kapı var. Garnizonun beşte biri iç avluda son savunmayı yapar.
- Sur hasarı yerleşimde kalır (`sur_hasar`): sur payını düşürür, sonraki hücum açık gedikle başlar. Oyuncu kendi şehrinde ve kalesinde ustalara onartır.
- Test: `sur_test` 34 denetim, 0 hata. Telefon yok. Sıradaki: 0.78 savunma mevzisi, sektör, yedek, yardım, tahliye ve geri alma.

**0.76.0 · claude/0.76-araclar → geliştirme dalı**

- `kod/oyun/kusatma_araci.gd`: mancınık, balista, ağır mancınık (gedik), yürüyen kule ve garnizonun sur balistası. Koçbaşı ve merdivenlerle altı araç. Mürettebat piyadeden gelir, kırılan aracı onarır; oyuncu mancınık ve balistanın başına geçip kendisi atar.
- Araçlar kuşatma kampında altınla yaptırılır (`Kusatma.ARACLAR`, kayıt: `kusatma.arac`, `kusatma.yapim`). Otomatik çözümde sur payını düşürür, sahnede kendileri savaşır.
- Test: `arac_test` 36 denetim, 0 hata. Telefon yok. Sıradaki: 0.77 yıkılan sur, kule, sokak, iç kapı ve onarım.

**0.75.0 · claude/0.75-kusatma → geliştirme dalı**

- `kod/kampanya/kusatma.gd` (kayıt: `kusatma`, yerleşimde `abluka`): kuşatma kampı, ambar ve açlık, üç kamp işi (merdiven, siper, çember), huruç, hastalık, azık toplama, üç koşullu teslim çağrısı, yardım ordusu.
- Yapay zekâ lordları da artık günlerce kuşatır: gücü yetince hücum eder, yetmezse aç bırakır ya da çekilir. Kuşatılan yere takviye girmez. Kuşatılan dost yeri kurtarırken garnizon da savaşa katılır.
- Test: `kusatma_test` 73 denetim, 0 hata. Telefon yok. Sıradaki: 0.76 altı kuşatma aracı, mürettebat, onarım ve oyuncu kontrolü.

**0.74.0 · claude/0.74-turnuvalar → geliştirme dalı**

- `kod/kampanya/turnuva.gd` (kayıt: `sampiyona`): meydan, düello, atlı dövüş ve okçuluk; arena müdavimlerinin sıralaması, altmış günlük sezon, ilk sekize büyük şampiyona daveti.
- Sahne: atlı dövüş ve okçuluk geniş arenada (`Dunya.arena_r`), okçulukta üç hedef tahtası (`Savas.hedef_vuruldu`), seyirci ilgisi çubuğu ödülü büyütür. Süren eski turnuva kayıtları (çeşit alanı yok) meydan sayılır.
- Test: `turnuva_test` 99 denetim, 0 hata (PT=115 ile). Telefon yok. Sıradaki: 0.75 kuşatma süresi, kamp, kaynak, ikmal, teslim ve yardım ordusu.

**0.73.0 · claude/0.73-hafiza → geliştirme dalı**

- `kod/kampanya/hafiza.gd` (kayıt: `hafiza`, lord adına göre): saygı, korku, güven, son beş anı, üç yengiden sonra rakiplik, üç tür söz (dokunmama, altın, düşmanını yenme) ve huya göre konuşma.
- Karşılaşılmamış lordun kaydı yoktur ve hiçbir hesabı değiştirmez. Korkan lord oyuncunun ordusunu haritada %35'e kadar güçlü görüp kaçınır, rakip daha gözü karadır; güven ve saygı ikna şansına girer.
- Test: `hafiza_test`. Telefon yok. Sıradaki: 0.74 atlı, okçuluk ve düello turnuvaları, şampiyona ve sıralama.

## Önceki devam noktası

**0.72.0 · claude/0.72-aile → geliştirme dalı**

- `kod/kampanya/aile.gd` (kayıt: `aile`): yaş, çocuklar, altı hoca, yetişkin çocuğun varis olması ya da başka saraya evlenmesi, emeklilik nasihati, isteğe bağlı kalıcı ölüm, soy ağacı.
- Aile takvimi sekiz günde bir yaştır. Yeni oyunda yaşlanma açık, kalıcı ölüm kapalı; eski kayıtlarda ikisi de kapalı gelir. Ölünce oyun bitmez, klanın başına varis ya da akraba geçer (`Kampanya._miras_uygula`).
- Test: `aile_test`. Telefon yok. Sıradaki: 0.73 karakter hafızası, saygı, korku, söz, güven, rekabet ve diyalog.

## Önceki devam noktası

**0.71.0 · claude/0.71-beceri-yetenek → geliştirme dalı**

- `kod/kampanya/beceri.gd`: dokuz yeni beceri (savunma, atletizm, levazım, gizlilik, izcilik, kuşatma, söz ustalığı, idare, zanaat) ve 48 yeni yetenek; toplam 18 beceri, 120 yetenek, özellik başına üç beceri.
- Yeni beceriler sıfırdan başlar, sıfırken hiçbir hesabı değiştirmez. Gelişim ekranı her becerinin o anki etkisini ve nasıl geliştiğini yazar.
- 0.70 web'de yayımlandı (f51f2a8). Telefon yok. Sıradaki: 0.72 evlilik, çocuk, soy ağacı, yaşlanma ve miras.

## Önceki devam noktası

**0.70.0 · claude/0.70-kultur-gecmis → geliştirme dalı, web yayını**

- `kod/kampanya/gecmis.gd`: on geçmiş (köylü, avcı, tüccar, paralı asker, haydut, demirci, soylu, sürgün prens, yoksul şövalye, göçebe) ve sekiz kültür özelliği. `Kampanya.gecmis` boşsa (eski kayıt) hiçbir etkisi yoktur; `bas` alanı eski dört başlangıç türüne bağlar.
- Sürgün prens 80 ün ve 600 altınla taht savaşı başlatır (`IcSavas.taht_iste`): kökenindeki krallık bölünür, sonucu zar değil güç payı belirler.
- İnceleme sonrası: prensin ordusu güç payına katılır, zafer için kendi aldığı bir kale gerekir; karakter oluşturma listesi parmakla kayar; karakter penceresinin sağ sütunu kayar; kayıt özeti geçmişi gösterir.
- Test: `gecmis_test` 1134 denetim, 0 hata; tam regresyonda gerçek hata yok. Telefon yok. Sıradaki: 0.71 on sekiz beceri ve 120 yetenek.

## Önceki devam noktası

**0.69.0 · claude/0.69-ic-savas → geliştirme dalı**

- `kod/kampanya/icsavas.gd` (kayıt: `icsavas`): oyuncunun krallığında lord hizbi, istek, üye koparma, iç savaş, ayrılığı tanıma, sözle ya da kılıçla yeniden birleşme; yabancı krallıklarda ayaklanma, taht değişimi, kopuş, yardım ve saf değiştirme; sürgündeki iddiacılar.
- Asi taraf 9 numaralı geçici krallıktır (`IcSavas.ASI`), aynı anda tek iç savaş olur. Ekranlarda `Kampanya.krallik_listesi()` gezilir; yapay zekâ savaş ilanı döngüleri eskisi gibi `krallik_sayisi()` kullanır. Hükümdar adı `IcSavas.hukumdar(k)` ile alınır.
- İnceleme bulguları düzeltildi: önder yakalanınca ayaklanma o an çöker, saf değiştiren önder sürülmez, yabancı iç savaş hizbi silmez, kendi sürgünün 25 gün sonra affedilir, kışkırtma arası 50 gün, beylikten ayrılma ve barış düğmeleri. `icsavas_test` 231 denetim, 0 hata; tam regresyonda gerçek hata yok.
- `iliski` dizisi 10 elemandır, eski kayıtlar yüklenirken genişler (`IcSavas.onar`). Telefon yok.
- Sıradaki: 0.70 (PLAN_1_0.md) ve web yayını.

## Önceki devam noktası

**0.68.0 · claude/0.68-casus → geliştirme dalı**

- `kod/kampanya/casusluk.gd` (kayıt: `casusluk`): tavernada tutulan casuslar, beş görev (haber, kapı planı, ambar, lord nifakı, söylenti), yakalanma ve kurtarma, dört kademe karşı istihbarat, yabancı casus kararları, saray komplosu ve ipuçları.
- Casus tutulmadıkça ve oyuncunun toprağı olmadıkça hiçbir etkisi yoktur. Telefon yok.
- İnceleme sonrası: onay penceresinden dönen kayan pencereler `_kayma()` kullanır (silinmiş ScrollContainer okunmaz); taverna artık kayan pencere, "Geri" sabit. `casus_test` 96 denetim, 0 hata; tam regresyonda gerçek hata yok.
- Sıradaki: 0.69 iç savaş, kopuş, lord hizipleri, taht iddiası, sürgün ve yeniden birleşme; sonra 0.70 ve web yayını.

## Önceki devam noktası

**0.67.0 · claude/0.67-diplomasi → geliştirme dalı**

- `kod/kampanya/diplomasi.gd` (kayıt: `diplomasi`, yalnız oyuncu kralken): krallık başına güven, saldırmazlık anlaşması, haftalık haraç (alma ve ödeme), savaş nedeni ve senet uydurma, pazarlık masası (altın, haraç, esir, toprak, barış, saldırmazlık, ittifak, savaşa çağrı), krallıkların elçi teklifleri.
- `savas_ilan` pakt sürerken hiçbir yoldan savaş başlatmaz; oyuncu `savas_ilan_et` ile sözünü bozabilir, bedelini öder. Evlilik (`es["krallik"]`) güven getirir, o krallık daha az saldırır.
- Telefon yok. Sıradaki: 0.68 casus, haber, karşı istihbarat ve entrika (kurgu dünyasında).

## Önceki devam noktası

**0.66.0 · claude/0.66-soylular → geliştirme dalı**

- `kod/kampanya/soylular.gd` (kayıt: `soylular`, yalnız oyuncu kralken): lord bağlılığı ve altı huy, beş saray koltuğu, istekler, tımar verme ve geri alma, krallık vergisi, üç veraset düzeni ve üç varis adayı.
- Kanunlarda en az üç lord varsa lordlar da oy verir (`Yonetim.meclis`), 60 altına kulis yapılır. Bağlılığı 25 altındaki lord emir dinlemez, 12 altındaki toprağıyla ayrılabilir.
- Boş saray ve sıfır krallık vergisi eski krallığın sayılarını değiştirmez. Telefon yok.
- Sıradaki: 0.67 savunma ve saldırmazlık anlaşmaları, haraç, takas, evlilik, savaş nedeni ve güven. 0.69 hizipler `soylular.gd` bağlılığı üstüne kurulacak.

## Önceki devam noktası

**0.65.0 · claude/0.65-taht → geliştirme dalı**

- `kod/kampanya/yonetim.gd` (kayıt: `taht`): oyuncu kralken ad, başkent, beş yönetim biçimi (mutlak, feodal, seçimli, kabile, tüccar cumhuriyeti), taç giyme, meşruiyet, altı kanun, seçim ve başvekil. Etkiler `Yonetim.etki(ad)` ile tek yerden okunur.
- Taht kurulmadıkça ve kanunlar orta kademedeyken hiçbir sayı değişmez; eski krallıklar aynı kalır. Taç düşünce `taht` silinir.
- Cumhuriyet değerlendirildi ve eklendi: seçim düzenini seçimli krallıkla paylaşır, ayrı bir oyun akışı istemez. Telefon yok.
- Sıradaki: 0.66 konsey ataması, vergi, veraset, soylular ve yasa oylaması (`oylama.gd`, `kanun_oylari` üstüne). 0.62'den kalan: lordlar dolu garnizonlu şehre neredeyse saldırmıyor.

## Önceki devam noktası

**0.64.0 · claude/0.64-maliye → geliştirme dalı**

- `kod/kampanya/maliye.gd` (kayıt: `maliye`): haftalık defter, banker kasası, taksitli borç ve haciz, kralın hazinesi ve üç ödenek, kervan sefer kaydı, ticaret zaferi (beş şart).
- `Kampanya.altin` ayarlayıcıdır: her değişim deftere düşer. Yeni gelir ya da gider eklerken önce `Maliye.kalem = "..."` yaz ya da `Maliye.isle(kalem, n)` kullan.
- Bozgunda yalnız kesedeki altının dörtte biri gider; kasa güvendedir. Telefon yok.
- Sıradaki: 0.65 krallık kurma, başkent, taç, kanun ve yönetim biçimleri.

## Önceki devam noktası

**0.63.0 · claude/0.63-halk → geliştirme dalı**

- `kod/kampanya/halk.gd` (durum `y["halk"]`): halk, soylular ve işçilerin hoşnutluğu (50 nötr), vergi yükünün kime bindiği, suç, göç, öfke ve ayaklanma. `dilekceler.gd`: 24 dilekçe, üçer yanıt.
- Ayaklanma ordusu `o["ayaklanma"]` şehir adını taşır, yerinde durur, lordlar karışmaz. On gün çözülmezse garnizona saldırır; kazanırsa şehir en yakın uygun lorda geçer.
- Sunucuda 120 günlük benzetim: dokunulmayan şehir 0.62 ile aynı geliri verir; yüksek vergi ve savaş birlikteyse iki ayaklanma çıkar. Telefon yok.
- Sıradaki: 0.64 haftalık bütçe, borç, hazineler, kervan kârı, ticaret zaferi.

## Önceki devam noktası

**0.62.0 · claude/0.62-yapilar → geliştirme dalı**

- 20 şehir yapısı, üçer seviye: `kod/kampanya/insaat.gd` (bedel, süre), `yapi.gd` (etki, sadakat, güvenlik, nüfus; durum `y["kent"]`, yalnız oyuncunun şehirlerinde). 55 sadakat ve 50 güvenlik nötr noktadır, eski kayıtların geliri değişmez. Nüfus toplam yapı seviyesini sınırlar.
- Görsel: `kod/arayuz/yapi_resmi.gd` üç aşamalı çizim, `sehir_plani.gd` `yapilari_isle` ile yapılar şehir içinde sabit arsalarda; inşaatta iskele. Kampanya haritasındaki şehir modeli değişmez.
- Görsel yenilemeden kalan hata giderildi: karakterin ten, saç, sakal ve ifade ayarları modele uygulanmıyordu (`asker_gorsel.gd`, `kaplama` işareti).
- İncelemede doğrulanan bulgular giderildi. Bilinen: lordlar garnizonu dolu şehre neredeyse hiç saldırmıyor, bu yüzden sur yapısı en çok fetihten sonraki haftalarda işe yarar (0.66'da bakılmalı). Telefon yok.
- `at`, `poz`, `manzara` testleri ekran ister; `dayaniklilik` ve `ok_havuzu` uzun ölçümdür. Toplu koşuya katma.
- Sıradaki: 0.63 halk, soylu, işçi, vergi, hoşnutsuzluk, suç, göç ve ayaklanma (`yapi.gd` sadakat/güvenlik üstüne).

## Önceki devam noktası

**0.61.0 · claude/0.61-isletme → geliştirme dalı**

- `kod/kampanya/isletme.gd` (ayrıntı `y["isletme"]`, tür `y["atolye"]`): 15 işletme; işçi, ustalık, kömürlü ocak, yöreye bağlı madenler, derin kazı ve göçük, kârı mal olarak alma, ambar, zincir primi (+%10, kervan hattıyla +%20). Eski kayıttaki işletmenin kârı aynıdır.
- Bağımsız incelemenin 13 bulgusu giderildi. Godot 4.8 başsız testler hatasız. Telefon yok.
- Bilinen: bira ve dokuma uzun sürede kendi pazarını doyurup neredeyse kazandırmaz (0.60'tan beri böyle).
- Sıradaki: 0.62 yirmi yapı ve görsel aşamaları, sadakat, nüfus, güvenlik.

## Önceki devam noktası

**Görsel yenileme · dal gorsel-yenileme (sürüm değil)**

- Beş fazın hepsi bitti. Dal geliştirme dalına birleştirilmedi, web'de yayımlanmadı; kullanıcı kararı bekleniyor. Sürüm planı 0.61'den kullanıcı isteyince sürer.
- Faz 5: `araclar/karakter_doku.py` özgün Mixamo dokularını (`araclar/kaynak/`) aydınlatır ve metal/pürüz haritası (`*_orm.png`) üretir; `AskerGorsel._orm_bagla` bağlar, `_parlaklik` kademeyi ayarlar. İskelet ve animasyon aynı. Silah, miğfer ve giysi dokusu `Silahlar._birlesik`; köşe renkli malzeme ten boyasına girmez.
- Arayüz `arayuz/ortacag_tema.tres` (60 birim taban; `Tema` ekrana ölçekler, proje teması olarak bağlı). `tema_uret` ilk hâline döndürür, elle düzenlemeyi siler. `SusluKutu` dokuyu RID ile çizer, başvuru `Tema`'da tutulmalı.
- Faz 4: `kod/oyun/kaplama.gd` malzemeleri köşe rengine uyarlar (doku ortalaması bire çekilir, kültür rengi korunur); çatı ve bez UV'si `uv_yaz` ile. Şehir beş malzeme, 60 m parça; eşyalar MultiMesh ve `<ad>_hafif.res` (`esya_hafiflet`). Özgün gltf'ler pakete girmez.
- Çizim çağrısı (uyumluluk çizicisi, aynı bakış): şehir 123→107, köy 96→103, turnuva 163→165, savaş 242→251, harita 880→881. Web paketi Faz 5 sonunda 35,3 MB (0.60 yayınıyla aynı; karakter dokuları VRAM sıkıştırmalı). Üçgen şehirde yaklaşık iki katı. Telefon yok.
- Işık: `ortam/*.tres` ve `kod/oyun/atmosfer.gd`; saat ve hava `GunIsigi` ile üstüne biner. Turnuva hep gündüzdür. Gece pozlaması `gece_poz` (şehir 2,8, savaş 2,0, harita 1).
- `materyaller/` 12 malzeme, `modeller/cevre/` eşyalar (Poly Haven, CC0; çit ve bariyer kodla). Araçlar: `polyhaven_indir.py`, `doku_kucult.py`, `cit_uret`, `esya_hafiflet`; test: `materyal_test`.
- Mobil bütçe: MSAA en çok 2x (yalnız vitrin), gölge atlası 2048, en çok 2 bölme; savaş/şehir gölge menzili kaliteye göre 26–60 m, harita 60–260 (kamera yukarıda). Küçük dekor `kucuk_dekor` grubunda, gölgesiz, 45–60 m menzilli, dar öbekli. Çizim çağrısı: savaş 251→119, kuşatma 253→165, turnuva 165→124, köy 106→99. `materyal_test` bütçeyi denetler.
- Bilinen eksikler: atlar düz renk, fenerler gece ışık vermez, telefonda kare hızı ölçülmedi.

## Önceki devam noktası

**0.60.0 · claude/0.60-ticaret → geliştirme dalı, web yayını**

- `kod/kampanya/ticaret.gd` (durum `Kampanya.ticaret`): 30 mal, üç günde bir fiyat defteri, talep dalgaları, rota önerileri, kervana iki uçlu hat, ambargo ve kefaret, imtiyaz ve üç şehirde tekel. Eski pazarlar yüklenince 30 mala genişler.
- Talep primi stok doldukça söner (yığıp geri alma kazandırmaz). Hattının ucu kapanan kervan durmaz, serbest çalışır.
- Gerçek 0.48 koduyla yazılmış kayıt 0.60'ta açıldı, 40 gün oynatıldı, yeniden kaydedildi. Godot 4.8 başsız testler hatasız. Telefon yok.
- Bilinen denge notu: on yeni mal elle ticaret gelirini 0.59'a göre yaklaşık %80 artırdı (bot ölçümü); gerçek oyunda izlenecek.
- Kullanıcı 0.60 bitince durulmasını istedi. 0.61'e kullanıcı söyleyince geçilir. PR #1 (eski ekonomi) hâlâ açık, incelenmedi.

## Önceki devam noktası

**0.59.0 · claude/0.59-komutanlar → geliştirme dalı**

- `kod/oyun/komutan_zekasi.gd`: altı komutan huyu (atılgan, temkinli, kurnaz, kanatçı, nişancı, yedekçi); yedek, orman pususu ve sahte ricat. Pusudaki bölük ortaya çıkana dek haritalarda ve sancakta görünmez.
- `AraziProfili.tepeler`: tek tepe ya da iki tepe arası geçit; yükseklik hasar farkı verir. Huyu gözcü, izci ya da önceki zafer gösterir ve hatırlanır.
- İncelemede doğrulanan bulgular giderildi. Godot 4.8 başsız kişilik testi ve regresyonlar hatasız. Telefon yok.
- Sıradaki: 0.60 otuz mal, fiyat geçmişi, rota, ambargo ve tekel; ardından web yayını.

## Önceki devam noktası

**0.58.0 · claude/0.58-yoldaslar → geliştirme dalı**

- `kod/kampanya/yoldas.gd`, `yoldas_oykuleri.gd`: 25 yoldaş, on görev, sevdiği ve sevmediği işlere göre sadakat, yemin ve ayrılma, kişi başına iki bölüm öykü (50 karar). Görev 3 günde bir değişir; ayrılan 40 gün dönmez, döndüğünde öyküsü kaldığı yerdedir.
- Ordu sınırı aşılırsa moral her gün düşer. Yoldaş sınırı ünle 4'ten 10'a çıkar.
- İncelemede doğrulanan bulgular ve öykülerin dil düzeltmeleri yapıldı. Godot 4.8 başsız yoldaş testi ve regresyonlar hatasız. Telefon yok.
- Sıradaki: 0.59 komutan kişilikleri, yüksek mevzi, dar geçit, yedek, sahte ricat ve pusu.

## Önceki devam noktası

**0.57.0 · claude/0.57-sifahane → geliştirme dalı**

- `kod/kampanya/sifa.gd` (durum `Kampanya.sifa`): kayıpların bir kısmı kendi rütbesiyle yaralı kalır; sargı, hekim ve şehir şifahanesi; esir askerler (çağır, fidye, salıver); esir lorda zindan, ağırlama ve fidye pazarlığı; ganimet payı ve sahadan ok, azık.
- İyileşen asker ordu doluysa 10 gün bekler, sonra evine döner. Krallığı yıkılan esir lord artık ordusuyla haritaya çıkmaz.
- İncelemede doğrulanan bulgular giderildi. Godot 4.8 başsız şifa testi ve regresyonlar hatasız. Telefon yok.
- Sıradaki: 0.58 25 yoldaş, öykü, sadakat ve on görev (mareşal, kaptan, süvari, okçu, hekim, mühendis, izci, levazım, hazinedar, elçi).

## Önceki devam noktası

**0.56.0 · claude/0.56-ikmal → geliştirme dalı**

- `kod/kampanya/ikmal.gd` (durum `Kampanya.ikmal`): yükten çeşitli sofra ve memleket yemeği, isteğe bağlı bozulma (yeni oyunda açık, eski kayıtta kapalı), ok demeti, araba, yedek at, yürüyüş yorgunluğu, ikmal üssü ve maaş düzeyi. Nakliye emaneti yenmez ve bozulmaz.
- Moral artışı 60'ın üstünde küçülür; sofra ve maaş artık 100'de doymaz. Yarım maaş kısa süreliktir, paralılar kabul etmez.
- İncelemede doğrulanan bulgular giderildi. Godot 4.8 başsız ikmal testi ve regresyonlar hatasız. Telefon yok.
- Sıradaki: 0.57 yaralanma, hekim, hastane, esir lord, zindan, fidye ve ganimet.

## Önceki devam noktası

**0.55.0 · claude/0.55-birlikler → geliştirme dalı**

- `kod/kampanya/birlikler.gd`: sekiz kültüre onar birlik (80), dallanan terfi, elitlere teçhizat malı (bir yük dört asker), gazi, hanlarda paralı bölük, 12 askere bir komutan. `o["kadro"]` eski birlik/kademe tablosunun üstünde katmandır; kadrosuz eski kayıt aynen çalışır.
- Garnizona bırakılan ocak askeri rütbesini korur ve yarım maaş alır. Savaş alanında kadro ad, silah, can ve beceriyle görünür; kuşatmada atlılar yaya safa kendi kimliğiyle katılır.
- İncelemede doğrulanan bulgular giderildi. Godot 4.8 başsız birlik testi 900 denetim ve regresyonlar hatasız. Telefon yok.
- 0.54 için geliştirme dalından deneme APK'sı derlendi (Actions 50909011730); `main` değişmedi.
- Sıradaki: 0.56 ikmal (yiyecek çeşitleri, bozulma, cephane, araba, binek, yorgunluk).

## Önceki devam noktası

**0.54.0 · claude/0.54-kesif → geliştirme dalı**

- Keşif `kod/kampanya/kesif.gd`: 8 birimlik sis ızgarası, görüş, düşman izleri, gözcü, kamp, pusu, 60 kalıntı (9 tür, birer kez karar), 30 haydut kampı (27 gizli). Kamp yıkmak çevredeki çete sayısını azaltır. Veri `Kampanya.kesif`; eski kayıtta boş başlar.
- Yol olayları `yol_olaylari.gd`: 104 olay. Kamp olayları yalnız konaklarken, kervan olayları kervanın bulunduğu araziye göre çıkar.
- Bağımsız incelemede doğrulanan bulgular giderildi: uzaktan pencere açılması, zayıf kalan kamp ordusu, dolu orduya ücretli asker, geceleri parlayan sis ve diğerleri. Godot 4.8 başsız keşif 2002 denetim ve regresyonlar geçti. Görünüm lavapipe ile kontrol edildi; telefon yok.
- Kullanıcı 21 Aralık'ta bütün kararları Claude'a bıraktı. Kodu birleşmiş eski PR'lar (#2–5, #22–25) kapatıldı. PR #1 (eski ekonomi) 0.60'ta değerlendirilecek.
- Sıradaki: 0.55 kültürel birlikler ve terfi yolları.

## Önceki devam noktası

**0.53.0 · claude/0.53-gezilebilir-koy → geliştirme dalı**

- Sorumlu Claude; kullanıcı kararıyla projede artık yalnız Claude çalışıyor, Codex görev paylaşımı geçersiz. Birleşik geliştirme dalı adı değişmedi: `codex/0.50-dunya-haritasi`. Her sürüm ayrı `claude/` dalında yapılıp PR ile oraya birleştirilir; `main` ve yayın kullanıcıya bağlıdır.
- Köy yaşamı `kod/kampanya/koy_yasami.gd`: güven, ekin, sürü, yaz kuraklığı ve kuyu, çete baskını, onarım, hasada yardım, nakliye (güvenceli, köy başına 15 günde bir). Veri `y["koy"]` altında; eski kayıtta ilk bakışta kurulur.
- Gezilebilir köy: 135 köye ayrı plan; muhtar, pazar, tarla, ağıl, değirmen. Ekin boyu, sürü ve yanmış evler gerçek durumdan çizilir, işlemden sonra yenilenir.
- Bağımsız incelemenin 15 bulgusu giderildi. Godot 4.8 başsız köy yaşamı 1592 denetim, şehir gezisi ve regresyonlar geçti. 60 günlük harita simülasyonunda 135 köyün 17'si baskın gördü, ortalama refah korundu. Görünüm lavapipe ile kontrol edildi; telefon yok.
- Sıradaki: 0.54 keşif sisi, iz, gözcü, pusu, kalıntı, haydut kampları ve kervan kararları.

## Önceki devam noktası

**0.52.0 · claude/0.52-gezilebilir-sehir**

- Sorumlu Claude (kullanıcı isteğiyle). Kaynak codex/0.50-dunya-haritasi @ bd83ef9 (PR #38–40 birleşik; 0.50 ve 0.51 işleri dahil). Sürüm numarası 0.49.0'dan 0.52.0'a alındı.
- Gezilebilir şehir (`kod/sehir/`, `sahneler/sehir.tscn`): haritadaki dost şehir penceresinde "Şehirde dolaş". 32 şehre deterministik ve farklı plan, sekiz kültürün mimarisi, 12 mekân ve kıyı şehirlerinde liman, 9 gezen halk. İşlemler mevcut kampanya pencereleriyle yapılır; handa gün geçer, yoksul mahallede sadaka (günde bir, ilişki en çok 15'e kadar). Söylentiler gerçek oyun verisinden üretilir (fiyat farkı, çete yönü, savaş, turnuva, kaynak bağı).
- Bağımsız inceleme bulguları giderildi: pencere kapanınca ve uygulama arka plana atılınca kayıt, handa gerçek moral/açlık bilgisi, haydut kökenliye ticaret yasağı, çeşme/arena/çatı/iskele çarpışmaları, ışınlanmada kamera, düşük kalitede gölge mesafesi, dört zemin dokusunda mipmap (savaş ve harita da kullanır).
- Godot 4.8 başsız şehir gezisi 986 denetim ve ilgili regresyonlar geçti. Şehir ve savaş lavapipe görüntüsünde kontrol edildi. Telefon, GPU ve gerçek dokunmatik doğrulaması yok; binaların içi yok, mekânlar kapıda açılır. Test kapanırken zararsız "material is null" satırları basılır.
- Sıradaki: PR incelemesi, telefonda şehir kare süresi ve dokunma denemesi; ardından 0.53 gezilebilir köy.

## Önceki devam noktası

**0.50 hazırlığı · codex/0.50-dunya-haritasi**

- Sorumlu Codex; kaynak 0.50 dalı @ 117c23d65cc64c01eca813d711a65573e2d23348 (doğrulanan 0.49.0). OC-0043 tamamlandı ve entegre; Claude bağımsız dünya isim kataloğu/testi; köprü 38fc3e5e783a9ff186d94c84635aa736d0d0aa57, push 50762965708 başarılı; teslim alındı. Yeniden gönderme.
- Son testli değişiklik: harita etiket filtreleri (tümü/yerleşimler/ordular/ticaret), dokunmatik yakınlaştırma düğmeleri, ekonomik açık/kapalı pazar bağlantılarının gösterimi, açıklaması, oyuncu etiketi korunuyor. Godot 4.8 başsız gerçek harita 132, şehir 20, ticaret 103, menü 8, lord emri 8, keşif 34 denetim geçti. Telefon/GPU görsel doğrulaması yok.
- Açık dosyalar: Claude kod/kampanya/dunya_katalogu.gd ve kendi testi; Codex kampanya dünyası, harita yerleşimleri/orduları, köprü/sınırlar ve entegrasyon. Devredilebilir sıradaki iş: OC-0043 PR'ı incele, 8 krallıkta 32 şehir/48 kale/120 köy, 12 bağımsız yerleşim ve en az 100 lord üretimini mevcut kayıtları koruyarak bağla; yol, ekonomi, kayıt ve ölçek kontrollerini çalıştır. 0.50 bitmedi, sürüm 0.49.0 olarak kalıyor. Yayın yok.

- OC-0043 entegrasyonu (kullanıcı isteğiyle Claude, `claude/oc-0043-dunya-entegrasyon`, taban 0.50 dalı @ 6a59ad5 + katalog PR #38): yeni oyunda 8 krallık × 4 şehir/6 kale/15 köy (32/48/120), 12 bağımsız yerleşim (`bagimsiz` bayrağı, `krallik` = bulunduğu bölge), krallık başına 13 lord (104; ek lordlar küçük bölük). Mevcut adlar/indeksler/konumlar ve eski kayıtlar değişmez. Godot 4.8 başsız dünya üretimi 1104, katalog 545, lord hedef 690, ekonomi 10442, ticaret 103, keşif 34, şehir 20, harita gösterim 271 ve ilgili regresyonlar geçti. Telefon/GPU ve 104 lordun kare süresi ölçülmedi. Bağımsız yerleşim tarafsız: `yer_krallik()` -1, düşman sayılmaz, ticaret yolu savaşta kapanmaz, etiket gri kalkan, pencere "Bağımsız yerleşim"; dünya üretimi 1114 denetim geçti. Sunucu CPU başsız ölçüm (cihaz değil): 10 oyun günü tabanda 40 ordu/80 yer 60 ms, şimdi 120 ordu/215 yer 143 ms. Eski (0.49 biçimli: 80 yer, 3 lord/krallık) kayıt yüklenir, 3 gün işler, yeni yer/lord doğmaz; test 1120 denetim geçti. Bağımsız yerleşim krallığı ayakta tutmaz, lord yurdu, kaçış/kuşatma/koruma hedefi olmaz (`yer_krallik` kampanya, harita, lord_hedef); dünya üretimi 2370, lord hedef 685, garnizon 114 ve regresyonlar geçti. Tüm 215 yerleşime kara yolu var (Ostgard adaları dahil), 2371 denetim. Kampanya haritasında 23 köprü: araziden deterministik (kayda girmez), yol ızgarasında normal ağırlık (sığ geçit 4×), tek mesh/tek çizim; dünya üretimi 2511 denetim ve regresyonlar geçti. Surlu ek yerler önce ve en az 16 birim aralıkla (iç içe sur yok), köyler sonra; köy tarlaları su/nehir/köprü başına taşmaz. Köprü görünümü yazılım (lavapipe) kare görüntüsünde kontrol edildi; GPU/telefonda doğrulanmadı. Krallık bölge sınırı: kare yürüyüşüyle 639 parçalık ince şerit, tek mesh, araziden deterministik (ilk harita kurulumunda sunucu CPU ~175 ms; telefonda ölçülmedi). Sınır sabit bölgeyi gösterir, fetihle değişmez. Dünya üretimi 2515 denetim ve regresyonlar geçti. Bağımsız yerleşim himayesi: fetih yok; 15 ün ve 200 + refah×0,3 altınla hami olunur, günlük refah/40 (en az 5) haraç; yakınında 3 gün art arda haydut kalırsa meclis himayeyi bozar (-5 ün), haydut statüsünde himaye düşer. Alanlar ("hami", "himaye_tehdit") yerleşim kaydında; eski kayıtta yok. Dünya üretimi 2527 denetim ve regresyonlar geçti; pencere lavapipe görüntüsünde kontrol edildi. Sınır fetihle değişir: her nokta taban bölgesindeki en yakın krallık yerleşimine ait; sahiplik imzası değişince harita en çok saniyede bir denetleyip yeniden çizer (ilk hesap sunucu CPU ~180 ms, yeniden ~8 ms; telefonda ölçülmedi). Lord gezintisi bağımsız yerleri yurt saymaz; haydutlar gezintide %25 olasılıkla 60 birimdeki himayeli yere yönelir. Dünya üretimi 2537 denetim ve regresyonlar geçti. Sıradaki: 0.50 sürüm kapanışı ve belgeler (Codex), telefonda kare süresi ölçümü.

**0.51 başlangıcı · claude/0.51-kultur-uzmanlik** (OC-0043 entegrasyon dalı üzerinde, Claude)

- Kültür uzmanlığı `kod/kampanya/kultur.gd`: her krallığın uzman birliği ve stratejik malı. Özgün "kaynak bağı": krallığın surlu pazarlarındaki stratejik mal doygunluğu (0–1) uzman birliğe en çok +%15 güç verir; Halvenia karma ordu tüm türlere en çok +%6. Ambargo/savaş malı tüketirse üstünlük söner. `guc()` içinde lord/garnizon/krallıklı ordulara uygulanır; haydut ve oyuncu krallığı (8) almaz. Doygunluk günlük önbellek, kayda girmez. Yerleşim penceresinde gösterilir.
- Godot 4.8 başsız kültür 61, dünya üretimi 2537, komutan 124, meydan 774, elçi 859, evlilik 984 ve ilgili regresyonlar geçti. Pencere lavapipe görüntüsünde kontrol edildi; telefon yok.
- "At" malı yok; bozkırda yerine deri kullanıldı. 
- Mimari `kod/kampanya/mimari.gd`: sekiz kültüre ayrı sur, kule, ev ve merkez yapı; biçim kurucu kültürden gelir, fetihte yalnız renk değişir. Yerleşim başına tek mesh (en çok şehir 765, kale 234, köy 210 üçgen). 16 birim aralık şehir surlarına yetmiyordu; komşu surlar artık görsel olarak küçültülüyor (en küçük 0,76), köy evi/tarlası suya ve komşu sura girmiyor.
- Aileler `kod/kampanya/aileler.gd`: krallık başına üç hane ve hane arması. "Kan bağı": hizmetindeki her akraba ikna şansına +8 puan (en çok +24), hükümdar hanesi -10. Köken addan bulunur, kayıt alanı yok.
- Ansiklopedi: hane, akrabalar, mimari; bağımsız yerleşimler artık krallık toprağı sayılmıyor.
- Mimari ve aile 3556 denetim ve regresyonlar geçti; sekiz şehir lavapipe görüntüsünde kontrol edildi, telefon yok. Bilinen: orman/dağ şehirlerinde ağaçlar sur içinde kalıyor (önceden beri).
- Birleştirme öncesi bağımsız inceleme düzeltmeleri: ek lordlar en çok 25 asker ve yenilgileri krallığı yormaz; ikna şansı şehir/kale sahipliğiyle düşer; bağımsız yerler refah, sayım, ilişki ve bilgi kartında tarafsız; oyuncunun kültür bonusu güncel krallığı izler, eğitimli askere tam uygulanır; himayeli yere yalnız oyuncunun kovabileceği "haraç avcıları" gelir (süre 4 gün); yeni yerler sınır köyü/kampı üstüne binmez.
- Performans: karar karesinde önce mesafe elemesi, fetihte tek yerleşim yenileme, iki üçgenlik sınır parçaları, etiket konumu önbelleği, asker modeli ilk göründüğünde kurulur. 30 günlük başsız simülasyon (sunucu CPU, taban → düzeltme öncesi → şimdi): karar karesi medyan 3,7 → 21 → 6,9 ms; en uzun kare 56–77 → 265–293 → 26–31 ms; 30 günde fetih 8–10 → 23–50 → 4–17.
- Bilinen: krallık güçleri 0.50 öncesinin yaklaşık iki katı (daha çok kale garnizonu); barış haracı buna göre yüksek, denge gerçek oyunda denenmeli. Kültür bonusu gün içinde kayıt/yüklemeyle yeniden hesaplanır (%1–2). harita_gosterim testi kapanırken zararsız bir "material is null" satırı basar.
- PR #38, #39 ve #40 kullanıcının isteğiyle codex/0.50-dunya-haritasi dalına birleştirildi; main ve yayın değişmedi. Sıradaki: sürüm numarası/kapanış, telefonda ölçüm; ardından 0.52 gezilebilir örnek şehir.

### Görev paylaşımı

Codex ana kod, birleştirme ve regresyondan sorumlu. Claude her sürümde ayrı modül ve test üstlenir. Gemini yalnız ihtiyaç doğduğunda genel kurgu, diyalog, görev veya eğitim metni taslağı hazırlar. Depo içeriği gönderilmez. Günlük işlerde GPT-6.2 Sol ve Claude Sonnet 5.5 tercih edilir. Gerçek model seçimi mümkünse zor sorunlarda GPT-6.3 Astra kullan, iş bitince Sol’a dön. Karmaşık Claude görevlerinde Opus 5.5 tercih edilir. Uzun kurgu için Gemini 4 Argon tercih edilir. Otomatik içerik köprüsü Gemini 4 Hydrogen kullanacak şekilde ayarlandı. Bunlar tercihtir. İş akışını değiştirme veya ücretli kullanım açma.

## Önceki sürümler

**0.49.0 · codex/0.49-ses-muzik @ 117c23d65cc64c01eca813d711a65573e2d23348**

- Sorumlu Codex. Kaynak codex/0.49-ses-muzik @ d6acaf5ad9575bca6a29b75faabdf3639280e2b5; OC-0042 PR #37 @ fe9cb232df1538cb17f9e415169665159c53959b incelendi ve entegre edildi. Köprü aa8cfa1ce27e648e596b3bb1fec2ea633007729b, push 50753527724 başarılı.
- Son test edilen değişiklik: 5 malzeme × 2 temas, şehir/pazar/kamp ortamı ve sakin/gerilim/savaş müziği; altı özgün 16 kHz mono PCM döngü çevrimdışı üretildi, 1.536.000 PCM baytı, iki sabit oynatıcı, 0,65 sn kapatma/açma ve master ses ayarı. Godot 4.8 başsız sentez 122, entegrasyon 29, ses dengesi 3766, havuz 3, temas 70, menü 8, şehir 20, meydan 774, mobil 34 denetim geçti.
- Açık dosya yok. Devredilebilir sonraki iş: 0.50 dünya haritası, yerleşim/lord ölçeği, bağımsız yerleşimler, köprüler, ticaret katmanı, filtre ve yakınlaştırma. 0.49 fiziksel cihaz/dinleme doğrulaması ve yayın yok. Kullanıcının ayrı isteğiyle 0.48 web yayınlandı.


**0.48.0 · codex/0.48-animasyon-ik @ 516fe0792b8eb492bdbeb2abd42c8ef50e31ceaa**

OC-0041 PR #36 entegre. Yakın ayak IK, 8 gövde/16 ışın bütçesi, düşüş/iniş, okçu hareket ve jest, biniş/iniş ve silah geçişi. Godot 4.8 IK 2058, ayak IK 8, hareket 22 ve savaş regresyonları geçti; gerçek telefon/GPU görsel doğrulaması yok.

**0.47.0 · codex/0.47-karakter-gorunum @ 48765b5d9a2adaa5578daf32ebeafb1e41476bd7**

OC-0040 PR #35 entegre. 2 model, 4 ifade (doku UV), 8 kültür × 3 rütbe hazır görünümü, beden/yaş/saç/sakal/yara, gerçek kültür donanımı önizlemesi, kask uyumu ve v3 kayıt güvenliği. Godot 4.8 görünüm 1.510, gerçek sahne/kayıt 14 ve ilgili regresyonlar geçti. GPU/telefon görsel doğrulaması yok; yayın yok.


**0.46.0 · codex/0.46-mevsim-hava @ 1911c49e5bbaf7c3f835e2f6f61cc8b8a91edfba**

OC-0039 PR #34 entegre. Dört mevsim, 10 hava, canlı savaş saati, yağış/toz/şimşek, 64 yaya oyuncu izi, yerel üretim, okçu görüşü, çamur ve rüzgâr. Godot 4.8 mevsim 186.160, hava 19.800, ışık 1.413, ekonomi 7.562, rüzgâr 330 ve ilgili savaş regresyonları geçti. Fiziksel cihaz/GPU doğrulanmadı; yayın yok.


**0.45.0 · codex/0.45-arazi @ 9522ba70e26d3a3a89323494ab85b0b895f75c1d**

Sekiz biyom, akarsu, yürünebilir köprü, patika, saz, çiftlik/harabe, mesafeye göre ayrıntı ve taktik harita. OC-0038 PR #33 entegre. Godot 4.8 başsız arazi profili 3.788, dekor 8.722, sahne 552 ve ilgili savaş regresyonları geçti. Telefon/GPU görsel doğrulama ve yayın yok.

**0.44.0 · codex/0.44-emir-duzen @ bfdf48e1c14c610e114e4c662752aea25017a6c1**

20 emir, 12 düzen, canlı taktik haritası ve isteğe bağlı yavaşlatma. OC-0037 PR #32 entegre. Geometri 74.474, düzen 4.618, taktik harita 39, mobil 34, komutan 124, meydan 774, garnizon 114 denetim geçti. Fiziksel telefon/yayın yok.

**0.43.0 · codex/0.43-yapay-zeka @ 1b50c78aedc9177a3d0946c6511781c4157e6fc1**

Beş zorluk, yaralı çekilme, kalabalık, lider kaybı ve tecrübe. Godot 4.8 zorluk 109, komutan 96 ve ilgili savaş regresyonları geçti.

**0.42.0 · codex/0.42-binekler @ 2a8b2c85dbcc7758c53892ace4a2dd69da35677f**

On binek, seçim ve profil kaydı, yorgunluk, arazi, zırh, yaralanma, çarpışma ve yeniden binme. 56 sürüş ve 294 denge kontrolü ile ilgili savaş regresyonları geçti.

**0.41.0 · codex/0.41-menzilli @ d1c219a3575d4493009a8767f67320b846be0947**

Dokuz menzilli silah, atlı atış, dost ateşi, mühimmat toplama, okçu öncelikleri ve atış hattı. Godot 4.8 başsız regresyonları geçti, ok havuzu 101/101, iki ardışık savaş izi aynı.

**0.40.0 · codex/0.40-yakin-dovus**

Yakın dövüş, zırh, süvari ve darbe ayarları 18 sahnede 6615 kontrolle sınandı. Ayrıntılar NOTLAR.md içinde.

**0.39.0 · codex/0.39-performans · geliştirme sürümü**

- Sorumlu Codex. Taban codex/0.39-performans @ 1292cde16361ed10dab3c234cb79a0655bce44bd. OC-0032 tamamlandı. PR #27 dahil, eski görevleri tekrar gönderme.
- Son test edilen değişiklik kod/dovus/savasci.gd içinde sahne geçişinden sonraki ölüm efektlerinin iptali. araclar/olum_gecis_test ve dayaniklilik_test geçti. 49 tam savaş, 1.809,1 saniye simülasyon. 51 başsız test sahnesi, üç hücum planı, beş ölçüm boyutu. Ayrıntılar ve riskler NOTLAR.md içinde.
- Açık 0.39 kod dosyası yok. Telefon ısısı, pil tüketimi, GPU ve gerçek dokunma doğrulanmadı. Özellikle 200–250 kişide kare sıçramalarını ve ilk savaş yükünü cihazda tekrar ölç. Bu bir mağaza yayını değildir.
- Sıradaki dal codex/0.40-yakin-dovus. PLAN_1_0.md sırasıyla Codex savaşta engel ve kat denetimi, entegrasyon ve bölgesel hasardan sorumlu. Claude'a ayrılacak bağımsız iş kod/dovus/silah_dengesi.gd ve araclar/silah_dengesi_test.*. Yeni dalı ve köprüyü kontrol et.

## Önceki teslimler

### 0.39 · OC-0032 ok havuzu ve başlangıç

- Sorumlu Codex. Taban codex/0.39-performans @ bce52241cffc77c7f9bcb2347e8b002372ba1c44. Claude teslimi claude/oc-0032-ok-havuzu @ 3ed826fcfc3ba368df8a3aa731a30c50b2eaa933 (PR #27). Aktarım 50643475555 başarılı. İncelendi ve entegre edildi. Bekleyen Claude görevi yok.
- Son test edilenler kod/dovus/ok.gd, kod/oyun/ana.gd ve ok_havuzu, isitma, talim, menu testleri. Havuzda silinmek üzere olan ok artık seçilmiyor. Hazırlık sırasında aynı karede beş yerine bir asker modeli kuruluyor.
### Önceki aşama · Animasyon ve grafik profilleri

- Sorumlu Codex. Etkin aşama OC-0031, PR #26 incelendi ve bütünleştirildi. Açık Claude işi yok. Aynı görevi gönderme.
- Kaynak codex/0.39-performans @ 562d90540bc19dc0c31ca043d6b405db8aaeb3ce. Claude teslimi claude/oc-0031-animasyon @ b6c8ad956016d043831c52e323899cfd6bd9cbe9.
- Son test edilen değişiklikler asker_gorsel.gd, ayarlar.gd, ayar_menusu.gd ve temas_animasyon ile profil testleri. 585 saldırı döngüsü, binici dahil görüşe dönüşte sıfır kare bekleme, 50 profil denetimi.

**OC-0030 · `claude/oc-0030-takilma` (taban `claude/oc-0029-fizik` 17a1cf3, PR #24) · Kalabalıkta takılma**

Sabit tohumlu yeni `takilma_test` sorunu gösterdi. Açık arazide kesişen 48'er kişilik iki birlikte takılan asker yok. Kale kapısından avluya ilerleme emri alan 24 kişilik birlikte yan sıralar kapı kulesine ve sura dayanıp kalıyordu. Kapı ekseninden gelen birlikte 8/24, 9 m yandan gelende 12/24, 21 m yandan gelende 21/24 asker ilerleyemiyordu ve birlik hiç geçemiyordu. Doğrulanan neden: Hedefsiz asker yuvasına (`_yuvaya_git`) düz çizgide yürüyor, yuva surun ardındayken kapı yolunu kullanmıyordu. 21 m senaryosunda ek iki neden de görüldü. Asker, içi boş rampanın altına girip alçalan tavana sıkışıyordu. Rampadan çıkan asker de siper boyunca kayıp mazgal köşesine takılıyordu (rampa koridoru ±1,2 m, mazgal çarpışma aralığı ±1,1 m). Düzeltme yalnız `asker.gd` içinde. Yuvası surun öbür yanındaki yerdeki asker açık kapı veya gedik yolunu izliyor ve kule cebinden önce dışarı çıkıyor. Rampanın altındaki asker yana çıkıyor. Rampadaki asker mazgal aralığına ortalanarak çıkıyor. Düzeltmeden sonra üç geçit senaryosunda da ilerleyemeyen asker sayısı 0/24 oldu. Geçiş süreleri 25,5, 27,2 ve 32,5 sn. Işınlama, çarpışmayı kapatma, kapsül küçültme ve geometri değişikliği yok. Sur muhafızları, kapalı kapı ve açık arazi eski davranışta kalıyor.

Godot 4.8 başsız modda takılma 41, ızgara 13.837, ceset 25, düzen 1.042, garnizon 53, gedik 21, kuşatma kulesi 47, meydan 774, mobil 19, koçbaşı 15, kama 169.192 ve komutan 39 denetimle geçti. Hedef testi ve üç hücum planı da geçti. Plan 0'daki `hud.gd:704` triangulation hatası tabanda da var (HUD işi PR #23). 100/150/200 katılımcıda oynanış izleri önce ve sonra birebir aynı. Aynı koşullarda dört dönüşümlü koşuda kare süresi farkı gürültü içinde kaldı. Ayrıntılar NOTLAR.md içinde. Sonuçlar sunucu CPU ölçümüdür. Fiziksel cihaz ölçülmedi. Derleme ve yayın yapılmadı.

Kalan bulgu (düzeltilmedi): Gerçek kuşatmada saldıran askerler kapı kemerinin üstündeki sur muhafızlarını hedef seçiyor. Kemer iki yandan kapı kuleleriyle kapalı olduğu için bu hedefe yürüyerek ulaşılamıyor. Askerler kule rampasında ve kapı kulesinin yanında birikiyor. 46 katılımcılı tanı koşusunda bu yüzden en çok 11–15 asker aynı anda takılıyor. Bu hedef seçimiyle ilgili bir oynanış kararı gerektiriyor.

Sıradaki adım: Kemer üstündeki muhafızlara ulaşılabilirlik kuralı belirlenmeli, örneğin hedef dışı bırakılabilir ya da kemere bir geçit açılabilir. Ardından fiziksel Android cihazda kuşatmalı 200 kişilik savaşta kare süresi ölçülmeli.

**OC-0029 · `claude/oc-0029-fizik` (taban `claude/oc-0027-performans` c26a08b, PR #22) · Ölü gövdelerin fizik uykusu**

200 kişilik savaşta `move_and_slide` maliyeti yaya, atlı ve ölü gövdeler için ayrı ölçüldü. Adım başına canlı yaya 5,7 ms, canlı atlı 4,1 ms tutuyor. Atlıda çağrı başına maliyet yayanın 2,4 katı. Ölü yaya 0,2 ms tutuyor, savaş uzadıkça 0,55 ms'ye çıkıyor. Cesetler canlıların itmesiyle yer değiştiriyor ve bu oyunu etkiliyor. Bu nedenle cesetler yalnız sabit zeminde kıpırtısız kaldıklarında ve 1,8 m içinde onları itebilecek bir gövde yokken uyuyor (`CesetUyku`). Zemin yıkılırsa, ceset taşınırsa veya bir gövde yaklaşırsa ceset aynı adımda uyanıyor. Oynanış izleri birebir aynı.

Godot 4.8 başsız modda, aynı makinede, 4 dönüşümlü tekrar yapıldı. İzler üç senaryoda da aynı çıktı. Isınma 120 karede cesetler henüz cephede olduğu için fark gürültü içinde kaldı, gerileme görülmedi. 200 kişide fizik adımlı kare medyanı 38,1 → 33,2 ms ölçüldü ama bu farkın çoğu gürültü. Geç savaşta (ısınma 900, 3 tekrar) fizik adımlı kare p95 42,0 → 38,6 ms oldu. Statik bellek yaklaşık 0,2 MB arttı. Ayrıntılar NOTLAR.md içinde.

Yeni `ceset_test` 25 denetimle geçti. Izgara 13.837, garnizon 53, mobil 19, gedik 21, kuşatma kulesi 47, koçbaşı 15, meydan 774, düzen 1.042, kama 169.192, komutan 39, animasyon 10, düello 25, kritik 2.045, talim 10, terfi 17 ve joystick 51 denetimle geçti. Hedef testi ve üç hücum planı da geçti.

Bilinen sancak hatası bu işten ayrı. Hücum planı 0'da `hud.gd:704` triangulation hatası tabanda da var. HUD işi PR #23'te, bu dalda HUD'a dokunulmadı. Sonuçlar sunucu CPU ölçümüdür. Fiziksel cihaz, GPU ve telefon FPS ölçülmedi. Derleme ve yayın yapılmadı.

Sıradaki adım: Fiziksel Android cihazda 200 kişilik uzun savaşta kare süresi ölçülmeli. Canlı atlının iki kapsüllü gövdesi en pahalı kalem. Bunu azaltmak çarpışma biçimini değiştireceği için oynanış kararı gerektiriyor.

**OC-0027 · `claude/oc-0027-performans` (taban `codex/0.38-egitim` 8fa2b6d) · Kalabalık savaş fizik adımı**

200 kişilik savaşta kare sıçramaları profillendi. 30 Hz fizik adımı 60 karede iki karede bir çalışıyor ve sıçramalar bu karelerde. Adımın betik maliyetini iki tarama büyütüyordu. İtişme, tehdit, çiğneme ve yarıçaplı hedef seçimi her gövde için bütün savaşçı listesini tarıyordu (O(n²)). Saftaki her asker de birliğin canlı sayısını her adımda baştan sayıyordu (birlik başına O(üye²)). Bu taramalar artık fizik adımında bir kez kurulan yakınlık ızgarasını ve geçersizlenen bir canlı sayısı önbelleğini kullanıyor. Aday sırası değişmediği için oynanış izleri birebir aynı.

Godot 4.8 başsız modda, aynı makinede, 4 dönüşümlü tekrarın medyanı, 200 katılımcı: genel p95 29,884 → 24,141 ms, fizik adımlı kare medyanı 25,682 → 21,267 ms. 150 katılımcıda p95 19,169 → 16,806 ms. 100 katılımcıda fark gürültü içinde. Statik bellek yaklaşık 0,25 MB arttı. Ayrıntılar NOTLAR.md içinde. Yeni `izgara_test` 13.837 denetimle geçti. Düzen, kama, meydan, komutan, garnizon, gedik, kuşatma kulesi, koçbaşı, hedef, animasyon, mobil, düello, talim, terfi, kritik, joystick ve üç hücum planı da geçti. Sonuçlar sunucu CPU ölçümüdür. Fiziksel cihaz, GPU ve telefon FPS ölçülmedi. Derleme ve yayın yapılmadı.

Sıradaki adım: Fiziksel Android cihazda 200 kişilik hızlı savaşta kare süresi ölçülmeli. Kalan en büyük fizik adımı maliyeti `move_and_slide` (200 kişide adım başına yaklaşık 5–6 ms). Oynanışı değiştirmeden azaltılması ayrı bir iş.

**0.38.0 · `codex/0.38-egitim` · On sürümlük çalışma tamamlandı**

OC-0026 (PR #21) ses dengesi incelendi ve ses havuzuna bağlandı. Ana menüde kampanya kaydından bağımsız dört adımlı eğitim var. Godot 4.8 başsız modda 40 test grubu geçti. 0.28 kaydı 30 oyun günü ilerletilip yeniden açıldı. İki performans koşusu NOTLAR.md içinde.

0.29–0.38 sırası burada biter. Yeni görev gönderme. Fiziksel cihazda özellikle 200 kişilik savaşların kare süreleri, ses karışımı ve dokunmatik eğitim ekranı doğrulanmadı. Paketleme ve yayın yapılmadı.


**0.37.0 · `codex/0.37-kusatma`**

Mancınık, kırılan sur ve avlu savunması eklendi. Godot 4.8 başsız modda gedik 15, garnizon 53, koçbaşı 15, meydan 774, komutan 39, düzen 1.042 ve mobil 19 denetim geçti. Fiziksel cihaz testi, derleme ve yayın yapılmadı.

OC-0025 (PR #20) incelendi ve iki kuşatma kulesi bağlandı. 47 kule ve 21 gedik denetimi ile önceki altı test geçti.

**0.36.0 · `codex/0.36-karakter`**

OC-0024 (PR #19) incelendi. Kimlik, kişilik ve uzmanlık gelişime bağlandı. Godot 4.8 başsız modda meslek 249, kimlik 15, konsey 17, hanedan 23, ekonomi 7.560, ticaret 103, terfi 17, meydan 774, düello 25 ve mobil 19 denetim geçti. Fiziksel cihaz testi, derleme ve yayın yapılmadı.

**0.35.0 · `codex/0.35-konsey`**

OC-0023 (PR #18) oy eşikleri incelendi. Konsey, vergi ve maaş yasaları, isyan ve taht mücadelesi hanedana bağlandı. Godot 4.8 başsız modda oylama 272, konsey 17, hanedan 23, şehir 20, ittifak 25, ekonomi 7.560, ticaret 103, atölye 8, keşif 34, meydan 774 ve lord hedefi 205 denetim geçti. Fiziksel cihaz testi, derleme ve yayın yapılmadı.

**0.34.0 · `codex/0.34-ekonomi`**

Kervan alışları ve tahmini brüt kâr ekranı eklendi. Godot 4.8 başsız modda ticaret 103, ekonomi 7.560, keşif 34, şehir 20, hanedan 23 ve ittifak 25 denetim geçti. Fiziksel cihaz testi, derleme ve yayın yapılmadı.

OC-0022 (PR #17) incelendi. Büyük tamsayı stoklarında hassasiyet kaybı düzeltildi. Üretim 108, atölye 8, terfi 17, meydan 774 ve yukarıdaki altı test tekrar geçti.

**0.33.0 · `codex/0.33-kesif`**

Üç yeni köy, sabit kamplar, ilk ziyaret günlüğü ve eski kayıt geçişi eklendi. Godot 4.8 başsız modda keşif 34, olay 91 denetim geçti. Ekonomi, hanedan, ittifak, şehir, lord hedefi, lord emri, terfi ve meydan da geçti. Fiziksel cihaz testi, paketleme ve yayın yapılmadı.

OC-0021 (PR #16) incelendi ve ilk ziyarete bağlandı.

**0.32.0 · `codex/0.32-ordu`**

Ordu kartında ikinci kademeden elit yaya veya özel atlı birliğe terfi seçiliyor. Terfi 17, hanedan 23, ekonomi 7.560, meydan 774, komutan 39 ve düello 25 denetim geçti.

Kademeli düzen ve bozgun sonrası boşalan yerlerin kapanması eklendi. Piyade kalmadığında tüm grup göstergesi okçulara geçiyor. Düzen testinde 1–200 kişilik örnekler dahil 531 denetim geçti. Terfi, meydan, komutan, mobil, düello, hedef, garnizon ve hücum testleri de geçti. Fiziksel cihaz, derleme ve yayın yapılmadı.

OC-0020 (PR #15) incelendi ve kama düzeni komutlara bağlandı. Godot 4.8 başsız modda 169.192 kama ve 1.042 düzen denetimi ile terfi, meydan, komutan, mobil, düello, hedef, garnizon ve hücum testleri geçti.

**0.31.0 · Godot 4.8 · `codex/0.31-dovus`**

OC-0019 (PR #14) yakın dövüş kritik hesabı incelendi. Azami dayanıklılık denetimi düzeltildi. Yön bedelleri, savuşturma, karşılık kararı ve kritik hasar bildirimi oyuna bağlandı.

## Doğrulananlar

Kritik 2.045, düello 25, mobil 19, animasyon 10, komutan 39, meydan 774 ve garnizon 49 kontrol, hedef ve üç hücum planı geçti. Godot 4.8 başsız mod kullanıldı. Telefon, derleme ve yayın doğrulaması yok.
