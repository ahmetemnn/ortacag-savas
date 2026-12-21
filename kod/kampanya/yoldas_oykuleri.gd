extends RefCounted
## 0.58 yoldaş öyküleri: ad -> tanıtım, handaki söz, yemin, veda ve iki bölüm. Etki anahtarları Kesif.etki_uygula ile aynıdır.

const LISTE := {
	"Arven Kılıçdeler": {"tarif": "Aldrenorlu mareşal. Haritaya yalnız ileri giden yollar çizer, zırhının sırtını hiç parlatmaz.",
		"teklif": "Bana hangi kaleyi istediğini söyle, sabaha yolunu çizeyim. Yalnız baştan bil, haritalarıma dönüş yolu çizmem.", "yemin": "Bundan sonra hangi kapıya yürürsen ilk merdiveni ben dayarım.", "veda": "Haritalarımı sana bırakıyorum, ben yürüyen bir orduya gidiyorum.",
		"bolumler": [
			{"baslik": "Sessiz Boru", "metin": "Borazancı, geri çekilme borusunun ağızlığını bulamıyor. Arven ağızlığı kemerindeki keseden çıkarıp masaya koyuyor. Askerin kulağı bu sesi beklerse kimse ileri bakmaz, diyor. Borazancı ise pusuda bölükleri nasıl toplayacağını soruyor. İkisi de senden karar bekliyor.", "secenekler": [
				{"metin": "Ağızlığı borazancıya ver", "sonuc": "Arven tek söz etmeden çadırdan çıkıyor. Borazancı o akşam işareti bölüklere yeniden dinletiyor, acemiler rahatlıyor.", "sadakat": -6, "etki": {"moral": 3}},
				{"metin": "Ağızlık Arven'de kalsın", "sonuc": "Arven ağızlığı kesesine koyup sana selam veriyor. Haber kampta yayılıyor, acemiler ateş başında huzursuz konuşuyor.", "sadakat": 8, "etki": {"moral": -4}},
				{"metin": "Toplanma için yeni işaret bul", "sonuc": "Arven davulla üç vuruşluk bir toplanma işareti belirliyor. Bölükler bunu öğrenene kadar bütün öğleden sonra talim yapıyor.", "sadakat": 4, "etki": {"saat": 4}},
			]},
			{"baslik": "Nehrin Karşı Yakası", "metin": "Arven şafakta bir avuç askerle nehri geçip karşı yakadaki boş gözetleme kulesini tutuyor. Haberci, suyun yükseldiğini ve geçidin akşama kapanacağını söylüyor. Arven'in notunda tek satır var: Kule bizim, adam yollayın. Kimseyi geri çekmeye niyeti yok, yiyeceği de az.", "secenekler": [
				{"metin": "Kuleye asker ve erzak yolla", "sonuc": "Son araba, su dingile çıkmışken geçitten geçiyor. Akşam kulede senin sancağın görünüyor, yoldan geçen tüccarlar bunu konuşuyor.", "sadakat": 10, "etki": {"yiyecek": -6, "saat": 3, "un": 2}},
				{"metin": "Arven'i yazılı emirle geri çağır", "sonuc": "Arven emri iki kez okuyor ve askerlerin hepsini geri getiriyor. Askerler ateş başında ısınıp gülüyor, Arven yemeğe gelmiyor.", "sadakat": -9, "etki": {"moral": 3, "saat": 2}},
				{"metin": "Nehri geçip kararı yerinde ver", "sonuc": "Atın soğuk suda tökezliyor, dizini taşa vuruyorsun. Kuleyi Arven'le geziyor, iki gözcü bırakıp kalan askerlerle dönüyorsun.", "sadakat": 5, "etki": {"saat": 5, "can": -4}},
			]},
		]},
	"Doruk Taşyürek": {"tarif": "Karvhallı piyade kaptanı. Az konuşur, sol elinden eldivenini çıkarmaz, emri bir kez verir.",
		"teklif": "Piyaden sırayı erken bozuyor, talimde gördüm. Bana on gün ver, yerinde durmayı öğrensinler.", "yemin": "Sen yerinde durduğun sürece benim sıram da bozulmaz.", "veda": "Nöbet listesini masana koydum, bu akşamdan sonra adım yok.",
		"bolumler": [
			{"baslik": "Düşen Kalkan", "metin": "Talimde Doruk'un kalkanı yere düşüyor. Çadırda eldivenini çıkarıyor. Sol elinin iki parmağı eski bir donma yüzünden bükülmüyor, artık kayışı da tutamıyor. Bunu senden başka bilen yok. Doruk özür dilemiyor, yalnız emrini soruyor. Yarın sabah piyade talimi var.", "secenekler": [
				{"metin": "Saraca özel kayış yaptır", "sonuc": "Saraç, kalkanı ön kola bağlayan geniş bir kayış dikiyor. Doruk onu gece yarısına kadar deniyor, sonra sana kısaca teşekkür ediyor.", "sadakat": 8, "etki": {"altin": -60}},
				{"metin": "Durumu piyadeye açıkça anlat", "sonuc": "Doruk elini sıranın önünde gösterip talime geçiyor. Açık konuşmana saygı duyuyor ama bazı askerler kaptana kuşkuyla bakıyor.", "sadakat": 4, "etki": {"moral": -3}},
				{"metin": "Talimi yardımcısına devret", "sonuc": "Talim aksamadan bitiyor ve askerler erken dinleniyor. Doruk bütün sabah alanın kenarında durup eldiveninin dikişiyle oynuyor.", "sadakat": -7, "etki": {"moral": 2}},
			]},
			{"baslik": "Ön Sıradaki Yer", "metin": "Doruk'un elindeki eski yarayı artık bütün bölük biliyor. Çavuş Berin bunu ön sıraya yük sayıyor ve kaptanlığı istiyor. Doruk kızmıyor, iki kalkan duvarı kurup karşılıklı denemeyi öneriyor. Kaybederse arka sıraya geçecek. Piyadeler şimdiden iki tarafa ayrılmış, talim alanında senin sözünü bekliyor.", "secenekler": [
				{"metin": "Denemeye izin ver", "sonuc": "Doruk sırasını üç kısa emirle yönetiyor, Berin'in duvarı üçüncü itişte açılıyor. Kaybedenler akşam morluklarına bakıp homurdanıyor.", "sadakat": 9, "etki": {"saat": 2, "moral": -3}},
				{"metin": "Doruk'u denemesiz yerinde tut", "sonuc": "Berin susup sıraya dönüyor, tartışma büyümeden kapanıyor. Doruk yerini bir sınavla değil, senin sözünle koruduğu için rahatsız oluyor.", "sadakat": -4, "etki": {"moral": 2}},
				{"metin": "Kaptanlığı ikisine paylaştır", "sonuc": "İki taraf da kararı kabul edip birlikte yemeğe oturuyor. Doruk bölüğünün yarısını Berin'e sayarak teslim ediyor ve sana bakmıyor.", "sadakat": -8, "etki": {"moral": 5}},
			]},
		]},
	"Mira Ok-gözü": {"tarif": "Velmiralı okçubaşı. Attığı her oku geri toplar, gördüğü su kaynaklarını küçük bir deftere çizer.",
		"teklif": "Okçuların rüzgâra bakmadan atıyor, yarısını eğitirim. Ama biri köylünün kümesine girerse yayını kırarım.", "yemin": "Defterimdeki bütün gizli yollar artık senin de yolun.", "veda": "Oklarımı saydım, eksik yok, sende bir şeyim kalmadı.",
		"bolumler": [
			{"baslik": "Kuru Dere Ambarı", "metin": "Mira keşif sırasında kuru bir derenin kıyısında çalıyla örtülmüş bir tahıl çukuru buluyor. Tahılı yakındaki köy kış için saklamış. Mira yerini yalnız sana söylüyor. Levazımcı bir şey sezmiş, ordunun yiyeceğinin azaldığını hatırlatıp Mira'nın ne bulduğunu soruyor.", "secenekler": [
				{"metin": "Çukuru olduğu gibi bırak", "sonuc": "Mira çalıları eski yerine diziyor ve kendi izlerini siliyor. Levazımcı akşam payları küçültüyor, askerler kazanın başında söyleniyor.", "sadakat": 9, "etki": {"moral": -4}},
				{"metin": "Köyden tahıl satın al", "sonuc": "Muhtar, yerin bilindiğini anlayınca önce ürküyor, sonra parayı sayıp altı çuval veriyor. Mira sırrı açtığın için bozuluyor ama ödemeni doğru buluyor.", "sadakat": 3, "etki": {"altin": -80, "yiyecek": 8, "guven": 3}},
				{"metin": "Tahılın yarısını aldır", "sonuc": "Arabalar gece dolu dönüyor. Sabah köylüler açık çukurun başında toplanıyor, Mira defterinden o sayfayı yırtıp ateşe atıyor.", "sadakat": -13, "etki": {"yiyecek": 10, "guven": -8}},
			]},
			{"baslik": "Gümüş Tas", "metin": "Tahıl çukurunun yakınındaki köyden bir ihtiyar, çalınan gümüş tasını arıyor. Tas, Mira'nın en iyi izcisi Tamer'in ok torbasından çıkıyor. Mira onu savunmuyor, yayını elinden alıp kamptan kovmak istiyor. Yarınki yolu bilen tek izci ise Tamer.", "secenekler": [
				{"metin": "Mira'nın cezasını onayla", "sonuc": "Tamer yayını bırakıp gidiyor, ihtiyar tasını koynuna koyuyor. Ertesi gün Mira yolu tek başına arıyor ve ordu saatlerce bekliyor.", "sadakat": 10, "etki": {"guven": 5, "saat": 6}},
				{"metin": "Tası ver, izciyi kampta tut", "sonuc": "İhtiyar tasını alıp gidiyor, Tamer sabah orduyu kestirmeden geçiriyor. Mira onunla konuşmuyor, sana da yalnız rapor veriyor.", "sadakat": -8, "etki": {"guven": 2}},
				{"metin": "İzciyi köyde çalışmaya yolla", "sonuc": "Tamer bütün gün ihtiyarın çitini onarıyor ve akşam elleri kabarmış dönüyor. Mira yayını ona geri veriyor ama önce torbasını arıyor.", "sadakat": 4, "etki": {"guven": 4, "saat": 8}},
			]},
		]},
	"Bastian Kara": {"tarif": "Drakmorlu mühendis. Kaşları ocakta yanmış, mancınığına Huysuz der, çekicini yastık yapar.",
		"teklif": "Mancınıkların odun yığını gibi, utanmasam yakıp ısınırdım. Beni al, sana sur deviren bir şey yapayım.", "yemin": "Anama bile elletmediğim Huysuz'u sana emanet ederim.", "veda": "Çekicimi aldım, gıcırdayan ne varsa artık kendin yağla.",
		"bolumler": [
			{"baslik": "Huysuz'un Kolu", "metin": "Bastian mancınığı Huysuz'u her sabah söverek yağlıyor. Bu sabah atış kolunda bir çatlak buluyor. Yakın köyün duran değirmeninde kola uygun bir meşe mil var, köylüler baharda değirmeni yeniden çalıştırmayı düşünüyor. Bastian baltasını omzuna almış, senden izin istiyor.", "secenekler": [
				{"metin": "Mili parasını verip al", "sonuc": "Köylüler kısa bir pazarlıktan sonra mili kendileri söküyor. Bastian fiyata sövüyor ama meşeyi okşaya okşaya kampa taşıyor.", "sadakat": 6, "etki": {"altin": -90, "guven": 2}},
				{"metin": "Mili para vermeden söktür", "sonuc": "Bastian mili hemen söküp getiriyor, keyfinden türkü söylüyor. Değirmenci boş yuvaya bakıyor, köylüler kapılarını size kapatıyor.", "sadakat": 10, "etki": {"guven": -8}},
				{"metin": "Ormandan meşe kestir", "sonuc": "Bastian yaş ağacı bütün gün yontuyor ve her yongada söyleniyor. Kol yerine oturuyor, o da su toplamış avuçlarını sana gösteriyor.", "sadakat": -4, "etki": {"saat": 7}},
			]},
			{"baslik": "Deneme Atışı", "metin": "Huysuz'un yeni kolu takılı. Krallığın bir komutanı atışı izlemeye geliyor ve yıkık surun kapısını vurmanızı bekliyor. Bastian kulağına eğilip gerilen koldan ince bir ses geldiğini söylüyor. Yine de en ağır taşı atmak istiyor. Kol dayanmazsa herkes görecek.", "secenekler": [
				{"metin": "En ağır taşı attır", "sonuc": "Taş kapıyı ortasından deliyor, izleyenler bağırıyor. Koldan kopan bir kıymık senin omzunu yarıyor, Bastian yarayı kendi gömleğiyle sarıyor.", "sadakat": 10, "etki": {"un": 3, "can": -6}},
				{"metin": "Hafif taşla dene", "sonuc": "Kol dayanıyor ama taş kapının önüne düşüyor. Komutan alayla gülümseyip gidiyor, Bastian ise sesin geldiği yeri bulduğu için memnun.", "sadakat": 3, "etki": {"un": -2}},
				{"metin": "Atışı iptal et, kolu söktür", "sonuc": "Komutan boşuna geldiği için soğuk bir selamla ayrılıyor. Bastian kolu söküp yeniden sıkıyor ve akşama kadar sana sırtını dönüyor.", "sadakat": -8, "etki": {"iliski": -2, "saat": 4}},
			]},
		]},
	"Yaren Rüzgâr": {"tarif": "Tuvraklı süvaribaşı. Yemeğini eyerde yer, canı sıkılınca atının yelesini örer.",
		"teklif": "Şu tepenin ardında ne var, biliyor musun? Ben de bilmiyorum, beni işe al da gidip bakayım.", "yemin": "Nereye gidersem gideyim, atımın başı akşam senin kampına döner.", "veda": "Burada çok oturdum, atım bile yolu unuttu, hoşça kal.",
		"bolumler": [
			{"baslik": "Tepedeki Yarış", "metin": "Yaren kampta üç gün durunca atının yelesini dördüncü kez örüyor. Krallığın süvarilerinden Kemre, karşı tepedeki yalnız ağaca kadar 60 altınına yarış öneriyor. Yaren'in atı dün nallandı, nalbant bir gün dinlensin diyor. Yaren çoktan eyerde, senin cevabını bekliyor.", "secenekler": [
				{"metin": "Hemen yarışmasına izin ver", "sonuc": "Yaren bir boy farkla kaybediyor ve gülerek dönüyor. Kemre altınları alıyor, krallığın süvarileri akşam sizin ateşinize oturuyor.", "sadakat": 9, "etki": {"altin": -60, "iliski": 2}},
				{"metin": "Yarışı yarına bırak", "sonuc": "Yaren sabaha kadar kampta dolanıp nöbetçileri bezdiriyor. Dinlenmiş at yarışı kolay kazanıyor ama Yaren beklediği güne yanıyor.", "sadakat": -4, "etki": {"altin": 60, "saat": 8}},
				{"metin": "Başka atla keşfe yolla", "sonuc": "Yaren yedek atla çıkıp haritada olmayan bir pınar buluyor. Kemre yarıştan kaçtığınızı anlatıyor, bölgede size gülüyorlar.", "sadakat": 5, "etki": {"un": -2, "saat": 3}},
			]},
			{"baslik": "Gece Gelen Süvari", "metin": "Yarışı öneren Kemre gece kampa geliyor. Krallığın süvarisinden ayrılıp Yaren'le keşfe çıkmak istiyor, bindiği at ise krallığın malı. Sabah komutanı onu arayacak. Yaren atların ayağına keçe bağlamış, Kemre'yle hemen yola çıkmak için senden izin istiyor.", "secenekler": [
				{"metin": "İkisini hemen keşfe yolla", "sonuc": "İki atlı ses çıkarmadan karanlığa karışıyor. Sabah gelen komutan izleri görüyor, senin adını deftere yazıp selam vermeden dönüyor.", "sadakat": 11, "etki": {"iliski": -4}},
				{"metin": "Atın parasını öde, Kemre kalsın", "sonuc": "Komutan parayı alıp Kemre'yi defterden siliyor. Yaren bütün sabah pazarlığı beklemekten sıkılıyor ama yeni yoldaşına seviniyor.", "sadakat": 6, "etki": {"altin": -120, "saat": 4}},
				{"metin": "Kemre'yi birliğine geri yolla", "sonuc": "Kemre şafaktan önce atını yerine bağlıyor, komutanı sana teşekkür haberi yolluyor. Yaren keçeleri söküp önüne bırakıyor ve konuşmadan gidiyor.", "sadakat": -10, "etki": {"iliski": 3}},
			]},
		]},
	"Hakon Demirkol": {"tarif": "Ostgardlı piyade kaptanı. Geciken her maaş günü için kemerindeki değneğe çentik atar, sofradan en son kalkar.",
		"teklif": "Üç komutanla çalıştım, ikisi maaş gününü unuttu. Sen unutmazsan bölüğümle gelirim, ilk fıçı da benden.", "yemin": "Çentikli değneği bu sabah ateşe attım, artık senin sözün bana yeter.", "veda": "Değnekte çentik atacak yer kalmadı, ben kıyıya dönüyorum.",
		"bolumler": [
			{"baslik": "Çentikli Değnek", "metin": "Hakon senin çadırına girer ve değneğini masaya bırakır. Üzerinde dokuz eski çentik var. Bölüğün önceki komutanından dokuz günlük alacağı kalmış, adam ortadan kaybolmuş. Askerler parayı senden istiyor, bu gece nöbete çıkmayacaklarını söylüyor. Hakon onlara ne hak vermiş ne de karşı çıkmış. Dışarıda bütün bölük senin cevabını bekliyor.", "secenekler": [
				{"metin": "Alacağı kendi sandığından öde", "sonuc": "Paralar bir kalkanın üstünde tek tek sayılır. Hakon dokuz çentiği bıçakla kazır, bölük de nöbet yerlerine dağılır.", "sadakat": 11, "etki": {"altin": -110, "moral": 4}},
				{"metin": "Kesin bir ödeme günü ilan et", "sonuc": "Günü herkesin önünde söylersin, Hakon da değneğe ayrı bir işaret koyar. Askerler homurdanır ama nöbete çıkar.", "sadakat": 3, "etki": {"moral": -2}},
				{"metin": "Nöbeti reddedeni cezalandır", "sonuc": "İki asker direğe bağlanınca ötekiler nöbete gider. Hakon değneğini masadan alır ve sana selam vermeden çıkar.", "sadakat": -11, "etki": {"moral": -5}},
			]},
			{"baslik": "Altı Fıçı", "metin": "Maaş tartışmasında nöbete çıkmak isteyenlerle istemeyenler hâlâ ayrı ateşlerde oturuyor. Hakon hepsini tek sofrada toplamak istiyor. Yakındaki handan kendi parasıyla altı fıçı bira almış. Hancı fıçıları çadırının önüne getirmiş, cevabını bekliyor. Fıçılar kalırsa yanına yemek de gerekecek.", "secenekler": [
				{"metin": "Sofrayı ordu erzakıyla kur", "sonuc": "Araba tahtalarından masa yapılır, iki grup yan yana oturur. Hakon son fıçı bitene kadar et keser. Sabah erzak arabası epey hafiftir.", "sadakat": 11, "etki": {"yiyecek": -8, "moral": 6, "saat": 4}},
				{"metin": "Köylüleri de sofraya çağır", "sonuc": "Köylüler ekmek ve balık getirir, askerler onların çitini onarır. Hakon kalabalığı sever ama bölüğüyle konuşmaya pek fırsat bulamaz.", "sadakat": 5, "etki": {"guven": 6, "moral": 2, "saat": 7}},
				{"metin": "Fıçıları hancıya geri ver", "sonuc": "Hancı fıçıları söylenerek arabasına yükler. Hakon sofra için yonttuğu kaşıkları toplar, bölük yine iki ayrı ateşte yemek yer.", "sadakat": -9, "etki": {"moral": -3}},
			]},
		]},
	"Selin Ayaz": {"tarif": "Karvhallı izci. Sol ayağının iki parmağını donda kaybetmiş. Gördüğü yolları kayın kabuğuna çizer, az konuşur.",
		"teklif": "Haritanda üç yanlış var. Beni alırsan düzeltirim.", "yemin": "Bütün kabukları sana bırakıyorum, kimseye göstermediklerim de içinde.", "veda": "Gideceğim yol senin haritanda yok.",
		"bolumler": [
			{"baslik": "Haritada Olmayan Geçit", "metin": "Selin sana bir kayın kabuğu uzatır. İki tepenin arasına ince bir çizgi çekmiş. “Geçit var. Sonunu görmedim,” der. Oraya bakmak yarım gün alır ve hava kapanıyor. Ordu bilinen yoldan giderse akşama kuru bir yerde kamp kurar. Selin çantasını çoktan sırtına almış.", "secenekler": [
				{"metin": "Selin ile geçide git", "sonuc": "Karda saatlerce yürür, dar bir boğazdan öbür yamaca çıkarsınız. Selin çizgiyi tamamlar ve kabuğun köşesine senin adını yazar.", "sadakat": 12, "etki": {"saat": 8, "can": -5}},
				{"metin": "Selin'i iki askerle yolla", "sonuc": "Üçü gece geç vakit döner. Askerler ayakta zor durur. Selin geçidin sonunu bulmuştur ama askerlerin yavaş yürüdüğünü söyler.", "sadakat": 4, "etki": {"saat": 6, "moral": -2}},
				{"metin": "Bilinen yoldan devam et", "sonuc": "Ordu akşama kuru bir düzlükte kamp kurar. Selin ateşe gelmez, karanlık çökene kadar bir kayanın üstünden tepelere bakar.", "sadakat": -7, "etki": {"moral": 2}},
			]},
			{"baslik": "Çobanların Yolu", "metin": "Selin geçidi çobanlardan da dinlemiş ve çizimini bitirmiş. Çobanlar burayı vergi memurlarından gizli tutuyor. Şimdi krallığın bir yol memuru kampa gelip çizimi soruyor, karşılığında bir kese altın öneriyor. Selin kabuğu koynunda tutuyor ve sana bakıyor.", "secenekler": [
				{"metin": "Çizim olmadığını söyle", "sonuc": "Memur inanmaz ama arama yetkisi yoktur, defterine adını yazıp gider. Selin kabuğu yağlı beze sarar. Çobanlar ertesi gün kampa peynir bırakır.", "sadakat": 11, "etki": {"iliski": -4, "guven": 5, "yiyecek": 2}},
				{"metin": "Çizimi memura sat", "sonuc": "Selin kabuğu masaya bırakır ve çadırdan çıkar. Memur keseyi verir. Akşama doğru çobanların sürülerini başka vadiye götürdüğü duyulur.", "sadakat": -13, "etki": {"altin": 120, "iliski": 3, "guven": -7}},
				{"metin": "Önce çobanlara danış", "sonuc": "Çobanlar yalnız yazın kullanılan yolun gösterilmesine razı olur. Memur yarım çizimle döner. Selin uzun pazarlıktan sıkılır ama itiraz etmez.", "sadakat": 4, "etki": {"saat": 6, "guven": 3, "iliski": 1}},
			]},
		]},
	"Tarık Sancakçı": {"tarif": "Serethli mareşal. Safran rengi kuşağını savaş günü bile ütülü takar, kazandığı on bir savaşı sırayla sayar.",
		"teklif": "On bir savaş kazandım, on ikincisi için iyi bir ordu arıyorum. Seninki henüz iyi değil ama ben gelince olur.", "yemin": "Bundan sonra kazandığım savaşları sayarken önce senin adını söyleyeceğim.", "veda": "Ben bu kuşağı zafer için bağlıyorum, senin yanında yalnız tozlanıyor.",
		"bolumler": [
			{"baslik": "Talim Meydanı", "metin": "Yakındaki kalenin genç komutanı, herkesin içinde Tarık'ın savaş düzenine eski moda der. Tarık tahta silahlarla bir talim savaşı ister, komutan da kabul eder. Senin askerlerin yürüyüşten yorgun. Kalenin adamları ise dinç ve kalabalık. Tarık kuşağını sıkar ve iznini bekler.", "secenekler": [
				{"metin": "Talim savaşına izin ver", "sonuc": "Tarık sahte bir geri çekilmeyle kale askerlerini ikiye böler ve kazanır. Sen de askerlerin de çürük içinde kalırsınız. Genç komutan elini sıkmadan surlara döner.", "sadakat": 11, "etki": {"un": 3, "iliski": -2, "can": -4, "saat": 3}},
				{"metin": "Talimi akşama ertele", "sonuc": "Askerler dinlenir, talim berabere biter. İki taraf birlikte su içer. Tarık beraberlik kelimesini yüzünü buruşturarak söyler.", "sadakat": 3, "etki": {"saat": 6, "moral": 3, "iliski": 2}},
				{"metin": "Talimden kibarca vazgeç", "sonuc": "Komutan güler ama size kalenin kuyusunu açar. Tarık o akşam yemeğini ayrı yer ve kuşağını çözüp sandığa koyar.", "sadakat": -9, "etki": {"iliski": 2, "un": -1}},
			]},
			{"baslik": "Tarihçinin Defteri", "metin": "Kaledeki atışma çevrede duyulmuş. Bir tarihçi Tarık'ın savaşlarını yazmak için kampa gelir. Tarık on birinci savaşı anlatırken kanat saldırısını kendisinin düşündüğünü söyler. O gün Tarık'ın yanında olan yaşlı bir çavuş, bu fikri aslında kendisinin verdiğini sana fısıldar. Tarihçi yazmadan önce sana bakıyor.", "secenekler": [
				{"metin": "Tarık'ın anlattığını onayla", "sonuc": "Tarihçi sayfayı kurutup defteri kapatır. Tarık sana kendi kadehini uzatır. Çavuş ise işin aslını o gece her ateşin başında anlatır.", "sadakat": 9, "etki": {"un": 2, "moral": -5}},
				{"metin": "Çavuşun adını yazdır", "sonuc": "Tarihçi satırı çizip çavuşun adını yazar, askerler kalkanlarına vurur. Tarık defterin geri kalanını dinlemeden oradan ayrılır.", "sadakat": -12, "etki": {"moral": 6}},
				{"metin": "Tarık ile yalnız konuş", "sonuc": "Tarık uzun süre susar, sonra kuşağını düzeltip çavuşu kendisi çağırır. Deftere iki ad yazılır. Tarihçi beklediği saatler için söylenerek yola çıkar.", "sadakat": 6, "etki": {"saat": 5, "moral": 2}},
			]},
		]},
	"Elif Gökbörü": {"tarif": "Tuvraklı izci ve avcı. Oklarını mavi iple işaretler, yavrulu hayvana ok atmaz. Avını önce aç olana verir.",
		"teklif": "İz sürerim, avlanırım, az uyurum. Yalnız teslim olana ok atmamı isteme.", "yemin": "Mavi ipli oklarım bundan sonra senin sadağında duracak.", "veda": "Merhameti yük sayan bir kampta avımı paylaşamam.",
		"bolumler": [
			{"baslik": "Tuzaktaki Avcı", "metin": "Elif, yerel beye ait koruda demir tuzağa yakalanmış bir köylü bulur. Köylünün bacağı kanıyor, yanında vurduğu bir karaca var. Korucuların borusu yaklaşıyor. Burada kaçak avın cezası el kesmek. Elif tuzağı açmış, yarayı kendi atkısıyla sarıyor. Köylüyü taşımak için senden yardım istiyor.", "secenekler": [
				{"metin": "Köylüyü kampa kaçır", "sonuc": "Köylüyü çadır bezine sarıp dereden geçirirsiniz. Korucular kan izini kampın yakınında kaybeder ve senden şüphelenir. Elif karacayı köye kendisi götürür.", "sadakat": 12, "etki": {"iliski": -4, "guven": 6, "saat": 2}},
				{"metin": "Cezayı parayla ödemeyi öner", "sonuc": "Korucular keseyi alır ve köylüyü evine bırakır, karaca ise beyin mutfağına gider. Elif bunu yeterli bulur ama koruculara selam vermez.", "sadakat": 6, "etki": {"altin": -80, "guven": 3}},
				{"metin": "Köylüyü koruculara teslim et", "sonuc": "Korucular köylüyü bir ata bağlar, sana da teşekkür eder. Elif kanlı atkısını yerden alır ve kampa kadar senden uzakta yürür.", "sadakat": -14, "etki": {"iliski": 3, "guven": -7}},
			]},
			{"baslik": "Mavi İpli Ok", "metin": "Bir sabah korucubaşı kampa gelir ve masana mavi ipli bir ok koyar. Oku koruda, bir geyik izinin yanında bulmuş. Elif inkâr etmiyor. Tuzağa düşen köylünün ailesi etsiz kaldığı için geceleri onlara avlanıyormuş. Korucubaşı okun sahibini istiyor. Kampta herkes o ipi tanıyor.", "secenekler": [
				{"metin": "Avı kendi emrin olarak üstlen", "sonuc": "Korucubaşı suçu senin adına yazar ve beye haber yollar. Köyde seni konuşurlar. Elif okunu geri alır ve o gece çadırının önünde nöbet tutar.", "sadakat": 12, "etki": {"iliski": -4, "un": -1, "guven": 3}},
				{"metin": "Aileye erzak ver, avı yasakla", "sonuc": "Köylünün evine un ve kuru et gider, korucubaşı da şikâyetini geri çeker. Elif yasağa uyar ama yayını günlerce kılıfından çıkarmaz.", "sadakat": 3, "etki": {"yiyecek": -7, "guven": 6}},
				{"metin": "Yayını bir hafta elinden al", "sonuc": "Korucubaşı cezayı uygun bulur ve kampa bir geyik budu bırakır. Elif yayını sana uzatır, sonra payına düşen eti köylünün evine taşır.", "sadakat": -10, "etki": {"iliski": 3, "yiyecek": 4}},
			]},
		]},
	"Corvin Gri": {"tarif": "Halvenialı hazinedar. Cebinde küçük bir pirinç terazi taşır, biten mumların diplerini toplayıp yeni mum döker.",
		"teklif": "Kampının önünden geçerken gündüz vakti yanan yedi mum saydım. Beni işe al, maaşımı bir ayda o mumlardan çıkarayım.", "yemin": "Terazimi sana emanet ediyorum, hesabını tartmadan kabul ettiğim tek kişi sensin.", "veda": "Bu sandığın dibi delik, ben de delik sandığa bekçilik etmem.",
		"bolumler": [
			{"baslik": "Eksik Çuvallar", "metin": "Corvin yeni alınan un çuvallarını tek tek tartar. Her birinde unun beşte biri eksik. Satıcı buranın saygın bir tüccarı ve kasabanın yöneticisiyle akraba. Corvin pazar yerinde, herkesin önünde tartı yapıp farkı geri almak istiyor. Tüccar ise dükkânında sessizce konuşmayı öneriyor.", "secenekler": [
				{"metin": "Çuvalları pazarda tarttır", "sonuc": "Corvin terazisini tezgâha kurar, kalabalık her tartıyı yüksek sesle sayar. Tüccar farkı öder. Yönetici olanları izler ve kapısını kapatır.", "sadakat": 10, "etki": {"altin": 70, "iliski": -4, "saat": 2}},
				{"metin": "Tüccarla dükkânda anlaş", "sonuc": "Tüccar eksiğin yarısını unla kapatır ve yöneticiye sizi över. Corvin öteki yarıyı defterine kırmızı mürekkeple yazar.", "sadakat": -4, "etki": {"yiyecek": 4, "iliski": 2}},
				{"metin": "Tartıyı gizlice köylülere öğret", "sonuc": "Corvin akşam boyunca köylülere hileli ağırlığı nasıl anlayacaklarını gösterir. Paranız geri gelmez ama tüccar o hafta müşteri kaybeder.", "sadakat": 4, "etki": {"guven": 6, "saat": 5}},
			]},
			{"baslik": "Kayıp Somunlar", "metin": "Un işinden sonra Corvin kampın kendi erzakını da tartar ve her gün on somunun kaybolduğunu bulur. Ordunun fırıncısı somunları kampa gelen köy çocuklarına veriyormuş. Corvin bunun hemen durmasını, kaybın da fırıncının maaşından kesilmesini istiyor. Fırıncı önlüğünü çıkarmış, kararını bekliyor.", "secenekler": [
				{"metin": "Ekmeği durdur, maaşından kes", "sonuc": "Corvin kesintiyi deftere işler ve erzak hesabı ilk kez tutar. Çocuklar ertesi sabah yine gelir, bir süre bekleyip boş torbayla döner.", "sadakat": 9, "etki": {"altin": 30, "yiyecek": 4, "guven": -7, "moral": -3}},
				{"metin": "Ekmek karşılığı odun iste", "sonuc": "Çocuklar her somun için bir kucak çalı getirir. Corvin saatlerce denk bir ölçü hesaplar, sonunda odun masrafının biraz azaldığını söyler.", "sadakat": 6, "etki": {"altin": 10, "saat": 6, "yiyecek": -3, "guven": 3}},
				{"metin": "Ekmek dağıtımını sürdür", "sonuc": "Fırıncı önlüğünü yeniden bağlar ve fırını erken yakar. Corvin on somunu israf başlığı altına yazar, defteri de sertçe kapatır.", "sadakat": -9, "etki": {"yiyecek": -6, "guven": 7}},
			]},
		]},
	"Asena Kurtgözü": {"tarif": "Tuvraklı süvaribaşı. Eyerinde kımız tulumu taşır, hücumda hep en önde gider ve geri dönüp bakmaz.",
		"teklif": "Atım dinlendi, ben sıkıldım. Önde gidecek birini arıyorsan kalk, gün batmadan yola çıkalım.", "yemin": "Bundan sonra senin sancağının önünde sürerim, atım düşerse yaya koşarım.", "veda": "Sancağının önünde sürmeye gelmiştim, şimdi atımı başka yöne çeviriyorum.",
		"bolumler": [
			{"baslik": "Avcı Çukuru", "metin": "Asena talimde atını bir çukura doğru sürüyor, at son anda duruyor. Akşam çadırına gelip sol gözünün artık uzağı seçmediğini söylüyor. Bunu senden başka bilen yok. Yarın bölüğü dar geçitten yine kendisi geçirmek istiyor. Yardımcısı Tolga ise ne olduğunu sorup duruyor.", "secenekler": [
				{"metin": "Sırrını sakla, önde o gitsin", "sonuc": "Asena geçide önde giriyor ve dizini solundaki kayaya çarpıyor. Bölük sağ salim geçiyor, ama arkadakiler tedirgin oluyor. Asena akşam sana bir tas kımız dolduruyor.", "sadakat": 10, "etki": {"moral": -2}},
				{"metin": "Geçidi önce birlikte yürü", "sonuc": "Dört saat boyunca geçidi yaya geziyorsunuz. Asena her dönemeci adım adım ezberliyor. Ertesi gün bölük tek at kaybetmeden geçiyor.", "sadakat": 7, "etki": {"saat": 4, "moral": 2}},
				{"metin": "Durumu Tolga'ya anlat", "sonuc": "Tolga geçitte Asena'nın soluna geçiyor ve bölük rahat ilerliyor. Asena o gün seninle konuşmuyor, akşam yemeğini de atının yanında yiyor.", "sadakat": -10, "etki": {"moral": 4}},
			]},
			{"baslik": "Uçurumlu Yol", "metin": "Eşkıyalar yakın köyün sürüsünü çalıp bir tepeye çıkarmış. Tepeye tek yol var, yolun sol yanı uçurum. Asena'nın gözündeki kusur artık bölükte fısıltıyla konuşuluyor. Asena hücumun başına geçip bu lafı bitirmek istiyor, eyerini çoktan bağlamış. Son sözü sana bırakıyor.", "secenekler": [
				{"metin": "Hücumu Asena yönetsin", "sonuc": "Asena uçuruma bir karış kala dönüyor ve tepeyi alıyor. İnişte attan düşüp omzunu incitiyor, bölüğün neşesi kaçıyor. Sürü köye dönüyor.", "sadakat": 8, "etki": {"un": 2, "guven": 4, "moral": -3, "saat": 2}},
				{"metin": "Solunda sen at sür", "sonuc": "Uçurum tarafını sen tutuyorsun, Asena senin sesine göre dönüyor. Sürüyü geri alıyorsunuz. Atın yolun kenarında tökezliyor, taşların üstüne düşüp yaralanıyorsun.", "sadakat": 13, "etki": {"can": -8, "guven": 4, "saat": 2}},
				{"metin": "Hücumu Tolga'ya ver", "sonuc": "Tolga sürüyü kayıp vermeden geri getiriyor, bölük rahatlıyor. Asena eyerini söküyor ve kimseye bakmadan atını suya götürüyor.", "sadakat": -12, "etki": {"guven": 5, "moral": 3, "saat": 2}},
			]},
		]},
	"Ulric Ağır": {"tarif": "Drakmorlu mühendis. Cebinde sucuk, kemerinde çekiç taşır. Yaptığı her makineye bir ad verir.",
		"teklif": "Bana odun, demir ve günde üç öğün ver, sana sur yıkan makineler kurayım. Öğünlerde pazarlık yapmam.", "yemin": "Bir gün tek somunumuz kalırsa büyük parçayı sana veririm.", "veda": "Bu sofrada lokma boğazımdan geçmiyor, takımlarımı topladım, gidiyorum.",
		"bolumler": [
			{"baslik": "Obur'un Kirişi", "metin": "Ulric, Obur adını verdiği mancınığın ana kirişinde parmak kalınlığında bir çatlak buluyor. Köyde ona uyan tek meşe, üzüm presinin kolu. Köylüler bağbozumundan önce onu vermek istemiyor. Ulric cebinden sucuk çıkarıp düşünüyor, sonra presi işaret ederek kararını soruyor.", "secenekler": [
				{"metin": "Meşeyi değerinden pahalıya al", "sonuc": "Köylüler parayı sayıp presi söküyor. Ulric yeni kirişi öperek yerine takıyor, eski kirişten de ustalara uzun bir yemek masası yapıyor.", "sadakat": 10, "etki": {"altin": -110, "guven": 3, "moral": 2}},
				{"metin": "Çatlağı demirle sardır", "sonuc": "Ulric altı saat örs başında ter döküyor. Kiriş tutuyor, ama ses çıkarıyor. Ulric kulağını tahtaya dayayıp başını iki yana sallıyor.", "sadakat": -3, "etki": {"saat": 6}},
				{"metin": "Pres kolunu zorla söktür", "sonuc": "Ulric kirişi takıyor, ama köylülerin yüzüne bakamıyor. O akşam ilk kez ikinci tabağı istemiyor. Köyde kapılar size kapanıyor.", "sadakat": -9, "etki": {"guven": -8, "iliski": -2}},
			]},
			{"baslik": "Balkabağı Atışı", "metin": "Ulric yörenin beyine söz vermiş: Obur, bir balkabağını eski kulenin üstünden aşıracak. Bey, sofrası ve elli konuğuyla gelmiş. Ulric kurulumda kirişin gıcırdadığını duyuyor. Atış iptal olursa rezil olacağını, kiriş kırılırsa Obur'un haftalarca yatacağını söylüyor.", "secenekler": [
				{"metin": "Atışı yaptır, Ulric sözünü tutsun", "sonuc": "Balkabağı kuleyi aşıp beyin boş arabasına düşüyor. Konuklar kahkahaya boğuluyor. Kiriş atışta yarılıyor, onarım bütün akşamı alıyor.", "sadakat": 12, "etki": {"saat": 7, "un": 3}},
				{"metin": "Atışı iptal et, konuklara açıkla", "sonuc": "Bey suratını asıp sofrayı toplatıyor. Obur sağlam kalıyor. Ulric sana hak veriyor, ama elindeki budu yemeden bırakıyor.", "sadakat": -6, "etki": {"iliski": -2, "un": -1}},
				{"metin": "Atış yerine ziyafet ver", "sonuc": "Ulric kazanın başına geçip elli konuğa yahni pişiriyor. Bey üç tabak yiyor ve kuleyi unutuyor. Ordunun erzakı epey azalıyor.", "sadakat": 7, "etki": {"yiyecek": -8, "iliski": 3, "saat": 3}},
			]},
		]},
	"Nehir Sessiz": {"tarif": "Velmiralı hekim. Az konuşur. Bileğindeki ipe, geri çevirmediği her yaralı için bir düğüm atar.",
		"teklif": "Yaralılarına bakarım. Karşı tarafın yaralısına da bakarım, bunu şimdiden bil.", "yemin": "İpimdeki son düğümün yerini sana ayırdım, nereye gidersen torbamla yanındayım.", "veda": "Burada yaralılar arasında ayrım yapılıyor, ben torbamı alıp gidiyorum.",
		"bolumler": [
			{"baslik": "Çadırdaki Akıncı", "metin": "Nehir, dün köyü basan akıncılardan birini hekim çadırında tedavi ediyor. Adamın karnında mızrak yarası var. Köylüler çadırın önünde toplanmış, onu istiyor. Nehir bileğindeki düğümlü ipi gösteriyor: Her düğüm, geri çevirmediği bir yaralı. Kapıda durup sana bakıyor.", "secenekler": [
				{"metin": "Köylüleri çadırdan uzaklaştır", "sonuc": "Askerlerin çadırın önüne diziliyor. Köylüler söylenerek dağılıyor. Nehir ipine bir düğüm daha atıp yarayı dikmeye dönüyor.", "sadakat": 11, "etki": {"guven": -7}},
				{"metin": "Akıncıyı köylülere ver", "sonuc": "Köylüler akıncıyı ahıra kapatıyor. Nehir sargı torbasını kapıp peşlerinden gidiyor, geceyi ahırda geçiriyor ve dönünce sana selam vermiyor.", "sadakat": -14, "etki": {"guven": 6}},
				{"metin": "Köyün zararını öde, adam kalsın", "sonuc": "Yanan iki ambarın bedelini ödüyorsun. Köylüler çadırdan çekiliyor. Nehir teşekkür etmiyor, ama akşam nasırlı ayağın için sana merhem getiriyor.", "sadakat": 8, "etki": {"altin": -120, "guven": 4}},
			]},
			{"baslik": "Vadideki Ateş", "metin": "Akıncılar, arkadaşlarına bakan hekimin adını öğrenmiş. Beyaz bezli bir haberci geliyor: Kamplarında ateşli hastalık var, on iki kişi yatıyor. Nehir torbasını hazırlamış bile. Yöredeki muhafızlar bu kampı günlerdir arıyor, habercinin sana geldiğini de görmüş.", "secenekler": [
				{"metin": "Nehir'le birlikte kampa git", "sonuc": "Gece boyu su kaynatıp hasta taşıyorsun. Sabah on iki kişi de hayatta. Muhafızlar nereye gittiğini soruyor, cevabın hoşlarına gitmiyor.", "sadakat": 14, "etki": {"saat": 8, "iliski": -3}},
				{"metin": "Yalnız ilaç ve erzak yolla", "sonuc": "Haberci çuvalları yüklenip gidiyor. Nehir ona ilaçların nasıl verileceğini üç kez anlatıyor, sonra vadiye bakan bir taşa oturup sabahı bekliyor.", "sadakat": 3, "etki": {"yiyecek": -5, "altin": -30}},
				{"metin": "Kampın yerini muhafızlara bildir", "sonuc": "Muhafızlar haberciyi izleyip kampı basıyor ve sana ödül veriyor. Nehir hastaların taşındığı arabaları sayıyor, bileğindeki ipi yeninin altına saklıyor.", "sadakat": -15, "etki": {"altin": 100, "iliski": 4}},
			]},
		]},
	"Baran Yıldırım": {"tarif": "Serethli atlı. Tek küpe takar, kısrağı Kum'la övünür ve her şeyin üstüne bahse girer.",
		"teklif": "Bahse var mısın, bu handaki en hızlı atlı benim. Kaybedersen beni orduna alırsın, kazanırsan yine alırsın.", "yemin": "Hayatımda ilk kez bahis tutmadan söylüyorum: Sonuna kadar yanındayım.", "veda": "İyi kumarbaz masadan ne zaman kalkacağını bilir, Kum'u eyerledim bile.",
		"bolumler": [
			{"baslik": "Kuru Dere Yarışı", "metin": "Baran, yöre süvarilerinin yüzbaşısıyla at yarışına tutuşmuş. Ortaya kendi kısrağı Kum'u koymuş. Şimdi yüzbaşı bahsi büyütüyor ve ordudan da para istiyor. Baran sağ kulağındaki tek küpeyi çeviriyor, bunu hep emin olmadığında yapıyor. Yine de sana göz kırpıyor.", "secenekler": [
				{"metin": "Baran'ın bahsine para koy", "sonuc": "Kum son dönemeçte kayıyor ve bir boy geride kalıyor. Paran gidiyor. Yüzbaşı keyifle el sıkıyor. Baran kısrağını geri almak için küpesini rehin bırakıyor.", "sadakat": 12, "etki": {"altin": -100, "iliski": 2, "saat": 2}},
				{"metin": "Parayı geri çevir, yarışı izle", "sonuc": "Bahis küçük kalıyor ve Baran kıl payı kazanıyor. Askerler coşuyor. Baran yanından geçerken kaçırdığın kazancı parmaklarıyla sayıyor.", "sadakat": -3, "etki": {"moral": 4, "un": 1, "saat": 2}},
				{"metin": "Yarışı yasakla", "sonuc": "Baran, Kum'u dereden geri çeviriyor. Yüzbaşı arkasından tavuk sesi çıkarıyor. Bölük kampa dönene kadar kimse ağzını açmıyor.", "sadakat": -10, "etki": {"moral": -3, "un": -1}},
			]},
			{"baslik": "Zarların Hesabı", "metin": "Baran'ın bahisleri genç süvarilere örnek olmuş. Üçü, gezgin bir tüccara zarda aylığını kaptırmış, biri mızrağını bile satmış. Baran kendini suçluyor. Tüccarın karşısına oturup hepsini geri kazanmak istiyor. Bunun için senden bir gecelik izin istiyor ve kimseye söylememeni rica ediyor.", "secenekler": [
				{"metin": "Masaya oturmasına izin ver", "sonuc": "Baran şafağa kadar oynuyor, aylıkları ve mızrağı geri alıyor. Gençler onu omuzda taşıyor. Ordunun kumar düşkünü olduğu ertesi gün her yerde konuşuluyor.", "sadakat": 11, "etki": {"saat": 7, "moral": 3, "un": -1}},
				{"metin": "Kayıpları öde, zarı yasakla", "sonuc": "Gençler paralarını alıp utanarak dağılıyor. Baran kemik zarlarını önüne bırakıyor. Yarım gün sonra çakıl taşlarıyla bahse giriyor.", "sadakat": 4, "etki": {"altin": -80, "moral": 2}},
				{"metin": "Kayıpları Baran'ın aylığından kes", "sonuc": "Baran aylığından kesilen parayı gençlere kendi eliyle dağıtıyor. Hesabı doğru buluyor, ama bir hafta seninle aynı sofraya oturmuyor.", "sadakat": -8, "etki": {"moral": 4}},
			]},
		]},
	"Lysa Dikendil": {"tarif": "Halvenialı elçi. Parmakları hep mürekkeplidir. Mektuplardaki yanlışları kırmızıyla çizer, payını peşin ister.",
		"teklif": "Senin yerine ben konuşursam kılıç masrafın yarıya iner. Payım onda bir, iltifat kabul etmiyorum.", "yemin": "Senden daha çok ödeyen çıkar elbette, ama artık mektuplarını açmadan geri yolluyorum.", "veda": "Hesabını çıkardım: Bana verdiğin değer yol parama yetmiyor, hoşça kal.",
		"bolumler": [
			{"baslik": "Kâhyanın Defteri", "metin": "Lysa, geçiş vergisini görüşmek için kale kâhyasına gidiyor ve defterin bir sayfasını ezberleyip dönüyor. Kâhya, topladığı verginin bir kısmını kale beyinden saklıyor. Lysa mürekkepli parmağıyla rakamları masaya yazıyor. Kâhyayı sıkıştırırsa para koparacağını, payının da onda bir olduğunu söylüyor.", "secenekler": [
				{"metin": "Kâhyayı sıkıştırmasına izin ver", "sonuc": "Kâhya terleyerek keseyi uzatıyor. Lysa payını önünde sayıp ayırıyor. Artık kalede adınız geçince yüzler asılıyor, kapılar yavaş açılıyor.", "sadakat": 10, "etki": {"altin": 120, "iliski": -4, "un": -2}},
				{"metin": "Durumu kale beyine bildir", "sonuc": "Bey sana teşekkür edip kâhyayı azarlıyor. Lysa masadaki rakamları koluyla siliyor ve teşekkürün kaç altın ettiğini soruyor.", "sadakat": -8, "etki": {"iliski": 4}},
				{"metin": "Vergiyi öde, konuyu kapat", "sonuc": "Lysa vergiyi son altınına kadar yatırıyor ve makbuzu önüne koyuyor. Altına küçük harflerle, susmanın sana kaça patladığını yazmış.", "sadakat": -4, "etki": {"altin": -60, "iliski": 1}},
			]},
			{"baslik": "Mühürlü Teklif", "metin": "Kale beyi, bir sayfayı bir bakışta ezberleyen elçinin ününü duymuş. Lysa'ya iki kat aylık, taş bir ev ve kendi mührünü öneriyor. Lysa mektubu sana uzatıyor. Yazım yanlışlarını kırmızıyla çizmiş. Akşama kadar cevap vermesi gerektiğini söylüyor ve senin ne önereceğini soruyor.", "secenekler": [
				{"metin": "Aylığını artır", "sonuc": "Lysa parayı sayıyor, bir altını ısırıp bakıyor ve mektubu mumda yakıyor. Beye yazdığı ret cevabı kalede ağızdan ağıza dolaşıyor.", "sadakat": 13, "etki": {"altin": -140, "iliski": -1}},
				{"metin": "Ona ordunun mührünü ver", "sonuc": "Lysa mührü avucunda tartıyor ve gümüş olmadığını söylüyor. Yine de boynuna asıyor. Bey ret cevabını hakaret sayıyor.", "sadakat": 8, "etki": {"iliski": -4}},
				{"metin": "Kararı ona bırak, para önerme", "sonuc": "Lysa akşama kadar mektubu yanında gezdiriyor. Sonunda kalıyor, ama mektubu yakmıyor. Katlayıp çizmesinin içine koyuyor.", "sadakat": -9, "etki": {"saat": 4}},
			]},
		]},
	"Kaan Atabey": {"tarif": "Sürgün bir beyin çocuğu. Aldığı her kaleyi eyer kayışına bir çentikle işler, boş yeri göstermeyi sever.",
		"teklif": "Kayışımda yedi çentik var, sekizincisinin yerini açık bıraktım. Bana süvarilerini ver, sana hangi surun önce düşeceğini söyleyeyim.", "yemin": "Kayışta yer kalmazsa yenisini keserim, ama senin sancağından başkasının altında çentik atmam.", "veda": "Sen durmayı seviyorsun, ben sevmiyorum; atım eyerli, gidiyorum.",
		"bolumler": [
			{"baslik": "Üç Eski Süvari", "metin": "Akşam kampa Tuvrak'tan üç yaşlı süvari geliyor. Kaan'ın babasına hizmet etmişler, şimdi orduna katılmak istiyorlar. Bir şartları var: Emri yalnız Kaan'dan alacaklar. Kaan yanında duruyor, kayışındaki çentikleri başparmağıyla yokluyor. \"İyi binicidirler\" diyor. \"Kararı sen ver.\"", "secenekler": [
				{"metin": "Süvarileri Kaan'ın emrine ver", "sonuc": "Üçü Kaan'ın yanında kılavuz olarak kalıyor, bölük sırasına girmiyor. Öteki süvariler bunun nedenini soruyor ve akşam homurdanarak dağılıyor.", "sadakat": 10, "etki": {"moral": -4}},
				{"metin": "Önce sana yemin etmelerini iste", "sonuc": "Yaşlılar uzun uzun tartışıyor, sonunda yemin edip eski obalarına haberci olarak dönüyorlar. Askerler kuralın herkese aynı olmasından memnun. Kaan üçünü kampın ucuna kadar geçiriyor.", "sadakat": -3, "etki": {"moral": 3, "saat": 2}},
				{"metin": "Yol parası verip geri gönder", "sonuc": "Süvariler keseyi alıyor, teşekkür etmeden atlarına biniyor. Kaan o gece sofraya gelmiyor, sabah da yalnız sorulan soruya cevap veriyor.", "sadakat": -9, "etki": {"altin": -30}},
			]},
			{"baslik": "Sungur'un Atları", "metin": "Eski süvarilerin Kaan'ı bulduğu haberi bozkıra ulaşmış. Babasının otlaklarına oturan Sungur Bey, Kaan'ın adını pazarlarda alaya alıyor. Şimdi Sungur'un at tüccarları yarım günlük yolda konaklıyor. Kaan toprağa kampın planını çiziyor. \"Kırk atlı yeter\" diyor. \"Şafaktan önce sürü bizim olur.\"", "secenekler": [
				{"metin": "Baskına izin ver", "sonuc": "Kaan sürünün yarısıyla dönüyor, atlar iyi paraya satılıyor. Dönüşte bir ok senin omzunu sıyırıyor. Bölgenin yöneticileri, topraklarında yapılan baskının hesabını soruyor.", "sadakat": 12, "etki": {"altin": 110, "iliski": -4, "can": -6, "saat": 6}},
				{"metin": "En iyi atları satın al", "sonuc": "Tüccarlar parayı sayıp atları veriyor. Kaan, Sungur'un damgasını taşıyan doru ata kendi eyerini vuruyor ve kampın çevresinde ağır ağır iki tur atıyor. Askerler onu ıslıklarla karşılıyor.", "sadakat": 6, "etki": {"altin": -120, "moral": 3, "saat": 4}},
				{"metin": "Baskını yasakla", "sonuc": "Kaan çizdiği planı çizmesiyle siliyor. Tüccarlar ertesi gün yollarına devam ediyor. Bölgenin yöneticileri, ordunun kervanlara dokunmadığını duyup memnun oluyor.", "sadakat": -10, "etki": {"iliski": 2}},
			]},
		]},
	"Ivo Usta": {"tarif": "Ostgardlı mühendis. Kemerinde yedi tornavida, cebinde hangi alete ait olduğunu unuttuğu vidalar taşır.",
		"teklif": "Şu kapının menteşesi ters takılmış, geldiğimden beri ona bakıyorum. Beni orduna al, sana ters takılmamış mancınıklar yaparım.", "yemin": "Bugüne kadar her şeyi söküp içine baktım, bu orduyu sökmeye niyetim yok.", "veda": "Burada bakacak yeni bir şey kalmadı, aletlerimi topladım.",
		"bolumler": [
			{"baslik": "Sökülmüş Değirmen", "metin": "Yakın köyün değirmeni sabahtan beri dönmüyor, çünkü Ivo onu sökmüş. Dişliler çimenin üstünde boy sırasına dizili. \"Bozuk değildi\" diyor, \"ama taşı bu kadar sessiz döndüren şeyi görmem lazımdı.\" Çizimi bitirmek için akşama kadar süre istiyor. Değirmenci ise elinde boş çuvalla senden cevap bekliyor.", "secenekler": [
				{"metin": "Akşama kadar çizmesine izin ver", "sonuc": "Ivo on iki yaprak çizim yapıyor, değirmeni gece kandil ışığında topluyor. Taş yine dönüyor ama köy o gün ekmeksiz kalıyor, değirmenci selamı kesiyor.", "sadakat": 9, "etki": {"guven": -5, "saat": 7}},
				{"metin": "Değirmeni hemen toplat", "sonuc": "Ivo yarım kalan çizimi cebine tıkıp dişlileri yerine takıyor. Öğleden sonra un akmaya başlıyor. Değirmenci orduya bir çuval ayırıyor. Ivo köyden çıkana kadar dönüp değirmene bakıyor.", "sadakat": -6, "etki": {"guven": 4, "yiyecek": 4, "saat": 2}},
				{"metin": "Değirmenciye kazancını öde", "sonuc": "Değirmenci parayı alınca tabure getirip Ivo'nun yanına oturuyor, dişlileri tek tek anlatıyor. Değirmen ancak gece dönüyor, ikisi hâlâ konuşuyor.", "sadakat": 11, "etki": {"altin": -70, "guven": 2, "saat": 7}},
			]},
			{"baslik": "Yeni Vinç", "metin": "Ivo değirmende gördüğü dişliyi unutmamış, aklında kalanla bir vinç kurmuş. Tek kişi kolu çevirince koca bir kaya yerden kalkıyor. Kol ara sıra kendiliğinden geri dönüyor; Ivo'nun bileği bu yüzden sarılı. Yarın bütün ordunun önünde denemek istiyor. Askerler de kimin kolu tutacağını konuşuyor.", "secenekler": [
				{"metin": "Denemeyi yarın yaptır", "sonuc": "Kaya havaya kalkıyor, askerler bağırıyor. Sonra kol geri tepip seni ve bir askeri yere seriyor. Ivo ikinizden özür dilerken bir yandan da kırılan dişi inceliyor.", "sadakat": 8, "etki": {"un": 2, "can": -5, "saat": 2}},
				{"metin": "Çelik kilit parçası ısmarla", "sonuc": "Demirci parçayı iki kez dövüyor, ikincisi oturuyor. Kol artık geri dönmüyor, askerler çevirmek için sıraya giriyor. Ivo bozuk ilk parçayı da istiyor ve cebindeki vidalara katıyor.", "sadakat": 10, "etki": {"altin": -110, "moral": 3, "saat": 5}},
				{"metin": "Vinci söktürüp keresteyi kullan", "sonuc": "Kereste arabaların onarımına gidiyor, askerler rahat bir nefes alıyor. Ivo vinci kendi elleriyle söküyor ve bu kez hiçbir parçanın içine bakmıyor.", "sadakat": -11, "etki": {"moral": 3}},
			]},
		]},
	"Zeynep Çelikkol": {"tarif": "Aldrenorlu eski demirci. Kolları kıvılcım yanığıyla dolu, askerlerinin miğferini kendi çekiciyle düzeltir.",
		"teklif": "Yirmi yıl demir dövdüm, neyin ne zaman kırılacağını sesinden anlarım. Piyadeni bana ver, onları kırılmadan geri getireyim.", "yemin": "Çekicim de kılıcım da senin yanında duracak, çünkü ikisini de utanacağım bir işte kullandırmadın.", "veda": "Demirciliği insan ezmek için bırakmadım, bölüğüne başka kaptan bul.",
		"bolumler": [
			{"baslik": "On İki Pranga", "metin": "Yöredeki kalenin muhafızları, götüremedikleri on iki haydudu sana emanet etti. Hepsi ayağından zincirli yürüyor. Zeynep prangaların bilekleri kestiğini, iki esirin yarasının iltihaplandığını söylüyor. Elinde keski ve çekiç var ama emrini bekliyor. Nöbetçi çavuş karşı çıkıyor: \"Zinciri açarsak gece hepsi kaçar, sonra yine karşımıza çıkarlar.\"", "secenekler": [
				{"metin": "Prangaları açtır", "sonuc": "Zeynep on iki prangayı tek tek kesiyor. Gece dört esir kaçıyor. Kalanlar sabah kendiliğinden odun taşımaya başlıyor. Çavuş kaçanları askerlere anlatıp söyleniyor.", "sadakat": 10, "etki": {"moral": -4}},
				{"metin": "Yalnız yaralıları çöz", "sonuc": "İki yaralı arabaya alınıyor, ötekiler zincirli kalıyor. Zeynep molalarda prangaların içine keçe sarıyor. İşi bitince çekicini sessizce kuşağına takıyor.", "sadakat": 3, "etki": {"saat": 2}},
				{"metin": "Esirleri fidye için zincirli tut", "sonuc": "Haydutların akrabaları akşam fidyeyi getiriyor. Yaralılardan biri sedyeyle taşınıyor, yoldan geçenler durup bakıyor. Zeynep boş prangaları toplayıp çadırının önüne bırakıyor.", "sadakat": -10, "etki": {"altin": 120, "un": -1, "saat": 5}},
			]},
			{"baslik": "Tanıdık Damga", "metin": "Yakındaki zindanın bekçisi, orduda usta bir demirci olduğunu duyup kampa bir sandık kırık pranga gönderiyor. Tamir için iyi para veriyor. Zeynep birini ters çevirip küçük çekiç damgasını gösteriyor. \"Bunları ben dövdüm\" diyor. \"Kime takılacağını sormamıştım.\" Sandıktakileri eritip saban demiri yapmak istiyor.", "secenekler": [
				{"metin": "Eritip saban demiri yaptır", "sonuc": "Ocak gece boyunca yanıyor. Sabah köylüler dokuz saban demirini omuzlayıp götürüyor. Bekçi boş sandığını geri alınca seni yöneticilere şikâyet ediyor.", "sadakat": 12, "etki": {"guven": 7, "iliski": -4, "saat": 6}},
				{"metin": "Tamir ettirip parayı al", "sonuc": "İşi Zeynep değil, çırak bir asker yapıyor. Bekçi keseyi masana bırakıp gülerek gidiyor. Zeynep o gece damgasını ocağa atıyor ve ocak başından ayrılıyor.", "sadakat": -13, "etki": {"altin": 100, "iliski": 2, "saat": 4}},
				{"metin": "Sandığı tamir etmeden geri yolla", "sonuc": "Bekçi prangaları kırık hâlde geri alıyor ve işi yapmadığın için söyleniyor. Zeynep kararına itiraz etmiyor ama kendi damgasını taşıyan bir prangayı ayırıp çadırına asıyor.", "sadakat": -2, "etki": {"iliski": -1}},
			]},
		]},
	"Rauf Kervancı": {"tarif": "Serethli levazımcı. Parayı dişiyle değil kulağıyla sınar, her pazarın kapanış saatini ezbere bilir.",
		"teklif": "Hancı sana şarabı iki katına satıyor, ben kendiminkini yarısına içiyorum. Kesenin ağzını bana emanet et, aradaki fark ikimize de yeter.", "yemin": "Defterimde herkesin bir fiyatı yazar, seninkinin karşısını boş bıraktım.", "veda": "Hesabı kapattım, bu orduda kalmak artık bana zarar yazıyor.",
		"bolumler": [
			{"baslik": "Geciken Tuz", "metin": "Rauf pazardan nefes nefese dönüyor. Tuz kervanı on gündür ortada yok, bunu pazarda henüz kimse fark etmemiş. \"Bugün bütün çuvalları alalım\" diyor, \"haber yayılınca üç katına satarız.\" Defterini açıp kârı gösteriyor. Köylüler ise kışlık etlerini bu hafta tuzlayacak, herkesin elinde sayılı para var.", "secenekler": [
				{"metin": "Bütün tuzu aldır", "sonuc": "Rauf çuvalları öğlene kadar topluyor, akşam haber yayılınca hepsini yüksek fiyata satıyor. Köylüler pahalı tuzun kimden geldiğini öğreniyor ve kapılarını orduya kapatıyor.", "sadakat": 10, "etki": {"altin": 130, "guven": -8, "saat": 8}},
				{"metin": "Yalnız orduya yetecek kadar al", "sonuc": "Rauf altı çuval alıyor, etler fıçılara giriyor. Pazarda herkese tuz kalıyor. Rauf dönüş yolunda kaçan kârı üç kez hesaplıyor, üçünü de sana okuyor.", "sadakat": -3, "etki": {"altin": -40, "yiyecek": 8}},
				{"metin": "Gecikmeyi pazarda duyur", "sonuc": "Köylüler sıraya girip paylarını eski fiyattan alıyor, sana da teşekkür ediyor. Rauf defterini kapatıyor. \"Haber de maldır\" diyor, \"sen onu bedava verdin.\"", "sadakat": -8, "etki": {"guven": 6}},
			]},
			{"baslik": "Kırk Gizli Çuval", "metin": "Tuz kervanı hâlâ yok, fiyat her sabah artıyor. Bir asker, erzak arabasının altında kırk çuval tuz buluyor. Rauf inkâr etmiyor: \"Kendi paramla aldım, ordunun kesesine dokunmadım.\" Ama çuvalları ordunun öküzleri taşıyor. Haberi alan köy muhtarı da tuzun köye verilmesini istiyor. İkisi de kararını bekliyor.", "secenekler": [
				{"metin": "Taşıma payını al, malı ona bırak", "sonuc": "Rauf payı son altına kadar sayıyor, pazarlık ettiğin için keyfi yerinde. Tuzu dilediği fiyata satıyor. Muhtar senden daha fazlasını beklediğini söyleyip gidiyor.", "sadakat": 9, "etki": {"altin": 70, "guven": -5}},
				{"metin": "Tuzu satın al, köye dağıt", "sonuc": "Rauf sana geçen haftanın fiyatını yapıyor, bunu iki kez hatırlatıyor. Muhtar çuvalları evlere bölüştürüyor. Köylüler akşam kampa bir tepsi pide yolluyor.", "sadakat": 5, "etki": {"altin": -130, "guven": 8, "yiyecek": 2}},
				{"metin": "Çuvallara el koy", "sonuc": "Tuz ordunun ambarına giriyor, etler bozulmaktan kurtuluyor. Askerler kuralın levazımcıya da işlediğini görüyor. Rauf kaybını deftere senin adınla yazıyor.", "sadakat": -13, "etki": {"yiyecek": 8, "moral": 3}},
			]},
		]},
	"Ingrid Köpük": {"tarif": "Ostgardlı gemi aşçısı. Şişko adını verdiği bakır kazanı kimseye yıkatmaz, karada bile sallanarak yürür.",
		"teklif": "Bu handaki çorbayı gemide pişirsem beni denize atarlardı. Şişko'yla beni yanına al, askerin kaşığı tabağın dibini kazısın.", "yemin": "Şişko'nun ilk kepçesi kaptanındır, bundan sonra o kepçe hep senin.", "veda": "Aç adama yemek veririm ama tadını almayana vermem, kazanımı alıp denize dönüyorum.",
		"bolumler": [
			{"baslik": "Şişko'nun Yahnisi", "metin": "Üç gündür yağmur yağıyor, askerler kuru ekmek yiyip birbirine laf atıyor. Ingrid, kazanı Şişko'yu yolun ortasına kurmuş. Yahni pişirip yakın köyü de çağırmak, herkesi tek sofraya oturtmak istiyor. \"Denizde kavga boş mideden çıkar\" diyor. Bunun için erzak arabasının yarısını boşaltması gerekiyor.", "secenekler": [
				{"metin": "Sofrayı köyle birlikte kurdur", "sonuc": "Yağmur altında asker de köylü de aynı kazandan yiyor. Köylüler turşu getiriyor, askerler türkü öğretiyor. Sabah erzak arabası gözle görülür biçimde hafiflemiş oluyor.", "sadakat": 11, "etki": {"yiyecek": -8, "moral": 6, "guven": 5, "saat": 4}},
				{"metin": "Yalnız askerlere pişirt", "sonuc": "Yahni kampı ısıtıyor, kavgalar o gece duruyor. Kokuya gelen birkaç çocuk uzaktan bakıyor. Ingrid kendi tasını onlara götürüyor ve aç yatıyor.", "sadakat": 2, "etki": {"yiyecek": -4, "moral": 4, "saat": 2}},
				{"metin": "Erzakı yola sakla", "sonuc": "Ordu yine kuru ekmek yiyor, söylenmeler büyüyor. Ingrid Şişko'yu ters çevirip üstüne oturuyor ve yağmur dinene kadar oradan kalkmıyor.", "sadakat": -8, "etki": {"moral": -4}},
			]},
			{"baslik": "Konaktan Davet", "metin": "Yolun ortasına kurulan kazanın hikâyesi kasabaya kadar yayılmış. Konağın kâhyası kampa gelip bu akşamki ziyafeti Ingrid'in pişirmesini istiyor, karşılığında altın öneriyor. Ingrid'in şartı var: Artan yemek köpeklere değil, konağın hizmetçilerine gidecek. Kâhya bunu saygısızlık sayıyor ve sana dönüyor.", "secenekler": [
				{"metin": "Ingrid'in şartında diret", "sonuc": "Kâhya dişini sıkıp razı oluyor ama ücreti yarıya indiriyor. Gece hizmetçiler mutfakta balıklı börek yiyor. Konağın sahibi bu pazarlığı hoş karşılamıyor.", "sadakat": 11, "etki": {"altin": 60, "iliski": -2, "saat": 6}},
				{"metin": "Şartsız pişirmesini emret", "sonuc": "Ziyafet beğeniliyor, konağın sahibi seni masasına oturtuyor. Artan etler köpeklerin önüne dökülüyor. Ingrid dönüşte kazanı kendi sırtlıyor, yardıma gelen askerleri geri çeviriyor.", "sadakat": -10, "etki": {"altin": 120, "iliski": 3, "saat": 6}},
				{"metin": "Daveti geri çevir", "sonuc": "Kâhya eli boş dönüyor, konakta adın soğuk anılıyor. Ingrid konak için düşündüğü böreği kampta yapıyor, askerler tepsiyi sıyırıyor. Konağın hizmetçilerini anarken sesi biraz düşüyor.", "sadakat": 3, "etki": {"iliski": -3, "moral": 3, "yiyecek": -3}},
			]},
		]},
	"Teoman Yayan": {"tarif": "Velmiralı okçubaşı. Atışı kör bir hocadan öğrendi, nişan almadan önce hep gözünü kapatıp rüzgârı dinler.",
		"teklif": "Şu kapının menteşesi gıcırdıyor, demek rüzgâr batıdan. Bana otuz yay ver, sana kazanılmış meydanlar göstereyim.", "yemin": "Hocamın yayını bugüne dek kimse için germedim, bundan sonra senin için gereceğim.", "veda": "Okçularım kazanmak istiyor, sen oyalanıyorsun; yayımı alıp gidiyorum.",
		"bolumler": [
			{"baslik": "Gözü Bağlı Talim", "metin": "Teoman okçuların gözünü bezle bağlıyor, uzaktaki çanı vurmalarını istiyor. Kör hocası ona da böyle öğretmiş. İlk gün bir ok sekip seyisin kolunu sıyırıyor. Askerler homurdanıyor, seyis şikâyete geliyor. Teoman talimi gece de sürdürmek için senden izin istiyor.", "secenekler": [
				{"metin": "Gece talimine izin ver", "sonuc": "Okçular sabaha kadar çan sesine ok atıyor. Şafakta üç kişi hedefi buluyor, ötekiler uykusuz ve huysuz. Teoman üçünün adını yayına kazıyor.", "sadakat": 10, "etki": {"saat": 6, "moral": -3}},
				{"metin": "Küt uçlu ok yaptır", "sonuc": "Marangoz bir sepet küt ok yontuyor, parasını sen ödüyorsun. Artık kimse yaralanmıyor. Teoman okların hafif kaldığını söylüyor ama talime devam ediyor.", "sadakat": 4, "etki": {"altin": -50, "moral": 2}},
				{"metin": "Talimi bitir", "sonuc": "Bezler toplanıyor, okçular rahat bir nefes alıyor. Teoman çanı direkten kendisi indiriyor ve akşam yemeğine gelmiyor.", "sadakat": -8, "etki": {"moral": 4}},
			]},
			{"baslik": "Sisteki Çan", "metin": "Yol kesen haydutlar sisli bir vadide kamp kurmuş. Göz gözü görmüyor, yalnız katırlarının çanı duyuluyor. Teoman gözünü kapatıp dinliyor ve sesin yerini parmağıyla gösteriyor. Okçular şimdi atarsa baskın kolay olacak. Fakat haydutların yanında tutsak köylüler de olabilir.", "secenekler": [
				{"metin": "Sese doğru ok attır", "sonuc": "Oklar katırların çevresine düşüyor, haydutlar keselerini bırakıp dağılıyor. Kampta iki köylü de yaralı bulunuyor. Teoman atışı kutluyor, köylüler sana bakmıyor.", "sadakat": 12, "etki": {"un": 3, "altin": 80, "guven": -7}},
				{"metin": "Sis kalkana dek bekle", "sonuc": "Öğlene doğru sis açılıyor. Haydutlar kaçmış, bağladıkları köylüler sağ. Teoman boş vadiye bakıp yayının kirişini çözüyor.", "sadakat": -7, "etki": {"saat": 5, "guven": 6}},
				{"metin": "Teoman ile sessizce yaklaş", "sonuc": "Teoman çan sesini izleyip seni kampın dibine götürüyor. Köylüleri çıkarıyorsunuz, kaçarken sırtına bir taş yiyorsun. Haydutlar sabaha vadiyi terk ediyor.", "sadakat": 6, "etki": {"can": -8, "guven": 5, "un": 1}},
			]},
		]},
	"Livia Mürekkep": {"tarif": "Halvenialı elçi. İdam listesini yazmayı reddedince saraydan kovuldu. Parmaklarındaki mürekkep lekesi hiç çıkmaz.",
		"teklif": "Sarayda on bir yıl başkalarının emrini temize çektim. Beni yanına al, mektuplarını kimsenin ölmeyeceği biçimde yazayım.", "yemin": "Adımı senin adının altına yazıyorum ve bu satırı kimseye sildirmem.", "veda": "Kalemimi bir kez böyle emirler yüzünden bıraktım, şimdi yine bırakıyorum.",
		"bolumler": [
			{"baslik": "Bozuk Mühür", "metin": "Devriye bir saray ulağını durduruyor. Çantadaki mektupta, vergisini ödemeyen üç köylünün asılması isteniyor. Mühür yolda kırılmış. Livia bu yazıyı da mührü de iyi tanıyor. Mektubu yeniden yazıp idamı para cezasına çevirebileceğini söylüyor. Ulak su içiyor, çantasını bekliyor.", "secenekler": [
				{"metin": "Mektubu yeniden yazdır", "sonuc": "Livia yarım saatte aynı yazıyla yeni bir mektup çıkarıyor. Köylüler asılmıyor. Birkaç gün sonra saraydan biri mührün neden eğri durduğunu soruyor.", "sadakat": 12, "etki": {"iliski": -4, "guven": 6, "saat": 1}},
				{"metin": "Üçünün vergisini öde", "sonuc": "Ulağa keseyi ve bir makbuz veriyorsun, mektup hükümsüz kalıyor. Livia makbuzu iki kez okuyor, sonra bir kopyasını kendine saklıyor.", "sadakat": 7, "etki": {"altin": -120, "guven": 5}},
				{"metin": "Ulağı mektupla yolla", "sonuc": "Ulak çantayı omzuna asıp gidiyor. Saray devriyenin düzgün davrandığını, köy de mektubu durdurmadığını duyuyor. Livia o akşam hokkasının kapağını hiç açmıyor.", "sadakat": -12, "etki": {"iliski": 3, "guven": -5}},
			]},
			{"baslik": "Eski Masa Arkadaşı", "metin": "Livia'nın sarayda yan masasında oturan kâtip ordugâha geliyor. Livia'nın reddettiği idam listesini o yazmış. Şimdi listede kendi adı var ve peşinde altı atlı. Livia ona kızgın ama geri verilmesini de istemiyor. Atlılar kapıda, kâtibin burada olup olmadığını soruyor.", "secenekler": [
				{"metin": "Kâtibi sakla, burada yok de", "sonuc": "Atlılar çadırlara bakıp söylenerek dönüyor. Kâtip gece boyu un çuvallarının arkasında titriyor. Livia ona ekmek götürüyor ama konuşmuyor.", "sadakat": 11, "etki": {"iliski": -4, "yiyecek": -1}},
				{"metin": "Açık yargılama iste", "sonuc": "Livia şartları yazıyor: açık duruşma, iki tanık, işkence yok. Atlıların başı uzun bir pazarlıktan sonra imzalıyor. Kâtip kendi isteğiyle gidiyor.", "sadakat": 5, "etki": {"saat": 4, "un": 1}},
				{"metin": "Kâtibi atlılara ver", "sonuc": "Kâtibin ellerini bağlayıp götürüyorlar, sana da teslim parası bırakıyorlar. Livia onun yere düşen kalemini alıp cebine koyuyor.", "sadakat": -13, "etki": {"altin": 100, "iliski": 3}},
			]},
		]},
	"Orsolya Kül": {"tarif": "Drakmorlu hekim ve simyacı. Sol kaşı bir deneyde yandı. Bulduğu her tozu önce diline değdirir.",
		"teklif": "Yaralılarına bakarım, karşılığında uğradığımız her yerde taş toplarım. Çadırımdan duman çıkarsa telaşlanma, renk değiştirirse kaç.", "yemin": "Defterimdeki boş sayfaları seninle dolduracağım, sonuncusuna kadar.", "veda": "Burada sorularıma yer yok, şişelerimi sardım, gidiyorum.",
		"bolumler": [
			{"baslik": "Sarı Çamur", "metin": "Orsolya sıcak bir kaynağın kıyısında sarı bir çamur buluyor. Koluna sürüyor, oradaki eski yanığın kızarıklığı iniyor. Çamuru yarası iltihaplı askerlerde denemek istiyor. İşe yarayıp yaramayacağını bilmediğini açıkça söylüyor. Askerler çekiniyor, biri önce senin kolundaki sıyrıkta denenmesini istiyor.", "secenekler": [
				{"metin": "Önce kendi yarana sür", "sonuc": "Çamur geceleyin kolunu fena yakıyor, sabah yara kuru ve temiz. Askerler çadırın önünde sıraya giriyor. Orsolya bağırdığın saatleri bile not etmiş.", "sadakat": 12, "etki": {"can": -7, "moral": 5}},
				{"metin": "Gönüllüye para ver", "sonuc": "İki asker keseyi görünce kolunu uzatıyor. Birinin yarası kapanıyor, öbürününki su topluyor. Orsolya ikisine de aynı ilgiyle bakıyor.", "sadakat": 6, "etki": {"altin": -60}},
				{"metin": "Bildiğin ilaçları kullan", "sonuc": "Yaralar şarap ve temiz bezle sarılıyor, askerler rahatlıyor. Orsolya çamuru bir kavanoza doldurup üstüne günün tarihini yazıyor.", "sadakat": -6, "etki": {"moral": 3}},
			]},
			{"baslik": "Tüten Kuyu", "metin": "Köyün kuyusu günlerdir tütüyor, suyu içenlerin midesi bulanıyor. Orsolya kokudan bunun kaynaktaki çamurla aynı damardan geldiğini anlıyor. İple inip damarı görmek istiyor. Köylüler kuyunun hemen taşla doldurulmasını, yenisinin kazılmasını bekliyor. İp eski, kuyunun havası ağır.", "secenekler": [
				{"metin": "İpi tut, Orsolya insin", "sonuc": "Orsolya baygın çıkıyor, avucunda sarı bir taş var. Ayılınca damarın suya karıştığı yeri çiziyor. Kuyu gün boyu kapalı kalınca köylüler homurdanıyor.", "sadakat": 12, "etki": {"saat": 6, "guven": -4, "un": 2}},
				{"metin": "Kuyuyu doldur, yenisini kaz", "sonuc": "Askerler akşama kadar kazıp temiz su buluyor, köylüler onlara ekmek dağıtıyor. Orsolya doldurulan kuyunun başında oturuyor, kimseyle konuşmuyor.", "sadakat": -9, "etki": {"saat": 7, "guven": 7, "yiyecek": 4}},
				{"metin": "Kovayla örnek çektir", "sonuc": "Sağlam bir ip ve kapaklı kova alıyorsun. Örnek çıkınca kuyunun ağzı örtülüyor. Orsolya aşağı inemediği için söyleniyor ama kovayı elinden bırakmıyor.", "sadakat": 4, "etki": {"altin": -40, "saat": 2, "guven": 2}},
			]},
		]},
	"Berk Tuzcu": {"tarif": "Karvhallı hazinedar, eski kaçakçı. İki defter tutar: biri herkese açık, öteki çizmesinin içinde.",
		"teklif": "Kasanı bana ver, dibindeki deliği bulayım. Delik açmayı bildiğim için kapatmayı da bilirim.", "yemin": "Çizmemdeki defteri al, senden saklayacak hesabım kalmadı.", "veda": "Bu ordu zarar yazıyor, ben de batan mala ortak olmam.",
		"bolumler": [
			{"baslik": "Çift Dipli Fıçı", "metin": "Berk pazardan ucuza on fıçı turşu alıyor. Gece fıçıların gizli dibine tuz dolduruyor, çünkü bu yolda tuzdan ağır vergi alınıyor. Yarın gümrük kapısından geçeceksiniz. Berk nöbetçilerin turşu kokusundan kaçtığını, alıcının da hazır olduğunu söylüyor. Yükte senin sancağın asılı.", "secenekler": [
				{"metin": "Fıçıları gizlice geçir", "sonuc": "Nöbetçi kapağı açıp burnunu tutuyor, el sallıyor. Tuz akşam satılıyor. Ertesi gün gümrükte senin sancağından söz edildiğini duyuyorsun.", "sadakat": 10, "etki": {"altin": 130, "iliski": -4}},
				{"metin": "Tuzu bildir, vergiyi öde", "sonuc": "Gümrükçü şaşırıp fıçıları iki kez sayıyor. Kâr vergiye gidiyor, biraz da üstüne ekliyorsun. Berk ödenen her parayı yüksek sesle sayıyor.", "sadakat": -8, "etki": {"altin": -40, "iliski": 4}},
				{"metin": "Tuzu ordunun kilerine koy", "sonuc": "Tuzla et basılıyor, fıçılar kapıdan yalnız turşuyla geçiyor. Berk satamadığı mala üzülüyor ama kışın et almayacağınızı da hesaba yazıyor.", "sadakat": 3, "etki": {"yiyecek": 9, "saat": 3}},
			]},
			{"baslik": "İkinci Defter", "metin": "Sayımda kasa ile açık defter birbirini tutmuyor, eksik para var. Berk çizmesindeki defteri çıkarıp masaya koyuyor. Parayı kapı görevlilerine ve han sahiplerine haber karşılığı dağıtmış, sana sormamış. Bu ay ödeme yapılmazsa haberlerin kesileceğini söylüyor. Subayların ceza istiyor.", "secenekler": [
				{"metin": "Ödemeyi sürdürmesine izin ver", "sonuc": "Berk parayı küçük keselere bölüp dağıtıyor. Akşama bir hancı, yoldaki pusunun yerini bildiriyor. Subaylar kasanın anahtarının neden hâlâ Berk'te olduğunu soruyor.", "sadakat": 11, "etki": {"altin": -110, "moral": -3}},
				{"metin": "Kasaya ikinci kilit tak", "sonuc": "Anahtarın biri Berk'te, biri başsubayda kalıyor. Askerler bunu doğru buluyor. Berk kilidi inceliyor, ne kadar çabuk açılacağını kendine saklıyor.", "sadakat": -5, "etki": {"moral": 4}},
				{"metin": "Eksiği payından kes", "sonuc": "Berk kesintiyi kendi eliyle yazıyor, altını çiziyor ve hesabı kapatıyor. Subaylar memnun. Haber veren hancılar o hafta sizi görmezden geliyor.", "sadakat": -10, "etki": {"altin": 90, "moral": 2}},
			]},
		]},
	"Defne Aksöz": {"tarif": "Aldrenorlu elçi. Kardeşinden kalan tahta flütü taşır, çalmayı bilmez. Az söz verir, verdiğini tutar.",
		"teklif": "Kardeşim dokuz yıl önce bir kervanla gitti, dönmedi. Ben yolda onu sorarım, sen de kapıları kılıçsız açtırmış olursun.", "yemin": "Az söz veririm, bu da onlardan biri: sonuna kadar yanındayım.", "veda": "İnsanlara acımayan birinin sözcüsü olamam, yoluma tek başıma devam ediyorum.",
		"bolumler": [
			{"baslik": "Flütün Ezgisi", "metin": "Pazarda bir çocuk, Defne'nin kardeşinin uydurduğu ezgiyi ıslıkla çalıyor. Ezgiyi yoldan geçen bir çobandan öğrenmiş. Çocuk bir tefecinin yanında borç karşılığı çalışıyor. Tefeci, borç ödenmeden onu bırakmayacağını söylüyor. Defne hem çocuğu kurtarmak hem çobanın yolunu öğrenmek istiyor.", "secenekler": [
				{"metin": "Çocuğun borcunu öde", "sonuc": "Tefeci senedi yırtıyor, çocuk size çobanın kış yolunu tarif ediyor. Defne onu annesinin evine kadar götürüyor, dönüşte ezgiyi mırıldanıyor.", "sadakat": 12, "etki": {"altin": -130, "guven": 5}},
				{"metin": "Tefeciyi yargıca şikâyet et", "sonuc": "Defne yargıcın önünde yarım gün konuşuyor. Çocuk serbest kalıyor ve çobanın yolunu anlatıyor. Tefecinin kentteki dostları sana selamı kesiyor.", "sadakat": 8, "etki": {"saat": 5, "iliski": -3}},
				{"metin": "Yalnız yolu sor, ayrıl", "sonuc": "Çocuk yolu iki cümleyle anlatıp işine dönüyor. Pazardakiler onu orada bıraktığınızı görüyor. Defne yürürken birkaç kez arkasına bakıyor, bir şey söylemiyor.", "sadakat": -7, "etki": {"guven": -2}},
			]},
			{"baslik": "Çobanın Adı", "metin": "Çobanı bir yaylada buluyorsunuz. Bu kişi Defne'nin kardeşi, ama başka bir ad kullanıyor. Kervandan kendi isteğiyle ayrılmış, burada aile kurmuş. Otlak yetmediği için yayla yolunu taşla kapatmış. Köylüler senden yolu açmanı istiyor. Defne ise yeni bulduğu kardeşine karşı durmak istemiyor.", "secenekler": [
				{"metin": "Köylülere otlak kirası öde", "sonuc": "Köylüler parayı sayıp bu yaz başka otlağa çıkmayı kabul ediyor. Defne kardeşinin sofrasına oturuyor. Yeğeni flütü birkaç kez üfleyip geri veriyor.", "sadakat": 12, "etki": {"altin": -120, "guven": 2}},
				{"metin": "Defne iki tarafı uzlaştırsın", "sonuc": "Defne akşama kadar köyle yayla arasında gidip geliyor. Otlak ikiye bölünüyor, taşlar kalkıyor. Kardeşi payını az buluyor ama onu kapıya kadar geçiriyor.", "sadakat": 6, "etki": {"saat": 7, "guven": 4}},
				{"metin": "Taşları askerlere kaldırt", "sonuc": "Yol bir saatte açılıyor, köylüler sana peynir getiriyor. Kardeşi kapısını kapatıp dışarı çıkmıyor. Defne flütü heybesinin dibine koyuyor.", "sadakat": -13, "etki": {"saat": 1, "guven": 7, "yiyecek": 4}},
			]},
		]},
}
