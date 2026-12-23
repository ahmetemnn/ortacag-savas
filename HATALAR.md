# Hata takibi

## Açık inceleme

Fiziksel cihazda kanat ve koruma emirleri henüz doğrulanmadı. [Kontrol adımları](YOL_HARITASI.md) tamamlandığında sonucu kaydet. Bir sorun tekrarlanırsa sürüm, cihaz, adımlar, beklenen davranış ve gözlenen sonucu ekle.

## Düzeltilenler

**0.91.0 · Hata avı (24 hata).** Testler: [hata91_test](araclar/hata91_test.gd).
- P1: Kuşanılan eşya, yetenek ve özellikler kampanya savaşlarında, kuşatmada ve savunmada uygulanmıyordu, yalnız turnuvada işliyordu.
- P1: Savunmaya katılan oyuncu bekleyemiyor, kuşatanla karşılaşma penceresi sürekli açılıyordu. 16:9 ekranda haritanın Menü düğmesi ekran dışında kalıyordu.
- P2 harita: pencere açılınca takılı kalan parmak, şehrin içindeki görünmez lorda dokunma, yenilince düşman kapısına çekilme, kaçınca başkasının kuşatmasının kalkması.
- P2 savaş: atlı ölünce at değerlerinin yaya oyuncuda birikmesi, yalnız atı ölen binicinin öldürme sayılması, yerine geçilen askerin kayba yazılmaması.
- P2 kampanya: krallık kurunca süren savaşın silinmesi, krallık gücüne kendi ordunun girmemesi, taç düşünce lordların sahipsiz kalması, ambargonun betik hatasıyla işlememesi, 48 saatlik atlamada haftalık işlerin atlanması ya da yinelenmesi.
- P3-P4: kampta engel nedenleri, kuşatma kıyafetleri, klan adı önizlemesi, büyük İ, özel ad ekleri, köy pazarı taşması, yinelenen kervan adı, haydutta dost çetenin düşman görünmesi.

**0.22.0 · Atlı oyuncu yaya sayılıyordu.** Düşman okçularına 15 m mesafedeki oyuncu ata bindiğinde komutan artık canlı bineği dikkate alıyor. Oyuncu inince boş at hesaba katılmıyor. [Komutan testi](araclar/komutan_test.gd) içindeki `_binici` senaryosu bu geçişi denetliyor.

**0.22.1 · Hızlı emir yanlış gruba gidiyordu.** Grup ve emir aynı karede seçildiğinde önceki gruba emir veriliyordu. Grup seçimi artık önce işleniyor. [Meydan testi](araclar/meydan_test.gd) içindeki `_panel` senaryosu hem süvariye takip hem piyadeye ilerleme emrini denetliyor. Panel etkin manevra sırasında yanıltıcı “Tut” etiketini göstermiyor.

### 0.99 sürüm adayı hata avı (düzeltildi, `hata99_test`)
- Ostgard kıyısındaki tek hücrelik adacıklarda `yol_bul` boş yol döndürüyor, ordular orada kilitleniyordu.
- Kampanya savaşının sonucu ancak "Haritaya dön" ile işleniyordu; sonuç ekranında sayfa kapanınca kayboluyordu. Artık savaş biter bitmez işlenip kaydedilir.
- Haritada zaman dururken yapılan alışveriş kaydedilmiyordu. Pencere kapanınca ve uygulama arkaya alınınca kaydedilir.
- Parmak basılıyken telefon dik tutulunca taktik harita kilitleniyordu.
- Yenilgi metni savaş öncesi asker sayısını yanlış yazıyordu.
- Savaş sahnesi yeniden açılırken silinmiş efekt kökü hata veriyordu.
- Bilinen sınır: denizaşırı hedefi kovalayan ordu kıyıda gidip gelebilir.
- Sonuç ekranında kapanan oyunda savaş raporu penceresi haritada çıkmıyordu; rapor da kayda girer.

### 1.0.1 (düzeltildi, `hata101_test`)
- Kukuleta ve sivri miğferin zinciri yüzü tamamen kapatıyordu; haydutlar ve Velmira, Drakmor acemileri yüzsüzdü.
- `_kure` yarım kürede yüksekliği iki kat veriyordu; miğferler yumurta gibi uzuyordu.
- Harita gecesi neredeyse siyahtı.
- Başlangıçtaki "Tut" emrinde kalan birlikler eşit savaşların hepsini kaybediyordu.

### 1.1.0 incelemesi (yayından önce düzeltildi, `tempo_test`)
- Düşman, çarpışma başlamışken ya da hücum iptal edilmişken de saf tutuyordu; savaş içinde zorluk değişince saf hiç açılmıyordu.
- Kasaya ve garnizona saklanan para ve asker sayılmadığı için kral bütün savaşlarını bedava bitirebiliyordu.
- Yenilgi raporu, o gün dönen askerleri kayıptan düşüyordu.

### 1.2.0 incelemesi (yayından önce düzeltildi, `telefon_test`)
- Yazı 1.3 ve İngilizcede alt çubuk ekrana sığmıyor, Menü dışarıda kalıyordu; artık çubuk sığana dek küçülür.
- İki sütunlu menüde uzun seçeneğin fiyatı "..." ile kesiliyordu.
- Küçülen tam pencereler sola yapışıyordu. Etiketler titriyor, gidilen şehrin adı ordu etiketiyle örtülüyordu. Uzakta ölen askerin gölgesi geri gelmiyordu.

### 1.3.0 incelemesi (birleşmeden önce düzeltildi, `ses_ortam_test`, `izgara_test`)
- Web'de her müzik değişiminde parça baştan sona çözülüyor, oyun yarım saniye donup 80 MB bellek ayırıyordu; uzun sesler artık akışla çalar.
- İnsan sesleri savaşın ortak rastgele sayılarını tüketip sonuçları tekrarlanamaz yapıyordu.
- Zafer parçası yol müziğiyle üst üste biniyor, hücum narası boruyu kesiyordu.

### 1.4.0 (birleşmeden önce düzeltildi, `gorunum14_test`)
- At gövdesi örtüyü deliyordu; örtü artık gövdenin ölçülen kesitine oturur. Tek yüzeye inen atın uzak ağları (LOD) kaybolmuştu, yeniden üretilir.
- Kampanyada atın nişanesi her savaşta değişiyordu; kuşanılan at zırhı koşuma yansımıyordu.
- Etekler koşarken ve atta bacağın içinden geçiyordu; artık uyluk kemiklerini izler. Haritadaki şövalyelerin kumaşı renksizdi.
- Hızlı başlangıç her kültürde aynı yüzü veriyordu; başarısız kayıttan sonra klan adı ilk soyada kilitleniyordu.
- Eskiden beri: sivri kalkanlar ters duruyordu, binicinin bacakları atın gövdesinde kalıyordu.

### 1.4.1 (birleşmeden önce düzeltildi, `web_yukle_test.js`)
- İndirme hatasında ana ekrandan açılan oyunda çıkış yolu yoktu: "Yeniden dene" düğmesi eklendi, bağlantı gelince sayfa kendiliğinden yenilenir.
- Eski sürümü açık sekme, yeni sürümün sakladığı dosyaları siliyordu.
- `web_yayinla.py` yayımlanmadan iki kez çalışınca yayındaki sürümün parçalarını siliyordu; artık son commit esas alınır.

### 1.4.2
- Harita ve şehir yapılarının yüzleri güneşi ters yönden alıyordu: çizici arka yüzde normali çevirir, `_yuz` köşe sırasını denetlemiyordu (`derinlik_test`).
- Birleşmeden önce: düz damlı binaların üstü açık kalmıştı; temas lekesi sıra değişince askerden askere kayıyordu; gece yakındakiler lekesizdi; kar ve kül zemini sararmıştı.

### 1.4.3 (birleşmeden önce düzeltildi, `dovus143_test`, `talim_test`)
- Aldanan asker süre dolunca da eski yöne kilitli kalıyordu; yorgunken sınırsız sahte hamle acemileri donduruyordu.
- BLOK erken basılınca ya da blok kilitliyken sahte hamle kayboluyordu; eğitmen karşı vuruş dersinden önce ölebiliyordu.
- Dokunmatik ekranlı bilgisayarda klavyeye geçiş çalışmıyordu; ayarlardan ana menüye dönünce fare kilitli kalıyordu.
- Yeni sesler `ses_dengesi` tablosuna eklenmeden birleşmişti (test düşmüştü); fare kilitlenince bakış sıçrıyordu. İkisi de yayından önce düzeltildi.
