extends RefCounted
## 0.80 "Kırık Tahtın Varisleri": on bölümün metni, adımları ve kararları; altı son.
## Adım türleri: git (hedef yer), yen (hikâye ordusu), asker, un, dost (ilişkisi eşiği aşan krallık sayısı),
## zafer (kazanılan savaş), fetih (alınan ya da savunulan sur; "un" ile de geçilir), azik, bekle.
## Etkiler: adalet, demir, golge eksenleri; altin, un, moral, asker, iliski (bütün krallıklar), deva, tarn, ysolde.

const DAVET := "Yol kenarındaki handa seni bekleyen biri var. Yaşlı bir kadın, üstünde is kokan bir pelerin. Masaya küçük bir kese bırakıyor. İçinden yarısı erimiş bir mühür parçası çıkıyor.\n\n\"Adım Mihra. İmparator Aurel'in mühürdarıydım. Kırk yıl önce Solgun Saray yandığında mühür üçe bölündü, taht da ülkeyle birlikte. Bu parça senin ailenin kapısına bırakılmıştı. Neden bıraktığımı öğrenmek ister misin?\""

const BOLUMLER := [
	{
		"ad": "Küller Arasında",
		"giris": "Mihra yanan sarayı anlatırken sesi hiç titremiyor. Yangın kaza değildi, diyor. İmparatorun naibi Orhan Veyl kapıları dışarıdan kilitletti. Veyl o gece öldü sanıldı. Ama son bir yıldır, taht üstüne konuşan herkes birer birer kayboluyor ve kaybolanların kapısına bir avuç kül bırakılıyor.\n\n\"Tarn adında bir haberci vardı. Yangını gören son kişi. En son buralarda görülmüş. Külcüler ondan önce davranmadan bul onu.\"",
		"adimlar": [
			{"tur": "git", "yer": "koy", "metin": "Tarn'ı %s köyünde ara"},
			{"tur": "yen", "ad": "Külcüler", "oran": 0.55, "metin": "Tarn'ın izini süren Külcüleri dağıt"},
		],
		"karar": "Tarn'ı bir ahırın samanlığında buluyorsun. Konuşamıyor, dilini Veyl aldırmış. Avucuna bir şekil çiziyor: üç parçaya bölünmüş bir güneş. Yakaladığın Külcü ise köşede bağlı duruyor ve gözünü kapıdan ayırmıyor.",
		"secenekler": [
			{"metin": "Külcüyü köyün meclisine teslim et", "etki": {"adalet": 1, "un": 4}, "sonuc": "Köylüler onu ağaca bağlamak istedi, meclis yargılamakta diretti. Tarn olanı biteni kapıdan izledi. Sonra eşyasını topladı ve atının yanına geldi. Artık seninle."},
			{"metin": "Konuşana kadar soğukta beklet", "etki": {"demir": 1, "altin": 120}, "sonuc": "Şafağa doğru konuştu. Bir para deposunun yerini verdi, bir de isim: Kül Naibi. Tarn sana uzun uzun baktı. Yine de geldi."},
			{"metin": "Serbest bırak ve peşine Tarn'ı tak", "etki": {"golge": 1, "tarn": 1}, "sonuc": "Külcü koşa koşa efendilerine gitti. Tarn da onun gölgesi oldu. Üç gün sonra elinde küçük bir haritayla döndü ve ilk kez gülümsedi."},
		],
	},
	{
		"ad": "İlk Sancak",
		"giris": "\"Bir mühür parçasıyla kimse seni dinlemez,\" diyor Mihra. \"Ardında duran insanlarla dinlerler.\"\n\nTarn'ın haritası eski imparatorluk muhafızlarının kışlasını gösteriyor. Komutanları Ysolde Korr kırk yıl önce bir çavuştu. Sarayın kapısını kıramadığı günden beri kılıcını kınından çıkarmamış.",
		"adimlar": [
			{"tur": "asker", "n": 25, "metin": "Sancağının altında en az 25 asker topla"},
			{"tur": "git", "yer": "kale", "metin": "Ysolde Korr ile %s önünde buluş"},
			{"tur": "zafer", "n": 1, "metin": "Bir savaş kazan ki muhafızlar seni görsün"},
		],
		"karar": "Ysolde savaş alanında ölüler arasında dolaşıyor, düşmüş bir düşmanın gözlerini kapatıyor. \"Askerlerim yirmi üç kişi,\" diyor. \"Hepsi yaşlı, hepsi inatçı. Sana katılırlarsa ne için ölecekler?\"",
		"secenekler": [
			{"metin": "\"Kimsenin kapısı bir daha dışarıdan kilitlenmesin diye.\"", "etki": {"adalet": 1, "ysolde": 1, "asker": 8}, "sonuc": "Ysolde uzun süre sustu. Sonra kılıcını kırk yıldır ilk kez çekti ve yere, ayaklarının önüne sapladı. Muhafızların genç çırakları o akşam safına geçti."},
			{"metin": "\"Zafer için. Zafer herkesi doyurur.\"", "etki": {"demir": 1, "asker": 12}, "sonuc": "\"Dürüst bir yanıt,\" dedi Ysolde. Adamlarını verdi. Kılıcını vermedi."},
			{"metin": "\"Hiç kimse ölmeyecek. Onları başka bir iş için istiyorum.\"", "etki": {"golge": 1, "altin": 200}, "sonuc": "Yaşlı muhafızlar şehirlerin kapılarına, kilerlerine, mutfaklarına dağıldı. Kimse yaşlı bir uşağa ikinci kez bakmaz. Ysolde bunu sevmedi ama anladı."},
		],
	},
	{
		"ad": "Kaybolan Mühür",
		"giris": "Mührün ikinci parçası bir tüccarın kervanındaymış. Kervan yola çıkmış, varmamış. Mihra yolun üstünde bulunan bir arabayı gösteriyor: yük yerinde, atlar yerinde, koltukta bir avuç kül.\n\n\"Veyl de arıyor. Ama elinde Tarn yok, senin elinde var.\"",
		"adimlar": [
			{"tur": "git", "yer": "sehir", "metin": "%s çarşısında kaybolan kervanı soruştur"},
			{"tur": "yen", "ad": "Mühür avcıları", "oran": 0.7, "metin": "Kervanı basan mühür avcılarını yen"},
		],
		"karar": "Avcıların çadırında mühür parçasını buluyorsun. Yanında bir çocuk var, dokuz yaşında, adı Deva. Boynundaki zincirde aynı güneş işareti asılı. Mihra çocuğu görünce duvara tutunuyor. \"Aurel'in torunu,\" diye fısıldıyor. \"Yaşıyormuş.\"",
		"secenekler": [
			{"metin": "Deva'yı yanına al ve kim olduğunu ona anlat", "etki": {"adalet": 1, "deva": 1}, "sonuc": "Deva hepsini dinledi. Sonra sordu: \"Taht rahat bir şey mi?\" Mihra ilk kez o gün ağladı."},
			{"metin": "Deva'yı uzak bir köye, güvenli bir aileye yolla", "etki": {"adalet": 1, "golge": 1}, "sonuc": "Kimse nerede olduğunu bilmiyor. Tarn dışında kimse. Çocuk giderken zincirini senin avucuna bıraktı."},
			{"metin": "Varisi elinde tuttuğunu krallıklara duyur", "etki": {"demir": 1, "un": 12, "deva": 1}, "sonuc": "Haber atlardan hızlı gitti. Artık adını bilmeyen kral yok. Deva'nın kapısında da artık dört nöbetçi var."},
		],
	},
	{
		"ad": "Sekiz Taht",
		"giris": "Üçüncü parçayı tek kişi saklamıyor. Yangından sonra sekiz krallık onu eritip sekize bölmüş ve her taht bir damlasını kendi tacına koymuş. Birleşemesinler diye.\n\n\"Hepsini zorla alamazsın,\" diyor Mihra. \"Hepsini ikna etmene de gerek yok. Birkaçının sana kapı açması yeter. Gerisi merakından gelir.\"",
		"adimlar": [
			{"tur": "un", "n": 60, "metin": "Adını duyur: ünün 60 olsun"},
			{"tur": "dost", "n": 2, "esik": 15, "un": 120, "metin": "En az iki krallıkla ilişkini 15'e çıkar (120 ün de yeter)"},
			{"tur": "git", "yer": "sehir", "uzak": true, "metin": "Elçilerin toplandığı %s şehrine git"},
		],
		"karar": "Uzun masada sekiz elçi, sekiz ayrı şarap. Herkes birbirinin kadehine bakıyor. Karvhal elçisi baltasını masaya koyuyor, Sereth elçisi gülümsüyor. Söz sana geliyor.",
		"secenekler": [
			{"metin": "\"Tacınızı istemiyorum. Yalnız bir daha yanmayacak bir masa istiyorum.\"", "etki": {"adalet": 1, "iliski": 6}, "sonuc": "Önce kimse kıpırdamadı. Sonra Halvenia elçisi tacındaki damlayı söküp masaya bıraktı. Ses, taşa düşen bir yüzük sesiydi."},
			{"metin": "\"Damlaları vereceksiniz. Bugün isteyerek, yarın mecburen.\"", "etki": {"demir": 2, "iliski": -5, "un": 10}, "sonuc": "Üç elçi damlalarını masaya fırlatıp kalktı. Beşi kaldı. Kalanların gözünde korku vardı, ama sekiz damla da masadaydı."},
			{"metin": "Her elçiyle gece ayrı ayrı konuş", "etki": {"golge": 2, "altin": -150}, "sonuc": "Sabaha karşı sekiz elçinin sekizi de yalnız kendisinin seninle anlaştığını sanıyordu. Damlalar sekiz ayrı kesede geldi."},
		],
	},
	{
		"ad": "Kan ve Sadakat",
		"giris": "Ysolde'nin muhafızlarından biri ölü bulundu. Kapısında kül. Ertesi sabah bir mektup geldi, Veyl'in kendi eliyle: \"Seninle aynı şeyi istiyoruz. Tek bir taht. Bana mührü getir, sağ kolum ol. Yoksa yanındakileri sırayla yakacağım.\"\n\nMihra mektubu okuyup mumun alevine tutuyor. Eli bu kez titriyor.",
		"adimlar": [
			{"tur": "bekle", "gun": 2, "metin": "Muhafızların yas gününü bekle"},
			{"tur": "zafer", "n": 2, "metin": "Veyl'e yanıtını savaş alanında ver: iki savaş kazan"},
			{"tur": "yen", "ad": "Veyl'in tahsildarları", "oran": 0.8, "metin": "Veyl'in tahsildarlarını durdur"},
		],
		"karar": "Tahsildarların başı tanıdık çıkıyor: Ysolde'nin öz kardeşi. Yangın gecesi kapıyı kilitleyenlerden biriymiş. Diz çökmüş, af dilemiyor. Ysolde kılıcını sana uzatıyor. \"Benim elim titrer,\" diyor. \"Karar senin.\"",
		"secenekler": [
			{"metin": "Yargılansın, cezasını yaşayarak çeksin", "etki": {"adalet": 2, "ysolde": 1}, "sonuc": "Kardeşi yanan sarayın taşlarını taşımaya yollandı. Ysolde her ay bir gün onu görmeye gidiyor. Hiç konuşmuyorlar."},
			{"metin": "Kılıcı al ve işi bitir", "etki": {"demir": 2, "moral": 6}, "sonuc": "Askerler sessizce izledi. O gün kimse senden şüphe etmedi. Ysolde de kılıcını geri istemedi."},
			{"metin": "Onu Veyl'e geri yolla, ama senin adamın olarak", "etki": {"golge": 2, "tarn": 1}, "sonuc": "Bir hain iki kez ihanet edebilir. Ysolde bunu öğrendiğinde bir hafta seninle konuşmadı. Ama artık Veyl'in sofrasında bir kulağın var."},
		],
	},
	{
		"ad": "Kışın Kuşatması",
		"giris": "Veyl açığa çıktı. Külcüler artık gölge değil, ordu. Eski imparatorluk ambarlarının bulunduğu kaleye yürüyorlar. Kale düşerse kış boyunca bütün bölge onların ekmeğine muhtaç kalır.\n\n\"Surları tutmayı bilirsin,\" diyor Ysolde. \"Aç insanı tutmak daha zordur.\"",
		"adimlar": [
			{"tur": "azik", "n": 8, "metin": "Ordun için en az 8 günlük azık biriktir"},
			{"tur": "fetih", "n": 1, "un": 110, "metin": "Bir kale ya da şehir al, ya da birini savun (110 ün de yeter)"},
			{"tur": "yen", "ad": "Kül ordusu", "oran": 1.0, "metin": "Ambarlara yürüyen Kül ordusunu yen"},
		],
		"karar": "Kül ordusu geri çekildi. Kalenin avlusunda iki kalabalık var: içeride kalan askerlerin ve kapıya dayanan aç köylüler. Ambar ikisine birden yetmeyecek.",
		"secenekler": [
			{"metin": "Kapıları aç, ambarı köylülerle paylaş", "etki": {"adalet": 2, "moral": -6, "iliski": 4}, "sonuc": "Askerlerin o kış ince çorba içti. Bahar geldiğinde köylerden üç yüz imece işçisi geldi, kimse çağırmamıştı."},
			{"metin": "Önce ordu yesin. Ordu yoksa köy de yok", "etki": {"demir": 2, "moral": 8}, "sonuc": "Kapı kapalı kaldı. Askerlerin güçlü çıktı kıştan. Yolda geçtiğin köylerde ise pencereler kapanıyordu."},
			{"metin": "Ambarı boşalmış göster, tahılı gizlice sat", "etki": {"golge": 2, "altin": 900}, "sonuc": "Tahıl altına döndü, altın da casuslara. Köylüler Veyl'i suçladı. Tarn defteri kapatırken yüzüne bakmadı."},
		],
	},
	{
		"ad": "İhanet Gecesi",
		"giris": "Veyl barış istiyor. Bir ziyafet, tarafsız bir şehirde, silahsız. Mihra gitme diyor. Ysolde git diyor, ama kılıcını masanın altına bağlat.\n\nTarn ise avucuna tek bir kelime yazıyor: \"Aramızda.\" Yanındakilerden biri Veyl'e haber uçuruyor.",
		"adimlar": [
			{"tur": "git", "yer": "sehir", "metin": "%s şehrindeki ziyafete git"},
			{"tur": "yen", "ad": "Ziyafet bekçileri", "oran": 0.9, "metin": "Tuzaktan savaşarak çık"},
		],
		"karar": "Hain, Mihra. Kırk yıl önce mührü bölen de oymuş, yangın gecesi kapıyı Veyl'e açan da. \"Bir tahtın bu kadar insanı yaktığını gördüm,\" diyor. \"Bir daha kurulmasın istedim. Seni sevdim ama tahtı sevmedim.\"",
		"secenekler": [
			{"metin": "Bağışla. Korktuğu şeyi sen de gördün", "etki": {"adalet": 2, "mihra": 1}, "sonuc": "Mihra gitti ve üç gün sonra döndü. Yanında Veyl'in ordugâh planı vardı. \"Bağışlanmak,\" dedi, \"kırk yıldır taşıdığımdan ağır.\""},
			{"metin": "Herkesin önünde sürgün et", "etki": {"demir": 1, "un": 8}, "sonuc": "Yaşlı kadın tek başına, yağmurun altında yürüdü. Kimse arkasından konuşmadı. Kimse başka türlü de düşünmedi."},
			{"metin": "Hainliğini bilmiyormuş gibi yap ve onu kullan", "etki": {"golge": 2, "demir": 1}, "sonuc": "Mihra Veyl'e haber uçurmayı sürdürdü. Hepsi yanlıştı, hepsini sen seçtin. Öğrendiği gün hiçbir şey söylemedi, yalnız pelerinini masada bıraktı."},
		],
	},
	{
		"ad": "İmparatorun Mirası",
		"giris": "Mühür tamamlandı. İki parça ve sekiz damla, ustanın örsünde tek bir güneş oldu. Güneşin arkasında bir yazı çıktı: Solgun Saray'ın altındaki mahzenin yeri.\n\nAurel tahtı kime bıraktığını orada yazmış. Veyl de bunu biliyor.",
		"adimlar": [
			{"tur": "git", "yer": "kale", "uzak": true, "saray": true, "metin": "%s yakınındaki yıkık Solgun Saray'a git"},
			{"tur": "asker", "n": 45, "metin": "Son yürüyüş için en az 45 asker topla"},
		],
		"karar": "Vasiyet tek satır: \"Tahtı, onu istemeyene bırakıyorum.\" Mahzende ayrıca Aurel'in hazinesi, sekiz krallığın gizli anlaşmaları ve tek bir sandalye var. Sıradan, tahta bir sandalye.",
		"secenekler": [
			{"metin": "Vasiyeti bütün krallıklara okut", "etki": {"adalet": 2, "iliski": 5}, "sonuc": "Meydanlarda okundu. Kimi güldü, kimi düşündü. Bir yaşlı, torununa dönüp \"Demek o da anlamış,\" dedi."},
			{"metin": "Vasiyeti yak, hazineyi orduna dağıt", "etki": {"demir": 2, "altin": 1200, "moral": 8}, "sonuc": "Kâğıt çabuk yandı. Altın ağırdı, omuzlar sevindi. O gece kimse sandalyeden söz etmedi."},
			{"metin": "Gizli anlaşmaları al, vasiyeti sakla", "etki": {"golge": 2, "altin": 500}, "sonuc": "Her krallığın bir başkasına ettiği ihanet artık senin sandığında. Hiçbirini açman gerekmeyecek. Açabileceğini bilmeleri yeter."},
		],
	},
	{
		"ad": "Son İttifak",
		"giris": "Veyl son ordusunu topladı. Bayraklarında hiçbir arma yok, yalnız gri. \"Taht benim olmayacaksa kimsenin olmasın,\" diye haber salmış. Geçtiği yerde tarla bırakmıyor.\n\nYsolde haritaya bakıyor. \"Yalnız gidersek kazanabiliriz,\" diyor. \"Birlikte gidersek kazandığımız bir şeye benzer.\"",
		"adimlar": [
			{"tur": "dost", "n": 3, "esik": 10, "un": 150, "metin": "Üç krallıkla ilişkini 10'a çıkar (150 ün de yeter)"},
			{"tur": "yen", "ad": "Orhan Veyl", "oran": 1.15, "en_az": 50, "metin": "Orhan Veyl'in son ordusunu yen"},
		],
		"karar": "Veyl devrilmiş bir arabanın yanında oturuyor. Yaşlı, yorgun, elinde bir avuç kül. \"Ben tahtı yakmadım,\" diyor. \"Taht beni yaktı. Şimdi sıra sende.\"",
		"secenekler": [
			{"metin": "Krallıkların önünde yargılansın", "etki": {"adalet": 2, "iliski": 4}, "sonuc": "Yargılama yedi gün sürdü. Sekiz krallık ilk kez aynı kararı imzaladı. Veyl kararı ayakta dinledi."},
			{"metin": "Burada bitsin", "etki": {"demir": 2, "un": 15}, "sonuc": "Rüzgâr avucundaki külü aldı. Askerler adını haykırdı. Sen sesin nereye gittiğine baktın."},
			{"metin": "Yaşasın, ama yalnız senin bildiğin bir yerde", "etki": {"golge": 2}, "sonuc": "Herkes öldüğünü sanıyor. Ayda bir, sana tek soruluk mektuplar yazıyor. Soruları yanıtlaması güç."},
		],
	},
	{
		"ad": "Yeni Çağ",
		"giris": "Solgun Saray'ın avlusu temizlendi. Sekiz krallığın sancakları rüzgârda aynı yöne dalgalanıyor. Ortada o sıradan tahta sandalye duruyor. Herkes sana bakıyor.\n\nBundan sonrası senin sözün.",
		"adimlar": [
			{"tur": "bekle", "gun": 1, "metin": "Sancakların toplanmasını bekle"},
			{"tur": "git", "yer": "kale", "saray": true, "metin": "Son söz için %s yakınındaki Solgun Saray'a dön"},
		],
		"karar": "",
		"secenekler": [],
	},
]

## Sonlar: koşul bütün anahtarların en az o değerde olmasıdır; koşulsuz son her zaman açıktır.
const SONLAR := {
	"tek_taht": {"ad": "Tek Taht", "kosul": {"demir": 6}, "ipucu": "demir iradeyle yönetmiş olmalısın",
		"secim": "Sandalyeye otur ve tacı kendin tak",
		"metin": "Tacı kimsenin elinden almadın. Kendin kaldırdın, kendin taktın. Avluda tek bir ses çıkmadı, sonra binlercesi birden çıktı. Sekiz sancak indi, tek bir sancak yükseldi.\n\nYıllar sonra çocuklar seni iki türlü anlatacak: düzeni geri getiren ve kimseye sormayan.",
		"etki": {"un": 80, "altin": 2500, "iliski": -10}},
	"meclis": {"ad": "Sekizler Meclisi", "kosul": {"adalet": 6}, "ipucu": "adaletle anılmış olmalısın",
		"secim": "Sandalyeyi masanın çevresine koy, yanına yedi tane daha",
		"metin": "Yuvarlak bir masa, sekiz sandalye. Hepsi sıradan, hepsi tahta. İlk toplantı altı saat sürdü ve hiçbir şeye karar verilemedi. Ysolde bunun gördüğü en iyi savaş olduğunu söyledi.\n\nKapı hiçbir zaman kilitlenmedi. İçeriden de, dışarıdan da.",
		"etki": {"un": 50, "iliski": 25}},
	"naip": {"ad": "Çocuğun Tahtı", "kosul": {"deva": 1, "adalet": 4}, "ipucu": "Deva yanında olmalı ve sana güvenmeli",
		"secim": "Deva'yı sandalyeye oturt, yanında dur",
		"metin": "Deva'nın ayakları yere değmedi. \"Rahat değilmiş,\" dedi, bütün avlu duydu. Güldüler. Kırk yıldır o avluda ilk kez gülünüyordu.\n\nSen on yıl boyunca o sandalyenin arkasında durdun. On birinci yıl Deva döndü ve \"Artık oturabilirsin,\" dedi. Sana kendi yaptığı tabureyi gösteriyordu.",
		"etki": {"un": 60, "iliski": 15, "altin": 800}},
	"golge": {"ad": "Görünmeyen El", "kosul": {"golge": 6}, "ipucu": "işini gölgede görmüş olmalısın",
		"secim": "Sandalyeyi boş bırak ve kimin oturacağını sen seç",
		"metin": "Tahta uysal bir kuzen oturdu. İyi giyiniyor, güzel konuşuyor, her sabah masasında bir not buluyor. Notları kimin yazdığını hiç sormadı.\n\nKimse senin için heykel dikmedi. Tarn bir akşam avucuna yazdı: \"En iyisi bu.\"",
		"etki": {"altin": 4000, "un": 10}},
	"kul": {"ad": "Külün Varisi", "kosul": {"demir": 4, "golge": 4}, "ipucu": "hem demire hem gölgeye yaslanmış olmalısın",
		"secim": "Veyl'in yarım bıraktığını tamamla",
		"metin": "Sancakları tek tek sen yaktın. Alevler yükselirken bir an Veyl'in ne gördüğünü anladın. Sonra o an geçti ve geriye yalnız sen kaldın.\n\nArtık kapılara kül bırakılmıyor. Gerek kalmadı. Adın yetiyor.",
		"etki": {"un": 40, "altin": 3000, "iliski": -25, "asker": 20}},
	"kirik_tac": {"ad": "Kırık Taç", "kosul": {}, "ipucu": "",
		"secim": "Mührü örse koy ve parçala",
		"metin": "Çekici üç kez indirdin. İlkinde güneş çatladı, ikincisinde bölündü, üçüncüsünde herkes nefes aldı. Parçaları avludaki çocuklara dağıttın. Biri onu uçurtmasına bağladı.\n\nTaht yok artık. Yarın yine kavga edecekler. Ama hiçbiri bir sandalye için olmayacak.",
		"etki": {"un": 45, "iliski": 10, "moral": 15}},
}
