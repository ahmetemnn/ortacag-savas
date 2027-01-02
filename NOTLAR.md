# Nerede kaldık

Bu dosya, çalışma oturumları arasında devamlılık için tutulur.

## 1.7.1 · Sekiz kültürün surları · 2 Ocak 2027

- Şehirlerin dört köşesinde ve ana kapısında kurucu kültüre özgü kuleler yükseliyor. Kütük çatılar, fiyort fenerliği, kubbe, otağ ve farklı külahlar uzaktan ayırt ediliyor. İki flama güncel sahip renklerini taşıyor.
- Taş kemerli, sivri kemerli ve ahşap şehir geçitlerinde kanatlar açık. Kuşatmalarda demir kuşaklı meşe kanatlar iki ayrı kapı ölçüsüne uyuyor ve kırılınca kalkıyor. Hareket, dayanıklılık, etkileşim ve kayıt verisi değişmedi.
- 12 GLB toplam 1.548.832 bayt. Her model tek yüzey, bir şehirde altı kule aynı ağı paylaşıyor. Godot uzak ayrıntı seviyelerini içe aktarırken üretiyor. Gemi modelleri ortak üreticiyle bayt bayt aynı kaldı.
- Godot 4.8'de beş sahnede 5.163 denetim, beş Python testi ve yerel Web paket kontrolü geçti. Telefonda ölçüm ve yayın yapılmadı.

## 1.7.1 · Kadırga halat düzeltmesi

- Kadırgada sancak halatları Latin yelkeninin önünde kesilmiyor. Gergiler seren ve yelken köşesine bağlandı. Model üreticisi halatların orta çizgisini kumaş üçgenleriyle karşılaştırıp içinden geçen bağlantıları bildiriyor.
- `PYTHONPATH=/yol/bob-main/tools python3 araclar/gemi_model_test.py` ile üç kontrol geçti. Aynı Bob araçları, Python 3.12, NumPy 2.3.5 ve Pillow 13.0.0 ile iki GLB dosyası da aynı baytlarla üretildi. İki modelin toplamı 473.324 bayt. Yerel Web kaynak arşivi doğrulandı.

## 1.7.1 · İskeleden gemileri incele

- Bir kıyı şehrine girip Mekânlar'dan Liman'a git ve görevliyle konuş. **Gemileri incele** düğmesi rıhtım kamerasını açar. Alttan gemiyi seç, yatay ve dikey sürükle. Limana veya deniz seferlerine geri dönebilirsin. İnceleme sırasında altın, konum ve oyun saati değişmez.
- Turkuaz kuşaklı yük yelkenlisinde kasa, varil, flok ve kıç kamarası var. Kızıl Latin yelkenli kadırgada yedi çift kürek, borda kalkanları ve gölgelik bulunur. Gemiler suda ayrı ritimlerde salınır. Kamera şehirdeki modelleri kullanır, ikinci görüntü alanı açmaz.
- Özgün geometrinin kaynak dosyası `araclar/gemiler.py`. Bob arşivindeki `glb_shapes`, `glb_uv`, `glb_merge` ve `glb_atlas` araçlarıyla her gemi tek örgü, tek malzeme ve gömülü 128×128 renk ve yüzey atlaslarına dönüştürüldü. Aynı kaynaklardan yeniden üretilen GLB dosyaları bayt düzeyinde aynı. Oynarken Bob kurulumu gerekmez.
- Yelkenli 2.914, kadırga 3.906 üçgen. Godot 4.8'de iki kıyı yönü, iç şehir, model bütçesi, dokular, görüş alanı, çentik payı, dokunma, ikinci parmak, geri dönüş ve sefer geçişi test edildi. Gemi 94, şehir 992, deniz 137 ve telefon arayüzü 74 denetimi geçti. Yerel Web kaynak paketinde iki içe aktarılmış sahne ve rıhtım kodu doğrulandı. Fiziksel cihaz sonucu yok.

## 1.7.0 · Rıhtımdan rıhtıma

- Üç Kıta'da şehirdeki liman reisinden veya haritadaki yerleşimden varış noktasını seç. On açık deniz limanı arasındaki 90 yönlü rota karadan ve sığlıklardan kaçınır. Velmirith'in kapalı koyundan sefer yok. Klasik kampanyaya deniz ulaşımı eklenmedi.
- Yük yelkenlisi ucuzdur. Korsan takibi olursa kaçış 12 saat ve 5 moral kaybettirir. Refakatli kadırga daha hızlı ve korumalıdır. Navlun yük, asker, mesafe ve rıhtım seviyesine bağlıdır. Savaş, abluka, ambargo, erzak ve altın çıkışta denetlenir. Süre geçerken gün değişimleri işlenir, rota keşfedilir ve varış karada kaydedilir. Gemi düellosu yok.
- Godot 4.8 başsız denetimleri hatasız geçti. Deniz 137, şehir gezisi 992, harita gösterimi 256, sefer 507, yol ağı 156, telefon arayüzü 74, ticaret 120 ve kayıt 248. Kıtalar testinde 24 köprü ve 80 şehir/kale denetlendi. Fiziksel cihaz veya web derlemesi denenmedi.

## 1.6.0 · Yol ağları, hanlar ve emek

- Üç Kıta'da ticaret ağının kısa bağlantılarından 41 ana yol ve 135 köy patikası çiziliyor. Arazi dokusu ve yolculuk hesabı aynı veriyi kullanıyor. Yoldaki hız artışı ana yolda %14, patikada %6. Klasik haritanın hızı ve kayıtları korunuyor.
- Keşif sisi açılınca 17 yol hanı, 9 tahıl çiftliği ve 8 demir ocağı görülebilir. Hana dokunarak sekiz saat dinlenebilir ya da iki günlük erzak alabilirsin. Çiftlikte altı saat çalışmak dört tahıl, ocakta sekiz saat çalışmak bir demir kazandırır. Yük sınırı ve tehlike denetlenir. Günlük tek vardiya hakkı kayıt açıldığında korunur.
- Kamp ve şehir modellerinde örgü yüzeylerinin son boyası model kapanana kadar saklanıyor. Aynı yüzeyin yeniden boyanması listeyi büyütmüyor. Malzemenin sahneyle bırakıldığı sınandı.
- Godot 4.8 başsız ortamda yol ağı 156, sefer 507, kamp 870, şehir gezisi 992, kayıt 248, ikmal 53, kıtalar, keşif 34, görünüm 14, telefon 74, dünya üretimi 2.553, kuşatma 73, görev 1.986, harita gösterimi 256, ekonomi 15.538, ticaret 120, dövüş 65 ve animasyon 10 denetimi geçti. Arazi gölgelendiricisinin fragment hesabı ayrıca Mesa OpenGL ES 3.2 ile derlendi. Görsel çıktı ve fiziksel cihaz doğrulanmadı.
- Linux başsız CPU ölçümü, 60 sabit adım/s, 60 ısınma, 240 ölçüm karesi, tohum 10010. 1.4.3 harita tabanından 1.6.0'a her ölçekte canlı, ölü, kaçan, can, durum ve konum izleri aynı çıktı. 200 kişide son statik bellek 350,75 → 352,61 MB. Tek deneme hız kazanımı göstermiyor.

| Katılımcı | Önce medyan / p95 (ms) | Sonra medyan / p95 (ms) |
|---|---|---|
| 50 | 14,75 / 39,75 | 17,68 / 44,27 |
| 100 | 26,03 / 64,24 | 26,26 / 74,12 |
| 150 | 33,15 / 79,92 | 34,07 / 66,52 |
| 200 | 43,27 / 99,18 | 52,97 / 107,28 |

## 1.5.0 · Üç Kıta seferleri

- Eski 90 birimlik pazar ve 140 birimlik kervan sınırı yeni şehirlerin tümünü dışarıda bırakıyordu. Üç Kıta'da ticaret yürünebilir güzergâhı kullanıyor. Pazarlar 390 birim, tek pazara ürün veren köyler 320 birim, iki yönlü özel kervan hatları 520 birimle sınırlı. 41 köy ve 0 şehir bağlantısı yerine 135 köy ve 79 şehir bağlantısı var. Savaş ve ambargo kontrolleri sürüyor.
- Uzak bir şehri ilk durak seçmek mümkün. Haritada yolculuk önizlemesi arazi, yürüyüş hızı, gece yarısı tüketimi ve yükteki serbest gıdayı hesaba katıyor. Hava, yorgunluk veya yük yolda değişebilir. İlanların süresi gidiş ve gereken dönüşe göre hesaplanır. Çok uzun yollarda ödül artışı yavaşlar.
- Lordların hedefleri, yardım orduları ve kuşatma azıkçıları uzun yolları hesaba katıyor. Kapı önüne varamayan lord her karede tekrar yol aramaz. Eski atlasın mesafe sınırları korunuyor. Gizli orduların her kare yükseklik hesabı ve görünmeyen 3B etiketler kaldırıldı. Harita orduları renkli malzemeleri alt örgüler kapanana kadar tutuyor.
- Godot 4.8 başsız doğrulaması tamamlandı. Sefer 507, ekonomi 15.538, ticaret 153 ve 120, görev 1.986, ikmal 53, lord hedefi 868, emir 8, kuşatma 73, dünya üretimi 2.553, kıta yolları, keşif 34, harita gösterimi 256, telefon arayüzü 74 ve kayıt 248 denetimi geçti. Ekonomi testi tek çalıştırmada 214 yolla 120 gün ortalama 13,16 ms. Aynı kaynakta eşzamanlı iş yükü süreyi değiştiriyor.
- Aynı başsız denemede önce ve sonra kampanya kurulumu 2.300 → 1.019 ms, sahne kurulumu 6.228 → 5.745 ms. Harita mantığının 200 adımında medyan 12,46 → 8,92 ms, p95 28,61 → 31,30 ms, statik bellek 283,4 → 282,3 MB. Tek örnekte p95 arttı. Çizim, iPhone ve Safari ölçülmedi. Yayın yapılmadı.

## Üç Kıta — 1.5 geliştirme dalı

[Yerleşim haritası](belgeler/Uc-Kita.jpg) Godot yükseklik ve yerleşim verilerinden çizildi. Yeni kampanyalarda batıdaki fiyortlar, orta kıtanın iç denizi ve doğudaki volkanik yarımada iki kara geçidiyle bağlanır. Açık denizde yürünmez. 24 nehir köprüsü var. Sekiz krallığın 32 şehri, 48 kalesi ve bağımsızlar ile sınır köyleri dahil 135 köyü var.

- Oyun alanı 440 × 320 birimden 1584 × 1152 birime çıktı. Dikdörtgen alan 12,96 katına çıktı. Hareket hızı değişmedi.
- Her şehrin en yakın başka şehre kuş uçuşu uzaklığının ortalaması 26,94 → 186,94 birim. Şehir ve kaleler birlikte ölçüldüğünde 21,47 → 109,17 birim. Yol süresi arazi ve ordudan etkilenir.
- Haritayı uzaklaştırarak kıtalar görülebilir. Keşif noktaları ve haydut kampları yol ağına bağlı araziden seçilir. Ulaşılamayan adalara sahte rota çizilmez.
- Kayıtta atlas 2 yeni dünyayı belirtir. Alanı olmayan kayıtlar eski coğrafyayı kullanır. Harita değişince yol, sınır, keşif ve arazi önbellekleri yenilenir.
- Godot 4.8 başsız çalıştırmada `kitalar_test`, `dunya_uretim_test`, `yol_kesif_test`, `harita_gosterim_test`, `telefon_test` ve `kayit_test` çıkış kodu 0. Kayıt testi sırasında dört kez başsız çizici hatası (`material_get_instance_shader_parameters`, boş malzeme) görüldü. Telefonda doğrulanmadı.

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

## 0.3: okçular ve sesler
- Okçular (kod/dovus/okcu.gd): ok çek, nişan al (hedefin hareketini öngörür), at; yaklaşan kılıçlıdan geri kaçar. Yakın dövüş yok.
- Ok mermisi (kod/dovus/ok.gd): balistik uçuş, gövde kapsülüyle doğru parçası testi, kafaya isabet x1.6, oka dönük bloklayan kalkan oku tutar, saplanan ok 10 sn kalır.
- Yay elde (0,0,90) açısıyla dik. "standing aim idle 01" dosyası bozuk (T-poz), nişan için "aim overdraw" kullanılıyor.
- Ordular: 10 piyade + 5 okçu (müttefik, oyuncu hariç) / 11 piyade + 5 okçu (düşman).
- Sesler: araclar/ses_uret.py tüm sesleri sentezler (assets/ses). Ses autoload'u (kod/ses.gd) 3D oynatıcı havuzu, varyant + perde farkı.
- Web: tarayıcılar dokunuşsuz ses açmadığı için "Başlamak için dokun" ekranı (ana.gd).
- anim_db.gd'ye animasyon eklenince `python3 araclar/filtre_guncelle.py` çalıştır (dışa aktarma hariç listesi).
- Test: `-- --otomatik=klasor --okcu_kamerasi` (okçu hattının yanından sabit kamera).

## 0.4: saf düzeni, emirler, moral, efektler, performans
- Birlik (kod/oyun/birlik.gd): saf yuvaları, emirler TUT / ILERLE / SALDIR / TAKIP. Ölen/kaçanlarla saf sıkışır.
- Oyuncu emirleri: sol üstte 4 düğme (bilgisayarda 1-4). Varsayılan: müttefikler hattı tutar; düşman piyadesi ilerler, 14 m'de hücuma geçer.
- Moral: ölüm yakındaki dostlara -6 (oyuncu ölürse -20), kayıp oranına göre saniyelik düşüş; 18 altında asker kaçar, 62 m'yi geçince alandan çıkar.
- Efektler (kod/dovus/efekt.gd): kan ve kıvılcım (CPUParticles3D, yuvarlak doku). Hasarda ekran kenarı kızarır.
- Performans: uzaktaki askerlerin animasyonu 2-4 karede bir güncellenir (AnimationPlayer manuel mod).
- Yeni class_name eklenince `godot --headless --import` çalıştır (yoksa "Identifier not declared" ve oyun takılır).
- Test: `--genel_kamera` (ordunun arkasından yukarıdan bakış); test sürücüsü 9. sn'de Saldır emri verir.

## 0.5 (gece çalışması): gerçekçi savaş alanı, ayarlar, yay, yeni sınıflar, atlar
- Savaş alanı (kod/oyun/dunya.gd): Poly Haven CC0 dokular/kayalar/gökyüzü (assets/doga), karışımlı zemin shader'ı, rüzgârlı çimen (MultiMesh parçaları), prosedürel çam ormanı, ordugâhlar (çadır, otağ, sancak, ateş).
- Ayarlar (kod/ayarlar.gd autoload + kod/oyun/ayar_menusu.gd): hassasiyet, dikey ters, kalite, çözünürlük, çimen, gölge, ses, FPS, ordu büyüklüğü, titreşim, sarsıntı. user://ayarlar.cfg.
- Oyuncu yayı: Q / "Yay" düğmesi; SALDIR basılı tut = çek, bırak = at; nişanda yakınlaşma; 30 ok.
- Sınıflar: kılıçlı, baltalı (blok kırıcı), mızraklı (uzun menzil, dürtme), iki elli kılıçlı (kalkansız, ik_ animasyonları).
- Tekme: yapay zekâ bloklayan rakibi tekmeler; oyuncu TEKME düğmesi / E. Blok tutmaz, sendeletir.
- Atlar (kod/dovus/at_modeli.gd, CC0 Quaternius at, assets/at/at.glb): süvari (hücum, çiğneme, geçerken kılıç) ve atlı okçu (çember atış) — kod/dovus/atli.gd. Binici bacakları eyer pozuna kemikten sabitlenir.
- Oyuncu ata binebilir: başlangıçta yanında boş at; "Ata bin" düğmesi / F. Joystick ileri = hızlan, yatay = dizgin; at bakış yönüne döner. Hız vuruşa hasar ekler, 5 m/s üstünde yayaları çiğner.
- Toynak sesleri ve dörtnalda toz; öldürme listesi (sağ üst); zafer kutlaması animasyonu.
- Performans: silah parçaları tek ağda birleştirilir (Silahlar._birlestir, önbellekli); uzak orman/kaya gölge vermez (kalite yüksek hariç); telefonda (gl_compatibility) orta kalitede tek gölge haritası 32 m.
- Test bayrakları: --at (oyuncu ata biner), --yay, --menu, --kamera=x,y,z,tx,ty,tz, --dokunmatik (dokunmatik arayüz), --ayar=alan:deger. Her çekimde çizim çağrısı / üçgen sayısı yazılır.

## 0.6 (gece çalışması)
- Zemin çarpışması HeightMapShape3D (görünen zeminle aynı ızgara): tepelerde gömülme yok.
- At: adım animasyonları döngülü (önceden bir kez oynayıp donuyordu), dönüş ivmeli, dönüşe yatma, yokuşa eğilme.
- Dövüş: dayanıklılık (sarı çubuk), kusursuz blok (blok darbeden <0.28 sn önce) → saldıran sendeler + karşı saldırı penceresi,
  yorgunken savunma çöker, yandan/arkadan darbe bloklanamaz (+%15), oyuncu silah seçimi (Ayarlar → Silahın).
- Emirler: grup seçimi (Hepsi/Piyade/Okçu/Süvari, tuş 5-8), saf düzeni (Sık saf / Kalkan duvarı / Dağınık, tuş 9), Nara (R, 25 sn).
- Ölünce en yakın müttefik piyadenin yerine geçme (Boşluk).
- Düşman komutanı: hücum / kalkan duvarı / kanat planı (test: --plan=N). Mızraklılar önden gelen süvariyi durdurur.
  Mızraklı oyuncu dörtnalda SALDIR'ı tutarsa kargı hücumu.
- Test bayrakları: --seyirci (denge), --at_kos, --yan_kamera, --duzen, --devral, --nara, --plan=N.
- Web yayını: araclar/web_yayinla.py (yalnız dosyaları hazırlar).
- iPhone 14, 0.6.0, varsayılan ordu (%70): ~40 FPS, takılma azaldı (kullanıcı ölçümü).

## 0.7 — Kampanya haritası (ilk sürüm: gezinme ve savaş)
- `kod/kampanya/kampanya.gd` (otomatik yüklenen `Kampanya`): coğrafya (kıta + Ostgard adaları + sığlık,
  kuzey dağları, volkan), 8 krallık (`KRALLIKLAR`), 54 yerleşim, lordlar ve haydutlar, AStarGrid2D yol bulma,
  ilişkiler (`SAVASLAR`), otomatik çözüm, savaş sahnesine kurulum (`savas_kurulumu`) ve dönüş (`savas_sonucu`),
  `user://kampanya.sav` kaydı.
- `kod/kampanya/harita.gd` (`sahneler/harita.tscn`): 3D arazi (köşe rengi + foto doku deseni), deniz, ağaçlar,
  yerleşim modelleri (tek mesh), ordular (`harita_ordu.gd`: yakında Mixamo figürü, uzakta sancak), kamera
  (sürükle, iki parmakla yakınlaştır), dokun-git, zaman yalnız yürürken/beklerken akar, yapay zekâ
  (gezinti, kovalama, kaçma, kendi aralarında savaş), karşılaşma.
- `kod/kampanya/harita_arayuz.gd`: üst bilgi, düğmeler, başlangıç seçimi (4 başlangıç + krallık seçimi),
  karşılaşma (kendin savaş / otomatik çöz / kaç), yerleşim ve sonuç pencereleri.
- Savaş: `Savas.kurulum` doluysa gerçek ordular telefon sınırına (45 × ordu büyüklüğü) oranla sahaya çıkar,
  renkler/modeller/bölük karışımı krallığa göre; `Dunya.biyom` savaş alanını boyar (çöl, kar, kül, bozkır...).
- Test: `godot --path . res://sahneler/harita.tscn -- --otomatik=<dizin>` harita çekimleri;
  `-- --otomatik=<dizin> --kisa --kampanya_savasi=col` kampanya savaşı (çöl).

### 0.7.2 Kuşatma
- Düşman şehir/kalesinde "Kuşat": bir gün hazırlık, sonra 3D sur savaşı (kendin) ya da otomatik (garnizon ×1.6 sur avantajı).
- Dunya.kusatma ("sehir"/"kale"): düşman kampı yerine surlar (z=-27, h=5, kapı ±3.2), kuleler, merdivenler, arkada şehir ve iç kale.
- Savas: kusatma kurulumunda garnizon piyadesi kapı önünde kalkan duvarı (plan 3), okçular sur tepesinde.
- Kazanınca: ganimet, yerleşim oyuncu krallığına ya da (bağımsızsa) yağma. Yapay zekâ lordları da kuşatıp ele geçiriyor.
- Test: `-- --otomatik=<dir> --kisa --kusatma_savasi=ova`

### 0.7.3 Ticaret
- 20 mal (MALLAR: ad, taban fiyat, ağırlık). Köyler arazinin ham ürünlerini (BIYOM_URUN), şehirler krallığın işlenmiş ürünlerini (SEHIR_URUN) üretir.
- Arz-talep: fiyat = taban × clamp(((denge+4)/(stok+4))^0.45, 0.6, 1.8); alış ×1.08, satış ×0.92. Stoklar günde %12 hedefe döner (`_pazar_gunu`).
- Köyde yalnız yerel ürün alınır, satış yalnız şehirde. Kalelerde pazar yok.
- Yük kapasitesi: 10 + asker×2 + atlı×3 + katır×12 (katır 60 altın). Aşınca ordu yavaşlar. Yenilgide malın yarısı gider; haydutlar yüklü ordulara daha cesur saldırır.
- Atölye (şehirde, en fazla 3): günlük kâr = fiyat/20 × (ürün oranı − 0.55 × girdi oranı) − 10. Savaştaki krallıkta kapalı.
- Kervan (1500 altın, en fazla 3): şehirler arası kendi ticaret eder, kârın %25'i sana gelir (~60-80 altın/gün). Haydut ya da düşman lord yağmalayabilir.
- Kervan tüccarı başlangıcı: 4 katır, 10 baharat, 10 tuz.
- Dost şehir/kalelerde de asker toplanabiliyor (önceden yalnız köyde).

### 0.8.0 Diplomasi
- Savaşlar dinamik: `Kampanya.savaslar` = [a, b, başlangıç günü, yorgunluk_a, yorgunluk_b]. `_diplomasi_gunu` her gün barış (10 günden sonra, yorgunlukla artan olasılık) ve savaş ilanı (en yakın/zayıf komşu, en fazla 2 savaş) yapar. Oyuncu krallığına aynı anda en fazla iki krallık saldırır.
- Toprağı kalmayan krallık yıkılır (`yikik`), lordları başka krallıklara geçer.
- Oyuncunun durumu `statu`: bagimsiz, parali, vasal, kral, haydut. `oyuncuya_dusman(k)` tüm düşmanlık kararlarının tek kaynağı. Bağımsız oyuncu `kisisel_dusman` ile tek başına savaş açabilir.
- Paralı asker: günlük ücret 10 + güç×0.6; ele geçirilen yer yağmalanır. Vasal: ün ≥ 40, ilişki ≥ 10; yerler krallığa ve sana geçer. Ayrılırsan toprakların kendi krallığın olur ve eski kralınla savaşa girersin.
- Kendi krallığı: krallık 8 (`OYUNCU_K`, `kr(8)` dinamik veri). Bağımsız/haydut oyuncu ün ≥ 50 iken bir şehir/kale alırsa "<yer> Beyliği" kurulur. Kral olarak savaş ilan eder, barış yapar (zor durumdaki krallık bedava kabul eder, yoksa haraç ister).
- İlişki (`iliski`, krallık başına): bir krallığın ordusunu yenersen −4, onun düşmanlarıyla +3; yerini alırsan −25; haydut yenersen bölgenin krallığıyla +2.
- Arayüz: sağda "Krallıklar" penceresi (toprak, güç, savaşlar, ilişki, Görüş), lord penceresinde ve karşılaşmada "Konuş".

### 0.8.1 Krallığının lordları, merdiven ve koçbaşı
- Taverna (şehir): yoldaş 400 altın, en fazla 4. Kralken yoldaşa toprak verince lord olur (`lord_yap`, `oyuncu_lordu`).
- Yenilen lordlar esir düşer (`esir_al`: durum yenik + esir). Esirler penceresi: serbest bırak (+8 ilişki), fidye, ikna (kralken, %45, bir deneme). Esirler günde %4 kaçar.
- Başka krallığın lordunu ikna: 1500 altın, şans = 0.55 − 0.18×toprak + 0.04×krallık yorgunluğu (+ilişki). Toprakları da gelir. Krallar ikna edilemez.
- Lord emirleri (`d.emir`): takip, koru:<yer>, kusat:<yer>, serbest. Haritada lorduna dokun ya da Krallıklar → Lordlar ve yoldaşlar.
- Kuşatma savaşı: kapı kapalı (600 can), koçbaşını yakınındaki müttefikler iter (ilk 4 piyade koç ekibi), kapıyı ~20 sn'de kırar. Dört merdiven tırmanılabilir rampa (`Dunya.MERDIVENLER`, mazgal çarpışması önlerinde açık). Askerler farklı seviyedeki hedefe `Dunya.kusatma_yolu` ile merdivene/kapıya yönelir (`Dunya.taraf`: 0 ön, 1 sur, 2 iç). Garnizon yarısı surda, yarısı kapı ardında; içeridekiler kapı kırılınca çıkar. Kuşatmada atlılar yaya savaşır; saldıranın morali kalabalık garnizondan daha az etkilenir.

## 0.8.2 — Harita ve arayüz
- Harita: 6 dağ sırası (geçitli, karlı zirveler), 5 nehir (sığ geçitlerden yavaş geçilir), düz ovalar, yumuşak bölge geçişleri, nehir kıyısı yeşillik. 77 yerleşim (krallık başına 10, Ostgard 7). Kayıt sürümü 3 (eski kayıtlar yüklenmez, yeni kampanya başlar).
- Arayüz: pazarda mal simgeleri, haritada sağ altta simgeli durum paneli (altın, asker, can, moral, yemek), "Karakter" penceresi (dönen 3D model, değerler, silah seçimi).
- Kampanyada oyuncu canı (can_yuzde) savaşlar arasında taşınır, günde %15 (yerleşimde %30) iyileşir.
- Savaşta can/dayanıklılık sağ altta yuvarlak gösterge. Kampanyadan sonra at koşu animasyonu donma hatası düzeltildi.
- Simgeler: game-icons.net (CC BY 3.0), assets/ikon.

## 0.8.3 — Mobilde isabet kolaylığı
- Oyuncunun vuruş yayı 75°→140°, erimi +0.45 m.
- Hedef kilidi: önündeki en uygun düşman seçilir (kolay kontrolde 5 m, ±65°); saldırırken karakter ona hızla döner ve biraz uzaktaysa ona doğru atılır.
- HUD: kilitli hedefin başının üstünde üçgen (kırmızı: vuruş menzilinde, sarı: biraz uzak).

## 0.8.4 — Yayla nişan yardımı
- Gerilirken nişangâha yakın (kolay kontrolde ±12°, 4–85 m) düşmana nişangâh yavaşça kayar; hedefin etrafında sarı halka.
- Bırakınca ok hedefin hareketi ve okun düşüşü hesaplanmış noktaya %70 (kolay) / %40 yönelir, ±1.3° rastgele sapma kalır: her ok vurmaz. Testte 5 oktan 2'si isabet.

## 0.9.0 — Seviye, yetenekler, ekipman, turnuva
- 9 yetenek (tek elli, iki elli, mızrak, okçuluk, binicilik, liderlik, ticaret, taktik, hekimlik): kullandıkça artar (savaşta isabet/öldürme, at sürme, asker toplama, satış, otomatik savaş, yaralı iyileşme). Toplam tecrübe seviyeyi doldurur; seviye başına 2 puan (+5). Kampanya.yetenek_kazan / oyuncu_gelisimi.
- Ekipman: silah/zırh/miğfer/at, 4 kademe (Kampanya.EKIPMAN). Şehirde "Silahçı". Savaşta hasar, ek can, at hızı; miğfer yoksa başlık gizli, zırh kademesi rengi değiştirir (AskerGorsel.ekipman_gorunumu).
- Turnuva: şehirlerde 7-12 gün süren turnuvalar (en çok 4). 8 kişilik eleme, 3 tur bire bir arena düellosu (Dunya.arena, savaş kurulumunda "turnuva"). Giriş 100, bahis 0/100/300 (×4), ödül 600 altın + 15 ün + ekipman. Test: --turnuva_savasi.

## 0.10.0 — Arayüz baştan (koyu deri + altın)
- kod/arayuz: Tema (ortak tema, Tema.olustur(u)), SusluKutu (deri dokulu, altın kenarlı, köşe süslü StyleBox), AyracCizgi, YerlesimResmi (yerleşim menüsündeki çizim).
- Yazı tipleri: Cinzel ve Alegreya Sans (SIL Open Font License, assets/yazi/LISANS-*). Simgeler: game-icons.net (CC BY 3.0).
- Harita: alt çubuk (asker/yemek/moral/can · tarih + Dur/Oynat/Hızlı · altın/ün · Karakter/Ordu/Krallık/Ordum/Ayarlar/Menü).
- Zaman: HaritaSahne.zaman_hizi (0/1/3). Kampanya duraklamış başlar; yeni hareket emri zamanı başlatır; karşılaşmada durur.
- Yerleşim menüsü: solda çizim, sağda açıklama ve simgeli seçenek listesi (_oyun_menusu).
- Büyük pencereler tam ekran (_pencere_ac(..., tam, sekme)); Karakter/Yetenekler/Ordu/Krallıklar arasında sekmeler.
- Savaş HUD: üstte ordu gücü çubuğu, altın kenarlı düğmeler, yuvarlak SALDIR/BLOK, Zafer/Yenilgi paneli. Turnuvada emir düğmeleri gizli.

## 0.11.0 — Harita ayrıntıları
- HaritaEtiketleri (kod/kampanya/harita_etiket.gd): 2D ad levhaları; krallık kalkanı, ad, şehir/kalede garnizon ve refah; ordularda sayı. 3D Label3D'ler gizli.
- Basılı tutma (masaüstünde sağ tık): bilgi kartı (HaritaArayuz.bilgi_karti). Sonraki dokunuş kapatır.
- Alt çubuktaki değerlere dokununca döküm (ipucu_goster).
- Kampanya.gunluk (150 olay, kayıtta), Günlük penceresi (Olaylar / Görevler).
- Yerleşim refahı ve milis (Kampanya.refah / milis), barışta artar, savaşta ve el değiştirince düşer.
- Alt çubuk: Karakter, Ordu, Günlük, Krallık, Menü (Kaydet/Ayarlar/Ana menü). Ordum düğmesi çubuğun üstünde sağda.

## 0.11.1 — Ordu ekranı
- İki sütun: askerlerin (kademe kartları, maaş, tecrübe çubuğu, Yükselt, terhis) ve yanındaki kendi şehir/kalen varsa garnizon (Bırak/Al), yoksa esirler.
- Kampanya.asker_cikar, yakin_kendi_yerlesim. Yazı tipi yedekleri (Cinzel → Alegreya → varsayılan).

## 0.12.0 — Envanter ve gerçek eşyalar
- kod/kampanya/esyalar.gd: ~47 eşya (ad, tür, kademe, fiyat, ağırlık, değer, simge); 12 yuva (baş, gövde, eldiven, bacak, pelerin, 4 silah, at, eyer).
- Kampanya: `envanter` {id: adet}, `kusanilan` {yuva: id}; eski kademe ekipmanı `_esya_gecis()` ile dönüştürülür. `oyuncu_gelisimi()` artık eşyalardan hesaplanır.
- Şehir silahçısı: dükkân (refaha göre kalite, haftalık yenilenir), satış ~%45. Savaş zaferi ve turnuva ödülü eşya düşürür.
- Arayüz: `envanter_penceresi(y, kaynak)` — solda model ve yuvalar, sağda liste, süzgeçler, kıyaslama.

## 0.13.0 — Ansiklopedi
- kod/kampanya/ansiklopedi.gd (static): Krallıklar / Lordlar / Yerleşimler / Askerler sekmeleri; solda liste, sağda sayfa, sayfalar arası bağlantılar, "Haritada göster".
- kod/arayuz/arma.gd: her krallığa özgü desenli kalkan arması (Arma.yeni(k, boyut)).
- Alt çubukta "Ansiklopedi" düğmesi. Test adımları h29–h32.

## 0.14.0 — Klan ve krallık ekranı
- kod/kampanya/klan.gd (static, Klan.ac(arayuz, sekme)): Üyeler (sen, yoldaşlar, lordların, esirler), Ordular (ana ordu, lord orduları, kervanlar), Topraklar (yerleşimler, atölyeler), Gelir-gider (kalem kalem çubuklu döküm), Krallık (savaşlar, yorgunluk, lordlar).
- Alt çubuktaki "Krallık" düğmesi "Klan" oldu; krallıklar/diplomasi Klan → Krallık sekmesinden ve Karakter sekmelerinden açılır. Test adımları h33–h37.

## 0.15.0 — Gelişim: özellik, odak, yetenek ağacı
- kampanya.gd: 6 özellik (kuvvet, çeviklik, dayanıklılık, kurnazlık, karizma, zekâ; 1..10), odak (yetenek başına 0..5), öğrenme sınırı = 20 + özellik×10 + odak×25, öğrenme hızı; sınır üstünde ×0.1.
- Seviye başına 1 odak, 3 seviyede bir 1 özellik puanı (eski bos_puan odak puanına çevrilir).
- PERKLER: 9 yetenek × 4 basamak (25/50/75/100) × 2 seçenek; `perk(etki)` toplamı hasar, can, at hızı, ok, isabet, ordu sınırı, maaş, moral, fiyat, asker fiyatı, taktik gücü, iyileşme, kayıp, harita hızı, yemek, ganimet, kervan/atölye kârı, tecrübe, ün, yükseltme bedeline bağlı.
- kod/kampanya/gelisim.gd: Gelişim ekranı (3×2 özellik kartı, sağda seçili yeteneğin ağacı). kod/arayuz/odak_isareti.gd.

## 0.16.0 — Savaş arayüzü
- hud.gd: sol kenarda mini harita (oyuncu ortada, bakış yönü yukarıda, 55 m), birliklerin üstünde sancak (tür harfi, ayakta kalan sayı), yaralı müttefiklerde can çubuğu (22 m), grup düğmelerinde sayı ve doluluk çubuğu, skor tablosu (güç çubuğuna dokun / Tab; savaş sonunda zafer panelinde).
- Kalkan dayanıklılığı (yalnız oyuncu): blok ve oklar yıpratır, kırılınca kalkan gider; "Kalkan" halkası. Yay seçiliyken ok sayısı halkası. Test bayrağı: --skor.

## 0.17.0 — Atın canı ve ölümü
- AtModeli: can/azami_can/zirh, darbe_al, ölünce yana devrilir (modelde ölüm animasyonu yok, gövde döndürülür), kan gölü.
- Yakın dövüşte darbenin bir kısmı ata gelir (Savasci._ata_gelme_sansi: yaya 0.25, dürtme +0.1, mızrak +0.15; atlıdan atlıya 0.15). Binicinin bloğu atı korumaz.
- Oklar at gövdesini (yatay kapsül) ayrı vurur; binici kapsülü eyerden yukarı.
- Mızrak karşılama atın göğsüne ağır hasar verir, biniciye daha az.
- Yapay zekâ atlısının atı ölünce binici yaya askere (süvari → kılıçlı Asker, atlı okçu → Okcu) dönüşür, birlikte aynı yuvayı alır; ölüm sayılmaz.
- Oyuncunun atı ölünce yere düşer (8 hasar, sersem), "Atın öldü!" bildirimi. HUD'da atta iken "At" halkası.
- Kampanya: at canı = 120 + 30 × at kademesi + binicilik × 0.4; eyer zırhı hasarı %1.5/puan azaltır (en çok %40). At kampanyada kaybolmaz (kullanıcı seçimi).
- Test bayrağı: --at_olum (4. sn bütün atlıların atı, 7. sn oyuncunun atı ölür; ölen ata yakın kamera).

## 0.17.1 — Komutlar tek düğmede
- Savaşta grup, emir, düzen ve nara düğmeleri sol üstteki "Komutlar" düğmesinin arkasında bir panelde (Dokunmatik.komut_acik, komut_alani, komut_paneli). Düğmenin altında seçili grup ve emri, nara hazırsa turuncu nokta.
- Emir ya da nara verilince panel kapanır; grup seçimi ve düzen değişikliği paneli açık tutar. Panel açıkken mini harita gizlenir; kapalıyken mini harita düğmenin hemen altında. Klavye: C.
- Test bayrağı: --komut (gerçek dokunuş olaylarıyla: aç, Okçu seç, İlerle).

## 0.17.2 — Orta çağ renk paleti
- Krallık renkleri doğal boya tonlarına çekildi (çivit mavisi, kökboya kırmızısı, aşı boyası, zeytin, kurşuni, dut moru). Oyuncu krallığı, rastgele lord renkleri, savaş taraf renkleri (MAVI/KIRMIZI), HUD ve turnuva sancakları da.
- Karakter dokuları (knight_0 güçlü, paladin_0, erika_0/4 hafif) doygunluğu düşürülerek yeniden kaydedildi (PIL ile HSV; orijinaller git geçmişinde).
- Ortam doygunluğu: savaş 0.86 (web 0.78), harita 0.88.

## 0.17.3 — Can ve güç tek yuvarlakta
- HUD._cift_halka: dış halka can, iç ince halka güç (dayanıklılık); ortada can, altında küçük güç değeri. SALDIR düğmesinin üstünde.
- Kalkan/ok halkası birleşik halkanın sol üstünde (sağdaki "Ata bin" düğmesiyle çakışmasın); At halkası atta iken solda.

## 0.17.4 — Kalkan da birleşik yuvarlakta
- HUD._cift_halka üç halka çizer: dış can, orta güç, iç kalkan (yay elde iken ok sayısı / ok_azami). Alt yazı "Can · Güç · Kalkan" / "Can · Güç · Ok N" / "Kalkan kırık". Ayrı kalkan ve ok halkaları kaldırıldı.
- Oyuncu.ok_azami (gelişimden gelen başlangıç ok sayısı).

## 0.17.5 — At da birleşik yuvarlakta
- Atta iken _cift_halka'ya en içte dördüncü halka (at canı) eklenir, yuvarlak biraz büyür (0.62u); alt yazıya " · At". Ayrı At halkası kaldırıldı.

## 0.17.6 — Gerçekçi saldırı animasyonları
- Kaldırılan (zıplama, dönme, sürünerek/çömelerek saldırı, gösteriş): SS slash (4), attack (3), slash (5), attack, slash (3), power up; GS high spin attack, power up.
- Kılıç-kalkan: tepe/dürtme = attack (4), sol/sağ = slash. İki elli: tepe/sağ = slash, sol = slash (3), dürtme = attack.
- Zafer: idle (2) (sakin duruş). VARYANT boş.

## 0.18.0 — Yeni ana menü
- sahneler/ana_menu.tscn (kod/arayuz/ana_menu.gd): gün batımında ordugâh, ateş başında oturan askerler (binici bacak pozu), nöbetçiler, atlar, yavaş kamera; solda menü.
- Web'de ana.tscn açılınca menüye geçer (AnaSahne.mod == ""). Hızlı savaş: AnaSahne.mod = "hizli".
- Kayıt yuvaları: user://kampanya_1..3.sav (eski kampanya.sav yuva 1'e taşınır). Kampanya.yuva, yuva_ozeti, son_yuva, kayit_sil.
- Ayarlar'a "Ana menüye dön" (haritada kaydeder).
- Parçacık malzemelerinde sis kapalı (sis saydam kenarları boyuyordu, ateş/kan kare görünüyordu).
- Test: `--giris --menu_eylem=yukle|hizli|devam|yeni` (movie writer ile görüntü).

## 0.18.1 — Karakter oluşturma ve özel savaş
- sahneler/karakter_olustur.tscn: 4 adım (Köken/başlangıç + krallık, Görünüm: zırh modeli, silah, 2 renk, arma deseni; Özellikler: +3 puan; Ad). Kampanya.oyuncu_adi/model/renk/renk2/simge kaydedilir; oyuncunun modeli savaşta ve karakter penceresinde, renkleri ve arması kendi krallığında kullanılır. Test: `res://sahneler/karakter_olustur.tscn -- --ko_adim=N [--ko_basla]`.
- Özel savaş (ana menü): iki krallık, asker sayısı (6-40), ordu düzeni, arazi, silah. kurulum["ozel"] = true; savaş sonu "Yeniden Savaş". Test: `--giris --menu_eylem=ozel|ozel_basla`.

## 0.18.2 — Haritada ileri geri gidip takılma düzeltildi
- Kampanya.yol_bul yolu başlangıç hücresinin ortasından başlatıyordu; yol her yenilendiğinde (kovalarken, tekrar dokununca) ordu bu noktaya geri yürüyüp takılıyordu. Artık yol ordunun bulunduğu yerden başlar; hedef aynı hücredeyse doğrudan gidilir.
- Test: `res://sahneler/harita.tscn -- --yol_testi` (her adımda yol yenilenerek 40 rastgele hedef; eski: 0/40, yeni: 40/40).

## 0.18.3 — Kültüre ve rütbeye göre asker görünüşü
- kod/dovus/kiyafet.gd: krallık başına miğfer (rütbe 0/1/2), kalkan şekli (yuvarlak, üçgen, badem, dikdörtgen), tabard, pelerin. Haydut = -1.
- AskerGorsel.gorunum_uygula(kultur, rutbe, renk, renk2): miğfer Head'e, tabard Spine2+Hips'e, pelerin (elit) Spine2'ye; zırh tonu rütbeye göre; boy ±%5.
- Parçalar gölgesiz ve 30-45 m'den sonra çizilmez (_hafiflet): çizim çağrısı eski sürüme yakın.
- Savas._kiyafet: kurulumdaki m/d_kultur, m/d_kademe, m/d_renk2. Hızlı savaş: müttefik Aldrenor, düşman Drakmor tarzı.
- Düzeltme: ekipman_gorunumu paladin'in GÖVDESİNİ ("..._Helmet") gizliyordu; kask "Paladin_J_Nordstrom".

## 0.18.4 — Hikâye anlatan karakter oluşturma ve ilk görev
- karakter_olustur.gd: 9 adım (Köken, Aile, Çocukluk, Gençlik, Yetişkinlik, Yola çıkış, Görünüm, Özellikler, Ad). EVRELER: her seçim +1 özellik, +10 yetenek, bazen altın/ün/ilişki; hikâye cümleleri birleşip K.oyuncu_hikaye olur.
- Görünüm: yaş (özellik etkisi), boy, irilik, ten (4), saç-sakal (5), arma zemin bölünmesi (Arma.bolum/renk3). "Yüze yakınlaş" paladin kaskını gizler.
- assets/shader/ten.gdshader + AskerGorsel.beden_uygula: yalnızca yüz UV bölgesinde (YUZ_BOLGESI) ten ve kıl rengi. Paladin kel: yalnızca kaşlar değişir.
- Kampanya görevleri (gorevler, gorev_baslat/tamamla, _gorev_gunu, gorev_ipucu): intikam/kardes (gorev etiketli haydut; başkası yenerse kaçar), borc (40 gün, şehirde "Borcunu öde"), mektup (hedef şehirde "Mektubu teslim et"). Günlük > Görevler sekmesi + hayat hikâyesi.
- Paralı ve tüccar artık köken krallığının şehrinde başlar. Test argümanı: --ko_olay=.

## 0.18.5 — Ayrıntılı görünüm (saç, sakal, göz, boy, kilo)
- Karakter oluşturmada yeni "Yüz" adımı (adım 7/10): ten, saç biçimi (kısa, kazıtılmış, omuz hizası, uzun, at kuyruğu, örgülü, tepe topuzu), saç rengi, kaş rengi, sakal biçimi (yok, kirli, bıyık, keçi, kısa, gür, uzun), sakal rengi, göz rengi. "Yüze yakınlaş" düğmesi.
- Beden adımında Boy (cm) ve Kilo (kg) ayarı.
- Renkler assets/shader/ten.gdshader ile yüz dokusunda değiştirilir (saç derisi, kaş/sakal, iris, boyalı kısa sakallar).
- Uzun saçlar ve gür/uzun sakal: Kiyafet._sac_perdesi / _sakal_perdesi (baş kemiği uzayında ölçülmüş baş boyutlarına göre üretilen yüzey) + assets/shader/sac.gdshader.
- Saç ve sakal biçimleri yalnız "Zırhlı savaşçı" (paladin) modelinde; "Pelerinli şövalye" modelinde kukuleta ve sakal modelin parçası, sadece renkler değişir.

## 0.18.6 — Karakter oluşturma düzeni
- Solda büyük 3D önizleme (ekranın %45'i), arkasında sıcak ışık halesi. Karakter dönmüyor; silahsız, rahat bekleme animasyonuyla ("serbest" = okcu/unarmed idle 01) nefes alıp salınıyor ve hafifçe sağa sola dönüyor. Parmakla sürükleyince döner.
- Silahlar yalnız Beden adımında (silah seçilen adım) elde görünür.
- Sağda seçenek paneli (%55). anim_db'ye OK kalıbı eklendi; yeni animasyon eklenince araclar/filtre_guncelle.py çalıştır.

## 0.18.7 — Bannerlord tarzı karakter oluşturma
- Arka plan: tam ekran 3D sahne; seçilen krallığın biyomunda (Dunya.biyom) ve renginde ordugâh (Dunya.kamp_rengi). Karakter DURUS noktasında, kamera ordugâha bakar, h_offset ile karakter sola kayar. Krallık değişince sahne yeniden kurulur.
- Hikâye adımlarında POZLAR tablosu: seçeneğe göre animasyon (serbest, incele, bakin, bekle, ik_bekle, ok_bekle), elde silah/yay, kültür kıyafeti rütbesi (gorunum_uygula ton_uygula=false) ve yanında at.
- Sağ panelin altında 6 özellik kutusu ve hikâye yetenekleri; bu adımdaki seçimin kazandırdığı yeşil.
- Son adım "Ad ve sancak": klan adı (oyuncu_gorunus["klan"], K.klan_adi(); beylik adı ve Klan penceresi başlığı), sancak: 10 çizilen işaret + 31 simge (assets/ikon/arma, game-icons.net CC BY 3.0), simge boyu/yeri, altın/gümüş/demir çerçeve, zemin bölünmesi. Ayarlar oyuncu_gorunus içinde (olcek, kayma, cerceve).
- Yüz: baş ve boyun ölçeği, yara izi (yanak, kaş, çene), dövme (alın, yanak, çene); yaşlıda kırlaşma ve kırışıklık (ten.gdshader). Beden: omuz genişliği (Spine2 ölçeği).
- Seçim düğmeleri listeyi en üste atmadan yeniden çizer (_goster_kaydirmadan).

## 0.18.8 — Ana menü, karakter oluşturma ve haritada en yüksek grafik
- Ayarlar.vitrin(true): çözünürlük %100, 4x MSAA, 4096 gölge atlası, yumuşak gölge. Savaşa girince (ana.gd) vitrin(false) ile oyuncunun ayarına dönülür.
- Dunya.vitrin: menü ve karakter oluşturma sahnesinde 4 bölmeli gölge, tam çimen, parıltı.
- Harita: fotoğraf gökyüzü, parıltı, 4 bölmeli yumuşak gölge (mesafe yakınlaştırmaya bağlı), gölge düşüren dokulu ve salınan ağaçlar (harita_agac.gdshader), arazide normal doku, denizde fresnel ve parlama.

## 0.18.9 — Turnuva arenası zemini
- Düz renkli silindir yerine arena_kum.gdshader: dokulu, normal haritalı kum, ortası çiğnenmiş, kenarı çakıllı; çitin dışında düzensiz biçimde çimene karışır. Çimen arenadan 2.2 m dışarıya kadar çıkmaz.

## 0.19.0 — Turnuva için kapalı arena
- Çitli tarla yerine taş arena: 2 m taş bariyer (çarpışmalı), 7 kademeli taş tribün, mazgallı dış sur ve payandalar, iki kapı kulesi (karanlık giriş + demir parmaklık), kırmızı örtülü onur locası, surlarda sancaklar.
- Seyirciler: tek örgüde ~1000 oturan kişi (telefonda ~%55 doluluk), köşe rengi kişinin rengi, UV ile salınım evresi; shader ile kıpırdanma ve ara sıra coşma.
- Arenanın ardında şehir evleri ve iki kule (_arena_sehri). Çimen arena çevresinde 70 m çıkmaz.

## 0.19.1 — Çok takımlı turnuva turları
- 16 kişi, 4 tur (Kampanya.TURNUVA_TURLARI): 4×4, 4×2, herkes tek (4), final bire bir. Her turda son iki takım ayakta kalınca tur biter; bu iki takımın bütün üyeleri geçer. Finalde son kalan kazanır.
- Takım renkleri (mavi oyuncunun takımı, kızıl, sarı, yeşil) tabard ve kalkanda. Her turun silahı rastgele: kılıç-kalkan, balta-kalkan, mızrak-kalkan, iki elli (oyuncu dahil).
- Oyuncu düşerse takımı ayaktayken izleme kamerası; takım elenirse yenilgi.
- Savaş: _turnuva_takimlari, _turnuva_ayakta, _turnuva_izle; turnuva_gecen HUD üzerinden Kampanya.turnuva_sonucu(kazandi, gecen)'e gider. Eski 8 kişilik yarım kalmış turnuva kayıtta iptal edilir.
- Test bayrakları: --turnuva_savasi=N (tur seçimi), --oyuncu_dussun.

## 0.20.0 — Meydan
- Komutlar panelinde Sol kanat (Z), Sağ kanat (X) süvariyi hedefin yanına götürür. Toplanma veya 12 saniye sonunda hücum başlar. Okçu koru (B) piyadeyi okçu hattıyla yaklaşan tehdit arasına dizer. Bu üç emir açık arazide ilgili sınıfa uygulanır. Normal emirle iptal edilir.
- Yaya okçular 3,25 m içinde kısa kılıç çeker. Düşman 5,8 m dışına çıkıp 1,2 saniye uzakta kalınca tekrar yay kuşanır.
- Dört renkli arena göstergesi ve ayrı takım sonuçları. İlk üç tur başına 2, şampiyonluğa 15 ün. Turda eşit silah sınıfı, yay ve komutlar kapalı.
- Kayıt v3 korunur. .yeni doğrulanır, sağlam eski kayıt .yedek olur. Devam et, yarım kalan savaşı tur başından açar. Eski sekizli turnuva bekleyen savaşıyla birlikte kaldırılır.
- Ayarlar > Grafik altında FPS sınırı ve isteğe bağlı savaş çözünürlüğü. Otomatik ölçek %50 ile seçilen değer arasındadır.
- Test komutları: godot --headless --import ve godot --headless araclar/meydan_test.tscn. Başarı için MEYDAN satırı, sıfır hata ve temiz motor günlüğü aranır.

## 0.21.0 — Savaş düzeni
- Meydan savaşında birliği sağdan seç ve mavi bölgeye dokun. Altın işaretler seçili birliği, beyaz noktalar komutanla yedek atını, kırmızı işaretler düşmanları gösterir.
- Süvariler ve atlı okçular ayrı yerleştirilir. Sıfırla başlangıç dizilimine döner. Savaşı başlat veya Enter planı uygular ve üç saniyelik geri sayımı başlatır.
- Hazırlık yalnız açık arazide ve müttefik birlik varsa açılır. Otomatik çekim, performans ölçümü, turnuva ve kuşatmada atlanır. Plan yalnız o savaş için geçerlidir.
- Test için godot --headless araclar/meydan_test.tscn çalıştırılır. Dokunma, fare, klavye, çadır engelleri, sınırlar, çakışma ve yeniden başlatma denetlenir.
- Ekonomi (OC-0008): stok azaldıkça fiyat artar. Köylerden şehirlere ve yakın şehirler arasında her gün mal taşınır. Savaştaki taraflar arasındaki yollar kapanır. Aynı pazarda anında alıp satarak altın kazanılamaz.
- Bir malın günlük çıkış sınırı, bütün yollar için toplam başlangıç stoğunun %10'udur. Eski v3 kayıtları geçerlidir. Test için godot --headless araclar/ekonomi_test.tscn çalıştırılır.

## 0.21.1 — Süvari darbesi ve kalkanlar
- Piyade ve süvari kalkanları ok, yakın dövüş ve önden gelen atlı darbeleriyle yıpranır. Kırılan kalkan görünmez. Süvari yaya kaldığında kalkanın durumu korunur.
- Oyuncu ve süvariler için ortak çarpışma hesabı hız ve yanal uzaklığı kullanır. Kalkana karşı at daha çok yavaşlar. Mızrağı hazır savunmacı hücumu durdurabilir.
- Saha denemesi için godot --headless --fixed-fps 60 araclar/hucum_test.tscn -- --plan=2 çalıştırılır. 0, 1 ve 2 planları sırasıyla hücum, savunma ve kanat manevrasıdır.
- Oyuncu yaya ve mızraklıyken ata dönüp blok tutarak hücumu karşılar. Koşarken ve arkadan gelen saldırılarda bu savunma çalışmaz.

## 0.22.0 — Açık arazide düşman komutanı
- OC-0009 ile 0.21.1 birleşti. Düşman piyadesi okçularını korur. Bekleyen süvari karşı hücum yapar veya zayıf kanada yönelir. Aynı tür kararlar arasında dört saniye vardır.
- Komutan oyuncunun ata binmesini ve inmesini hesaba katar. Yaya için 9 m, atlı için 20 m içinde koruma başlar. Tehdit 26 m dışına çıkınca piyade yeniden ilerleyebilir.
- Godot 4.8 ile komutan_test, meydan_test ve ekonomi_test sahnelerini, ardından hucum_test sahnesini üç planla çalıştır. Sonraki adım mobil cihazda kanat ve koruma davranışlarını gözlemlemek.

## 0.23.0 geliştirmesi — Hedef seçimi
- Piyade, okçu, atlı ve yakın dövüş taramaları takım başına tek rakip listesini paylaşır. Listeye giriş, çıkış, takım değişimi ve binicinin yayaya dönüşmesi önbelleği temizler. Konum, kaçış ve can durumu her taramada yeniden değerlendirilir.
- `godot --headless araclar/hedef_test.tscn` ile 200 savaşçıda 5.000 tehdit taramasının beş tekrar medyanı aynı çalışma ortamında 207,9 ms'den 105,5 ms'ye indi. Bu izole test tüm savaşın kare süresini göstermez.
- OC-0010 tam sahne testi için `godot --headless --fixed-fps 60 araclar/performans_test.tscn` kullan. Fiziksel cihazda grafik maliyetini ayrıca ölç.

## 0.23.0 — Kalabalık savaş ve animasyonlar
- OC-0011 ile kamera bilgisi aynı görüntü alanında kare başına bir kez okunur. Görüş dışı ve uzak iskeletler birikmiş süreyle ilerler. Oyuncunun atı ilk kareden itibaren güncellenir. Yakınlık, kalabalık, kamera arkası ve oyuncu atı için `godot --headless araclar/animasyon_test.tscn` çalıştırılır.
- Karşılaştırma için `godot --headless --fixed-fps 60 araclar/performans_test.tscn -- --katilimci=100,150,200 --isinma=180 --olcum=300 --iz` kullanıldı. 14c18f7 görsel koduyla aynı tohumda üç özet de eşleşti. 200 katılımcının biri ısınmada elendi.
- Tek koşuda eski ve yeni p95 kare süreleri sırasıyla 100 kişide 20,44 ve 23,33 ms, 150 kişide 33,15 ve 34,01 ms, 200 kişide 43,59 ve 37,32 ms ölçüldü. Sonuçlar yüke göre değişiyor. Genel FPS artışı doğrulanmadı. Fiziksel cihaz ve grafik testi açık.

## 0.24.0 geliştirmesi — Koçbaşı ve kapı
- Kuşatmada ordu çubuğunun altında kapı dayanıklılığı, etkin itici sayısı, kalan mesafe ve darbe hazırlığı görünür. Kapı açılınca geçit bilgisi gösterilir.
- İticiler uzaklaşınca kütük dinlenme konumuna döner. Kalan süre darbeler arasında korunur. Her kuşatma sıfır hazırlıkla başlar. Dayanıklılık sıfırın altına düşmez.
- `godot --headless araclar/koc_test.tscn` ile surlar, ekip kaybı, darbe zamanlaması, tek kırılma ve farklı kare hızları denenir.

## 0.24.0 — Kale savunması
- Kapı sağlamken iç garnizon yedekte kalır. İçeri sızanlara karşı çıkar, dışarıdaki hedefleri kovalamaz. Geçit açıldığında kalkan duvarı kurar. Kapıda baskı sürüyorsa tek sızan yüzünden tüm hattı terk etmez.
- Sur muhafızları ve okçular yerinde kalır. Tehdit geçince garnizon mevzisine döner.
- Godot 4.8 ile `godot --headless --fixed-fps 60 araclar/garnizon_test.tscn` çalıştır. Test kapıyı koçbaşı hareket ve hasar hesabıyla açar.

## 0.25.0 geliştirmesi — Savunma ittifakı
- Hükümdar, barışta olduğu ve en az 20 ilişkiye sahip olduğu bir krallıkla 30 günlüğüne karşılıklı savunma anlaşması yapabilir. Tek etkin ittifak vardır. Erken fesih 10 ilişki kaybettirir.
- Taraflardan birine yeni savaş açılırsa diğeri de savunmaya girer. Önceki savaşlar ve tarafların kendi saldırıları kapsam dışıdır. İttifak sona erince savaşlar kendiliğinden bitmez.
- Krallıklar ekranı müttefiki ve kalan süreyi gösterir. Eski v3 kayıtları ittifaksız yüklenir. `godot --headless araclar/ittifak_test.tscn` ile görüşme seçenekleri, savaşlar, süre ve kayıt geçişi denenir.

## 0.25.0 — Diplomatik elçiler
- Hükümdar barıştaki saraylara elçi gönderebilir. Görüşme düğmesi altın bedelini ve kazanılacak ilişkiyi gösterir. Ün fiyatı düşürür. İlişki 100 ile sınırlıdır.
- Ziyaretler arasında krallık başına yedi gün beklenir. Yetersiz altın, savaş ve bekleme durumunda ücret kesilmez. Eski kayıtlarda her saray ilk ziyarete açıktır.
- Testler için `godot --headless araclar/elci_test.tscn` ve `godot --headless araclar/ittifak_test.tscn` çalıştırılır.

## 0.26.0 geliştirmesi — Lord emirleri
- Oyuncuyu takip eden lordlar oyuncunun 10 birim, devriyeler korudukları yerin 14 birim çevresinde hedef arar. Kaybedilen bir yerleşimin koruma emri kalkar.
- Güçlü tehditler güç ve mesafeye göre değerlendirilir. Zayıf hedefler kuşatmayı bozmaz. Barışta eski kuşatma rotası ve hazırlık süresi temizlenir.
- Başsız test için `godot --headless araclar/lord_emir_test.tscn` çalıştırılır.

## 0.26.0 — Bağımsız ordular
- Harita, serbest lord için ilk uygun kale yerine güç, yakın destek, mesafe, savaş yorgunluğu ve refaha göre puanlanan hedefi seçer. Mevcut kuşatmacı tek başına yeterliyse başka hedef aranır. Esirler ve yenik lordlar hesaba katılmaz.
- Oyuncunun takip, koruma ve kuşatma emirleri bağımsız seçimden önceliklidir. Testler için `godot --headless araclar/lord_hedef_test.tscn` ve `godot --headless araclar/lord_emir_test.tscn` çalıştırılır.

## 0.27.0 geliştirmesi — Şehir vergileri
- Sahibi olduğun şehirleri yerleşim menüsünden veya Klan → Topraklar → Yönet üzerinden yönetebilirsin. Düşük vergi geliri %25 azaltıp günlük refah artışına 0,5 yüzde puanı ekler. Yüksek vergi geliri %25 artırıp günlük refah artışını 1 yüzde puanı azaltır.
- Refah ve vergi gelirleri klan, ansiklopedi, altın dökümü ve günlük ödemede aynı hesapla gösterilir. Şehir el değiştirince vergi dengeliye döner. Eski kayıtlarda varsayılan vergi dengelidir.
- `godot --headless araclar/sehir_test.tscn` ile yönetim düğmeleri, gelir, refah, kayıt ve fetih denenir.

## 0.27.0 — Şehir inşaatı
- Her şehirde aynı anda bir proje yürütülür. Toplam ücret başlangıçta alınır. Günlük ilerleme kayıtla korunur. Fetihte süren proje iptal olur, tamamlanan yapılar kalır.
- Her seviye pazar için %10 vergi geliri, ambar için günlük 0,1 yüzde puanı refah artışı, kışla için dört garnizon kapasitesi ekler. Her bina üç seviyelidir.
- Godot 4.8 ile `godot --headless araclar/insaat_test.tscn` ve `godot --headless araclar/sehir_test.tscn` çalıştırılır.

## 0.28.0 — Hanedan ve miras

- Klan → Üyeler → Hanedan üzerinden sekiz sarayın yetişkin adaylarını incele. Düğün için barış, en az 10 ilişki, 25 ün ve gösterilen altın gerekir. İlişki 10 puan artar.
- Düğünden 14 oyun günü sonra emekliliği onaylarsan yetişkin kuzenin klanı devralır. Ünün beşte biri yukarı yuvarlanarak düşülür. Hazine, ordu, topraklar ve ittifaklar korunur. Savaş ve turnuvada devir engellenir.
- Eş, varis ve geçmiş devirler kaydedilir. Önceki v3 kayıtları ilk kuşaktan başlar.
- OC-0016 ve entegrasyon için evlilik ve hanedan sahnelerinde 984 ve 23 denetim geçti. Şehir, inşaat, ittifak, elçi, lord emir ve hedefleri, ekonomi, meydan, komutan, koçbaşı, animasyon, hedef ve garnizon testleri de geçti. Fiziksel cihaz testi yapılmadı.

## 0.29.0 — Mobil giriş ve savaş maliyeti

- OC-0017 ile hareket çubuğunda ilk %12 boşluk, ardından doğrusal hız var. İptal edilen dokunuş kılıcı veya oku bırakmaz. Odak kaybında giriş temizlenir.
- Önceden üretilen silah ağları tekrar kullanılır. Aynı rütbedeki ortak yüzeyler savaş boyunca paylaşılır. Oklar yalnız rakipleri tarar. 120 ve üzeri görselde yakın dövüş dışındaki iskelet güncellemeleri seyrelir.
- Godot 4.8, Linux başsız mod, `--fixed-fps 60 araclar/performans_test.tscn -- --katilimci=100,150,200 --isinma=90 --olcum=360 --iz`, tohum 10010. Her sütun de52ecc → 0.29.0. Bellek OS.get_static_memory_usage() ile ölçüm sonunda okundu. İlk koşuda başka testlerle kısmi çakışma oldu.

| Katılımcı | Medyan (ms) | p95 (ms) | İskelet ilerletme/kare | Son statik bellek (MiB) |
|---|---|---|---|---|
| 100 | 14.444 → 16.692 | 29.233 → 31.601 | 64.3 → 64.3 | 223.73 → 222.63 |
| 150 | 21.241 → 21.887 | 33.691 → 35.217 | 87.7 → 77.1 | 237.44 → 235.91 |
| 200 | 29.942 → 30.970 | 49.309 → 48.106 | 107.6 → 93.4 | 252.05 → 249.66 |

İkinci karşılaştırma, iki süreç de 0–2 işlemcilerine sabitlendi.

| Katılımcı | Medyan (ms) | p95 (ms) | İskelet ilerletme/kare | Son statik bellek (MiB) |
|---|---|---|---|---|
| 100 | 13.961 → 13.142 | 26.573 → 22.284 | 64.3 → 64.3 | 223.73 → 222.63 |
| 150 | 21.436 → 17.626 | 31.581 → 32.563 | 87.7 → 77.1 | 237.44 → 235.91 |
| 200 | 24.707 → 23.917 | 48.857 → 46.113 | 107.6 → 93.4 | 252.06 → 249.66 |

İki karşılaştırmada da can, konum, durum ve kayıp izleri aynı kaldı. Bellek her ölçekte azaldı. Medyan ilk seride yükseldi, sabit çekirdeklerde düştü. 150 kişide p95 her iki seride yükseldi. Tekrarlı fiziksel cihaz ölçümü olmadan genel hızlanma çıkarımı yapılamaz. GPU ve telefon FPS ölçülmedi.

## 0.30.0 geliştirmesi — Gün ışığı

- Harita ışığı ve gölge yönü kampanya saatini izler. Sabah ve akşam sıcak tonlar, geceleri düşük aydınlatma kullanılır. Gölgeler gece kapanır ve gündüz oyuncunun tercihine göre açılır. Savaş başlangıç saatini korur.
- 32 ışık denetimi, harita açılışı ve meydan, komutan, animasyon testleri Godot 4.8 başsız modda geçti. Hava entegrasyonu ve cihazda görsel doğrulama bekliyor.

## 0.30.0 — Kampanya havası

- Sekiz biyomun hava durumu altı oyun saatinde bir hesaplanır. Aynı saat ve biyom kayıt yüklendiğinde aynı sonucu verir. Hava hesabı savaşın rastgele sayı dizisini değiştirmez.
- Haritada ve kampanya savaşlarında sis görüşü, yağış ise ışığı ve gökyüzünü etkiler. Yağmur ve kar için kaliteye göre en çok 32, 64 veya 96 parçacık çizilir. Haritada sınır yarıya iner. Açık ve sisli havada yağış işlemi durur.
- OC-0018 hava testinde 19.432, ışık ve entegrasyon testinde 451 kontrol geçti. Başsız testler fiziksel cihazdaki çizim kalitesini ve FPS değerini ölçmez.

## 0.31.0 geliştirmesi — Yön ve savuşturma

- Tepeden saldırı temel bedelden 3 fazla, dürtme 2 az dayanıklılık harcar. Yanal saldırı bedeli değişmez. Hazırlık sırasında yön ve kalan güç gösterilir.
- İlk 0,28 saniyede doğru yöndeki blok için en az 15 dayanıklılık gerekir. Başarılı savuşturma normal blok bedelinin %35'ini harcar. Yorgun savunma çöktüğünde önceki karşılık fırsatı kapanır.
- Piyadeler tehdit geçince savunmayı bırakmadan önce karşılık fırsatını değerlendirir. Başsız düello testi 21 kontrol geçti. Hücum planı 0, 1.722 karede temas ve bütünlük denetimlerini geçti.
- Hücum testi artık dayanıklılık ve karşılık süresinin sınırlarını da denetliyor. Tohum 2101, sabit 60 adımda plan 0, 1 ve 2 sırasıyla 1.722, 1.213 ve 932 karede tamamlandı. Üçünde de temas ve bütünlük denetimleri geçti.

## 0.31.0 — Kritik vuruşlar

- Bloklanmayan yakın dövüşte en az 0,9 güç ve 15 kalan dayanıklılıkla karşı saldırı, arkadan vuruş ve açık hedef avantajlarından ikisi %20, üçü %30 ek hasar verir. Sersemleyen veya saldırıya hazırlanan rakip açık hedeftir. Oyuncuya kritik hasar gösterilir.
- OC-0019 tesliminde 100 üzeri dayanıklılık reddedilecek şekilde kontrol sıkılaştırıldı. Kritik 2.045, düello 25 denetim geçti. Son entegrasyondan sonra hücum testinde plan 0, 1, 2 sırasıyla 2.102, 1.270 ve 902 karede temas ve bütünlük denetimlerini geçti.

## 0.32.0 geliştirmesi — Askerlerin terfi yolları

- Ordu ekranında asker kademesindeki piyade ve okçu elit yaya olarak kalabilir veya 20 tecrübe, elit terfi bedeli ve atlı sınıfın alım bedeliyle Hassa süvarisine ya da Akıncıya geçebilir. Kartlar indirimli tutarı gösterir.
- Mevcut elit süvariler de Hassa süvarisi, elit atlı okçular Akıncı sayılır. Meydan savaşında Hassa süvarisi 20 ek can, Akıncı 0,15 ek isabet alır. Küçültülmüş orduda uzman oranı korunur. Kuşatmada atlılar yaya savaşır.
- Menü, kaynaklar, kayıt ve savaş sahnesi dahil 17 terfi denetimi Godot 4.8 başsız modda geçti.

## 0.32.0 geliştirmesi — Kademeli düzen

- Piyade ve okçular komut panelinden kademeli düzene geçebilir. Sıralar yarım asker aralığıyla kayar. Sıra başına en çok 16 asker yerleştirilir.
- Bozguna uğrayan askerlerin yerleri anında doldurulur. Piyade kalmazsa tüm grup seçimi okçuların düzenini gösterir ve kalkan duvarını atlar. Süvarinin düzen düğmesi soluk görünür.
- Godot 4.8 başsız modda 531 düzen kontrolü geçti. Hücum planı 0, 2.102 karede temas ve bütünlük denetimlerini geçti.

## 0.32.0 — Kama düzeni

- Komut panelinde kademeli düzenden sonra Kama seçilir. Piyade ve okçular bir öncüden başlayarak her sırada iki kişi genişler. Eksik son sıra ortalanır.
- Godot 4.8 başsız modda 169.192 kama ve 1.042 düzen denetimi geçti. Dönüş, bozgun ve sık safa dönüş sınandı. Fiziksel telefon testi yapılmadı.

## 0.33.0 geliştirmesi — Sınır köyleri

- Sazlı Geçit, Yelkonak ve Kırkçeşme eski yerleşimlerin sonuna eklenir. Haritada henüz ziyaret edilmeyen yerlerin başında soru işareti görünür. İlk ziyaret günlüğe kaydedilir.
- Her yeni köyün yakınında 18 kişilik sabit bir haydut kampı bulunur. Köy ekranından düşman kampına yürünebilir. Kamp köyün refahını düşürür. Dağıtıldığında köye en fazla 50 hane döner ve kayıt yüklenince kamp geri gelmez.
- Godot 4.8 başsız modda 27 keşif denetimi geçti. Eski kayıt testi, yeni köy ve kamplar çıkarılarak oluşturulan kayıtla yapıldı.

## 0.33.0 — İlk ziyaret olayları

- İlk ziyarette sekiz olaydan biri seçilir. Gün ve yerleşim sırası aynıysa sonuç korunur. Altın ve moral değişimi günlüğe yazılır. Moral 100 ile sınırlıdır.
- Godot 4.8 başsız modda 91 olay ve 34 keşif denetimi geçti. Kayıt sonrası tekrar ödül, kopya yerleşim ve uzak ziyaret engelleri sınandı.

## 0.34.0 geliştirmesi — Kervan yükleri

- Kervan bir sonraki birimin maliyetini ve varış pazarında satılacağı tahmini fiyatı karşılaştırır. Stok, kapasite ve sermaye sınırlarında durur. Kârlı yükleri yol mesafesine göre sıralar. Rota bulmadan mal almaz.
- Kervan ekranında çıkıştaki tahmini brüt kâr gösterilir. Varıştaki fiyat ve oyuncu payı değişebilir.
- Godot 4.8 başsız modda 20 mal için teklif ve gerçekleşen birim fiyatlarını kapsayan 103 ticaret denetimi geçti.

## 0.34.0 — Atölye üretim zincirleri

- Silahçı demir ve alet, zırhçı demir ve kumaş tüketir. Atölye ekranı girdileri, stokla yapılabilecek üretimi ve beklenen günlük kârı gösterir.
- Eksik malzeme üretimi sınırlar. Kullanılmayan kesirli stok korunur. Kapalı veya girdisiz kalan işletmenin günlük kazancı sıfırlanır. Malzeme gerektirmeyen çömlekçi üretime devam eder.
- Godot 4.8 başsız modda 108 üretim, 8 atölye, 103 ticaret ve 7.560 ekonomi denetimi geçti.

## 0.35.0 — Konsey ve taht

- Kral, Klan → Hanedan → Krallık konseyi üzerinden üç yasadan birini oylatır. Üç üyeden ikisinin onayı gerekir. Savaş ve varis oyları etkiler. Kabulden sonra beş gün beklenir.
- Halk fermanı vergi gelirini %15 azaltıp desteği günde 3 artırır. Sefer düzeni maaşı %15, desteği günde 1 azaltır. Hazine payı vergiyi %20 artırırken günlük 3 destek götürür. Şehir vergileri de desteği etkiler.
- Destek 25 veya altına inince mülk yakınında taht iddiacısı çıkar. Vergi geliri yarıya iner ve devir durur. Rakiple savaşılabilir veya 500 altına uzlaşılabilir. Miras devri 15 destek götürür.
- Godot 4.8 başsız modda 272 oylama ve 17 konsey denetimi geçti.

## 0.36.0 — Kimlik ve uzmanlık

- Karakter veya Gelişim ekranından saç rengini değiştir, kuşak başına bir meslek ve kişilik seç. Muhafız, izci, tacir ve tabip iki beceriyi daha hızlı öğrenir. Öğrenme bonusu 25 ve 50. düzeylerde azalır.
- Meslek becerilerinden biri 25 olunca tek dalda uzmanlaşarak öğrenme sınırını 15 artırabilirsin. Tutumlu daha az erzak harcar, atılgan daha hızlı yürür, önder dört ek asker alabilir.
- Kayıtlardaki eksik veya geçersiz yetenek seçimleri ayıklanır. Godot 4.8 başsız modda 249 meslek ve 15 kimlik denetimi geçti.

## 0.37.0 geliştirmesi — Mancınık ve iç savunma

- Mancınık her beş saniyede bir sağ sura taş atar. Üç isabette dört metrelik gedik açılır. Koçbaşı ve kapı ayrı çalışır.
- Sağ kanattaki askerler açılan gedikten avluya yönelir. Kapı sağlamken iç garnizon gediği savunur ve avluya girenlere karşı hücum eder.
- Başsız fizik testinde 30, 60 ve 120 simülasyon adımı/saniye ile çevre duvarların ve kapının sağlam kaldığı doğrulandı. 15 gedik ve 53 garnizon denetimi geçti.

## 0.37.0 — Kuşatma kuleleri

- İki iç merdivenin yerini yan siperli ahşap kuleler aldı. Dış kanatlarda merdivenler duruyor. Sur geçişlerinde mazgallar kaldırıldı.
- Godot 4.8 başsız fizik testinde kapsül 4,47 saniyede 5 m yüksekliğe çıktı. Kule 47, gedik 21, garnizon 53 ve koçbaşı 15 denetim geçti.
- Kule eklenmeden önce f118ec1 üzerinde 0.28 koduyla oluşturulan kayıt yüklendi, 30 gün ilerletilip yeniden kaydedildi ve açıldı. Aynı dalda başsız açık alan ölçümü (10010 tohumu, 120 ısınma, 360 örnek) 100/150/200 katılımcıda sırasıyla medyan 11,741/22,239/19,489 ms, p95 21,379/39,781/48,649 ms verdi. Sunucu CPU ölçümüdür.

## 0.38.0 — Eğitim, ses ve son kontroller

- Ana menüde Eğitim ile tek rakipli talim açılır. İki metre yürü, blok yap, saldırıyı basılı tutup bırak ve isabet ettir. Eğitimde kılıç kullanılır, oyuncunun canı %50 artırılır. Rakip ilk saldırıya kadar bekler. Bitiş ekranı adım sayısını gösterir. Tekrar çalış düğmesi dersi sıfırlar.
- Mobilde çelik ve darbe için tekrar aralığı 35 ms, savurma için 130 ms, toynak için 140 ms. Dolu havuzda toynak sesi 9 dB azalır. Boru ve zafer sesi korunur.
- Godot 4.8 kararlı sürüm, Linux başsız mod ve sabit 60 simülasyon adımıyla 40 test grubu geçti. Bunların içinde 10 eğitim, 8 menü, 2.941 ses dengesi ve 3 ses havuzu denetimi var. Eğitim testi gerçek saldırı durumlarını ve rakibin can kaybını denetledi. Görsel çekim araçları (at, manzara, poz) sayıya dahil edilmedi.
- de52ecc ile ayrı bir veri dizininde oluşturulan 0.28 tüccar kaydı 0.38 ile açıldı. Altın, ordu, vergi, varis ve yetenek seçimi korundu. 77 yerleşim 80 oldu. 30 gün ilerletilip kaydedildi ve 34. günde tekrar açıldı.

### Kalabalık savaş ölçümleri

Godot 4.8 başsız sunucu CPU ölçümü. Her koşuda 120 ısınma ve 360 örnek kare kullanıldı. Tohum 10010. Bellek sütunu Godot statik bellek sayacının koşu sonu değeridir.

| Katılımcı | Koşu | Medyan (ms) | p95 (ms) | Bellek (bayt) |
|---|---|---|---|---|
| 100 | 1 | 17,106 | 25,738 | 235108885 |
| 100 | 2 | 12,957 | 26,438 | 235110089 |
| 150 | 1 | 24,070 | 38,587 | 247417975 |
| 150 | 2 | 19,856 | 37,874 | 247417979 |
| 200 | 1 | 28,512 | 70,302 | 262609603 |
| 200 | 2 | 18,904 | 55,117 | 262609675 |

200 katılımcıda p95 her iki koşuda da f118ec1 örneğinin üzerinde kaldı. Koşular arası değişkenlik yüksek. Fiziksel telefon performansı ve hoparlörde ses dengesi ölçülmedi.

`godot --headless --fixed-fps 60 araclar/performans_test.tscn -- --katilimci=100,150,200 --isinma=120 --olcum=360 --tohum=10010`

## OC-0027 — Kalabalık savaşta fizik adımı

- Taban `codex/0.38-egitim` 8fa2b6d. Profil 200 katılımcıda yapıldı. `physics_ticks_per_second=30` olduğu için fizik adımı 60 karede iki karede bir çalışır. Kare süresi bu karelerde yaklaşık 25 ms, aradaki karelerde 6–8 ms. Sıçramalar fizik adımındaki betik işinden geliyor. Geçici süre sayaçlarına göre adım başına yaklaşık 16 ms betik vardı. Asker 7,7 ms, atlı 5,6 ms, okçu 2,7 ms, ok 0,4 ms tutuyordu. Jolt adımı ve geri kalan motor işi fark yöntemiyle yaklaşık 2 ms tahmin edildi.
- Darboğaz 1: itişme (asker 1,1 m, okçu 1,2 m, atlı 3 m), tehdit taraması, atlı çiğneme ve yarıçaplı hedef seçimi her gövdede bütün `Savasci.hepsi` listesini tarıyordu. `Savasci.yakindakiler()` artık 4 m hücreli bir ızgara kullanıyor. Izgara her fizik adımında ilk sorguda bir kez kurulur. Yarıçapa 2 m pay eklenir, çünkü en hızlı at bir adımda 0,32 m ilerler. Sonuç `hepsi` sırasında bir üst kümedir. Çağıran kod eski mesafe, takım ve durum filtrelerini anlık konumla uygular. Bu yüzden toplama sırası, eşitlikte seçim ve `randf` sırası korunur. Izgara fizik adımı dışında, 48 savaşçının altında ve 40 m'den büyük yarıçapta tam listeye döner.
- Darboğaz 2: Saftaki her asker her adımda `Birlik.yuva_konumu()` çağırıyordu. Bu çağrı `_canli_sayisi()` ile bütün üyeleri sayıyordu. Sayı artık önbellekte tutulur. Ölüm, diriliş, kaçış (`durum` ve `kaciyor` ayarlayıcıları), savaşçı ekleme/çıkarma, üye sayısı değişimi ve `uyeler_degisti()` önbelleği geçersizler. Bu sonuncusu atı ölen atlının yaya hâlinde çağrılır.
- Okçunun en yakın düşman araması 12 m ızgara ile denendi. Savaş başında düşman uzakta olduğu için çift taramaya düştü ve yavaşladı, bu değişiklik geri alındı.
- Regresyon testi: `godot --headless --fixed-fps 60 araclar/izgara_test.tscn`. Sentetik 200 gövdede sorgu sonucu tam taramayı kapsıyor ve sıra korunuyor. Adım içinde 0,5 m kayma, hücre sınırları, sonsuz yarıçap, fizik dışı sorgu ve küçük savaş denetleniyor. Canlı sayısı ölüm, kaçış, diriliş, sessiz çıkış, silinme ve üye değişiminden sonra tam sayımla karşılaştırılıyor. Gerçek 200 kişilik savaş ızgara açık ve kapalı olarak iki ayrı süreçte koşuyor. İzler aynı olmalı ve açık koşuda beş adımda bir üst küme ile canlı sayısı denetleniyor. Toplam 13.837 denetim yapılıyor. `IZGARA_PAY=0` ve önbellekte canlılık sayacının atlanması mutasyonları testte yakalandı.
- Ayrı süreç kullanılmasının nedeni: Aynı süreçte arka arkaya başlatılan savaşlarda önceki savaşın 0,75/1,3 sn gecikmeli ölüm efektleri (`Efekt.kan_golu` içinde `randf_range`) sonraki savaşın rastgele sırasını kaydırıyor. Bu durum ızgaradan bağımsız ve 0.38'de de var. `performans_test` senaryoları da aynı sırayla çalıştığı için sürümler arası karşılaştırma geçerli kalıyor.
- `performans_test` artık her senaryoda bir FİZİK satırı yazıyor. Satırda fizik adımlı ve adımsız karelerin medyan ve p95 değerleri ayrı veriliyor.

### Önce/sonra ölçümü

Godot 4.8.stable, Linux başsız mod, 4 sanal çekirdekli bulut sunucusu, `--fixed-fps 60 araclar/performans_test.tscn -- --katilimci=100,150,200 --isinma=120 --olcum=360 --tohum=10010 --iz`. 8fa2b6d (önce) ve bu dal (sonra) aynı makinede dönüşümlü dört kez koşuldu. Aynı ölçüm aracı iki tarafa da kopyalandı. Süre değerleri dört koşunun medyanıdır. Bellek sütununda koşuların en küçük ve en büyük değeri var. Bellek, OS.get_static_memory_usage() ile ölçüm sonunda alındı.

| Katılımcı | Medyan (ms) | p95 (ms) | Ortalama (ms) | Fizik adımlı kare medyan / p95 (ms) | Adımsız kare medyan (ms) | Son statik bellek (bayt) |
|---|---|---|---|---|---|---|
| 100 | 5,724 → 6,897 | 11,666 → 11,652 | 7,114 → 7,277 | 10,272 / 11,948 → 10,267 / 12,239 | 3,727 → 4,047 | 235104720–235108320 → 235348665–235349865 |
| 150 | 9,125 → 9,294 | 19,169 → 16,806 | 11,433 → 10,312 | 17,034 / 19,975 → 15,089 / 18,203 | 5,500 → 5,316 | 248160466 → 248408191 |
| 200 | 13,667 → 12,107 | 29,884 → 24,141 | 17,164 → 14,462 | 25,682 / 30,544 → 21,267 / 25,331 | 7,741 → 7,274 | 262613118–262613218 → 262863755–262863811 |

- Dört koşunun hepsinde 100, 150 ve 200 katılımcının oynanış izi (canlı, ölü, kaçan, toplam can, durum ve konum sağlaması) önce ve sonra aynı. 200 kişide son katılımcı 184, savaş bitmedi.
- Fizik adımlı karelerin p95 değeri 200 kişide yüzde 17, 150 kişide yüzde 9 düştü. 100 kişide genel kare medyanı iki kipli dağılımın sınırında olduğu için koşudan koşuya 5,4–8,8 ms arasında oynuyor. Bu ölçekte değişiklik gürültüden ayrılmıyor. Izgara ve önbellek yaklaşık 250 KB statik bellek ekliyor.
- Aynı gün yapılan üç tekrarlı ilk seride de 200 kişide p95 31,297 → 27,587 ms oldu. 150 ve 100 kişide fark yoktu. Sunucudaki gürültü yüksek, tek koşudan sonuç çıkarılmamalı.

### Sınırlamalar

- Sonuçlar sunucu CPU'sunda başsız ölçümdür. GPU, gölge, çözünürlük ve telefon FPS ölçülmedi. Fiziksel cihaz sonucu yoktur.
- Kalan en büyük fizik adımı maliyeti `move_and_slide`. 200 kişide adım başına yaklaşık 5–6 ms sürüyor ve atlıların çok şekilli gövdesi yaya gövdesinin iki katı tutuyor. Ölü gövdeler de her adımda kaymaya devam ediyor. Bunları azaltmak cesetlerin itilmesini ve gövde etkileşimini değiştirir. Oynanış kararı gerektirdiği için dokunulmadı.
- Hücum planı 0 testinde HUD sancak çokgeni (`hud.gd:704`) bir "triangulation failed" hatası yazıyor. Aynı hata 8fa2b6d'de de var ve bu işin kapsamı dışında.

## OC-0029 — Ölü gövdelerin fizik uykusu

- Taban `claude/oc-0027-performans` c26a08b (PR #22). OC-0027'nin ızgara ve önbellek işi tekrarlanmadı.
- Profil 200 katılımcıda yapıldı. Geçici süre sayaçları `move_and_slide` çağrılarının çevresine kondu. Sayaçlar ölçümden sonra kaldırıldı. Isınma 120 kare, ölçüm 360 kare, tek koşu. Fizik süresi `Performance.TIME_PHYSICS_PROCESS` ile alındı. Sayaçlar açıkken adım başına yaklaşık 32 ms sürdü.

| Gövde | Adım başına süre | Adım başına çağrı | Çağrı başına |
|---|---|---|---|
| Canlı yaya (asker + okçu) | 5,70 ms | 147 | ~39 µs |
| Canlı atlı (iki kapsül) | 4,13 ms | 44,5 | ~93 µs |
| Ölü yaya | 0,18 ms | 5,8 | ~31 µs |
| Ölü atlı (7 sn kaçan at) | 0,18 ms | 1,4 | ~130 µs |

- Isınma 900 karede ceset sayısı artıyor. Ölü yaya adım başına 28,5 çağrı ve 0,55 ms tutuyor. Atı ölen atlının eski gövdesi zaten fizik dışı. Binicisi ölen at 7 sn kaçıp duruyor. Bu ikisine dokunulmadı.
- Cesetler katman 0, maske 1 ile hareket ediyor. Canlı gövde cesedin içinden geçerken cesedin kendi `move_and_slide` çağrısı onu dışarı itiyor. Bu itişme oyunu etkiliyor. Cesetleri hiç hareket ettirmeyen ilk denemede aynı tohumla 900. karede kaçan sayısı 53'ten 39'a indi. Bu deneme geri alındı.
- Uygulanan çözüm `CesetUyku` (`kod/dovus/ceset_uyku.gd`). Ölü asker ve okçu sabit bir zeminde (StaticBody3D, AnimatableBody3D değil) üç adım boyunca birebir aynı konumda kalırsa uyur. Uyurken `move_and_slide` ve engel taraması atlanır. Şu durumlarda hareket aynı adımda yeniden çalışır:
  - 1,8 m yatay yarıçapta, cesedin maskesiyle çarpışan başka bir savaşçı gövdesi varsa. En geniş temas mesafesi atlı için 0,35 + 1,1 = 1,45 m.
  - Zemin gövdesi silinirse (yıkılan sur, kırılan kapı).
  - Ceset taşınırsa veya engel listesi değişirse.
  - Güvenlik yoklaması olarak her 30 adımda bir. Ceset kıpırdamazsa hemen yeniden uyur.
- Komşu denetimi `Savasci.govde_yakinda()` ile OC-0027 ızgarasında, dizi ayırmadan ve ilk eşleşmede dönerek yapılır. Hareket atlanan her adımda gerçek hareketin konumu değiştirmeyeceği bilinir. Bu yüzden oynanış izi birebir aynı kalır. Ceset kapsülü, sayısı ve görseli değişmedi. Canlı gövdeler, fizik hızı (30 Hz) ve itişme de aynı.
- Aynı profil sonra: Isınma 900 karede ölü yaya adım başına 14,5 gerçek çağrı ve 0,30 ms tutuyor. 14,0 adım atlanıyor. Isınma 120 karede cesetler henüz cephede olduğu için atlama adım başına 0,8 ve etkisi gürültü içinde.
- Regresyon testi: `godot --headless --fixed-fps 60 araclar/ceset_test.tscn` 25 denetim yapar.
  - Asker ve okçu cesedinin uyuması denetlenir.
  - Sur üstündeki cesedin sur silinince düşmesi denetlenir.
  - Taşınan cesedin uyanması ve hareketli zeminde uyumaması denetlenir.
  - Uyumuş cesedin içinden canlı gövde geçirilir. Ceset uykulu ve uykusuz aynı konuma itilmeli.
  - Gerçek 200 kişilik savaş 1.500 kare boyunca uyku açık ve kapalı olarak iki ayrı süreçte koşar. İzler aynı olmalı. Açık koşuda yaklaşık 9.000 hareket adımı atlanıyor.
  - Komşu denetimini kaldıran mutasyon dört denetimde yakalandı.

### Önce/sonra ölçümü

Godot 4.8.stable, Linux başsız mod, 4 sanal çekirdekli bulut sunucusu, `--fixed-fps 60 araclar/performans_test.tscn -- --katilimci=100,150,200 --isinma=120 --olcum=360 --tohum=10010 --iz`. c26a08b (önce) ve bu dal (sonra) aynı makinede dönüşümlü dört kez koşuldu. Değerler dört koşunun medyanıdır. Bellek sütunu ölçüm sonundaki `OS.get_static_memory_usage()` değeridir. Bu sunucu OC-0027 ölçümündeki sunucudan daha yavaş. Sayılar iki iş arasında karşılaştırılmamalı.

| Katılımcı | Medyan (ms) | p95 (ms) | Fizik adımlı kare medyan / p95 (ms) | Adımsız kare medyan / p95 (ms) | Son statik bellek (bayt) |
|---|---|---|---|---|---|
| 100 | 12,500 → 11,746 | 22,740 → 22,004 | 17,165 / 24,470 → 16,233 / 23,657 | 6,876 / 10,216 → 6,629 / 10,094 | 235352066 → 235571728–235574128 |
| 150 | 18,093 → 16,538 | 34,102 → 32,002 | 26,108 / 35,250 → 24,848 / 33,847 | 9,748 / 13,708 → 9,330 / 12,673 | 248407992 → 248648622 |
| 200 | 19,922 → 20,583 | 47,523 → 43,002 | 38,111 / 49,132 → 33,238 / 46,569 | 12,860 / 17,422 → 11,526 / 15,334 | 262863536–262863680 → 263108594–263108858 |

- Dört koşunun hepsinde üç senaryonun oynanış izi önce ve sonra birebir aynı. İz alanları canlı, ölü, kaçan, toplam can, durum ve konum sağlamasıdır.
- Bu pencerede cesetlerin çoğu cephede ve uyumuyor. Beklenen kazanç adım başına 0,1 ms civarında. Tablodaki farkların çoğu sunucu gürültüsü. Koşu içi dağılım 200 kişide fizik adımlı kare medyanı için 32–43 ms. Gerileme görülmedi.
- Bellek yaklaşık 0,2 MB arttı. Fark savaş başlamadan önce de var, ek betik yükünden kaynaklanıyor. Savaş içindeki büyüme ikisinde de aynı (100 kişide +21 KB fark).
- Ek ölçüm (geç savaş): Aynı komut 200 katılımcıyla `--isinma=900` ile dönüşümlü üç kez koşuldu. Genel medyan 16,764 → 14,724 ms, p95 38,270 → 36,657 ms oldu. Fizik adımlı kare medyanı 28,467 → 27,490 ms, p95 42,037 → 38,568 ms. Adımsız kare p95 14,319 → 13,388 ms. İzler aynı. Kazanç savaş uzadıkça ve cesetler cephe gerisinde kaldıkça artıyor.

### Sınırlamalar ve ayrı bulgular

- Sonuçlar sunucu CPU'sunda başsız ölçümdür. GPU, gölge, çözünürlük ve telefon FPS ölçülmedi. Fiziksel cihaz sonucu yoktur.
- Kalan fizik maliyetinin büyük kısmı canlı gövdelerde. Atlının iki kapsüllü gövdesi çağrı başına yayanın yaklaşık 2,4 katı. Tek kapsül veya daha az kayma denemesi itişmeyi ve çarpışma biçimini değiştirir. Oynanış kararı gerektirdiği için dokunulmadı. Durağan canlı gövdeyi atlamak da itişmede iç içe geçme düzeltmesini kaldırır, bu yüzden yapılmadı.
- Bilinen sancak hatası (bu işten bağımsız, HUD'a dokunulmadı): Hücum planı 0 testinde `hud.gd:704` `_sancaklar` içinde "Invalid polygon data, triangulation failed" hatası çıkıyor. Hata c26a08b tabanında da aynen var. HUD işi PR #23'te ayrı yürüyor.
- `araclar/at_test.tscn` görüntü kaydeden bir araç. Başsız modda doku alınamadığı için tabanda da hata veriyor ve kendiliğinden kapanmıyor. Regresyon testi olarak sayılmadı.

## OC-0030 — Kalabalıkta takılma ve çarpışma

- Taban `claude/oc-0029-fizik` 17a1cf3 (PR #24). Dal `claude/oc-0030-takilma`. HUD dosyalarına (PR #23) dokunulmadı.
- Yeni test: `XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 araclar/takilma_test.tscn` (41 denetim). Gerçek `Asker` ve `Birlik` düğümleri, düz zemin ve gerektiğinde gerçek `Dunya._surlar()` ile kurulur. Tohum 30, fizik 30 Hz. Birlik merkezi İlerle emrindeki hızla (1,5 m/sn) hedefe taşınır. Her senaryo `Asker.yol_duzeltme` kapalı (eski davranış) ve açık iki kez oynatılır.
- Ölçütler:
  - İlerleyemeyen: Sonda yuvasına 1,5 m'den uzak kalan asker. Takılan: Yuvasından uzakken 1 sn'de 0,2 m'den az ilerleyen asker.
  - Takılma sayılmayanlar: Hattı tut emri (bekleme ve kalkan duvarı gibi savunma hattı), hedefi olan asker (yakın dövüş), kaçan ve ölü asker. Bu sınıflandırma ayrıca 6 denetimle sınanır.
  - Geçiş süresi: Bütün merkezler vardıktan sonra her askerin yuvasına 1,5 m içinde olduğu ilk an (başlangıçtan saniye).
  - Ek denetimler: Kapsül yarıçapı 0,35 m ve çarpışma katmanı açık kalır. Bir adımda 0,6 m'den fazla yer değiştirme yoktur (ışınlama yok). Sur gövdesinin içinde canlı asker yoktur. Dost kaybı yoktur. Açık arazide iki kip birebir aynı konum sağlaması verir.

| Senaryo | İlerleyemeyen (önce → sonra) | En çok takılan | Geçiş süresi |
|---|---|---|---|
| Açık arazi, karşı karşıya 48 + 48 | 0/96 → 0/96 | 0 → 0 | 24,0 → 24,0 sn |
| Açık arazi, dik kesişme 48 + 48 (biri kalkan duvarı) | 0/96 → 0/96 | 1 → 1 | 45,2 → 45,2 sn |
| Kale kapısı, eksenden 24 | 8/24 → 0/24 | 8 → 6 | geçemedi → 25,5 sn |
| Kale kapısı, 9 m yandan 24 | 12/24 → 0/24 | 13 → 6 | geçemedi → 27,2 sn |
| Kale kapısı, 21 m yandan 24 | 21/24 → 0/24 | 21 → 6 | geçemedi → 32,5 sn |

- Doğrulanan nedenler (eski koşuda takılanların yerleri `TAKILMA_IZ=1` ile yazılır):
  1. Hedefi olmayan saftaki asker yuvasına `_yuvaya_git` ile düz çizgide yürüyordu. Yuva surun ardına geçince yan sıralar kapı kulelerinin ön yüzüne (x = ±4, z = -22,25) ve sur yüzüne (z = -24,65) dayanıp kalıyordu. `Dunya.kusatma_yolu` yalnız hedefle dövüşte kullanılıyordu. Yeni `Asker._sur_yolu` bu yolu yuva için de kullanıyor. Dışarıdan kapıya gelen asker önce kule cebinden ve rampa ayaklarının önüne çıkıyor, sonra kapı şeridine (±2,6 m) giriyor. İçeriden çıkış ve gedik yolu `kusatma_yolu` ile aynı.
  2. Merdiven ve kuşatma kulesi rampalarının altı boş. Çarpışma yalnız rampa levhası ve 0,3 m aşağıdan başlayan siperlerden oluşuyor. Düz yürüyen asker rampanın altına giriyor ve alçalan tavana sıkışıyordu (y = 0, z = -21,45). Rampanın altındaki yerdeki asker artık yana çıkıyor.
  3. Rampaya çıkmış asker siper boyunca kayıyordu (merkez eksenden 0,85 m). Mazgal çarpışma aralığı ±1,1 m olduğu için merkezin en çok 0,75 m'de kalması gerekiyordu. Asker 0,1 m'lik köşeye takılıyordu. Yuvası surun ardındaki asker mazgal aralığına ortalanarak çıkıyor. Geometri değiştirilmedi, kuşatma kulesi testi aynı 47 denetimle geçiyor.
- Kapsam dışı bırakılanlar: Sur üstündeki asker (taraf 1, sur muhafızları), kapı kapalıyken yalnız merdiven kalan yol ve hedefle dövüşteki yol eski davranışta. Açık arazide (`Dunya.kusatma == ""`) yeni kod ilk satırda döner.
- Tanı kipi: `-- --meydan=200 [--kusatma] [--duzeltme=kapali]`. Gerçek ana sahnede bütün gruplara İlerle emri verilir, savaş sürerken her fizik adımında takılan yaya sayılır. Vuruş ve sersemleme durumundaki, hedefi menzil içindeki ve savaş bittikten sonraki askerler sayılmaz.
  - Açık arazi, 200 katılımcı, tohum 10030: Önce ve sonra aynı. 840 adımda ortalama 0,09, en çok 10 takılan asker. Doruk yalnız birkaç adım sürüyor.
  - Kuşatma (kurulum 46 katılımcı veriyor), kapı koçbaşı hesabıyla açık: Önce ortalama 4,25 ve en çok 11, sonra ortalama 4,84 ve en çok 15 takılan asker. Takılanların tamamına yakını (55'te 54) Saldır emrinde hedefe yürüyen asker, yani bu düzeltmenin kapsamı dışında. Erken İlerle hareketi değiştiği için kalabalığın dağılımı da değişiyor.
  - Kalan neden: Bu askerlerin hedefi kapı kemerinin üstündeki sur muhafızları (x ≈ ±3, y = 5). Kemer iki yanda 7,5 m yüksek kapı kuleleriyle kapalı. Yandaki sur yolundan, avludan ya da merdivenden kemere ulaşılamıyor. Askerler kule rampasında ve kapı kulesinin yanında (x ≈ 6,8, y = 5) birikiyor. Hedef seçiminin değişmesi ya da kemere geçit açılması oynanış kararı gerektirdiği için dokunulmadı.

### Önce/sonra kare süresi

Godot 4.8.stable, Linux başsız mod, 4 sanal çekirdekli bulut sunucusu, `--fixed-fps 60 araclar/performans_test.tscn -- --katilimci=100,150,200 --isinma=180 --olcum=600 --tohum=10010 --iz`. 17a1cf3 (önce) ve bu dal (sonra) ayrı ve aynı biçimde içe aktarılmış iki çalışma kopyasından, dönüşümlü dört kez koşuldu. Değerler dört koşunun medyanıdır.

| Katılımcı | Medyan (ms) | p95 (ms) | p95 aralığı (ms) | Fizik adımlı kare medyan / p95 (ms) | Adımsız kare medyan / p95 (ms) |
|---|---|---|---|---|---|
| 100 | 10,418 → 11,020 | 18,312 → 20,761 | 16,2–19,1 → 17,8–22,5 | 13,248 / 19,432 → 14,619 / 22,361 | 5,995 / 8,849 → 6,765 / 10,394 |
| 150 | 15,518 → 16,197 | 29,221 → 28,949 | 26,6–31,4 → 27,9–31,2 | 22,184 / 30,401 → 21,608 / 30,879 | 9,084 / 13,035 → 9,002 / 13,134 |
| 200 | 23,119 → 23,040 | 41,432 → 38,012 | 34,7–43,8 → 35,8–40,8 | 29,889 / 44,322 → 30,145 / 42,635 | 11,993 / 17,462 → 12,052 / 17,099 |

- Sekiz koşunun hepsinde üç senaryonun oynanış izi önce ve sonra birebir aynı. Açık arazide yeni kod çalışmıyor, farklar sunucu gürültüsü. 100 kişide fark fizik adımı olmayan karelerde de aynı yönde, bu karelerde değişen kod hiç çalışmıyor. 200 kişide fark ters yönde.
- İlk deneme kopyaları farklı dizinlerden (biri ana çalışma dizini) koşulmuştu. Sonra kopyası her ölçüde 0,3–3 ms yavaş çıktı, fark adımsız karelerde de vardı. Bu yüzden iki kopya da aynı biçimde kurularak ölçüm yinelendi ve tabloya bu yineleme yazıldı.
- Kuşatmada yeni yolun maliyeti ayrıca ölçülmedi. Yalnız hedefsiz ve yuvası surun öbür yanındaki askerde birkaç karşılaştırma ve en çok dört merdiven denetimi ekliyor. Dizi ayırmıyor.

### Sınırlamalar

- Sonuçlar sunucu CPU'sunda başsız ölçümdür. GPU ve telefon FPS ölçülmedi. Fiziksel cihaz sonucu yoktur.
- Açık arazide kesişen dost birliklerde takılma bu tohumlarla görülmedi. Dar ağaç kümeleri ve engebeli arazi denenmedi.
- Hücum planı 0'daki `hud.gd:704` triangulation hatası tabanda da var. HUD işi PR #23'te.

## 0.39 hazırlığı · Sancak ve plan

PR #23 (102a171) kamera düzlemine yakın, ekran dışındaki sancak çokgenini çizimden önce eliyor. 23/23 denetim geçti. PLAN_1_0.md yeni geliştirme sırasını belirler.

## 0.39 hazırlığı · Sur mevzileri ve rampa seçimi

- Kapı kemeri, kule gövdeleri ve gedik dışında sıra başına 36 sabit mevzi var. Kayıplar farklı sur parçaları arasında kaymaya yol açmaz. Fazla piyade ve okçular avluda kalır.
- İlk 75 garnizon denetiminden 21'i eski yerleşim ve rotada başarısızdı. Yerleşim ve merdiven düzeltmesiyle tümü geçti. Bu aşamada ızgara 13.837, ceset 25, sancak 23 ve takılma 41 denetimi geçti. Üç geçitte ilerleyemeyenler 8, 12 ve 21 kişiden sıfıra indi.
- İkinci aşamada ayrık sur hedeflerinin puanına yol maliyeti eklendi. Piyade önce kendi rampasına iner, çıkarken mazgalda ortalanır. Godot 4.8 başsız, sabit 60 adımlı çalıştırmada genişletilen garnizon 114, gedik 21, kuşatma kulesi 47, koçbaşı 15, mobil 19, meydan 774 denetimi ve hedef testi geçti.
- Aynı 10030 tohumlu tek tanı koşusu için `godot --headless --fixed-fps 60 araclar/takilma_test.tscn -- --meydan=50 --kusatma` kullanıldı. Gerçek başlangıç sayısı 46. İlk düzenlemede 1800 fizik adımında eşzamanlı takılan asker ortalaması 4,84, tepe 11. İkinci düzenlemede savaş 1501 adımda sona erdi, ortalama 0,28, tepe 8. Süreler farklı. Geçici yığılmalar bitmedi. Birden fazla tohum ve daha büyük garnizonlarla yeniden incele. Bunlar cihaz FPS ölçümleri değildir.

## 0.39 hazırlığı · Yakın dövüş ve mobil grafik profilleri

- OC-0031, PR #26. Görsel ilerleme savaşçının evre süresini izliyor. Basılı kılıç tepeyi aşmıyor. Darbe ve toparlanma testlerine 45 FPS zaman adımı eklendi. 30/45/60 zaman adımlarında 585 saldırı döngüsü, kaçırılan temas karesi yok. Binicinin görüş dışı aralığı 8 yerine 4 olduğundan tekrar görünürken üç kare bekleyebiliyordu. Ek testte düzeltme sonrası en uzun bekleme sıfır kare.
- Ayarlar → Grafik profili ile Pil tasarrufu, Dengeli, Akıcı ve Ultra seçiliyor. Sınırlar sırasıyla 30/45/60/60. Bunlar hedeflerdir. İlk üçünde dinamik çözünürlük var. Elle ayar değiştirince eşleşmeyen profil Özel olur. Eski kayıtlarda 2 değeri 60 FPS olarak korundu. Ordu büyüklüğü, ses ve kontroller değişmez.
- Godot 4.8 başsız, ayrı veri dizinleriyle temas_animasyon, animasyon, duello, mobil, meydan, profil, menu, joystick, kritik ve talim testleri. Fiziksel cihazda ısı, pil ve kare süresi ölçülmedi.

## 0.39 hazırlığı · Arka plana geçiş

Odak kaybı veya uygulamanın askıya alınması işlenmemiş taktik, grup, emir, düzen, asker devralma, nara ve panel isteklerini temizler. Geçici kare sınırı 15 olur. Dinamik ölçek örneklemesi durur. Her iki durum da sona erdiğinde güncel oyuncu tercihi geri gelir ve iki saniye beklenerek ölçüm yeniden başlar. Oyuncunun ayar dosyasına geçici sınır yazılmaz.

Yeni bildirim testleri önce mobilde 6 ve profilde 3 hata verdi. Düzeltmeden sonra Godot 4.8 başsız kipte mobil 25/25, profil 55/55, joystick 51/51, menü 8/8, talim 10/10. Gerçek telefon pil tüketimi ve ısı ölçülmedi.

## 0.39 hazırlığı · OC-0031 öncesi ve sonrası

Godot 4.8 Linux başsız kipte aynı sunucuda sırasıyla 562d905, 072dd0d, 072dd0d, 562d905 çalıştırıldı. Her birinde 50, 100, 150, 200 ve deneysel 250 katılımcı. Komut `godot --headless --fixed-fps 60 araclar/performans_test.tscn -- --katilimci=50,100,150,200,250 --isinma=120 --olcum=360 --tohum=10010 --iz`. Her boyutta 360 örnek ve dört koşuda aynı son oynanış izi. Aşağıdaki her hücre medyan / p95 CPU kare süresi (ms).

| Katılımcı | Önce 1 | Önce 2 | Sonra 1 | Sonra 2 |
|---|---|---|---|---|
| 50 | 7.556 / 14.354 | 8.019 / 14.145 | 6.473 / 11.273 | 7.989 / 18.605 |
| 100 | 13.525 / 32.229 | 17.452 / 31.224 | 11.292 / 19.342 | 11.997 / 21.581 |
| 150 | 19.133 / 36.493 | 28.807 / 61.143 | 24.847 / 43.592 | 18.147 / 44.924 |
| 200 | 20.399 / 39.009 | 29.533 / 65.557 | 22.292 / 39.547 | 26.350 / 69.170 |
| 250 | 30.420 / 66.623 | 33.398 / 47.740 | 30.729 / 65.310 | 34.607 / 65.813 |

Aynı sütun sırasında süreç tepe RSS (KiB) 317592, 317544, 317904, 318116. Senaryo sonlarında okunan en yüksek Godot statik belleği (MiB) 262.99, 262.99, 263.39, 263.39. Sunucudaki yük değişti, ikinci yeni sürüm koşusu kısmen diğer testlerle çakıştı. İki tekrarla hızlanma veya yavaşlamanın nedenini ayırmak mümkün değil. 150 ve 200 için uzun kareleri yalıtılmış tekrarlarla yeniden incele. Bu ölçüm arka plan düzenlemesi ve ok havuzu öncesine ait. Telefon, GPU ve uzun süreli bellek sonucu değildir.

## 0.39 hazırlığı · OC-0032 ve savaş hazırlığı

- PR #27 sınırlı havuzu savaş kökünde tutar. Codex düzeltmesi silme sırasındaki geçerli düğümün yeniden seçilmesini önledi. Yeniden atışta fiziksel ara konum geçmişi sıfırlanıyor. Godot 4.8 başsız ok_havuzu testi 101/101 geçti.
- 12.000 atışta yeni ok sayısı 12.000 → 4.928. İki 200 kişilik savaşta 563 → 306, 257 yeniden kullanım, havuz kapalı/açık oyun izleri aynı. Son statik bellek 64.256 → 64.596 KiB. Tek koşuda p95 27,64 → 41,66 ms oldu, önceki koşuda 28,86 → 26,78 ms idi. Sunucuda eşzamanlı testler çalıştığı için güvenilir kare süresi kazanımı gösterilmedi.
- Başlangıçta beş modeli mevcut bekleme süresine yaydık. 60 sabit zaman adımında hazırlık 37 kare kaldı, tek karede kurulan asker modeli tepe sayısı 5 → 1. isitma, talim (10) ve menu (8) geçti. GPU derleme süresi ve cihaz FPS değeri ölçülmedi.

## 0.39.0 · Dayanıklılık ve savaş geçişi

- İlk uzun koşuda 44. savaş sonrasında iki motor hatası çıktı. Önceki sahneden ayrılmış bir gövdenin gecikmeli kan efekti yeni savaşta çalışabiliyordu. Artık ses ve efekt için ölüm durumu, sahne üyeliği ve efekt kökü doğrulanıyor. Geçiş testinde taşan efekt 1 → 0, normal efekt 1 → 1.
- Godot 4.8 Linux başsız `--fixed-fps 30 araclar/dayaniklilik_test.tscn -- --uzun` ile 12 katılımcılı art arda 49 savaşın 49'u sonuçlandı. 1.809,1 saniye simülasyon, 0 hata. Tanılama günlüğü de temiz. Statik bellek ilk tur 223.827.642, 20. tur 233.775.598, 49. tur 233.714.796 bayt. Başlangıçtan sonra artış var. Son 30 turda sürekli yükselme görülmedi. En uzun ordu kurulumu 63,377 ms. Ayrı 32 katılımcılı kısa test 10 kez 16 saniye sonra orduyu yeniden başlattı. Her iki testte önceki kökler ve boş oklar temizlendi.
- Ok havuzunun eklendiği sürüm ile bce5224 aynı sunucuda önce/sonra/sonra/önce sırasıyla çalıştırıldı. Her boyutta 120 ısınma ve 360 ölçüm karesi, tohum 10010, sabit 60, tüm son oyun izleri aynı. Aşağıda medyan / p95 CPU kare süresi (ms). Arka planda başka testler de çalıştı.

| Katılımcı | Önce 1 | Önce 2 | Sonra 1 | Sonra 2 |
|---|---|---|---|---|
| 50 | 5.608 / 8.189 | 6.565 / 9.563 | 7.246 / 13.811 | 6.370 / 8.277 |
| 100 | 10.754 / 14.608 | 9.508 / 16.275 | 13.226 / 23.911 | 11.350 / 15.001 |
| 150 | 15.817 / 22.788 | 18.874 / 27.142 | 18.011 / 27.569 | 27.348 / 34.670 |
| 200 | 23.489 / 47.311 | 24.986 / 32.961 | 27.441 / 57.101 | 32.049 / 50.712 |
| 250 | 31.678 / 53.912 | 31.513 / 42.226 | 26.729 / 69.409 | 31.065 / 40.726 |

Aynı sütun sırasında tepe RSS (KiB) 317892, 317940, 318128, 317980. Senaryo sonlarındaki en yüksek Godot statik belleği (MiB) 263.4, 263.4, 263.52, 263.52. 150 ve 200 katılımcıda yüksek p95 kaldı. Fiziksel telefon, GPU, ısı ve pil ölçümü yok.

- Diğer testler durduktan sonra yalnız 200 kişilik senaryoda aynı komutla iki ek tekrar yapıldı. Önce medyan / p95 (ms) 22,192 / 28,526 ve 24,675 / 35,066. Sonra 22,910 / 35,241 ve 21,970 / 29,045. Dört iz aynı, p95 değerleri örtüşüyor. Ok oluşturma sayısındaki düşüşü genel FPS artışı sayma.
- 0.39 geliştirme sürecinde 51 başsız test sahnesi çalıştı. 45 standart sahne, üç planla hücum, ısıtma, ok havuzu, performans, ölüm geçişi ve dayanıklılık başarılı. Son geçiş düzeltmesinden sonra ölüm geçişi, ısıtma, menü, düello, mobil, meydan, kritik, profil ve dayanıklılık ayrıca tekrarlandı. Görsel inceleme araçları at, manzara ve poz bu sayıya dahil değil. Yayın yapılmadı.

## 0.40 hazırlığı · Yakın dövüşte erişim

Yatay yön seçimi korunuyor. İki gövdenin temas yüksekliği arasındaki üç boyutlu mesafe, silah veya tekme erişimiyle karşılaştırılıyor. Yalnızca isabet anında, daha iyi adaylar için fizik dünyasının birinci katmanında ışın sorgusu yapılıyor. Aradaki karakterler sorgudan çıkarılıyor. Duvar arkasındaki hedefi eledikten sonra erişilebilir diğer adaylar değerlendiriliyor. Bu kontrol silahın tüm savurma yayını modellemiyor.

İlk 10 erişim denetiminden altısı hatalıydı. Godot 4.8 başsız düzeltme sonrası genişletilmiş erişim 12/12, düello 25/25, talim 10/10, hedef, kritik 2045/2045, meydan 774/774 ve garnizon 114/114 geçti. 0.40 henüz tamamlanmadı. OC-0033 teslimi ve cihaz ölçümü bekliyor.

## 0.40 hazırlığı · OC-0033 ve yaya saldırıları

PR #28 içindeki saf silah hesabı oyuncu ve asker için ortak sınıf seçimine bağlandı. Saldırı hazırlığı, vuruş ve toparlanmada mevcut yürüme katsayısı kılıçta 1,10, baltada 0,90, mızrakta 1,00, iki ellide 0,75 ile çarpılıyor. Yaya isabetinde saldıranın hedefe doğru yatay hızı ve menzile göre uzaklığı kullanılıyor. Yanal hareket ve düşüş hızından ek güç gelmiyor. Tekme, doğru blok ve canlı binek içeren temaslar bu hasar hesabına girmiyor.

Godot 4.8 başsız testinde iki metre mesafede mızrak dürtüşü sabitken 27, 1,6 m/sn yaklaşırken 31,05, aynı hızla çekilirken 24,3 hasar verdi. Silah dengesi 321, silah teması 12, erişim 12, düello 25, kritik 2045, mobil 25, talim 10, meydan 774 ve garnizon 114 denetimden hatasız geçti. Fiziksel telefon testi yapılmadı.

Hedef taraması ve 10 yeniden kurulum testi de geçti. Kısa dayanıklılık koşusunda 160 saniye simüle edildi, süre içinde sonuçlanan savaş yok.

## 0.40 hazırlığı · Bölgesel hasar

Yaya dövüşünde baş, gövde, kol ve bacak çarpanları sırasıyla 1,15, 1,00, 0,90 ve 0,80. Eski tepe bonusu başa taşındı ve tek kez uygulanıyor. Önden yan kesişler kolu, arkadan aynı yükseklikteki kesişler gövdeyi buluyor. Dürtüşte önceki 0,90 katsayısı korunuyor. Yükseklik tahmini saldırı yönünü ve iki savaşçı arasındaki kot farkının yarısını kullanıyor. İskelet çarpışması ölçülmüyor. Engel sorgusu ve kan efekti aynı temas yüksekliğini kullanıyor. Tekme ve binek için ayrı kurallar korunuyor.

Yeni sekiz düello senaryosunun beşi önceki kodda başarısızdı. Değişiklik sonrası 1,30 m duvar gövdeye dürtüşü keserken tepe darbesi başa ulaştı. Fiziksel cihazda denenmedi.

Godot 4.8 başsız testlerinde düello 33, genişletilmiş erişim 14, silah teması 12, kritik 2045, talim 10, meydan 774 ve garnizon 114 kontrolü geçti. Toplam 3002 kontrol, sıfır hata.

## 0.40 hazırlığı · Topuz, kalkan ve bölgesel zırh

Topuz beşinci yakın dövüş seçeneği oldu. Önceki dört kayıt indisi aynı kaldı. Kampanyada tek el becerisi ve mevcut tek el ekipmanı kullanılıyor. Seçim yeni bir envanter eşyası oluşturmuyor. Altı kanatlı model tek ağda birleştiriliyor. Ayarlarda beş düğme yerine açılır liste kullanılıyor.

Yaya savaşında eski can bonusu korundu. Takılı zırhın kademesine göre ek koruma gövdede en fazla %14, başta %12, kolda %8, bacakta %9. Şövalye modelindeki piyadeye sabit koruma verildi. Topuz bu ek korumanın %75’ini, mızrak dürtüşü %25’ini aşıyor. Doğru yöndeki blokta topuzun dayanıklılık ve kalkan yükü normalin 1,3 katı, baltanın 1,4 katı. Bunlar ilk denge değerleri.

Godot 4.8 başsız testleri, sabit 60 adım. Zırh 16, profil 57, erişim 14, talim 10, mobil 25, silah dengesi 383, düello 33, silah teması 12, menü 8, kimlik 15, meydan 774 ve garnizon 114. Toplam 1449 kontrol geçti. İlk zırh testinde model silinirken başsız sürücü iki boş malzeme hatası verdi. Test sahnesi malzemeleri silme tamamlanana kadar tutunca temiz geçti. Telefonda görüntü ve denge doğrulanmadı.

## 0.40 hazırlığı · Kargı, mızrak savunması ve karşılık

Kargı basılı tutulan saldırıda en yakın erişilebilir düşmana saplanıyor. Aynı kaldırışla ikinci düşmana vurulamıyor ve animasyon isabet karesinde yeniden hasar vermiyor. Parmak bırakıldığında normal saldırı korunuyor. Çiğneme ve kargı için engel denetimi eklendi. Mızrak savunmasında zırhlı at ve binici hasarı ayrı sınandı. Gardın yedi birimlik yükü karşılayabildiği eşik, 15 dayanıklılıkta zamanlı savuşturma ve 1,1 saniyelik karşılık süresi denetlendi. Sersemleme kalan karşılık fırsatını iptal ediyor.

İlk 11 süvari kontrolünde 6 hata, genişletilmiş düelloda 1 hata bulundu. Godot 4.8 başsız düzeltme sonrası süvari 14, düello 44, silah teması 12, zırh 16, erişim 14, talim 10, meydan 774, garnizon 114, mobil 25 ve joystick 51 kontrolü ile hedef taraması geçti. Telefon testi yapılmadı.

Süvarinin kanat hücumu senaryosunda (--plan=2) 902 karede temas görüldü. Konum, savrulma, dayanıklılık, kalkan ve karşılık süresi kontrolleri geçti.

## 0.40.0 · Yakın dövüş ve darbe göstergeleri

Ayarlar menüsünde kan, kıvılcım ve hasarın geldiği yön ayrı kapatılabiliyor. Kan ve kıvılcım kapatılınca mevcut parçacıklar ve ilgili izler temizleniyor. Önceki ayarlar korunuyor, yeni seçenekler varsayılan olarak açık. Titreşim, ses ve kamera sarsıntısı bağımsız kalıyor. Son darbenin geldiği yön 0,85 saniye boyunca nişangâh çevresinde turuncu bir yay ve okla işaretleniyor. İşaret kamera dönüşünü izliyor. Düşme gibi kaynaksız hasarda görünmüyor.

İlk testte ön ve arka yönler ters çıktığı için 17 kontrolden 4'ü başarısız oldu. Düzeltme ve çeyrek dönüş senaryosu sonrası 18/18 geçti. Godot 4.8 başsız ortamda 60 sabit adım kullanıldı. Bu sonuçlar telefon performansı, titreşim veya ekrandaki görünüm hakkında ölçüm sağlamaz.

Tekrarlar hariç 18 sahnede 6615 denetim geçti. Darbe, profil, düello, süvari, silah teması, zırh, talim, meydan, garnizon, erişim, kritik, silah dengesi, mobil, joystick, menü, ses dengesi, ses havuzu ve ok havuzu sınandı. Havuz açık ve kapalı iken 200 katılımcılı iki savaşın izleri eşleşti. 12000 atışta havuz 7072 oku yeniden kullandı.

## 0.41 hazırlığı · Ok uçuşu ve nefes

Kampanya savaşının başında biyom ve altı saatlik hava dilimine göre yatay ivme seçiliyor. Hızlı savaş sakin kalıyor. Okun konumu adım ortası hızıyla hesaplanıyor. Oyuncunun nişan yardımı ve yaya veya atlı okçuların beceriye bağlı telafisi rüzgârı hesaba katıyor. HUD yan ivmeyi gösteriyor. Havuzdan çekilen ok yeni savaşın ivmesini alıyor.

Yay tam gerildiğinde NEFES düğmesini basılı tutmak nişan yardımındaki sapmayı %55 azaltıyor ve uzun bekleme titremesini bastırıyor. Saniyede 12 dayanıklılık harcıyor. Her gerişte toplam iki saniye kullanılabiliyor. Yorgun savaşçı nefes tutamıyor. Erken bırakma veya dokunuş iptali ok harcamıyor.

Godot 4.8 başsız rüzgâr 330, nefes 9 ve gerçek savaş sahnesinde ok atışı 4 kontrol geçti. 30, 60 ve 120 fizik adımında bir saniyelik sentetik uçuşta 50 m ileri, 1 m yana ve 4,9 m aşağı hareket doğrulandı. Mobil, joystick, menü, hedef, talim, darbe ve meydan regresyonları geçti. Cihaz testi yapılmadı.

Ok havuzu 101/101 geçti. İki 200 katılımcılı savaşta toplam 521 atışın 229 tanesi havuzdan kullanıldı, havuz açık ve kapalı savaş izleri eşleşti. Başsız koşuda medyan/p95 süreleri kapalı 19,595/32,211 ms, açık 19,141/29,958 ms. Bu tek karşılaştırma telefonda performans garantisi vermez.

### 0.41 hazırlığı · Atış hattı ve OC-0034

Okun önce değdiği asker, kalkan veya duvar hesaba katılıyor. Dost ateşi isteğe bağlı ve eski kayıtlarda kapalı. Yayalar erişebildikleri mühimmatı kapasiteye kadar topluyor. #29 ile dokuz menzilli silahın denge verileri eklendi.

Godot 4.8 başsız ilk dört senaryonun üçünde hata tekrarlandı. Düzeltme sonrası atış hattı 19, menzil dengesi 382, silah dengesi 383, ok sahası 4, rüzgâr 330, nefes 9, erişim 14, süvari 14, düello 44, talim 10, meydan 774 ve garnizon 114 kontrolde hata yok. Telefon ölçümü yapılmadı.

### 0.41 hazırlığı · Menzilli silah seçimi

Ayarlarda seçilen silah sonraki savaşta etkinleşir. Beş yay, iki arbalet, cirit ve fırlatma baltasının hız, sapma, rüzgâr, hasar, hazırlanma süresi ve kapasitesi ayrı. At üstünde kısa yay, kompozit yay ve cirit kullanılabilir. Yerdeki mühimmat yalnız uyumlu türde toplanır. Eski ayarlar kısa yayla açılır.

Godot 4.8 başsız menzil oyun 105/105 ve profil 59/59 geçti. Önceki atış hattı aşamasında ok havuzu 101/101 geçti. Dokunmatik giriş testte simüle edildi. Yeni modeller mevcut atış animasyonunu kullanıyor, eldeki duruş ve telefon ekranı ayrıca incelenmeli.

### 0.41 hazırlığı · Yapay zekâ atış hattı

Okçular menzil içindeki en iyi dört adayı değerlendirir, düşman okçularına ve atlılara öncelik verir, kaçan düşmana önceliği düşürür. Tahmini parabol dört parça üzerinden sorgulanır. Duvar ve dost askerin gövdesi hat üzerindeyse açık hedef seçilir; atış öncesi gerçek ilk hızla tekrar denetlenir. Godot 4.8 başsız okçu hedef 8, atış hattı 19, menzil oyun 105 kontrolde hata yok. Yaklaşık hat kontrolü, aday sınırı ve gerçek cihaz performansı ayrıca değerlendirilmelidir.

## 0.41.0 · Menzilli savaş

Godot 4.8 başsız son regresyon: okçu hedef 8, atış hattı 19, menzil oyun 105, profil 59, menzil dengesi 382, silah dengesi 383, rüzgâr 330, nefes 9, ok sahası 4, erişim 14, süvari 14, düello 44, talim 10, meydan 774, garnizon 114, ok havuzu 101. Hata yok. Havuzlu ve havuzsuz savaşlarda 436 atış, yeni ok sayısı 436→217, iki ardışık savaşın oyun izleri aynı. Başsız test ortamında kare medyanı 20,913→21,423 ms, p95 31,513→32,740 ms; bu değişken süreler telefon sonucu veya performans iyileşmesi kanıtı değildir. Silah duruşları, dokunma hissi ve gerçek cihaz ölçümü ayrıca gerekli. Mağaza veya web yayını yapılmadı.

### 0.42 hazırlığı · Binek sürüşü

Atın kendi dayanıklılığı var. Dörtnalda tüketilir, düşük hızda ve boşta toparlanır. İnme ve tekrar binmede korunur. Yorgunluk, yaralanma, yokuş ve kampanyadaki yağmurdan oluşan çamur hız kapasitesini etkiler. Oyuncu ve yapay zekâ ortak hesap kullanır; HUD dayanıklılığı gösterir. Ölüyken toparlanma ve uzaktan binme engellendi. Godot 4.8 başsız binek sürüşü 17, süvari 14, menzil oyun 105, atış hattı 19, rüzgâr 330, komutan 39 ve hava 19432 kontrolde hata yok. OC-0035 denge profilleri aktarımı başarılı, teslim bekleniyor. Gerçek telefon testi yapılmadı.

## 0.42.0 · Binekler

#30 OC-0035 teslimi incelendi. Claude 4.4.1 testinin ardından 4.8 ile 294/294 doğrulandı. On binek seçimi ayarlarda kaydedilir; hız, ivme, dönüş, sağlık, dayanıklılık, çamur/yokuş ve zırh değerleri gerçek oyuncu atına uygulanır. Ağır süvari, hafif süvari ve atlı okçu rolüne göre profiller; AI yorgunken %15 altında dinlenmeye başlar, %45 üstünde normal sürüşe döner, kaçışa öncelik verir. Ölü ata binilemez; yeniden binişte dayanıklılık korunur. Mevcut çarpma ve mızrak karşılığı korunur. Binek sürüşü 56, binek dengesi 294, profil 61, süvari 14, menzil oyun 105, atış hattı 19, komutan 39, hava 19432, meydan 774 ve garnizon 114 kontrolde hata yok. Gerçek telefonda sürüş hissi, model duruşları ve performans doğrulanmadı. Yayın yapılmadı.

### 0.43 hazırlığı · Yaralı piyade geri çekilmesi

Serbest piyade canı %28 ve altındayken beş metre içindeki aktif düşmanlardan uzaklaşmaya çalışır. Yaklaşık iki saniyelik geri çekilme ve sekiz saniye yeniden deneme aralığı vardır. Kaçan ya da ölü asker, kuşatma, koçbaşı, turnuva, eğitim ve düzen emirleri etkilenmez. Godot 4.8 başsız yaralı çekilme 7/7, düello 44/44, komutan 39/39, meydan 774/774 ve garnizon 114/114 geçti. OC-0036 beş zorluk profili aktarımı başarılı, teslim bekleniyor.

## 0.43.0 · Savaş yapay zekâsı

#31 OC-0036 beş zorluk profili Godot 4.8 ile doğrulandı. Oyuncu ayarlarından yeni savaş için seçilir; düşman piyade, okçu, süvari ve komutanın tepki, blok, isabet, saldırganlık, tehdit ve moral kaybı değişir. Müttefik, eğitim ve turnuva dengesi korunur. Yaralı piyade ve atlı kısa taktik çekilme sonrası yeniden hücuma döner, yaralı okçu daha mesafeli davranır. Düşmanın bir lideri var; kaybında moral sarsılır. Düşmana isabet, savaş içinde en fazla 10 tecrübe basamağı ve +0,06 beceri sağlar. Katlar arası yatay itiş önlendi, kalabalık itişi sınırlandı. Başsız zorluk dengesi 109, zeka oyun 26, profil 63, komutan 96, yaralı çekilme 7, düello 44, okçu hedef 8, binek sürüşü 56, meydan 774 ve garnizon 114 kontrolde hata yok. Fiziksel cihaz performansı ve zorluk hissi doğrulanmadı; yayın yapılmadı.

### 0.44 hazırlığı · Ek emirler ve mobil sayfalama

Mobil komut panelindeki sayfa düğmesi dört temel emre çekilme, toplanma, yavaş ve hızlı ilerleme ekler. Klavyede Page Down ile sayfa değişir. Seçili grup emri alır; yeni temel emir veya otomatik hücum hız çarpanını sıfırlar. Sur üzerindeki birimler yeni yer değiştirme emirlerinden korunur. Godot 4.8 başsız komutan 105, mobil 28 ve meydan 774 kontrolde hata yok. 0.43 kat farkı düzeltmesine göre eski mobil testin beklentisi güncellendi, aynı katta itiş ayrıca sınandı. OC-0037 aktarımı başarılı, teslim bekleniyor. 0.44 henüz tamamlanmadı, fiziksel telefon denemesi yapılmadı.


### 0.44 hazırlığı · 20 emir ve 12 düzen

OC-0037 (PR #32) saf geometri teslimi oyun içi birlik düzenlerine bağlandı. Çember, kare, hilal, kaplumbağa, mızrak, bölme ve sütun mevcut beş düzene eklendi. Sur yuvaları korunur; kaplumbağa piyadede kalkan davranışı kullanır. Odaklanma, kanatlar, okçu koruma, mevzi, savunma, açık ilerleme, yedek, ok hattı, kuşatma, koruma ve yönelme komutları beş sayfalı panelden erişilebilir. Odak hedefi geçersizleştiğinde normal hedef seçimi devam eder. Godot 4.8 başsız geometri 74.474, düzen 4.618, komutan 124, mobil 34, meydan 774 ve garnizon 114 denetimde hata yok. Üstten sürükleme ve isteğe bağlı yavaşlatma henüz açık; 0.44 sürümü tamamlanmadı. Fiziksel cihaz doğrulaması, derleme ve yayın yok.


### 0.44.0 · Canlı taktik haritası

Savaş sırasında Harita düğmesi veya M ile kuzey-yukarı görünüm açılır. Müttefik birliği işaretinden veya listesinden seç; sürükleme hedefini gösterir, bıraktığında yalnız seçili birlik yerinde tut/mevzi emri alır. Asker ışınlanmaz; merkez için saha ve engel kontrolü yapılır, yuvaların yürüyüşünü mevcut fizik yürütür. Sur birliği, ölü/kaçmış birlik, turnuva ve bitmiş savaş korunur. İptal, ikinci parmak ve geçersiz hedef emri değiştirmez. Harita isteğe bağlı 0,35 zaman ölçeği kullanır; ayar kaydedilir. Darbe yavaşlatmasıyla tek zaman ölçeği sahibi kullanılır; kapanma, odak kaybı, ölüm, yeniden başlatma ve savaş sonu normal hızı geri getirir. Godot 4.8 başsız taktik harita 39, mobil 34, komutan 124, meydan 774, garnizon 114 kontrolde hata yok. Önceki kayıt 20 emir ve 12 düzeni doğruladı. Fiziksel telefon, gerçek dokunma hissi, görsel kalite ve FPS doğrulanmadı; derleme/yayın yapılmadı.


### 0.45 hazırlığı · Arazi profili

0.44.0 doğrulanan bfdf48e1c14c610e114e4c662752aea25017a6c1 üzerinden codex/0.45-arazi açıldı. OC-0038 çiftlik/harabe modülü Claude'a iletildi, köprü push 50722106007 başarılı; teslim bekleniyor. Saf AraziProfili modülü altı biyom için tohumlu yan akarsu, yatak, su sınırı, köprü ve patika geometrisi sağlar. Savaş merkezi, turnuva, kale ve vitrin korunur. Godot 4.8 başsız 3.785 denetim geçti. Zemin, fizik, su ve çevreye entegrasyon sonraki açık iş; 0.45 bitmedi. Telefon, derleme ve yayın yok.


### 0.45.0 · Canlı arazi ve çevre

OC-0038 (PR #33) çiftlik/harabe görsel modülü incelenip sekiz biyomda Dunya'ya eklendi. Yerleşim başına MultiMesh grubu ve yerel LOD merkezi; test amaçlı dönüşüm kopyaları sahneden çıkarıldı. Altı biyomda sığ yan akarsu, aynı profil üzerinden zemin örgüsü ve HeightMapShape3D, zeminle aynı üst seviyede çarpışmalı ahşap köprü ve tek mesh su yüzeyi. Gerçek ray ve yürüyen kapsül ile köprü geçişi sınandı. Patika, kıyı sazları, bitki/taşların su/yerleşim ve yol ayak izinden çıkarılması, kaya/kütük gruplarının bölgesel mesafe sınırı ve taktik haritada yol/su/köprü. Açık kampanya savaşları beş birimlik harita hücresinden sabit tohum alır; hızlı savaş, kuşatma, turnuva ve vitrin korunur. Godot 4.8 başsız arazi profili 3.788, dekor 8.722, arazi sahnesi 552, taktik harita 39, komutan 124, meydan 774, garnizon 114, mobil 34, binek sürüşü 56 denetimde hata yok. Dekorlar (savaş şeridi dışında) çarpışmasızdır, akarsu sığ ve yürünebilirdir; fiziksel telefon / GPU görsel sonuç ve FPS doğrulanmadı. Derleme/yayın yok.


### 0.46 hazırlığı · Mevsime göre güneş

0.45.0 doğrulanan 9522ba70e26d3a3a89323494ab85b0b895f75c1d üzerinden codex/0.46-mevsim-hava açıldı. OC-0039 saf dört mevsim ve on hava profili Claude'a iletildi; push 50729264835 başarılı. Teslim bekleniyor. GunIsigi şimdi 120 günlük sürekli güneş döngüsüyle yazın 15, kışın 9 saat gündüz ve mevsime göre doğuş/batış hesaplıyor. Godot 4.8 başsız ışık 1.416, mevcut hava 19.432 ve rüzgâr 330 denetim geçti. Yeni mevsim/hava profilinin bütünleştirilmesi, canlı savaş saati, görsel hava, iz, üretim ve görüş etkileri açık; 0.46 tamamlanmadı. Fiziksel telefon ve yayın yok.


### 0.46.0 · Mevsim ve canlı hava

OC-0039 PR #34 saf hava profili incelendi; açık havada mevsim üretim tabanı düzeltildi. Hava artık tüm çağıranlar için tek profil. 120 günlük dört mevsim ve 10 tür; harita ve kampanya savaşında kar/tipi, yağmur/sağanak/fırtına, toz, sis ve düşük yoğunluklu seyrek şimşek. Savaş saati aktif savaşta 60 oyun saniyesinde bir kampanya saati ilerler; kalıcı kampanya saatini değiştirmez. Mevsim ve ıslaklık zemin tonunu değiştirir, yaya oyuncu 64 yuvalı tek MultiMesh ile ıslak/karlı zeminde iz bırakır. Çamur, ok sapması ve okçu/atlı okçu görüş menzili hava profiline bağlı. Üretici yerleşimin günlük stok ikmali yerel hava/mevsim çarpanını kullanır. Godot 4.8 başsız testleri: mevsim 186.160, hava 19.800, ışık/sahne 1.413, rüzgâr 330, ekonomi 7.562, ticaret 103, atölye 8, şehir 20, okçu 8, ok sahası 4, hedef, meydan 774, mobil 34, arazi sahnesi 552; hata yok. Fiziksel cihaz/GPU ve FPS doğrulanmadı. İzler yaya oyuncuyla sınırlı, hızlı savaş havası değişmedi. Derleme/yayın yok.


### 0.47 hazırlığı · Karakter önizleme

0.46.0 doğrulanan 1911c49e5bbaf7c3f835e2f6f61cc8b8a91edfba üzerinden codex/0.47-karakter-gorunum açıldı. OC-0040 saf görünüm profili, uyumluluk ve testleri Claude'a iletildi, push 50736919456 başarılı; teslim bekleniyor. Codex önizlemede aynı karede eski model/saç/sakal eklerinin sahnede kalmasını önledi; kask altında ek gizleme denetimi eklendi. Godot 4.8 başsız zırh 20, menü 8, kimlik 15 denetim geçti. Profil entegrasyonu, yüz ifadesi ve kültür/rütbe donanım önizlemesi açık; sürüm tamamlanmadı. Telefon/GPU doğrulaması ve yayın yok.


### 0.47.0 · Karakter görünümü

OC-0040 PR #35 incelendi, eski kayıtta saçtan kaş/sakal rengi kalıtımı ve bozuk renk dizisi düzeltildi. Görünüm profili UI, model, gerçek savaş oyuncusu ve v3 yüklemeye bağlandı. İki mevcut modelin gerçek destekleri dikkate alındı; paladin için dört yüz ifadesi yerel UV dokusu biçimlemesiyle, yara/yaş/saç/sakal ve beden ayarlarıyla çalışır. Şövalyede desteklenmeyen seçim saklanır ve model değişince geri gelir. Hazır görünüm 8 kültür ve 3 rütbe için belirlenimci, arma ve klanı değiştirmez; fiziksel özellikler kültüre bağlı kısıtlanmaz. Beden ekranında kendi/acemi/asker/elit kültür donanımı önizlemesi, yakınlaşınca kültür miğferinin çıkarılması, başlık altında saç/uzun sakal eklerinin gizlenmesi ve aynı karede eski ek/arayüzlerin ayrılması. Yaş değişimi seçilmiş saç rengini silmez. Rütbe önizlemesi yalnız görseldir. Godot 4.8 başsız profil 1.510, gerçek karakter oluşturma/ifade materyali/oyuncu/kayıt 14, zırh 20, kimlik 15, menü 8, profil 63, meydan 774, mobil 34, animasyon 10 denetim; hata yok. İfade yeni yüz kemiği/morph değil doku biçimlemesidir, GPU görsel ve fiziksel telefon doğrulaması yok. Derleme/yayın yok.


### 0.48 hazırlığı · Silah çekme ve kuşanma

0.47.0 doğrulanan 48765b5d9a2adaa5578daf32ebeafb1e41476bd7 üzerinden codex/0.48-animasyon-ik açıldı. OC-0041 iki kemik IK saf geometrisi ve test Claude'a iletildi, push 50743884865 başarılı; teslim bekleniyor. Mevcut tek/çift elli kılıç çekme ve yay kuşanma klipleri animasyon kitaplığına eklendi, yatay kök hareketleri silindi. Yakın/menzilli değişimde 0,38/0,55 saniyelik görsel geçiş; gerçek savaş mantığı, ekipman görünürlüğü ve fizik gecikmez, darbe/ölüm/saldırı/germe/hızlı hareket/biniş öncelikli. Yay olmayan menzilli türlere yay animasyonu uygulanmaz. Godot 4.8 başsız silah geçişi 68, animasyon 10, temas animasyonu 13 (585 döngü), menzil oyun 105, okçu hedef 8 denetimde hata yok. IK, düşüş/kalkış, biniş/jest ve ek hareket geçişleri açık. 0.48 tamamlanmadı. Telefon/GPU/yayın yok.

### 0.48.0 · Hareket geçişleri ve yakın ayak IK

OC-0041 PR #36 incelendi; antiparalel yön yakınında quaternion hassasiyeti düzeltildi ve regresyon eklendi. İki kemik çözümü gerçek SkeletonModifier3D ve zemin ışınlarına bağlı; sadece yerde sakin, uygun yakın savaşçı, oyuncuya ayrılmış yer dahil kare başına 8 gövde/16 ışın. Saldırı, silah geçişi, binek, yay germe ve inişte devre dışı; fizik ve hasar değişmez. Mevcut okçu ileri/geri/yan hareketi ve zafer jesti, gerçek düşüş ve iniş klipleri, at kaybında düşüş ve toparlanma, biniş ve inmede poz karışımı. Ayrı yeni biniş klibi üretilmedi. Godot 4.8 başsız IK 2058, ayak IK 8, hareket 22, meydan 774, mobil 34, süvari 14, temas animasyon 13, silah geçiş 68, binek 56, animasyon 10, menzil 105, okçu hedef 8 denetim; hata yok. Fiziksel telefon/GPU görsel doğrulaması ve yayın yok.

### 0.49 hazırlığı · Malzeme temasları

0.48.0 doğrulanan 516fe0792b8eb492bdbeb2abd42c8ef50e31ceaa üzerinden codex/0.49-ses-muzik açıldı. OC-0042 özgün ortam ve müzik döngüsü, test ve lisans kaydı Claude'a iletildi, push 50753527724 başarılı; teslim bekleniyor. TemasSesi 16 kHz mono 16 bit özgün sentez, yerel RNG, 5 malzeme × 2 kısa varyant; dış ses veya müzik kullanılmadı. Oyuncunun gerçek takılı eşyası, şövalye donanımı ve isabet bölgesi ses seçer; kalkan ahşap, silahla blok çelik, taş sur/arena ve ahşap kapı işaretli, bilinmeyen nesne eski sesi kullanır. Mevcut 3D havuz, mesafe ve tekrar sınırları korunur; hasar/fizik değişmez. Godot 4.8 başsız temas sesi 70, ses dengesi 3766, havuz 3, darbe 18, zırh 20, ok sahası 4, gedik 21 denetim geçti. Seslerin gerçek cihazda dinlenmesi, ambiyans ve dinamik müzik bütünleştirmesi açık. 0.49 tamamlanmadı; yayın yok.

### 0.49.0 · Özgün dinamik müzik ve ortam

OC-0042 PR #37 incelendi. Sentez testindeki süre ölçümü üretimi de kapsayacak şekilde düzeltildi; son 4 ms ilk örneğe yumuşak bağlanır, altı döngünün birleşim adımı PCM'de sıfır. Mono 16 bit/16 kHz özgün şehir, pazar, kamp; sakin, savaş ve gerilim (6–10 sn). Başsız üretim + ölçüm ~0,57–1,38 sn/tür olduğundan çevrimdışı WAV üretimi ve kayıpsız içe aktarma seçildi; oyunda sentez yok, 1.536.000 PCM baytı, iki yeni sabit 2D katman. 0,65 sn kapanış, sessizde değiştirme ve 0,65 sn açılış; hedef tekrarında başa dönülmez, hızlı değişimde son istek; mevcut 3D havuz ve master ses ayarı korunur. Ana menüde kamp, kampanya şehir/pazar ve kuşatma hazırlığı, karşılaşma gerilimi, gerçek savaş ve sonuç bağlı. Lisans/kaynak kaydı ve yeniden üretim aracı eklendi. Godot 4.8 başsız sentez 122, gerçek UI/savaş ve önbellek entegrasyonu 29, ses dengesi 3766, havuz 3, temas 70, menü 8, şehir 20, meydan 774, mobil 34 denetim; hata yok. Dinleme, gerçek telefon/WebAudio ve FPS doğrulanmadı. 0.49 yayınlanmadı; ayrı kullanıcı talebiyle 0.48 web dağıtımı doğrulandı.


### 0.50 hazırlığı · Harita gösterimi

Doğrulanan 0.49.0 tabanından yeni dal açıldı. OC-0043 bağımsız dünya kataloğu/testi için iletildi; push 50762965708 başarılı. Harita üst sağ filtre ve +/- düğmeleri, mevcut çimdik/tekerlek ile ortak 35–260 yakınlaştırma sınırı; filtre yalnız etiketleri değiştirir. Ticaret katmanı gerçek ekonomi bağlarını açıkken düz turkuaz, kapalıyken kesik kırmızı gösterir; fiziksel yol değildir. Oyuncu etiketi tüm filtrelerde görünür. Görünür bağ çizimi 200 ile sınırlı. Godot 4.8 başsız gerçek harita 132, şehir 20, ticaret 103, menü 8, lord 8, keşif 34 denetim geçti. Dünya genişletme, köprü/sınırlar, eski kayıt geçişi ve ölçek testleri açık; 0.50 tamamlanmadı. Fiziksel telefon/GPU ve yayın yok.

### 0.52.0 · Gezilebilir şehir

Plan 4×4 hücre ve üç sokak ekseninden kurulur; tohum şehir adıdır, kayda alan eklenmez (yalnız `sadaka_gun`). Mimari biçimi kurucu kültürden (`Mimari.bicim`), renk güncel sahipten gelir. `SehirArayuz`, `HaritaArayuz`'dan türer; "Geri" düğmelerinin çağırdığı `yerlesim_ac` şehirde pencereyi kapatır. Şehirde harita zamanı akmaz. Aynı anda en çok 7 kişi modeli açıktır ve her turda bir model kurulur. Turnuva geçişi `HaritaSahne`'den `HaritaArayuz._turnuva_katil` içine taşındı.

### 0.53.0 · Köy yaşamı

Ekin ilkbaharda başlar, yaklaşık 60 günde olgunlaşır, yılda bir biçilir. Kuyusuz her kurak gün hasattan kalıcı %2,2 düşürür. Güven 30'dan başlar; fiyat çarpanı 0,75–1,1. Görev çetesi, kamp, taht ordusu ve haraç avcıları köy basmaz. Köy sahnesi `SehirSahnesi` ile ortaktır; plan `koy_plani.gd`, durum değişince `_koy_yenile` yalnız yapıları yeniden kurar.

### 0.54.0 · Keşif, pusu ve yol olayları

Yürüyüş emri yalnız `HaritaSahne.emri_iptal()` ile iptal edilir; yalnız `yol` silinirse "vardı" sayılıp uzaktaki pencere açılır. Yol olayı yürüyüşü silmez, zamanı durdurur. Kamp savunucuları kaçış ya da yenilgiden sonra haritadan kalkar, sonraki saldırıda tam mevcutla kurulur; yerleşik kamp pusuya düşmez. Sis derinlik sınamasız çizilir, saatle kararır.

### 0.55.0 · Kültürel birlikler

Kadro `{kimlik: [adet, gazi, paralı]}`; her birlik bir (tür, kademe) yuvasına oturur, `kademe_esitle` kaybı kadroya oranla dağıtır. Birlik gücü can ve beceriden türer (en çok 1,25 kat). Yerleşimin gönüllü kültürü `bolge()` ile kurucu kültürdür, fetihle değişmez. Okçu hedef seçimi görünen ada değil sınıfa bakar.

### 0.56.0 · İkmal

`saat_ekle(dt, dinlenme)` 12 saatten uzun atlamalarda yorgunluğu düşürür; kuşatma hazırlığı ve ağır işte 2/saat, handa ve beklemede 8/saat. Ok tüketimi düşman sayısının %75'iyle sınırlıdır. Haydut başlangıcı ok ve ağırlığı köyden alır, köyü üs yapabilir.

### 0.57.0 · Yaralı, esir ve ganimet

`Sifa.cek` savaştan önce, `yarali_ayir` kayıptan sonra ve `tecrube_ver`den önce çağrılır; sıra bozulursa düşen gaziler sıradan asker olarak döner. Esir lordun `zindan` kalesi düşerse ertesi gün kesin kaçar. Salıverme ilişkisi krallık başına 15 günde bir, en çok +2.

### 0.58.0 · Yoldaşlar

Oyun olayları `Yoldas.oldu(olay, pay)` ile duyurulur; kazanım sadakat yükseldikçe küçülür. `Yoldas.etki(görev)` yatkınlık × beceri × sadakattir ve yalnız oyuncuya uygulanır. Kayıttaki eski `{ad, beceri}` biçimi `dogrula` ile tamamlanır; listede olmayan kardeş yoldaşın öyküsü yoktur.

### 0.59.0 · Komutan kişilikleri ve tepe

`Zeka` yalnız kampanyadaki açık arazi savaşında kurulur. Mevzi tutan komutanın birlikleri savaş başlarken mevzisine yerleştirilir (`_yerles`); yürütülürse yolda yakalanır. `zeka.mevzide()` iken ve saflar 7 birimden yakınken `_okculari_koru` devreye girmez, yoksa saf arkasını döner. Pusu kolu `gizli` meta taşır, haritalar `gorunen_dusman()` kullanır. Binme, inme ve yerleştirme yüksekliği `Dunya.zemine` ile bulunur.

### 0.60.0 · Ticaret

Fiyat hâlâ stoktan çıkar; talep primi stok dengenin 0,4 katını aşınca söner. `MALLAR` sırası kayıttaki fiyat örneklerinin dizinidir, yeni mal yalnız sona eklenir. Kervanın `rota` alanı iki şehir adıdır; uçlardan biri kapanırsa `rota_kapali` ile serbest çalışır. İmtiyaz bedeli günlük getirinin 22 katı artı 80. Web yazı tipinde ●, ○, ★ ve ⚔ yoktur; arayüzde kullanma.

### 0.61.0 · İşletmeler

`atolye_kar` ve `atolye_adet` `Isletme`'ye devreder. Kâr gerçek mal akışından değil soyut formülden çıkar; ürünü bedelsiz ambara vermek sömürü olur, bu yüzden mal payı kâr tutarına bölünerek hesaplanır. Ambar satışı birim birim fiyat düşürür ve mal stoğa döner. `atolye_son` gösterilen kâr, `atolye_giren` kasaya giren altındır.

### 0.62.0 · Yirmi yapı, sadakat, güvenlik ve nüfus
- Her yapı üç seviye; toplam seviye sınırı 8 + nüfus/800. Yapılar yıkılabilir, altın geri gelmez.
- Vergi çarpanı: 55 üstü her sadakat puanı +%0,3, 50 üstü her güvenlik puanı +%0,2; 40 altı hızlı ceza. Şenlik (3 gönüllü, 1 ün) ve devriye (kamp zararını keser) buyrukları.
- Fethedilen şehir 28 sadakatle başlar. Sur çarpanı 1,6 × (1 + yapı) ve halkın sadakati; sahnedeki kuşatmada savunanın becerisine de yansır.
- Şehir içi arsalar türe göre sabittir ve cephesi açık evlerden seçilir.
- `kaplama.gd` malzemeleri `kaplama` metası taşır; beden malzemesi bununla ayırt edilir (köşe rengi bayrağı içe aktarılan modelde de açıktır).

### 0.63.0 · Zümreler, dilekçeler ve ayaklanma
- Zümre ağırlıkları halk 0,5, işçi 0,3, soylu 0,2; sadakate katkı (ortalama - 50) x 0,45.
- 70 üstü ve 30 altı: halk gönüllü/göç, soylu garnizon dolumu, işçi inşaat hızı/iş bırakma.
- Öfke sadakat 30 altındayken birikir (günde en çok 12), 40 ve 70'te haber verir, 100'de ayaklanma çıkar.
- Uzlaşma vergiyi düşük kademeye çeker. Dilekçeler 7 günde yanıtlanmazsa zümre kırılır; bedeller nüfusla ölçeklenir.

### 0.64.0 · Haftalık bütçe, borç, hazine ve ticaret zaferi
- Defter 15 kalem tutar, 8 hafta saklar. "kasa" kalemi (kendi paranı taşımak) net kazanca sayılmaz.
- Banker: yabancı şehirde yatırmada %2 kesinti. Borç sınırı itibar ve günlük gelirle büyür; haftalık faiz %8 - itibar x 0,05, güne bölünerek işler; sekiz taksit. İlk aksama uyarı; sonra her aksamada kese, kasa, hazine ve borcu karşılayan en ucuz işletme haczedilir, artan para oyuncuya kalır.
- Kral vergiden %0/20/40 hazineye ayırır; lord, garnizon ve aşevi ödenekleri haftalık peşin alınır.
- Ticaret zaferi: 40.000 ticaret kazancı, 5 işletme, 3 imtiyaz, 3 kervan, 20.000 borçsuz varlık. Ödül 60 ün ve imtiyaz geliri x1,5; oyun sürer.

### 0.65.0 · Taht, yönetim biçimleri ve kanunlar
- Meşruiyet 40'ta nötr: her puan vergiye %0,12, lord iknasına 0,25 puan. Hedefe günde 0,5 yaklaşır.
- Başkent: vergi +%15, sadakat +8, garnizon +8. Düşerse meşruiyet -20, destek -10.
- Seçim 60 günde bir: güç = meşruiyet x 0,35 + destek x 0,45 + vaat x 6; rakip her üst üste zaferde 6 güçlenir. Kaybeden tacını yitirmez, başvekil yüzünden vergi %15 azalır.
- Kanun beş günde bir ve üç oydan ikisiyle çıkar; üyelerin sabit çekinceleri destek ve meşruiyetle aşılır. Orta kademeye dönüş oy istemez. Mutlak kral konseye rağmen çıkarırsa 5 destek öder.
- Ad kutuları `AdGiris` olmalı: düz LineEdit telefonda dokunuşla odak almaz, web'de tarayıcının sorusu açılır.

### 0.66.0 · Soylular, saray koltukları ve veraset
- Bağlılık 50'de başlar, her gün hedefe 1 yaklaşır. Hedef: toprak, koltuk, krallık vergisi, meşruiyet, kanunlar, akraba, huy ve sönen hatır (armağan, istek, tımar).
- Koltuk yeteneği kişinin adından gelir (1-3); işin ehli yoldaş hep 3'tür. Koltuk on günde bir değişir. Yalnız senin verdiğin tımar (`y["timar"]`) 20 gün sonra geri alınır, lordun getirdiği toprak onundur.
- Veraset: en büyük kan bedelsiz, hükümdarın sözü 8 meşruiyet ve bağlılık götürür, meclis 10 destek kazandırır. Varisin huyu devir günü bir kez etki eder. Varis kendi taç törenini yapar.

### 0.67.0 · Diplomasi, haraç ve pazarlık masası
- Güven 50'de başlar ve günde 0,15 oraya döner. Bozulan söz o krallıkta 25, ötekilerde 8 götürür; süresi dolan pakt 10 getirir.
- Masa: verilen değer x (0,8 + güven/300 + ilişki/500), istenen değeri geçerse kabul; peşin altın bu çarpanla azalmaz. Haraç sözü güven 30 altında geçmez, peşin altına çevrilmez. Her süren pakt yenisini yarı yarıya pahalandırır. Satılan toprağa 60 gün içinde savaş açmak söz bozmaktır. Toprak satışı köy ve kaleyle sınırlı, son dört yer satılmaz.
- Nedensiz savaş 8 destek ve 8 meşruiyet götürür. Nedenler 60 gün geçerlidir: toprak, saldırı, söz, müttefik, haraç, uydurma.

### 0.68.0 · Casusluk ve saray komploları
- Casus başına haftada beceri x 12 altın; en çok üç casus, kurnazlık 6'da dört. Başarı 0,46 + beceri x 0,09 - görev zorluğu. Başarısızlığın yarısında yakalanır.
- Karşı istihbarat haftada 0/25/60/110 altın, yabancı casusu %10/35/60/82 yakalar.
- Karşı istihbarat ücreti her gün yedide bir kesilir; casus ücreti ve bu ücret gerekirse kasadan tamamlanır. Aynı ambar 15 günde bir yakılabilir. Söylenti müttefiki hedef seçmez.
- Komplo: en az üç lord ve bağlılığı 38 altında bir lord varken çıkar; elebaşı bağlılığı 60 altındakilerden (en az üç aday) ağırlıkla seçilir. 16 gün sürer. İpucu şüphelileri yarıya indirir, haini hiç elemez. Yanlış suçlama 6 meşruiyet ve ağır küskünlük getirir.

### 0.69.0 · İç savaş ve taht iddiası
- Hizip: bağlılığı 36 altında iki lord varken günde %8 olasılıkla kurulur, 12 gün sonra ister, 6 gün bekler. 52 bağlılığa çıkan üye ayrılır. Kalesi olmayan hizip savaşamaz, önderi sürgüne gider.
- Yabancı krallıklarda 45. günden sonra günde %1,5 olasılıkla ayaklanma; savaştan yorgun krallık öne çıkar. 25 günden sonra günde %6 olasılıkla sonuçlanır (güç payına göre taht değişimi, kopuş ya da bastırma).
- Oyuncunun iç savaşı kendiliğinden bitmez: önder esir düşer ya da kaleler geri alınırsa karar verilir; 30 gün sonra ayrılık tanınabilir; başkent düşerse ayrılık kesinleşir.
- Tanınan beylik 60 günden sonra günde %2 olasılıkla en yakın krallığa bağlanır. Yabancı ayrılık sürerken kalesi olan hizip bekler. Asi ordular kök krallığın kültürünü taşır. 1500 günlük deneme koşusunda 6 iç savaş çıktı.

### 0.70.0 · Kültür ve geçmiş
- Her geçmişin özellik toplamı 3 puandır; birlik, altın, beceri ve teçhizat birbirini dengeler. Etkiler yüzde olarak `Gecmis.etki(ad)` ile okunur, kültürle toplanır. Aynı pazarda al-sat hiçbir birleşimde kazandırmaz.
- Prensin taht savaşı: prensin kendi ordusu paya katılır ve kendi aldığı en az bir kale gerekir. 20. günden sonra pay %55 ise bütün krallık, 60. günde %30 üstüyse yarısı oyuncunun olur; altındaysa ya da asilerin kalesi kalmazsa kaybeder. Önder esir düşerse yerine başkası geçer.

### 0.71.0 · Beceri ve yetenek
- `PERKLER` artık beceri başına 2, 3 ya da 4 basamaktır; `perk_secim` dizisi eski biçimde dört elemanlı kalır.
- Puan başına etki `Beceri.KAT` içindedir. Teçhizat satış fiyatı alışın en çok %90'ıdır; indirimler birikse de al-sat kazandırmaz.

### 0.72.0 · Aile ve miras
- Çocuk evlilikten 12 gün sonra günde %5 olasılıkla, en çok dört; 15 yaşında yetişkin. Hoca 5-15 yaş arasında 80 altına tutulur, tam bilgi üç beceriye 12'şer puan verir.
- Elli yaşından sonra yaş başına 1,5 can eksilir (en çok 25), lord ikna şansı 0,4 puan artar (en çok 6). Kalıcı ölümde yenilgi %5, 60 yaşından sonra günlük küçük olasılık.
- Devirde eski reisin çocukları yeni reisin kardeşi olur: çocuk sınırına girmez, varis sırasında öz çocuklardan sonra gelir, eğitimleri yarı yansır. Devirler arasında 14 gün, aynı sarayla düğünler arasında 30 gün; çeyiz 150 altın.

### 0.73.0 · Lord hafızası ve sözler
- Aynı olay otuz gün içinde yinelenirse etkisi yarıya, üçte bire iner. Korku günde 0,25, saygı 0,08, güven 0,06 söner.
- Aynı anda en çok üç söz. Tutulan söz lordun krallığıyla ilişkiyi 3 artırır, bozulan 6 azaltır; kendi lordunda bağlılığa yansır.
- Dokunmama sözü saldırı anında bozulur; lord saldırırsa ya da savaş bitip söz anlamsızlaşırsa cezasız düşer. Aynı lorda 25 günde bir söz verilir. Hal hatır ve övgü saygıyı ve güveni 25'ten öteye taşımaz.

### 0.74.0 · Turnuvalar ve şampiyona
- Çeşit, şehir adı ve bitiş gününden türetilir. Birincilik: meydan 600, düello 450, atlı 550, okçuluk 400, şampiyona 2000 altın; seyirci ilgisi ödülü en çok %40 artırır.
- Sezon puanı 10/6/3/3. Oyuncunun katılmadığı turnuvalarda puanı müdavimler paylaşır.
- Okçuluk: on ok, seksen saniye; halkalar 10/7/4, uzaklığa göre 1, 1,5 ve 2 kat. Atış çizgisi geçilmez, yere düşen ok geri alınmaz.
- Tur sonucu düğmeye basılmadan, savaş biter bitmez işlenir ve kaydedilir (`Savas._turnuva_isle`). İlk turlarda elenen puan almaz (`[9, 2, 1]`, meydanda `[9, 9, 2, 1]`).
- Davet edilen şehirde olağan turnuva olmayabilir: son gün her yerde `Turnuva.bitis(y)` ile okunur.

### 0.75.0 · Uzun kuşatma
- `y["abluka"]` = basla, son, erzak, ac, gun. Kuşatan her adımda `son` alanını tazeler; 25 saat tazelenmezse kuşatma bitmiş sayılır. Oyuncu beklerken harita akmadığı için lordların kuşatmasını `gunluk()` tazeler.
- Oyuncu 7 birimden uzağa giderse kuşatma kalkar. Hücum en erken 24 saat sonra; bir günlük hazırlık eski "bir gün hazırlan ve saldır" ile aynı güçtedir, tam hazırlık ve açlık surları zayıflatır (`hucum_carpani`).
- Teslim iradesi güç oranı, açlık, yardım umudu ve sahibin oyuncuya saygı ve korkusundan hesaplanır.
- Yardım ordusu 4. günden önce toplanmaz (çember bitince 6), gücü oyuncunun en çok 1,2 katıdır. Toplanan askerler `yardim.verilen` alanında tutulur ve kuşatma bitince evlerine döner.
- Kampı kaldırmak ambarı doldurur; köylerin azık beklemesi köyün kendisinde (`azik_gun`) durur. Hücum, çağrı ve azık `gecerli(y)` ile denetlenir, zaman dururken de.
- 60 günlük benzetimde (üç tohum) toplam fetih 26–34, 0.74'te 22–42.

### 0.76.0 · Kuşatma araçları
- `Dunya.araclar` boşsa eski sabit düzen (iki sabit kule, batarya) kurulur; `gedik_test` ve `koc_test` onu kullanır. Kampanya kuşatması her zaman dolu sözlük yollar.
- Yürüyen kule yanaşana kadar çarpışması kapalıdır ve `Dunya.cikis_acik(x)` yanlış döner; saldıran asker ardında bekler.
- Koçbaşı ekibi dışında piyadenin en çok yarısı araçlarda çalışır; geçit açılıp SALDIR emri verilince beşte bire iner. Sur üstündeki ya da avludaki asker araca atanmaz.
- Surlar geçilene kadar garnizon sayıca az diye moral kaybetmez (`Savas.sur_gecildi`); aç garnizon düşük moralle başlar.
- `get_meta(ad, null)` metasız düğümde motor hatası basar, önce `has_meta` denetlenir.
- Balista oku mazgal taşını deler, surun gövdesinde durur.

### 0.77.0 · Yıkılan surlar, sokaklar ve iç kapı
- `Dunya.taraf()` kampanya kuşatmasında 3 (iç avlu) de döndürür. `kusatma_yolu` önce şehre, sonra ana sokaktan (|x| < 6) iç kapıya götürür. Araçsız eski düzende hiçbiri kurulmaz.
- Ağır mancınık sırası: sağ sur, sol sur, iki köşe kulesi (`Dunya.agir_hedef`). Çöken kulenin yıkıntısı geçit vermez.
- İç kapıyı yanındaki askerler kırar. Kapı dururken iç avludaki muhafızların morali düşmez.
- Önceki hücumun gedikleri açık başlar (hasar 0,15 sağ, 0,35 sol) ve yeniden hasar sayılmaz (`eski_gedik`). Yeni hasar ya da el değiştirme onarımı iptal eder.
- Kapalı kapının kemeri şehrin içinden sayılır; rampadaki asker mazgalı geçene kadar düz çıkar.
- Hasar: gedik 0,2, kule 0,15, kapı 0,1, iç kapı 0,05. Yapay zekâ kendi yerini günde 0,03 onarır, kuşatma altında onarım durur.

### 0.78.0 · Surları savunmak
- `Dunya.saldiran()` saldıran takımı verir (savunmada 1). Kuşatma sahnesindeki takım denetimleri sayı yerine bunu kullanır.
- Bölükler oyuncudan emir alana kadar (`elle`) kendiliğinden davranır: kapı ve yedek gediğe koşar, sur bölükleri kendi yanı boşsa sokağa iner. Surdaki bölük TUT dışında emir almaz.
- Oyuncu içerideyken lord kapı açtıramaz ve oyuncunun gücünü de hesaba katar. Kayıplar oyuncu ile garnizon arasında oranla paylaşılır.
- `kurtar` durumundaki lordlar kampın 13 birim ötesinde toplanır ve tek ordu olarak vurur; güçleri yetmiyorsa hiç gelmezler.
- Hücum ertelenemez (`savunma.hucum`). Oyuncunun kentine kuşatmanın ilk iki gününde hücum edilmez.
- Merdivende ya da mazgal ağzındaki saldıran üç kat yara alır. Sura çıkan düşman toplanınca iner (`surdan_in`); yapay zekâ iç merdivenleri (x = ±10) kullanır.
- Ölçüm (30+22 savunan, 64 düşman, oyuncu hareketsiz, sahne): varsayılan düzen 2. günde 6/6, ağır mancınık gelen 7. günde 0/3, hepsi yedek 7. günde 3/3.

### 0.79.0 · Takviyeli büyük savaş
- Yedek oranı toplam asker / 200, en az 0,5 en çok 2 (`yedek_orani`): küçük savaş uzamaz, 500'e 500'de sahaya bütçenin üç katı asker girer. Kalanı oranla temsil edilir.
- Dalga: canlı sayısı etkinin %65'ine inince, en az 9 saniye arayla. Karede en çok bir asker doğar, atlıdan sonra bir kare boş geçer.
- Takviye kadroda sırayla ilerler (`_kadro_sira`), bölük oranı birikerek korunur (`_sinif_payi`). `yedekte()` kamptakileri ve doğum sırasındakileri sayar; savaş ancak o da sıfırsa biter.
- Büyük boylarda `_dizilisi_ac` okçuyu piyadenin arkasına, süvariyi kanadın dışına kaydırır. Küçük ordular yerinde kalır.
- Kuşatmada garnizonun yedeği yarıdır: takviyesi çarpışmanın dibinde doğduğu için eşit kuvvette savaş yaklaşık üç katına uzuyordu.
- Takviye, kampın önü düşmanla doluysa kanattan girer. Son bir iki iç kale muhafızı dışarıda kimse kalmayınca silah bırakır.
- Sunucu işlemcisinde (çizimsiz, başka testler koşarken) ortanca kare süresi 60 kişide 7 ms, 150 kişide 16 ms, 250 kişide 20 ms. Cihaz ölçümü değildir.

### 0.80.0 · Kırık Tahtın Varisleri
- Durum `Kampanya.hikaye`: aşamalar davet, giriş, adım, karar, bitti. Boş sözlük davetin henüz gelmediğini gösterir. Yüklemede `dogrula` sınırlar, adımı geçmiş hikâye ordusu silinir.
- Adımlar dünyanın gerçek durumundan ölçülür (varış, asker, ün, dost krallık, zafer, sur, azık, gün). Zor adımların yanında ün seçeneği vardır, böylece hikâye kilitlenmez.
- Hikâye ordusu (`hikaye` işareti) haydut türündedir, yerinden kıpırdamaz, lordlar karışmaz, pusuya düşmez. Kaybolursa yeniden kurulur. Haydut oyuncu da onunla dövüşebilir.
- Üç eksen (adalet, demir, gölge) sonları açar: altı puan tek eksenli sonlar, Çocuğun Tahtı için Deva ve dört adalet, Külün Varisi için dört demir ve dört gölge. Kırık Taç her zaman açıktır.
- Sekizinci bölümdeki kale `saray` olarak saklanır, final aynı yerde geçer. Orduya sığmayan asker ödülü altına döner.
- İncelemede "son ordunun boyu küçülmüş orduya göre ufalıyor" bulgusu bilinçli ölçekleme sayıldı; yalnız 50 kişilik taban eklendi.

### 0.81.0 · Yerleşim görevleri
- Etkin iş `Kampanya.gorevler` içinde `tur: "is"` kaydıdır, kimliği "şablon/sıra". Listeye yalnız sona eklenir. Yapılanların günü `Kampanya.isler`; aynı görev 60 gün sonra yeniden çıkabilir.
- İlan ve hedefler yer adı ile dönemden türeyen tohumla seçilir: pencere kapatılıp açılınca değişmez.
- Taşınan yük için malın tam bedeli güvence alınır, yükü satmak kâr bırakmaz.
- Yerinden kıpırdamayan hikâye ve görev orduları ortak `sabit` işaretini taşır.
- Yer kendi ürettiği malı istemez; ilanla aradığı mal da kendi pazarından alınamaz (`Isler.aranan`). Haydut başlangıcı pazara giremediği için getirme işi görmez.
- Garnizona bırakılan askerler acemi yayadan başlar ve garnizona eklenir.
- `kapi_onu`: beş ada yerleşiminde kapının önü suya düşüyor, ordu 30-80 birim uzakta duruyordu. Artık yerin kendisine yürünür.

### 0.82.0 · Uzun dünya
- `dunya_sim` gün başına yaklaşık 0,4 saniye sürer (sunucu, üçü bir arada). Eski kodla üç dünya 3650 gün: krallık payları 80 surlu yerin en çok 20'si, fiyat düzeyi 1,31'de sabit, kayıt 306-309 KB, günlük 150 satırla sınırlı.
- O koşularda kalesiz krallık köyleri yüzünden hiç yıkılmıyor, sürgünler yüzünden 104 lorddan 7'ye kadarı eksiliyordu.
- Kalesiz krallık 20 gün sonra dağılır (`KALESIZ_SURE`). Vasal oyuncunun toprağı varsa kendi krallığı olur. Yıkılan krallık en az 240 gün sonra, günde %0,6 olasılıkla doğar; oyuncunun toprağına ve süren kuşatmasına dokunmaz.
- Hükümdarı esir ya da başka safta olan krallıkta yerine yaşayan bir lord geçer (`_hukumdar_sec`).
- Arazi harita sınırının dışında da sürdüğü için ordular dışarı yürüyordu; `gecilir_mi` sınırı denetler. Eski kayıtta dışarıda kalan yer ve ordular yüklemede içeri alınır (`sinira_al`).

### 0.83.0 · Tarihçe ve bağlantılar
- `Kampanya.haber` tek giriş noktasıdır; `Tarihce.sinif` metindeki kalıplardan tür ve kalıcılık çıkarır. Yeni haber metni yazarken kalıba uyup uymadığına bak.
- Her türün kendi üst sınırı var: sık fetihler, seyrek yıkılış ve doğuşları listeden atmaz.
- Ad yalnız sözcük sınırında eşleşir, uzun ad önce aranır. Lordun haritadaki yeri buradan verilmez (sis).
- Çeteyle dövüş tarihe geçmez, lordla dövüş "cenk" türünde 80 satırla sınırlıdır. Ostgard ve Drakmor hem krallık hem şehir adıdır; `krallik_mi` hangisi olduğuna haberin konusundan karar verir.

### 0.84.0 · Gezilebilir kamp
- `KampSahnesi`, `SehirSahnesi`ni genişletir; giriş koşulu `_uygun()` ile değişir. Kampta zaman yalnız işlerle ilerler.
- Talim, kendi talimi, yaralı ziyareti ve ateş günde bir kezdir; gece yarısını aşan iş yeni günün hakkını kullanır.
- Buyruklar 24 saat sürer: çift nöbet görüş +%15, zorlu yürüyüş hız +%8 ve yorgunluk x1,4, silah başı güç +%4 ve savaş morali +8.
- Danışmanlar yalnız görülen orduları bildirir; sis bilgisi sızmaz.
- Kampta ordular yürümediği için görülen bir düşman 14 birimden yakınken girilmez. Geçen saat kuşatma hazırlığına da işlenir (`Kamp.gecir`). Ateş hakkı takvim gününe değil geceye bağlıdır (`gece_no`).

### 0.85.0 · Demircilik
- Özel eşya kimliği "ozel:N". Hiçbir envanterde, yuvada ya da dükkânda bulunmayan kayıt yüklemede silinir.
- Satış fiyatı malzeme ve işçilikten türer (`_masraf`): özel eşyanın satışına ticaret payı eklenmez. Zanaat ve ticaret 150 iken en iyi satış/gider oranı 1,05 ölçüldü.
- Nadir malzeme lord yenince %12, gizli kamp yakınca %30, kalıntıda iyi seçimle %22 olasılıkla bulunur.
- Kuşanırken dolu silah yuvalarında aynı türün yerine geçilir; eskiden yeni yay ilk yuvadaki kılıcı indiriyordu.

### 0.86.0 · Eşya kataloğu
- Eşya kimliği "kilic#4": kök + nitelik (0 kaba … 5 şaheser). Eki olmayan eşya "İyi"dir, eski kayıtlar böyle okunur. At, ok ve yadigârın niteliği yoktur.
- `Esyalar.LISTE` ve `Katalog.LISTE` kimlikleri kayıtlarda durur: satır silinmez, kimlik değişmez. Bütün kimlikler `Esyalar.hepsi()`.
- `rastgele()` türlerin eski paylarını korur; yoksa at, ok ve pelerin dükkânda yarıya iniyordu.
- Eritme kazancı liste fiyatının %40'ıyla sınırlı (bütün indirimler birikse de kâr çıkmaz). Ocaktaki nadir mızrak, yay ve kalkan değerleri yeni kataloğa göre yükseldi.
- Test aracı: çalışan testlerin geçici kayıt klasörünü silmek "kayda geçer" hataları üretir; `XDG_DATA_HOME` klasörünü yalnız o koşu silmeli.
- 10.000 günlük iki dünya koşusu sürüyor; 3650. günde ikisinde de tutarlılık hatası yok, en büyük krallık 80 surlu yerin 21'ini tutuyor.

### 0.87.0 · Kanun
- Haydut yasakları artık kökene (`baslangic`) değil duruma (`statu`) bakar: affedilen ya da tahta çıkan haydut ticaret yapabilir. Görünüş (`kultur`, `_boluk`) kökene bağlı kaldı.
- Soygunda savunan ordu "soygun" anahtarı taşır; kaçınca, yenilince ya da gün dönünce haritadan silinir. "avci", "kelle" ve "siginak_baskini" ordularına lordlar karışmaz.
- `Kanun.azili(k)` yalnız bağımsız oyuncuda geçerlidir ve `oyuncuya_dusman` içinden okunur.
- Ödül avcısı güç tartmaz, oyuncuyu kovalar (`_avci_karar`); pusu ve sığınak izi kaybettirir. Genel haydut yapay zekâsıyla avcılar hiç saldırmıyordu.
- Sözleşmenin ilk 30 günü dolunca kayıt "serbest" olur, ayrılmak cezasızdır; eski kayıttaki paralı askerler de serbest başlar.
- Kefaret yalnız alındığı andaki suçu siler. Azılılıktan doğan düşmanlıkta kuşatma kurmak savaş ilanı sayılır.

### 0.88.0 · İmparatorluk
- Eyalet, yerin bugünkü sahibine değil haritadaki eski ülkesine göre belirlenir (`Imparatorluk.ulke`, konuma göre saklanır). Eyalet kurulmadıkça vergi değişmez.
- Yerleşik istikrarda demir el ile yumuşak elin vergi farkı %10'un altında tutulur (test denetler). İhsan her seferinde %50 pahalanır, istikrar 60'ı geçince sıfırlanır.
- Özerk ya da istikrarı 45'in altındaki eyalet kaldırılamaz; kaldırılan 30 gün kurulamaz. "Eyalet_isyani" orduları taç düşünce ve krallık yeniden kurulunca silinir.

### 0.89.0 · Zaferler
- Ticaret zaferine `Maliye`, hikâye zaferine `Hikaye` karar verir; `Zafer` yalnız kaydeder ve kutlar. Eski kayıtta kazanılmış olanlar kutlama açmadan işlenir.
- Kalıcı ödüller `Kampanya.perk()` toplamına girer. Destan puanı yalnız gösterilir.
- Haritadaki kutlama ve eyalet elçisi pencereleri olay, kervan ve görev kararlarından önce gelir; o saat olay zarı atılmaz.
- Şampiyonluk ve evlilik bağı `Kampanya.zafer` içinde kalıcı sayılır; reis değişince kaybolmaz. Fırtına Çağı bitince 35 gün yeniden açılmaz, paktlı saraylar atlanır, vasalken savaş bağlı olunan taca açılır.

### 0.90.0 · Alfa
- `alfa_oyun.tscn -- gun=300 bas=0 t=1`: hile yapmayan oyuncu botu. Görev ve turnuva oynamaz; 180 günde krallığa ulaşamadı. İlk aylarda savaş geliri maaşı karşılamıyor, ticaret botta günde yaklaşık 100 altın getiriyor. 0.92 dengesinde kullanılacak.
- `Kusatma.kusatan({})` boş döner: hedefi olmayan orduyla karşılaşmada çağrılıyor.

### 0.91.0 · Hata avı
- `oyuncu_gelisimi()` artık meydan, kuşatma ve savunma kurulumlarında "oyuncu" anahtarıyla gider. Hasar ve ok çarpanının 1,5 üstündeki payının %35'i, 130 üstündeki canın yarısı işler (`azalan`).
- Oyuncu ordusunun `krallik` alanı başlangıçta kalır; güncel bağlılık `oyuncu_krallik`tir. Dost/düşman sorusu `oyuncuya_dusman(yer_krallik(y))` ile sorulur.
- `saat_ekle` günleri tek tek işler; haftalık işler `gun() % 7` ile çalıştığı için gün atlanmamalı.
- Lambda içinde dış yerel dizgeye ekleme yapılamaz (GDScript kopyayla yakalar); dizi kullan.

### 0.92.0 · Denge
- Bot 80 günde (tohum 1): lord ün 70 → 115 ve ilk toprak 21. günde; önce 80 günde toprak yoktu. Haydut 24 → 174 altın, 1 → 15 asker. Paralı 60. günde 16-28 asker, önce 81. günde 9-11. Bot görev ve turnuva oynamaz; sayılar yalnız karşılaştırma içindir.
- 20'ye 10 savaşta ortalama kayıp 4,6 → 1,6; 30'a 30'da 15,8 → 13. Kesir biriktirme yalnız oyuncunun savaşlarında çalışır; lordlar arası sonuçlar 10.000 günlük simülasyona göre ayarlı olduğundan aynı bırakıldı.
- Botta çeteler günde bir tamamlanır (`_gun_isi`); oyunda kare başına şansla çıkar. Bu satır olmadan bot rakip bulamaz.

### 0.93.0 · Ekran düzeni
- Çentik payı iki yanda eşittir (büyük olan), telefon ters çevrilince arayüz kaymaz. iOS yatayda zaten iki yana eşit pay verir.
- Tablet ayrımı en-boy oranıyla (1,62'nin altı) yapılır; web'de güvenilir dpi yoktur.
- Kamera sütunu kısa ekranda ya da büyük düğmede yukarı kayar, yoksa can halkasıyla çakışır (`duzen_test` yakalar).

### 0.94.0 · Erişilebilirlik
- `Tema` tema kaynağıyla birlikte Ayarlar'dan önce yüklenir, bu yüzden Ayarlar'a başvuramaz; `Ayarlar.uygula()` değerleri `Tema.yazi` ve `Tema.palet` alanlarına yazar.
- Başsız testlerde pencere kare (1600×1600) açılır ve tablet sayılır; arayüz ölçen test önce `get_window().size` vermeli.

### 0.95.0 · Beta hazırlığı
- Web'de Godot arkaya geçiş bildirimi göndermez ve `user://` geç yazılır. Kapanış işaretini tarayıcı tutar (`localStorage`, pagehide ve visibilitychange).
- `--export-release` web çıktısında GDScript çalışma hataları Logger'a ulaşmaz.
- `_process` deltası uzun karede kırpılır; takılma gerçek saatle ölçülür.
- Hata satırı başka iş parçacığından gelebilir; `Tani` listesi kilitle korunur ve en çok 30 çeşit tutar.
- Safari'de pano izni reddedilebilir; sonuç okunmadan "Kopyalandı" yazılmaz.

### 0.96.0 · İngilizce
- 7.435 metin. Birleştirilen cümleler kalıp eşleme ve ayraçtan bölme ile çevrilir; koddan çıkmayan kısa parçalar `ceviri/en_ek.json`'da.
- Aynı Türkçe sözcüğün İngilizcesi yere göre değişiyorsa kodda `Ceviri.sec("Al", "Take")`.
- Motorun yedek dili "en"dir: Türkçedeyken çeviri TranslationServer'dan çıkarılır, yoksa Türkçe arayüz de İngilizce olur.

### 0.98.0 · Kayıt
- İmzalı dosyayı 0.96 ve öncesi açamaz (boy denetimi); sürüm geriye alınırsa yeni kayıtlar okunmaz.
- Eski sürüm kaydı üretmek için o sürümün ağacı geçici worktree'de açılıp harita ilerletilir; dosya adı `sürüm_kampanya_n.gz`.
- `ceviri/en.json` çakışırsa iki yanın anahtarları birleştirilir, `assets/ceviri_en.json` `--derle` ile yeniden üretilir.

### 1.0.0 · Son kabul
- Yeni özellik yok; 0.99'un düzeltilmiş hali. Savaş sonucu `Savas._kampanya_isle` içinde, savaş biter bitmez işlenir; okunmamış rapor `savas_raporu` alanıyla kayda girer.

### 1.1.0 · Denge
- Önce düz "Saldır" eşit savaşların 25/25'ini, "Tut" 0/15'ini kazanıyordu: tutan asker 4 m dışındaki komşusuna yardım etmiyor, düşman parça parça geliyordu.
- `savas_olc.tscn` sayı verir, test değildir; değerler tohuma göre oynar, 8'den az savaşla karar verme.
- Bot (120 gün, tek tohum): lord 22. günde kral olup çökerken artık 120. günde 3 yerli vasal. Bot görev ve turnuva oynamaz.

### 1.4.0 · Görünüm
- At ağı ve koşum `at_gorunum.gd` önbelleğinde paylaşılır. Örtü `_yuzey(z, açı, pay)` ile gövde kesitinden çıkar; yeni koşum parçaları da bunu kullanmalı.
- `knight_0.png` kumaşı renksizdir: modeli doğrudan yükleyen her yer `AskerGorsel._orm_bagla` ve `_kumas_boya` çağırmalı.
- 60 kişilik savaşın başında çizim çağrısı 652 → 491 (sunucu, yazılımsal çizim). Sekiz kültür hâlâ üç gövde modelini paylaşır.

### 1.4.1 · Web paketi
- Yayın: `araclar/web_yayinla.py <godot> <oyna klasörü>`, sonra `node araclar/web_yukle_test.js <oyna klasörü>`, sonra o depoda commit ve push.
- Basis Universal denendi: paket 168 MB oldu. ETC2 (VRAM) kalır; asıl kazanç boyut sınırı ve gzip.
- `index.wasm` yalnız 1.4.0 ve öncesinin açık kalmış sayfası için bir sürüm daha durur, sonraki yayında kendiliğinden silinir.

### 1.4.2 · Derinlik
- Yeni yapı yüzü `HaritaSahne._yuz` ya da `SehirGorsel._govde` ile eklenmeli; ikisi de ön yüzü saat yönünde yazar.
- Temas gölgesine katılmak için düğüm `temas_golgesi` grubuna girer ve `temas` değişkeni taşır.
