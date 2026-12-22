extends RefCounted
## 0.55 kültürel birlikler: sekiz kültüre onar birlik, terfi yolları, teçhizat, gazi, paralı asker ve komutan.
##
## Ordu sayıları eskisi gibi birlik/kademe tablolarında durur; "kadro" onların üstünde bir katmandır:
## o["kadro"] = {birlik kimliği: [adet, gazi, paralı]}. Her birlik bir (tür, kademe) yuvasına oturur ve
## yuvadaki asker sayısını aşamaz. Kadroda yazmayan asker "karma" askerdir; eski kayıtlar aynen çalışır.

const TURLER := ["piyade", "okcu", "suvari", "atli_okcu"]
const AZAMI_KOMUTAN := 4
const KOMUTAN_BASINA := 12  # her 12 askere bir komutan
const KOMUTAN_GUC := 0.03
const KOMUTAN_BEDEL := [35.0, 260]  # tecrübe, altın
const GAZI_GUC := 0.12
const GAZI_SANS := 0.12
const DONANIM := 4  # bir yük mal kaç askeri donatır
const DONANIM_PAYI := 1.25  # yükte mal yoksa peşin alımın fiyat farkı
const PARALI_MAAS := 1.0  # maaşın üstüne bir kat daha

## kimlik: [ad, kültür, tür, kademe, silah, can, beceri, teçhizat malı, terfi yolları, tarif]
const LISTE := {
	# Aldrenor: şövalyeler
	"ald_yamak": ["Kır yamağı", 0, "piyade", 0, "mizrak", 0, 0.0, "", ["ald_mizrak", "ald_silahtar"], "Tarladan yeni gelmiş, mızrağı hâlâ tırpan gibi tutuyor."],
	"ald_avci": ["Avcı çırağı", 0, "okcu", 0, "", 0, 0.0, "", ["ald_okcu"], "Tavşan vurur, kalkan görünce şaşırır."],
	"ald_seyis": ["Seyis oğlu", 0, "suvari", 0, "", 0, 0.0, "", ["ald_atli"], "Atı kendinden iyi tanır."],
	"ald_mizrak": ["Bey mızraklısı", 0, "piyade", 1, "mizrak", 5, 0.02, "", ["ald_muhafiz"], "Safı bozmaz, atlıya sırtını dönmez."],
	"ald_silahtar": ["Silahtar", 0, "piyade", 1, "kilic", 0, 0.05, "", ["ald_muhafiz", "ald_sovalye"], "Bir şövalyenin kalkanını taşıyarak öğrenir."],
	"ald_okcu": ["Sur okçusu", 0, "okcu", 1, "", 5, 0.02, "", [], "Mazgalın ardında sabırlıdır."],
	"ald_atli": ["Mahmuzlu atlı", 0, "suvari", 1, "", 5, 0.02, "", ["ald_sovalye"], "İlk mahmuzunu yeni takmış."],
	"ald_muhafiz": ["Sancak muhafızı", 0, "piyade", 2, "kilic", 20, 0.04, "zirh", ["ald_komutan"], "Sancak düşmeden geri adım atmaz."],
	"ald_sovalye": ["Yeminli şövalye", 0, "suvari", 2, "", 25, 0.05, "zirh", [], "Hücumu bir duvarın yıkılışına benzer."],
	"ald_komutan": ["Sancak beyi", 0, "piyade", 2, "kilic", 30, 0.1, "zirh", [], "Askerler yüzünü değil, sancağını arar."],
	# Karvhal: baltalı klanlar
	"kar_odun": ["Oduncu", 1, "piyade", 0, "balta", 5, 0.0, "", ["kar_balta", "kar_kalkan"], "Baltayı odunda öğrenmiş, savaşta unutmamış."],
	"kar_tuzak": ["Tuzakçı", 1, "okcu", 0, "", 0, 0.0, "", ["kar_kurt"], "Karda iz sürer, ses çıkarmaz."],
	"kar_kizakci": ["Kızakçı", 1, "suvari", 0, "", 5, 0.0, "", ["kar_ayi"], "Kısa bacaklı dağ atına biner."],
	"kar_balta": ["Klan baltacısı", 1, "piyade", 1, "balta", 5, 0.03, "", ["kar_buzkiran", "kar_yemin"], "Baltasının sapında dedesinin çentikleri var."],
	"kar_kalkan": ["Geçit bekçisi", 1, "piyade", 1, "kilic", 10, 0.0, "", ["kar_yemin"], "Dar geçitte bir kişi on kişiyi tutar."],
	"kar_kurt": ["Kurt avcısı", 1, "okcu", 1, "", 5, 0.03, "", [], "Tek okla iki kurt vurduğunu anlatır, yarısı doğrudur."],
	"kar_ayi": ["Ayı postlu atlı", 1, "suvari", 1, "", 15, 0.0, "", [], "Önce postu görünür, sonra kılıcı."],
	"kar_buzkiran": ["Buzkıran", 1, "piyade", 2, "iki_elli", 20, 0.05, "kurk", ["kar_jarl"], "Kalkan taşımaz, iki eliyle savurur."],
	"kar_yemin": ["Yemin kardeşi", 1, "piyade", 2, "balta", 25, 0.03, "demir", ["kar_jarl"], "Yanındaki düşerse iki kişilik dövüşür."],
	"kar_jarl": ["Klan reisi", 1, "piyade", 2, "balta", 35, 0.08, "kurk", [], "Emri bağırarak değil, öne geçerek verir."],
	# Sereth: çöl
	"ser_deve": ["Kuyu bekçisi", 2, "piyade", 0, "mizrak", 0, 0.0, "", ["ser_kargi", "ser_pala"], "Suyun değerini bilir, gölgesinden ayrılmaz."],
	"ser_sapan": ["Vaha okçusu", 2, "okcu", 0, "", 0, 0.0, "", ["ser_serap"], "Hurma ağacının tepesinden atış öğrenmiş."],
	"ser_kervan": ["Kervan atlısı", 2, "suvari", 0, "", 0, 0.02, "", ["ser_ruzgar"], "Baharat yollarının gece yolcusu."],
	"ser_kargi": ["Kargılı", 2, "piyade", 1, "mizrak", 5, 0.02, "", ["ser_muhafiz"], "Uzun kargısı atları huysuzlandırır."],
	"ser_pala": ["Palalı", 2, "piyade", 1, "kilic", 0, 0.05, "", ["ser_muhafiz"], "Eğri kılıcı bir kez iner."],
	"ser_serap": ["Serap okçusu", 2, "okcu", 1, "", 0, 0.05, "", [], "Kum kalkınca nereden attığı belli olmaz."],
	"ser_ruzgar": ["Rüzgâr süvarisi", 2, "suvari", 1, "", 0, 0.05, "", ["ser_sahin", "ser_emir"], "Hücumdan önce toz bulutu görünür."],
	"ser_sahin": ["Şahin atlısı", 2, "atli_okcu", 2, "", 5, 0.06, "deri", [], "Dörtnala giderken sadağını sayar."],
	"ser_muhafiz": ["Güneş muhafızı", 2, "piyade", 2, "mizrak", 15, 0.06, "ipek", [], "Saray kapısında gölgesi bile kıpırdamaz."],
	"ser_emir": ["Çöl emiri", 2, "suvari", 2, "", 20, 0.1, "ipek", [], "Yıldızlardan yol, yüzlerden niyet okur."],
	# Tuvrak: bozkır
	"tuv_coban": ["Çoban", 3, "piyade", 0, "mizrak", 0, 0.0, "", ["tuv_oba", "tuv_yaya"], "Kurda karşı kullandığı sopaya uç takmış."],
	"tuv_cocuk": ["Yay çırağı", 3, "okcu", 0, "", 0, 0.02, "", ["tuv_yayci"], "Yürümeden önce yay germiş."],
	"tuv_binici": ["Yılkı binicisi", 3, "atli_okcu", 0, "", 0, 0.0, "", ["tuv_akinci"], "Eyersiz biner, eyerliye güler."],
	"tuv_oba": ["Oba kılıcı", 3, "piyade", 1, "kilic", 5, 0.02, "", ["tuv_demir"], "Çadırların önünde son sıradır."],
	"tuv_yaya": ["Kementçi", 3, "piyade", 1, "mizrak", 0, 0.04, "", ["tuv_demir"], "Önce kemendi, sonra mızrağı gelir."],
	"tuv_yayci": ["Boynuz yaylı", 3, "okcu", 1, "", 0, 0.06, "", ["tuv_golge"], "Kısa yayı uzun yaylılardan uzağa atar, dediğine göre."],
	"tuv_akinci": ["Boz atlı", 3, "atli_okcu", 1, "", 0, 0.05, "", ["tuv_golge", "tuv_tugbeyi"], "Kaçarken de vurur, asıl o zaman vurur."],
	"tuv_demir": ["Demir eyerli", 3, "suvari", 2, "", 20, 0.04, "deri", [], "Atı da kendisi gibi zırhlıdır."],
	"tuv_golge": ["Boran okçusu", 3, "atli_okcu", 2, "", 10, 0.08, "deri", [], "Oku, nal sesinden önce varır."],
	"tuv_tugbeyi": ["Tuğ beyi", 3, "atli_okcu", 2, "", 25, 0.1, "deri", [], "Tuğunu kaldırınca bütün boy döner."],
	# Velmira: orman okçuları
	"vel_toplayici": ["Kök toplayıcı", 4, "piyade", 0, "mizrak", 0, 0.0, "", ["vel_sazlik", "vel_korucu"], "Ormanı cebinin içi gibi bilir."],
	"vel_fidan": ["Fidan okçusu", 4, "okcu", 0, "", 0, 0.03, "", ["vel_uzunyay", "vel_yaprak"], "Yayı boyundan uzundur."],
	"vel_ulak": ["Geyik ulağı", 4, "suvari", 0, "", 0, 0.0, "", [], "Patikadan, yoldan giden atlıyı geçer."],
	"vel_sazlik": ["Sazlık mızraklısı", 4, "piyade", 1, "mizrak", 5, 0.02, "", ["vel_yasli"], "Dizine kadar suda saf tutar."],
	"vel_korucu": ["Korucu", 4, "piyade", 1, "kilic", 0, 0.05, "", ["vel_yasli"], "Kesilen her ağacın hesabını sorar."],
	"vel_uzunyay": ["Uzun yaylı", 4, "okcu", 1, "", 0, 0.07, "", ["vel_porsuk"], "Porsuk ağacından yayını kendi yontar."],
	"vel_yaprak": ["Yaprak gölgesi", 4, "okcu", 1, "", 10, 0.04, "", ["vel_porsuk", "vel_ormanbeyi"], "Attığını görürsün, kendini görmezsin."],
	"vel_yasli": ["Kök muhafızı", 4, "piyade", 2, "mizrak", 20, 0.04, "kereste", [], "Yaşlı ağaçlar gibi yerinden oynamaz."],
	"vel_porsuk": ["Porsuk yaylı", 4, "okcu", 2, "", 10, 0.1, "kereste", [], "İki yüz adımdan miğfer aralığını seçer."],
	"vel_ormanbeyi": ["Koru efendisi", 4, "okcu", 2, "", 25, 0.1, "kereste", [], "Islığıyla bütün hat birden atar."],
	# Ostgard: kalkan duvarı
	"ost_balikci": ["Ağ çeken", 5, "piyade", 0, "balta", 5, 0.0, "", ["ost_kalkan", "ost_kurekci"], "Elleri halattan nasırlı, kavgadan korkmaz."],
	"ost_marti": ["Martı avcısı", 5, "okcu", 0, "", 0, 0.0, "", ["ost_guverte"], "Sallanan teknede atmayı öğrenmiş."],
	"ost_kiyici": ["Kıyı atlısı", 5, "suvari", 0, "", 5, 0.0, "", ["ost_dalga"], "Atı deniz suyuna alışkın."],
	"ost_kalkan": ["Kalkan kardeşi", 5, "piyade", 1, "kilic", 10, 0.02, "", ["ost_duvar", "ost_kaptan"], "Kalkanının yarısı yanındakini korur."],
	"ost_kurekci": ["Kürekçi baltası", 5, "piyade", 1, "balta", 5, 0.03, "", ["ost_firtina"], "Kürekten inip baltaya geçer."],
	"ost_guverte": ["Güverte okçusu", 5, "okcu", 1, "", 5, 0.03, "", [], "Dalganın iki sallantısı arasında atar."],
	"ost_dalga": ["Dalga süvarisi", 5, "suvari", 1, "", 10, 0.02, "", [], "Kumsalda yetişilmez."],
	"ost_duvar": ["Demir küpeşte", 5, "piyade", 2, "kilic", 30, 0.03, "demir", [], "Önünde dalga da asker de kırılır."],
	"ost_firtina": ["Fırtına baltası", 5, "piyade", 2, "balta", 20, 0.05, "demir", ["ost_kaptan"], "Karaya ilk atlayan odur."],
	"ost_kaptan": ["Savaş kaptanı", 5, "piyade", 2, "balta", 35, 0.08, "silah", [], "Gemide de karada da rotayı o çizer."],
	# Drakmor: ağır piyade
	"dra_ocakci": ["Ocakçı", 6, "piyade", 0, "topuz", 5, 0.0, "", ["dra_cekic", "dra_kor"], "Kor taşımaktan elleri ateşi duymaz."],
	"dra_isci": ["Körük çırağı", 6, "okcu", 0, "", 5, 0.0, "", ["dra_kurum"], "İsten gözleri kısılmış, nişanı bozulmamış."],
	"dra_kara": ["Kara atlı", 6, "suvari", 0, "", 5, 0.0, "", ["dra_kulatli"], "Atı küle basmaya alışkın."],
	"dra_cekic": ["Örs kıran", 6, "piyade", 1, "topuz", 10, 0.02, "", ["dra_volkan"], "Zırhı delmez, içindekini ezer."],
	"dra_kor": ["Kor kılıçlısı", 6, "piyade", 1, "iki_elli", 0, 0.05, "", ["dra_volkan", "dra_kizil"], "Kılıcını kendi dövmüş, kimseye tutturmaz."],
	"dra_kurum": ["Kurum okçusu", 6, "okcu", 1, "", 5, 0.03, "", [], "Ok uçlarını ocakta karartır."],
	"dra_kulatli": ["Kül süvarisi", 6, "suvari", 1, "", 10, 0.03, "", ["dra_kizil"], "Geçtiği yerde gri bir iz kalır."],
	"dra_volkan": ["Volkan muhafızı", 6, "piyade", 2, "iki_elli", 25, 0.06, "silah", ["dra_ustabasi"], "Kılıcının ağırlığı bir çocuk kadardır."],
	"dra_kizil": ["Kızıl mahmuz", 6, "suvari", 2, "", 25, 0.05, "silah", [], "Hücumu demirci çekici gibi iner."],
	"dra_ustabasi": ["Ocak ustabaşısı", 6, "piyade", 2, "topuz", 35, 0.09, "zirh", [], "Askerini demir gibi döve döve yetiştirir."],
	# Halvenia: lejyon
	"hal_acemi": ["Acemi lejyoner", 7, "piyade", 0, "mizrak", 0, 0.02, "", ["hal_ucbeyi", "hal_lejyon"], "Önce yürümeyi, sonra durmayı öğretirler."],
	"hal_gozcu": ["Kule nişancısı", 7, "okcu", 0, "", 0, 0.02, "", ["hal_kohort"], "Kulede sayı saymayı da öğrenmiş."],
	"hal_haberci": ["Yol habercisi", 7, "suvari", 0, "", 0, 0.02, "", ["hal_kanat"], "Taş yolların her menzilini bilir."],
	"hal_ucbeyi": ["Kargı lejyoneri", 7, "piyade", 1, "mizrak", 5, 0.03, "", ["hal_kartal"], "İkinci sıradan birinciyi korur."],
	"hal_lejyon": ["Lejyoner", 7, "piyade", 1, "kilic", 5, 0.03, "", ["hal_kartal"], "Üç adım ileri, kalkan, kılıç. Hep aynı sırayla."],
	"hal_kohort": ["Kohort okçusu", 7, "okcu", 1, "", 5, 0.04, "", ["hal_yagmur"], "Emirle gerer, emirle bırakır."],
	"hal_kanat": ["Kanat süvarisi", 7, "suvari", 1, "", 5, 0.03, "", [], "Savaşın kenarında bekler, ortasında bitirir."],
	"hal_kartal": ["Kartal muhafızı", 7, "piyade", 2, "kilic", 20, 0.06, "kumas", ["hal_yuzbasi"], "Kartal sancağının önünde ölünür, arkasında durulmaz."],
	"hal_yagmur": ["Demir yağmur", 7, "okcu", 2, "", 10, 0.07, "kumas", [], "Yüz ok tek ses çıkarır."],
	"hal_yuzbasi": ["Yüzbaşı", 7, "piyade", 2, "kilic", 30, 0.1, "kumas", [], "Asma sopası sırtlarda, sözü akıllarda iz bırakır."],
}
const KOMUTANLAR := ["ald_komutan", "kar_jarl", "ser_emir", "tuv_tugbeyi", "vel_ormanbeyi", "ost_kaptan", "dra_ustabasi", "hal_yuzbasi"]

static func var_mi(id: String) -> bool:
	return LISTE.has(id)

static func ad(id: String) -> String:
	return LISTE[id][0]

static func kultur(id: String) -> int:
	return LISTE[id][1]

static func tur(id: String) -> String:
	return LISTE[id][2]

static func kademe(id: String) -> int:
	return LISTE[id][3]

static func komutan_mi(id: String) -> bool:
	return id in KOMUTANLAR

static func kulturun(k: int) -> Array:
	return LISTE.keys().filter(func(id): return LISTE[id][1] == k)

## Kültürün o yuvadaki birlikleri (komutan hariç).
static func yuvadakiler(k: int, t: String, kd: int) -> Array:
	return LISTE.keys().filter(func(id): return LISTE[id][1] == k and LISTE[id][2] == t and LISTE[id][3] == kd and not komutan_mi(id))

## Aynı yuvadaki karma askere göre güç çarpanı: can ve beceriden türer, elle dengelenmez.
static func carpan(id: String) -> float:
	return 1.0 + float(LISTE[id][5]) / 400.0 + float(LISTE[id][6]) * 0.8

# ---------------------------------------------------------------- kadro

static func kadro(o: Dictionary) -> Dictionary:
	if not o.get("kadro") is Dictionary:
		o["kadro"] = {}
	return o["kadro"]

static func adet(o: Dictionary, id: String) -> int:
	return int(kadro(o).get(id, [0])[0])

static func yuva_toplami(o: Dictionary, t: String, kd: int) -> int:
	var n := 0
	var l := kadro(o)
	for id in l:
		if LISTE[id][2] == t and LISTE[id][3] == kd:
			n += int(l[id][0])
	return n

## Yuvadaki kültürsüz (karma) asker sayısı
static func karma(o: Dictionary, t: String, kd: int) -> int:
	return maxi(0, int(o["kademe"][t][kd]) - yuva_toplami(o, t, kd))

static func ekle(o: Dictionary, id: String, n := 1, gazi := 0, parali := 0) -> void:
	var l := kadro(o)
	var s: Array = l.get(id, [0, 0, 0])
	l[id] = [int(s[0]) + n, int(s[1]) + gazi, int(s[2]) + parali]

## Kadrodan bir asker siler; gazi ve paralı oranla düşer. Döner: [gazi miydi, paralı mıydı]
static func eksilt(o: Dictionary, id: String, once_acemi := false) -> Array:
	var l := kadro(o)
	var s: Array = l[id]
	var r := randi() % maxi(1, int(s[0]))
	if once_acemi:
		r = int(s[0]) - 1  # sıradan asker varsa önce o gider
	var gazi := r < int(s[1])
	var parali := not gazi and r < int(s[1]) + int(s[2])
	l[id] = [int(s[0]) - 1, int(s[1]) - (1 if gazi else 0), int(s[2]) - (1 if parali else 0)]
	if int(l[id][0]) <= 0:
		l.erase(id)
	return [gazi, parali]

## kademe_esitle bir askeri yuvadan düşürürken çağırır (yuvada düşmeden önce n asker var):
## ölen karma mı, kadrolu mu oranla belirlenir.
static func yuvadan_dustu(o: Dictionary, t: String, kd: int, n: int) -> void:
	var r := randi() % maxi(1, n)
	var l := kadro(o)
	for id in l.keys():
		if LISTE[id][2] == t and LISTE[id][3] == kd:
			r -= int(l[id][0])
			if r < 0:
				eksilt(o, id)
				return

## Kayıttan gelen ya da dışarıdan değişmiş tabloyu yuvalara sığdırır.
static func esitle(o: Dictionary) -> void:
	var l := kadro(o)
	if l.is_empty():
		return
	var n := {}
	for id in l:
		var y: String = LISTE[id][2] + str(LISTE[id][3])
		n[y] = int(n.get(y, 0)) + int(l[id][0])
	for t in TURLER:
		for kd in 3:
			var top := int(n.get(t + str(kd), 0))
			while top > int(o["kademe"][t][kd]):
				yuvadan_dustu(o, t, kd, top)
				top -= 1

static func dogrula(v) -> Dictionary:
	var s := {}
	if not v is Dictionary:
		return s
	for id in v:
		var a = v[id]
		if id is String and var_mi(id) and a is Array and a.size() == 3 and a.all(func(x): return x is int or x is float) and int(a[0]) > 0:
			var n := int(a[0])
			var g := clampi(int(a[1]), 0, n)
			s[id] = [n, g, clampi(int(a[2]), 0, n - g)]
	return s

static func gazi_sayisi(o: Dictionary) -> int:
	var n := 0
	for s in kadro(o).values():
		n += int(s[1])
	return n

static func komutan_sayisi(o: Dictionary) -> int:
	var n := 0
	for id in KOMUTANLAR:
		n += adet(o, id)
	return n

# ---------------------------------------------------------------- güç, maaş, tecrübe

## Kampanya.guc() karma asker gücünün üstüne bunu ekler.
static func ek_guc(o: Dictionary, k: int) -> float:
	var K := Kampanya
	var g := 0.0
	var l := kadro(o)
	for id in l:
		var t: String = LISTE[id][2]
		var yuva: float = K.GUC[t] * (1.0 + K.KADEME_GUC[LISTE[id][3]]) * K.kultur_carpani(k, t)
		g += yuva * (float(l[id][0]) * (carpan(id) - 1.0) + float(l[id][1]) * GAZI_GUC)
	return g

## Her komutanın ardında 12 asker olmalı; fazlası sıradan elit gibi savaşır.
static func etkin_komutan(o: Dictionary) -> int:
	return mini(mini(AZAMI_KOMUTAN, komutan_sayisi(o)), Kampanya.toplam(o["birlik"]) / KOMUTAN_BASINA)

static func komutan_carpani(o: Dictionary) -> float:
	return 1.0 + KOMUTAN_GUC * etkin_komutan(o)

## Bir askerin günlük maaşı
static func er_maasi(id: String) -> float:
	var K := Kampanya
	return K.MAAS[tur(id)] * K.KADEME_MAAS[kademe(id)] * (carpan(id) + (1.0 if komutan_mi(id) else 0.0))

## Garnizonda bekleyen ocak askeri yarım maaş alır.
static func garnizon_maasi() -> float:
	var m := 0.0
	for y in Kampanya.yerlesimler:
		if y.has("garnizon_kadro") and y.get("sahip") == "Sen":
			for id in y["garnizon_kadro"]:
				m += er_maasi(id) * 0.5 * int(y["garnizon_kadro"][id][0])
	return m

## Karma askere göre fazladan günlük maaş: seçkin birlik ve paralı asker farkı.
static func ek_maas(o: Dictionary) -> float:
	var K := Kampanya
	var m := 0.0
	var l := kadro(o)
	for id in l:
		var taban: float = K.MAAS[LISTE[id][2]] * K.KADEME_MAAS[LISTE[id][3]]
		m += taban * (float(l[id][0]) * (carpan(id) - 1.0) + float(l[id][2]) * PARALI_MAAS)
		if komutan_mi(id):
			m += taban * float(l[id][0])
	return m

## Zorlu bir savaştan sağ çıkanlardan bir kısmı gazi olur. Döner: yeni gazi sayısı.
static func savas_gordu(o: Dictionary, yenilen_guc: float, kendi_guc: float) -> int:
	if yenilen_guc < kendi_guc * 0.4:
		return 0
	var yeni := 0
	var l := kadro(o)
	for id in l:
		if int(LISTE[id][3]) < 1:
			continue
		var s: Array = l[id]
		for i in int(s[0]) - int(s[1]) - int(s[2]):
			if randf() < GAZI_SANS:
				s[1] = int(s[1]) + 1
				yeni += 1
	return yeni

# ---------------------------------------------------------------- terfi

## Donanım bedeli: [mal, yükten mi, altın]. Bir yük mal dört askeri donatır; açılan yük kalanıyla saklanır.
static func donanim(o: Dictionary, id: String) -> Array:
	var K := Kampanya
	var mal: String = LISTE[id][7]
	if mal == "":
		return ["", false, 0]
	if int((o.get("donanim", {}) as Dictionary).get(mal, 0)) > 0 or int(K.yuk(o).get(mal, 0)) > 0:
		return [mal, true, 0]
	return [mal, false, ceili(float(K.MALLAR[mal][1]) * DONANIM_PAYI / DONANIM)]

static func _donat(o: Dictionary, id: String) -> void:
	var d := donanim(o, id)
	if not d[1]:
		return
	if not o.get("donanim") is Dictionary:
		o["donanim"] = {}
	var acik: Dictionary = o["donanim"]
	if int(acik.get(d[0], 0)) <= 0:
		var yk: Dictionary = Kampanya.yuk(o)
		yk[d[0]] = int(yk[d[0]]) - 1
		if int(yk[d[0]]) <= 0:
			yk.erase(d[0])
		acik[d[0]] = DONANIM
	acik[d[0]] = int(acik[d[0]]) - 1

## [tecrübe, altın] — kaynak türden hedef birliğe
static func bedel(o: Dictionary, kaynak_tur: String, id: String) -> Array:
	var K := Kampanya
	var tec: float
	var alt: float
	if komutan_mi(id):
		tec = KOMUTAN_BEDEL[0]
		alt = KOMUTAN_BEDEL[1] * (1.0 - K.perk("yukseltme"))
	else:
		var kd := maxi(0, kademe(id) - 1)
		tec = K.YUKSELTME[kd][0]
		alt = K.yukseltme_bedeli(kd)
	var atli := func(t: String) -> bool: return t in ["suvari", "atli_okcu"]
	if atli.call(tur(id)) and not atli.call(kaynak_tur):
		alt += K.FIYAT[tur(id)]  # at bedeli
	return [tec, int(alt) + int(donanim(o, id)[2])]

## kaynak "" ise t/kd yuvasındaki karma asker hedefe geçer.
static func terfi_engeli(o: Dictionary, kaynak: String, t: String, kd: int, hedef: String) -> String:
	var K := Kampanya
	if not var_mi(hedef) or (kaynak != "" and (not var_mi(kaynak) or not hedef in LISTE[kaynak][8])):
		return "Böyle bir terfi yolu yok."
	if not K.bekleyen_savas.is_empty() or not K.turnuva.is_empty():
		return "Savaş sürerken terfi olmaz."
	K.kademe_esitle(o)
	if kaynak == "":
		if tur(hedef) != t or kademe(hedef) != kd + 1 or komutan_mi(hedef) or karma(o, t, kd) <= 0:
			return "Bu yolu izleyecek asker yok."
	elif adet(o, kaynak) <= 0:
		return "Bu yolu izleyecek asker yok."
	if komutan_mi(hedef):
		if komutan_sayisi(o) >= AZAMI_KOMUTAN:
			return "En çok %d komutan olabilir." % AZAMI_KOMUTAN
		if K.toplam(o["birlik"]) < (komutan_sayisi(o) + 1) * KOMUTAN_BASINA:
			return "Yeni komutan için %d asker gerekir." % ((komutan_sayisi(o) + 1) * KOMUTAN_BASINA)
	var b := bedel(o, t, hedef)
	if float(o["tecrube"][t]) < b[0]:
		return "%s tecrübesi yetersiz (%d/%d)." % [K.TUR_ADI[t], int(o["tecrube"][t]), int(b[0])]
	if K.altin < int(b[1]):
		return "%d altın gerekli." % int(b[1])
	return ""

static func terfi_et(o: Dictionary, kaynak: String, t: String, kd: int, hedef: String) -> String:
	if kaynak != "" and var_mi(kaynak):
		t = tur(kaynak)
		kd = kademe(kaynak)
	var h := terfi_engeli(o, kaynak, t, kd, hedef)
	if h != "":
		return h
	var K := Kampanya
	var b := bedel(o, t, hedef)
	K.Maliye.kalem = "asker"
	K.altin -= int(b[1])
	o["tecrube"][t] = float(o["tecrube"][t]) - float(b[0])
	_donat(o, hedef)
	var hal := [false, false]
	if kaynak != "":
		hal = eksilt(o, kaynak, true)
	o["kademe"][t][kd] -= 1
	o["birlik"][t] = int(o["birlik"][t]) - 1
	o["kademe"][tur(hedef)][kademe(hedef)] += 1
	o["birlik"][tur(hedef)] = int(o["birlik"][tur(hedef)]) + 1
	ekle(o, hedef, 1, 1 if hal[0] else 0, 1 if hal[1] else 0)
	return ""

## Ocağında ilerleyecek yolu olmayan asker karma sıraya geçerek yükselebilir. Gazilik silinir;
## paralı asker geçemez, yoksa çift maaştan kurtulmanın yolu olurdu.
static func karma_yolu(o: Dictionary, id: String) -> String:
	if not var_mi(id) or kademe(id) >= 2 or not LISTE[id][8].is_empty():
		return "yok"
	var s: Array = kadro(o).get(id, [0, 0, 0])
	if int(s[0]) - int(s[2]) <= 0:
		return "Paralı askerler karma sıraya geçmez."
	return "" if Kampanya.yukseltilebilir(o, tur(id), kademe(id)) else "Altın ya da tecrübe yetersiz."

static func karma_terfi(o: Dictionary, id: String) -> bool:
	if karma_yolu(o, id) != "":
		return false
	var l := kadro(o)
	var s: Array = l[id]
	var siradan := int(s[0]) - int(s[1]) - int(s[2])
	l[id] = [int(s[0]) - 1, int(s[1]) - (0 if siradan > 0 else 1), s[2]]
	if int(l[id][0]) <= 0:
		l.erase(id)
	Kampanya.yukselt(o, tur(id), kademe(id))
	return true

# ---------------------------------------------------------------- toplama, garnizon

## Halkın kültürü: fetihle değişmez, yerleşimin kurulduğu bölgeden gelir.
static func yer_kulturu(y: Dictionary) -> int:
	return Kampanya.bolge(y["konum"].x, y["konum"].y)

## Yerleşimin gönüllüsü hangi birliktir ("" = karma).
static func gonullu(y: Dictionary, t: String, kd: int, sira := 0) -> String:
	var l := yuvadakiler(yer_kulturu(y), t, kd)
	return l[sira % l.size()] if not l.is_empty() else ""

static func asker_al(o: Dictionary, y: Dictionary, t: String, kd: int) -> void:
	Kampanya.asker_ekle(o, t, 1, kd)
	var id := gonullu(y, t, kd, adet_yuva_sirasi(o, t, kd))
	if id != "":
		ekle(o, id)

static func adet_yuva_sirasi(o: Dictionary, t: String, kd: int) -> int:
	return yuva_toplami(o, t, kd)

## Terhis ya da garnizona bırakma: kadrolu bir asker ordudan çıkar.
static func cikar(o: Dictionary, id: String, parali_once := true) -> Array:
	Kampanya.kademe_esitle(o)
	if adet(o, id) <= 0:
		return []
	var s: Array
	if parali_once:
		s = eksilt(o, id, true)
	else:  # paralı kalır; önce sıradan, sonra gazi
		var l: Array = kadro(o)[id]
		var gazi := int(l[0]) - int(l[1]) - int(l[2]) <= 0
		s = [gazi, false]
		kadro(o)[id] = [int(l[0]) - 1, int(l[1]) - (1 if gazi else 0), l[2]]
		if int(l[0]) <= 1:
			kadro(o).erase(id)
	o["kademe"][tur(id)][kademe(id)] -= 1
	o["birlik"][tur(id)] = int(o["birlik"][tur(id)]) - 1
	return s

## Garnizondaki kadrolu askerler: {kimlik: [adet, gazi, paralı]}, garnizon sayısını aşmaz.
static func garnizon_kadrosu(y: Dictionary) -> Dictionary:
	if not y.get("garnizon_kadro") is Dictionary:
		return {}
	var g: Dictionary = Kampanya.garnizon(y)
	var sahte := {"kadro": y["garnizon_kadro"]}
	if y.get("sahip") != "Sen":
		y.erase("garnizon_kadro")
		y.erase("garnizon_sayi")
		return {}
	# Son bakıştan beri düşen askerler milis ve ocak askeri arasında oranla dağıtılır
	var son: Dictionary = y["garnizon_sayi"] if y.get("garnizon_sayi") is Dictionary else {}
	for t in TURLER:
		var kadrolu: Array = sahte["kadro"].keys().filter(func(id): return LISTE[id][2] == t)
		var n := 0
		for id in kadrolu:
			n += int(sahte["kadro"][id][0])
		var simdi := int(g.get(t, 0))
		var mevcut := maxi(int(son.get(t, simdi)), n)
		while mevcut > simdi and n > 0:
			if n > simdi or randi() % mevcut < n:
				var r := randi() % n
				for id in kadrolu:
					if not sahte["kadro"].has(id):
						continue
					r -= int(sahte["kadro"][id][0])
					if r < 0:
						eksilt(sahte, id)
						break
				n -= 1
			mevcut -= 1
	y["garnizon_sayi"] = g.duplicate()
	return y["garnizon_kadro"]

## Döner: "" ya da neden bırakılamadığı
static func garnizona_birak(o: Dictionary, y: Dictionary, id: String) -> String:
	if Kampanya.toplam(Kampanya.garnizon(y)) >= Kampanya.garnizon_siniri(y):
		return "Garnizon dolu (%d)." % Kampanya.garnizon_siniri(y)
	var l: Array = kadro(o).get(id, [0, 0, 0])
	if int(l[0]) > 0 and int(l[0]) <= int(l[2]):
		return "Paralı askerler surda beklemez."
	garnizon_kadrosu(y)
	var s := cikar(o, id, false)
	if s.is_empty():
		return "Asker yok."
	if not y.get("garnizon_kadro") is Dictionary:
		y["garnizon_kadro"] = {}
	ekle_sozluk(y["garnizon_kadro"], id, s)
	Kampanya.garnizon(y)[tur(id)] = int(Kampanya.garnizon(y)[tur(id)]) + 1
	y["garnizon_sayi"] = Kampanya.garnizon(y).duplicate()
	return ""

static func garnizondan_al(o: Dictionary, y: Dictionary, id: String) -> bool:
	var gk := garnizon_kadrosu(y)
	if not gk.has(id) or Kampanya.toplam(o["birlik"]) >= Kampanya.ordu_siniri() or (komutan_mi(id) and komutan_sayisi(o) >= AZAMI_KOMUTAN):
		return false
	var s := eksilt({"kadro": gk}, id, true)
	Kampanya.garnizon(y)[tur(id)] = int(Kampanya.garnizon(y)[tur(id)]) - 1
	y["garnizon_sayi"] = Kampanya.garnizon(y).duplicate()
	Kampanya.asker_ekle(o, tur(id), 1, kademe(id))
	ekle(o, id, 1, 1 if s[0] else 0, 1 if s[1] else 0)
	return true

static func ekle_sozluk(l: Dictionary, id: String, s: Array) -> void:
	var e: Array = l.get(id, [0, 0, 0])
	l[id] = [int(e[0]) + 1, int(e[1]) + (1 if s[0] else 0), int(e[2]) + (1 if s[1] else 0)]

# ---------------------------------------------------------------- paralı askerler

## Şehir hanındaki paralı bölük: şehir ve hafta aynıysa teklif de aynıdır. {} = bu hafta kimse yok.
static func parali_teklif(y: Dictionary) -> Dictionary:
	var K := Kampanya
	if y.get("tur") != "sehir":
		return {}
	var hafta := int(K.gun() / 7)
	if int(y.get("parali_hafta", -1)) == hafta:
		return {}
	var r := RandomNumberGenerator.new()
	r.seed = hash([y["ad"], hafta, "parali"])
	if r.randf() < 0.35:
		return {}
	var l: Array = LISTE.keys().filter(func(x): return kademe(x) >= 1 and not komutan_mi(x) and kultur(x) != yer_kulturu(y))
	var id: String = l[r.randi() % l.size()]
	var n := r.randi_range(3, 5) if kademe(id) == 1 else r.randi_range(2, 3)
	return {"id": id, "sayi": n, "hafta": hafta, "bedel": int(n * K.FIYAT[tur(id)] * (3.0 if kademe(id) == 1 else (6.0 if tur(id) in ["suvari", "atli_okcu"] else 10.0)))}

static func parali_tut(y: Dictionary) -> String:
	var K := Kampanya
	var t := parali_teklif(y)
	if t.is_empty():
		return "Bölük çoktan başka bir kapı bulmuş."
	var o: Dictionary = K.oyuncu()
	if K.toplam(o["birlik"]) + int(t["sayi"]) > K.ordu_siniri():
		return "Ordunda %d kişilik yer yok." % t["sayi"]
	if K.altin < int(t["bedel"]):
		return "%d altın gerekli." % t["bedel"]
	K.Maliye.kalem = "asker"
	K.altin -= int(t["bedel"])
	K.asker_ekle(o, tur(t["id"]), t["sayi"], kademe(t["id"]))
	ekle(o, t["id"], t["sayi"], 0, t["sayi"])
	y["parali_hafta"] = t["hafta"]
	return ""

## Maaş ödenmeyince paralılar beklemez. Döner: giden sayısı.
static func parali_dagil(o: Dictionary) -> int:
	Kampanya.kademe_esitle(o)
	var giden := 0
	var l := kadro(o)
	for id in l.keys():
		var p := int(l[id][2])
		if p <= 0:
			continue
		l[id] = [int(l[id][0]) - p, int(l[id][1]), 0]
		if int(l[id][0]) <= 0:
			l.erase(id)
		o["kademe"][tur(id)][kademe(id)] -= p
		o["birlik"][tur(id)] = int(o["birlik"][tur(id)]) - p
		giden += p
	return giden

# ---------------------------------------------------------------- savaş

## Savaş sahnesine giden sıra: tür -> [[kimlik, gazi mi], ...]; karma askerler ["", false].
## Sahne asker sınırına göre seyreltilirken oran korunsun diye karıştırılır.
static func savas_sirasi(o: Dictionary) -> Dictionary:
	var K := Kampanya
	K.kademe_esitle(o)
	var s := {}
	for t in TURLER:
		var l: Array = []
		for id in kadro(o):
			if tur(id) != t:
				continue
			for i in adet(o, id):
				l.append([id, i < int(kadro(o)[id][1])])
		while l.size() < int(o["birlik"][t]):
			l.append(["", false])
		l.shuffle()
		s[t] = l
	return s

## Savaş alanında kültür askerinin adı (yalnız görünüş, güç değiştirmez). "" = bilinmiyor.
static func alan_adi(k: int, t: String, silah: String, sira: int) -> String:
	var l: Array = LISTE.keys().filter(func(id): return LISTE[id][1] == k and LISTE[id][2] == t and LISTE[id][4] == silah and LISTE[id][3] > 0 and not komutan_mi(id))
	return ad(l[sira % l.size()]) if not l.is_empty() else ""

## Karma askerin geçebileceği kültür: hizmet ettiğin krallık, yoksa kökenin.
static func oyuncu_kulturu() -> int:
	var K := Kampanya
	return K.oyuncu_krallik if K.oyuncu_krallik >= 0 and K.oyuncu_krallik < 8 else clampi(K.oyuncu_koken, 0, 7)
