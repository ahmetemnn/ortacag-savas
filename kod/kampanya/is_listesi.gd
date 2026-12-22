extends RefCounted
## 0.81: 30 görev şablonu, 100 görev. Şablon: kim verir, adımlar, süre, karar (varsa).
## Adımlar: getir (veren yere mal), gotur (verilen yükü hedefe), git, don, ara (üç köyden biri), avla, devriye, asker, koru, zafer, karar.
## Görev: [ad, metin, ek]. ek: mal, n, hedef türü, çete adı. Metin alanları: {yer} {hedef} {mal} {n} {gun}.
## Yalnız sona ekle: kayıtlar görevleri "şablon/sıra" kimliğiyle tutar.
const LISTE := {
	# ------------------------------------------------ köy
	"kitlik": {"kim": "koy", "adim": ["getir"], "sure": 15, "gorev": [
		["Boş ambar", "{yer} ambarında yalnız fareler kaldı. Muhtar {n} birim {mal} istiyor, yoksa tohumluk da yenecek.", {"mal": "tahil", "n": 12}],
		["Kış sofrası", "Süt kesildi, çocuklar zayıf. {yer} köyüne {n} birim {mal} götür.", {"mal": "peynir", "n": 6}],
		["Tuzsuz et", "Kesilen hayvanlar tuzlanmazsa bir haftada çürür. {yer} köyüne {n} birim {mal} gerek.", {"mal": "tuz", "n": 6}],
		["Kuruyan dere", "Derede balık kalmadı. {yer} halkı alıştığı sofrayı özlüyor: {n} birim {mal}.", {"mal": "balik", "n": 7}]]},
	"onarim": {"kim": "koy", "adim": ["getir", "koru"], "gun": 1, "sure": 16, "gorev": [
		["Yıkılan köprü", "Sel köprüyü aldı. {n} birim {mal} getir, ustalar çalışırken de bir gün yanlarında kal.", {"mal": "kereste", "n": 8}],
		["Değirmen taşı", "Değirmen taşı ortadan çatladı. {n} birim {mal} getir, yenisi yerine oturana dek bir gün bekle.", {"mal": "tas", "n": 7}],
		["Kör sabanlar", "Demirci öldü, sabanlar körleşti. {n} birim {mal} getir ve dağıtımı bir gün gözet.", {"mal": "alet", "n": 3}]]},
	"sifa": {"kim": "koy", "adim": ["getir"], "sure": 9, "gorev": [
		["Ateşli çocuklar", "Üç evde ateş var, dördüncüsü bu sabah başladı. Ebe {n} birim {mal} istiyor. Acele et.", {"mal": "ot", "n": 4}],
		["Yanık merhemi", "Fırın patladı, yaralılar inliyor. Merhem için {n} birim {mal} gerek.", {"mal": "mum", "n": 4}],
		["Öksüren köy", "Bütün köy öksürüyor. Ebenin bildiği tek ilaç {mal}: {n} birim.", {"mal": "bal", "n": 4}]]},
	"cete": {"kim": "koy", "adim": ["avla", "don"], "sure": 14, "oran": 0.6, "gorev": [
		["Kuyudaki leş", "Haraç alamayan çete kuyuya leş attı. Onları bul, dağıt ve köye haber ver.", {"cete": "Kuyucular"}],
		["Gece ateşleri", "Sırtta her gece yabancı ateşler yanıyor. Kim olduklarını sorma, gitsinler yeter.", {"cete": "Sırt eşkıyası"}],
		["Çalınan çan", "Köyün çanını söküp götürdüler. Çan olmadan kimse kimseyi uyaramaz.", {"cete": "Çan hırsızları"}],
		["Kaçak lejyon", "Bozgundan kaçan askerler köyü kışla sanıyor. Silahları iyi, niyetleri kötü.", {"cete": "Kaçak askerler"}]]},
	"kayip": {"kim": "koy", "adim": ["ara", "don"], "sure": 14, "gorev": [
		["Oduna giden çocuk", "On yaşındaki Miro oduna gitti, dönmedi. Çevre köylerden birinde olmalı.", {"bulunan": "Miro'yu bir ağılda, kuzuların arasında uyurken buldun."}],
		["Yaşlı ozan", "Ozan düğüne giderken yolunu şaşırmış. Aklı gelip gidiyor, türküleri hiç gitmiyor.", {"bulunan": "Ozan meydanda yanlış düğünde çalıyor, kimsenin de şikâyeti yok."}],
		["Kaçan gelin", "Gelin düğün sabahı ortadan kayboldu. Babası onu geri istiyor, annesi iyi olduğunu bilse yeter.", {"bulunan": "Gelini bir dokuma tezgâhının başında buldun. Annesine bir mektup verdi."}],
		["Ebenin çırağı", "Ebe hastalandı, işi bilen tek kişi çırağı. O da çevre köylerden birine doğuma gitmiş.", {"bulunan": "Çırak ikiz doğurtmuş, elleri hâlâ titriyor. Hemen atına bindi."}]]},
	"nobet": {"kim": "koy", "adim": ["koru"], "gun": 3, "sure": 12, "gorev": [
		["Hasat nöbeti", "Başaklar biçilene kadar üç gün köyde kal. Seni gören hırsız iki kez düşünür.", {}],
		["Yas günleri", "Muhtar öldü, yenisi üç gün sonra seçilecek. O güne kadar kimse kimsenin kapısını kırmasın.", {}],
		["Kurt kışı", "Kurtlar sokaklara indi. Ateşler yanık, askerlerin uyanık olsun: üç gün.", {}]]},
	"kan": {"kim": "koy", "adim": ["avla", "karar"], "sure": 14, "oran": 0.7, "karar": "reis", "gorev": [
		["Dul Sena'nın davası", "Sena'nın kocasını vuran çete hâlâ yakında. Reislerini istiyor, öcünü değil: \"Yüzüme baksın yeter.\"", {"cete": "Sena'nın katilleri"}],
		["Yakılan ağıl", "Ağılı içindekilerle yaktılar. Köy öfkeli, reis eline geçerse ne yapacağını sen bileceksin.", {"cete": "Ağıl yakanlar"}],
		["Vergi adına", "Sahte tahsildarlar iki kez vergi topladı. Reislerinin üstünde gerçek bir mühür varmış.", {"cete": "Sahte tahsildarlar"}]]},
	"dilekce": {"kim": "koy", "adim": ["git", "don"], "sure": 16, "gorev": [
		["Mühürsüz dilekçe", "Köylünün yazısını kimse okumuyor. Sen götürürsen {hedef} şehrinde okurlar. Yanıtla geri dön.", {"hedef": "sehir"}],
		["Su hakkı", "Dere iki köyün, defterde birinin. {hedef} şehrindeki eski defteri buldur, kopyasını getir.", {"hedef": "sehir"}],
		["Askerdeki oğul", "Halime'nin oğlu {hedef} kalesinde nöbetçi. Yaşıyor mu, bir sor ve dön.", {"hedef": "kale"}]]},
	"goc": {"kim": "koy", "adim": ["avla", "git"], "sure": 15, "oran": 0.6, "gorev": [
		["Yeni ocak", "Altı aile {hedef} köyüne göçüyor. Önce yolu tutanları dağıt, sonra aileleri yerine ulaştır.", {"hedef": "koy", "cete": "Yol kesenler"}],
		["Çanak ustaları", "Ustalar {hedef} köyünde kil bulmuş. Peşlerindeki alacaklılar ise defter değil bıçak taşıyor.", {"hedef": "koy", "cete": "Alacaklı takımı"}],
		["Sürgün yolu", "Köyün istemediği bir aile {hedef} köyüne gidecek. Taş atanlar bu kez pusu kurmuş.", {"hedef": "koy", "cete": "Pusudakiler"}]]},
	"suru": {"kim": "koy", "adim": ["ara", "avla", "don"], "sure": 18, "oran": 0.65, "gorev": [
		["Çalınan sürü", "Yüz elli koyun bir gecede gitti. Birileri satın almış olmalı. Önce izi, sonra hırsızı bul.", {"cete": "Sürü hırsızları", "bulunan": "Bir kasap kulağı çentikli koyunları tanıdı ve satanların yerini fısıldadı."}],
		["Kör at", "Köyün tek damızlığı kör ama soylu bir at. Çalanlar kör olduğunu bilmiyor.", {"cete": "At hırsızları", "bulunan": "Nalbant tek gözlü bir seyisi anlattı. Kampları yakında."}],
		["Arı kovanları", "Kırk kovan bal, kırk aile ekmek demekti. Hırsızların yüzü şiş, tanıması kolay.", {"cete": "Şiş yüzlüler", "bulunan": "Şifacı dün yüzü şiş altı adama merhem satmış. Gittikleri yolu gösterdi."}]]},
	# ------------------------------------------------ kale
	"devriye": {"kim": "kale", "adim": ["devriye"], "n": 3, "sure": 14, "gorev": [
		["Sınır turu", "Komutanın adamı az, sınırı uzun. Şu üç köye uğra, sancağını görsünler: {hedef}.", {}],
		["Sessiz köyler", "Üç köyden bir haftadır haber yok. Birer birer bak: {hedef}.", {}],
		["Asker yazımı", "Defterdeki adlarla köydeki adamlar tutmuyor. Üç köyde sayım yap: {hedef}.", {}],
		["Yeni buyruk", "Yeni yasa üç köyde meydanda okunacak: {hedef}. Yüksek sesle ve gülmeden.", {}]]},
	"takviye": {"kim": "kale", "adim": ["asker"], "sure": 12, "gorev": [
		["Eksik nöbet", "Surlarda iki mazgala bir adam düşüyor. Garnizona {n} asker bırak.", {"n": 5}],
		["Ölülerin yeri", "Hastalık koğuşu boşalttı. Kale {n} sağlam asker arıyor.", {"n": 8}],
		["Sonuncu kule", "Doğu kulesi boş, düşman da bunu biliyor. {n} asker yeter.", {"n": 3}]]},
	"ikmal": {"kim": "kale", "adim": ["getir"], "sure": 15, "gorev": [
		["Paslı kılıçlar", "Cephanelikte kılıçtan çok pas var. {n} birim {mal} getir.", {"mal": "silah", "n": 3}],
		["Delik zırhlar", "Zırhların deliğinden kış giriyor. {n} birim {mal} getir.", {"mal": "zirh", "n": 2}],
		["Örs aç kaldı", "Kale demircisi iki haftadır oturuyor. {n} birim {mal} getir de canı sıkılmasın.", {"mal": "demir", "n": 6}],
		["Donan nöbetçiler", "Nöbetçiler ateşin başından ayrılamıyor. {n} birim {mal} surları yeniden doldurur.", {"mal": "kurk", "n": 4}]]},
	"gozetle": {"kim": "kale", "adim": ["git", "don"], "sure": 18, "gorev": [
		["Kaç mazgal", "{hedef} kalesinin önünden bir yolcu gibi geç, ışık yanan mazgalları say ve dön.", {"hedef": "kale"}],
		["Komşunun ambarı", "{hedef} kalesine giren arabaları izle. Dolu giren çok, boş çıkan azsa savaş yakındır.", {"hedef": "kale"}],
		["Yeni sancak", "{hedef} kalesinde yeni bir sancak görülmüş. Kimin olduğunu gözünle gör.", {"hedef": "kale"}]]},
	"sinav": {"kim": "kale", "adim": ["zafer"], "sure": 20, "gorev": [
		["Sözün değil kılıcın", "Komutan övgü mektuplarını ateşe atıyor. \"{n} savaş kazan, sonra konuşalım.\"", {"n": 2}],
		["Kıdemlinin iddiası", "Kıdemli çavuş senin {n} savaş çıkaramayacağına bir fıçı şarap koydu.", {"n": 3}],
		["Boş sancak direği", "Kalenin direği boş. {n} zafer kazan, o akşam senin sancağın çekilsin.", {"n": 2}]]},
	"kacak": {"kim": "kale", "adim": ["ara", "avla", "karar"], "sure": 18, "oran": 0.6, "karar": "kacak", "gorev": [
		["Kapıyı açan", "Kuşatma gecesi kapıyı içeriden açan subay hâlâ kayıp. Köylerde saklanıyor, yanında da silahlı adamlar var.", {"cete": "Hain subayın adamları", "bulunan": "Hancı subayı mühürlü yüzüğünden tanımış. Geceyi yakındaki kampta geçiriyor."}],
		["Kasayı alan", "Üç aylık maaşla birlikte kasadar da gitti. Askerler ikisini de geri istiyor.", {"cete": "Kasadarın korumaları", "bulunan": "Bir çocuk yolda bulduğu gümüşü gösterdi. İz ormana gidiyor."}],
		["Silah bırakan bölük", "Bir çavuş emre uymadı, bölüğünü silahıyla birlikte götürdü. Nedenini kimse söylemiyor.", {"cete": "Firari bölük", "bulunan": "Köylüler çavuşa ve askerlerine ekmek vermiş. Çekinerek kamplarını gösterdiler."}]]},
	"ulak": {"kim": "kale", "adim": ["git"], "sure": 0, "gorev": [
		["At çatlatan", "Bu mektup {hedef} kalesine {gun} gün içinde varmazsa hiç varmasın.", {"hedef": "kale"}],
		["Bozulan ateşkes", "Ateşkes {gun} gün sonra bitiyor, {hedef} kalesinin haberi yok.", {"hedef": "kale"}],
		["Parola", "Parola değişti. {hedef} şehrindeki nöbetçiler {gun} gün içinde öğrenmezse kendi adamlarını vuracak.", {"hedef": "sehir"}],
		["Son dilek", "Yaşlı komutan ölüyor. {hedef} şehrindeki kızı {gun} gün içinde haber alırsa yetişebilir.", {"hedef": "sehir"}]]},
	"rehine": {"kim": "kale", "adim": ["avla", "git", "karar"], "sure": 18, "oran": 0.75, "karar": "rehine", "gorev": [
		["Komutanın yeğeni", "Yeğeni kaçıranları yen, çocuğu {hedef} köyündeki annesine götür.", {"hedef": "koy", "cete": "Fidyeciler"}],
		["Haritacı", "Kaçırılan haritacının kafasında bütün gizli geçitler var. Kurtar, {hedef} köyündeki evine ulaştır.", {"hedef": "koy", "cete": "Harita avcıları"}],
		["Üç çırak", "Üç demirci çırağını zorla çalıştırıyorlar. Kurtar ve {hedef} köyüne, ustalarına götür.", {"hedef": "koy", "cete": "Kaçak ocakçılar"}]]},
	"nobetdegisim": {"kim": "kale", "adim": ["git", "koru_hedef"], "gun": 2, "sure": 16, "gorev": [
		["İki gecelik kale", "{hedef} kalesinin askeri cenazeye gidiyor. İki gün surlarda senin adamların dursun.", {"hedef": "kale"}],
		["Hayaletli kule", "{hedef} kalesinde nöbetçiler kuleden kaçıyor. İki gece kal, sabah gülerek in.", {"hedef": "kale"}],
		["Köprübaşı", "{hedef} köyü yolun boğazı. İki gün tut, sonra bizimkiler devralır.", {"hedef": "koy"}]]},
	"talim": {"kim": "kale", "adim": ["zafer", "asker"], "sure": 22, "gorev": [
		["Kan görmüş eller", "Acemiye acemi öğretmen olmaz. Bir savaş kazan, sonra garnizona {n} asker bırak.", {"n": 4, "zafer": 1}],
		["Çavuş aranıyor", "Kalenin çavuşu yok. İki savaştan çıkmış {n} asker bu işi görür.", {"n": 2, "zafer": 2}],
		["Kırk mızrak yarışı", "Komutan komşu kaleyle yarışıyor. Bir zafer ve {n} asker onu öne geçirir.", {"n": 6, "zafer": 1}]]},
	# ------------------------------------------------ şehir
	"yuk": {"kim": "sehir", "adim": ["gotur"], "sure": 18, "gorev": [
		["Kırılacak eşya", "{n} birim {mal} {hedef} şehrine gidecek. Tek parça giderse iyi para var.", {"mal": "comlek", "n": 8, "hedef": "sehir"}],
		["Gelinlik kumaşı", "{n} birim {mal} {hedef} şehrindeki terziyi bekliyor. Terziyi de bir gelin bekliyor.", {"mal": "kumas", "n": 4, "hedef": "sehir"}],
		["Tapınağın yağı", "{hedef} şehrindeki tapınakta kandiller sönmek üzere. {n} birim {mal} götür.", {"mal": "yag", "n": 6, "hedef": "sehir"}],
		["Mühürlü sandıklar", "{n} birim {mal}. {hedef} kalesine varana dek kapaklar açılmayacak, soru da sorulmayacak.", {"mal": "silah", "n": 3, "hedef": "kale"}]]},
	"tahsil": {"kim": "sehir", "adim": ["git", "karar", "don"], "sure": 18, "karar": "borclu", "gorev": [
		["Değirmencinin borcu", "{hedef} köyündeki değirmenci iki yıldır ödemiyor. Git, defteri kapat.", {"hedef": "koy"}],
		["Kaybedilen kumar", "{hedef} köyünden bir delikanlı zarda babasının tarlasını kaybetmiş. Senet bende.", {"hedef": "koy"}],
		["Kefilin payı", "Borçlu öldü, kefili {hedef} köyünde yaşıyor. Kefil olduğunu unutmuş gibi yapıyor.", {"hedef": "koy"}],
		["Ödenmeyen çeyiz", "{hedef} köyündeki aile çeyizin yarısını verdi, öbür yarısı üç yıldır yolda.", {"hedef": "koy"}]]},
	"pazar": {"kim": "sehir", "adim": ["getir"], "sure": 20, "gorev": [
		["Kraliçenin elbisesi", "Terzinin eli hazır, ipeği yok. {n} birim {mal} getiren adını kendi koysun.", {"mal": "ipek", "n": 3}],
		["Aşçıbaşının inadı", "Aşçıbaşı baharatsız sofra kurmam diyor, ziyafet de yaklaşıyor. {n} birim {mal}.", {"mal": "baharat", "n": 3}],
		["Kırık pencere", "Fırtına tapınağın renkli penceresini indirdi. {n} birim {mal} gerek.", {"mal": "cam", "n": 4}],
		["Mavi sancaklar", "Bayram yaklaştı, sancakların mavisi soldu. Boyacılar {n} birim {mal} istiyor.", {"mal": "boya", "n": 4}]]},
	"hirsiz": {"kim": "sehir", "adim": ["ara", "avla", "don"], "sure": 18, "oran": 0.7, "gorev": [
		["Kuyumcunun kapısı", "Kapı kırılmamış, kilit açılmış. Hırsız köylerde mal satıyor, çetesi de yakınında.", {"cete": "Kilitçiler", "bulunan": "Bir köylü karısına pahalı bir yüzük almış. Satanı hemen anlattı."}],
		["Çalınan terazi", "Pazarın mühürlü terazisi yok. O bulunana dek herkes herkesi hırsız sayacak.", {"cete": "Terazi çetesi", "bulunan": "Terazi bir ahırda, altında yem çuvalı. Bırakanlar akşama dönecekmiş."}],
		["Sahte para", "Şehirde kalay kokan altınlar dolaşıyor. Dökenler köylerden birine uğruyor.", {"cete": "Kalpazanlar", "bulunan": "Çocuklar sahte altınlarla oynuyor. Dökenlerin ocağı yakında tütüyor."}]]},
	"lonca": {"kim": "sehir", "adim": ["devriye", "don"], "n": 2, "sure": 22, "hedef": "sehir", "gorev": [
		["Lonca oyları", "Lonca başkanı seçilecek. İki şehirden oy topla, sonra dön: {hedef}.", {}],
		["Ölçü birliği", "Her şehrin arşını ayrı. Demir arşını iki şehre göster ve dön: {hedef}.", {}],
		["Fiyat defteri", "Tüccarlar iki şehrin fiyatını kendi gözünle görmeni istiyor: {hedef}. Sonra dön.", {}]]},
	"yolac": {"kim": "sehir", "adim": ["avla", "devriye"], "n": 2, "sure": 18, "oran": 0.75, "gorev": [
		["Tuz yolu", "Tuz yolunu bir çete tuttu. Dağıt, sonra yol üstündeki köylere yolun açıldığını söyle: {hedef}.", {"cete": "Tuz yolu eşkıyası"}],
		["Son kervan", "Bu yıl üç kervan kayboldu. Dördüncüsü kaybolmasın. Sonra köylere uğra: {hedef}.", {"cete": "Kervan avcıları"}],
		["Geçiş parası", "Kendilerine yol bekçisi diyenler geçiş parası alıyor. Dağıt ve köylere haber ver: {hedef}.", {"cete": "Sahte bekçiler"}]]},
	"sir": {"kim": "sehir", "adim": ["git", "karar"], "sure": 18, "karar": "mektup", "gorev": [
		["Kokulu mektup", "{hedef} şehrindeki bir hanımefendiye verilecek. Kocasına değil. Kesinlikle kocasına değil.", {"hedef": "sehir"}],
		["Mühürsüz anlaşma", "Bu kâğıt {hedef} şehrine gidiyor. İki krallığın mührü de üstünde yok, nedenini sen düşün.", {"hedef": "sehir"}],
		["Veraset", "Zengin bir ihtiyarın son vasiyeti. {hedef} şehrindeki yeğenleri henüz bilmiyor.", {"hedef": "sehir"}],
		["Yıldız haritası", "Müneccim {hedef} şehrindeki meslektaşına bir hesap yolluyor. Hesap doğruysa tutulma bir bayrama denk geliyor.", {"hedef": "sehir"}]]},
	"dugun": {"kim": "sehir", "adim": ["getir", "git"], "sure": 20, "gorev": [
		["Kuru düğün", "Düğünde içecek yok. Önce {n} birim {mal} getir, sonra {hedef} köyündeki damadı uyandırıp haber ver.", {"mal": "sarap", "n": 4, "hedef": "koy"}],
		["Hanın yıldönümü", "Han yüz yaşında. {n} birim {mal} getir, sonra {hedef} köyündeki eski hancıyı davet et.", {"mal": "bira", "n": 6, "hedef": "koy"}],
		["Barış sofrası", "İki aile barışacak. {n} birim {mal} getir, sonra {hedef} köyündeki inatçı amcaya haber ver.", {"mal": "bal", "n": 4, "hedef": "koy"}]]},
	"arsiv": {"kim": "sehir", "adim": ["ara", "git"], "sure": 20, "gorev": [
		["Kayıp cilt", "Tarihin üçüncü cildi köylerden birinde. Bul ve {hedef} şehrindeki kâtibe ver.", {"hedef": "sehir", "bulunan": "Cilt bir masanın kısa ayağının altındaydı. Yerine bir taş koydun."}],
		["Eski türkü", "Unutulmuş bir türküyü bilen son kadın köylerden birinde. Türküyü yazıp {hedef} şehrine götür.", {"hedef": "sehir", "bulunan": "Kadın önce söylemedi. Sonra bütün köy sustu ve hepsini söyledi."}],
		["Mezar taşı", "Eski bir kralın mezar taşı köylerden birinde eşik olmuş. Yazıyı kopyala, {hedef} şehrine götür.", {"hedef": "sehir", "bulunan": "Yazı silinmek üzereydi. Kömürle kâğıda geçirdin."}]]},
	"takas": {"kim": "sehir", "adim": ["gotur", "don"], "sure": 24, "gorev": [
		["İlk numune", "{n} birim {mal} {hedef} şehrindeki tüccara gidecek. Beğenip beğenmediğini öğren ve dön.", {"mal": "ipek", "n": 2, "hedef": "sehir"}],
		["Rehin mallar", "{n} birim {mal} {hedef} şehrindeki rehinciye gidecek. Senedi geri getirmeyi unutma.", {"mal": "gumus", "n": 3, "hedef": "sehir"}],
		["Denenmemiş şarap", "{n} birim {mal} {hedef} şehrindeki hancıya gidecek. Yüzünü iyi izle, sonra gelip anlat.", {"mal": "sarap", "n": 4, "hedef": "sehir"}]]},
}

## Karar -> [metin, [[seçenek, sonuç, etki, ödül çarpanı], ...]]
const KARARLAR := {
	"reis": ["Reis diz çökmüş, elleri bağlı. Gözü yerde değil, sende.", [
		["Köye teslim et", "Köy onu yargıladı. Karar ağırdı ama karardı.", {"un": 4}, 1.0],
		["Fidyesini al ve bırak", "Kesesi beklediğinden ağırdı. Köyde ise kimse kapısını açmadı.", {"altin": 320, "un": -4}, 0.4],
		["Adamlarıyla ordunda çalıştır", "Borcunu askerin olarak ödeyecek. Bir gözün üstünde olsun.", {"asker": 4}, 0.7]]],
	"kacak": ["Aradığın adam kaçmayı bırakmış. \"Götürürsen asarlar,\" diyor. \"Ama nedenini bir dinle.\"", [
		["Dinle ve kaleye teslim et", "Anlattıkların yargıda okundu. Ceza hafifledi, söz sende kaldı.", {"un": 3}, 1.0],
		["Bırak gitsin", "Kaleye boş döndün. Bir ay sonra kapına imzasız bir kese bırakıldı.", {"altin": 90, "moral": 4}, 0.3],
		["Olduğu yerde cezasını ver", "Komutan soru sormadı. Askerlerin de sormadı, ama o gece ateşin başı sessizdi.", {"altin": 80, "moral": -4}, 1.0]]],
	"rehine": ["Kapı açılıyor, sarılıyorlar. Aile elindeki her şeyi önüne koyuyor. Çok bir şey değil.", [
		["Hiçbir şey alma", "Adın o köyde çocuklara konacak.", {"un": 6}, 1.0],
		["Yalnız bir ekmek al", "Ekmek hâlâ sıcaktı. Askerlerin paylaştı.", {"moral": 6, "un": 2}, 1.0],
		["Payını al", "Aldın. Hakkındı. Kapı arkandan hızlı kapandı.", {"altin": 120, "un": -3}, 1.0]]],
	"borclu": ["Borçlunun evinde bir masa, iki tabure, üç çocuk var. Senet elinde.", [
		["Parayı zorla al", "Masayı, tabureleri ve ineği aldın. Hesap tuttu.", {"un": -3}, 1.3],
		["Taksite bağla", "İlk taksit üç yumurta ve bir söz oldu. Tüccar homurdandı, kabul etti.", {"un": 3}, 0.8],
		["Borcu cebinden öde", "Senedi ocağa attın. Ateşi küçüktü, ama yetti.", {"altin": -100, "un": 9}, 1.0]]],
	"mektup": ["Kâğıt gevşek katlanmış. Açıp okusan kimse anlamaz.", [
		["Açmadan teslim et", "Alan kişi önce katlara, sonra sana baktı. Başını eğdi.", {"un": 3}, 1.0],
		["Oku, sonra teslim et", "Okuduğun sana bir süre yeter. Bilgiyi pazarda sattın, mektubu yine teslim ettin.", {"altin": 140, "un": -2}, 0.9],
		["Yak ve boş dön", "Kimi haberler yolda ölmeli. Seni yollayan bir daha selam vermedi.", {"moral": 5}, 0.0]]],
}
