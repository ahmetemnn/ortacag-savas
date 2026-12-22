class_name Esyalar
## Eşya kataloğu. Her eşya: ad, tür, kademe (1-4), fiyat, ağırlık, değer, simge.
## Değer türe göre: zırh parçalarında zırh puanı, silahlarda hasar çarpanı, kalkanda
## dayanıklılık, okta ok sayısı, atta hız çarpanı, eyerde at zırhı.

const YUVALAR := ["bas", "govde", "eldiven", "bacak", "pelerin", "silah1", "silah2", "silah3", "silah4", "at", "eyer"]
const YUVA_ADI := {"bas": "Baş", "govde": "Gövde", "eldiven": "Eldiven", "bacak": "Bacak", "pelerin": "Pelerin",
	"silah1": "Silah 1", "silah2": "Silah 2", "silah3": "Silah 3", "silah4": "Silah 4", "at": "At", "eyer": "Eyer"}
const YUVA_SIMGE := {"bas": "e_migfer", "govde": "e_govde", "eldiven": "e_eldiven", "bacak": "e_bacak", "pelerin": "e_pelerin",
	"silah1": "e_kilic", "silah2": "e_kalkan", "silah3": "e_yay", "silah4": "e_ok", "at": "e_at", "eyer": "e_eyer"}
const SILAH_TURLERI := ["tek_el", "iki_el", "mizrak", "kalkan", "yay", "ok"]
const TUR_ADI := {"bas": "Miğfer", "govde": "Gövde zırhı", "eldiven": "Eldiven", "bacak": "Bacak zırhı", "pelerin": "Pelerin",
	"tek_el": "Tek elli silah", "iki_el": "İki elli silah", "mizrak": "Mızrak", "kalkan": "Kalkan", "yay": "Yay", "ok": "Ok",
	"at": "At", "eyer": "Eyer"}
const KADEME_RENK := [Color(0.75, 0.72, 0.66), Color(0.55, 0.85, 0.5), Color(0.45, 0.7, 1.0), Color(0.85, 0.55, 1.0), Color(1.0, 0.72, 0.3)]

## id -> [ad, tür, kademe, fiyat, ağırlık, değer, simge]
const LISTE := {
	"kece_baslik": ["Keçe başlık", "bas", 1, 90, 1.0, 5.0, "e_basl"],
	"demir_baslik": ["Demir başlık", "bas", 2, 380, 2.0, 15.0, "e_migfer"],
	"burunluk_migfer": ["Burunluklu miğfer", "bas", 3, 1050, 2.8, 25.0, "e_migfer"],
	"kapali_migfer": ["Kapalı miğfer", "bas", 4, 2600, 3.6, 35.0, "migfer"],
	"kapitone": ["Kapitone yelek", "govde", 1, 160, 4.0, 12.0, "e_deri"],
	"deri_zirh": ["Deri zırh", "govde", 1, 300, 6.0, 20.0, "e_deri"],
	"zincir_gomlek": ["Zincir gömlek", "govde", 2, 800, 10.0, 35.0, "e_zincir"],
	"pul_zirh": ["Pul zırh", "govde", 3, 2300, 14.0, 50.0, "e_pul"],
	"levha_zirh": ["Levha zırh", "govde", 4, 5600, 18.0, 65.0, "e_govde"],
	"deri_eldiven": ["Deri eldiven", "eldiven", 1, 60, 0.5, 4.0, "e_eldiven"],
	"zincir_eldiven": ["Zincir eldiven", "eldiven", 2, 250, 1.0, 9.0, "e_eldiven"],
	"levha_eldiven": ["Levha eldiven", "eldiven", 3, 800, 1.6, 15.0, "e_eldiven"],
	"deri_cizme": ["Deri çizme", "bacak", 1, 70, 1.0, 5.0, "e_cizme"],
	"zincir_dizlik": ["Zincir dizlik", "bacak", 2, 320, 2.5, 12.0, "e_bacak"],
	"levha_bacaklik": ["Levha bacaklık", "bacak", 3, 1000, 4.0, 20.0, "e_bacak"],
	"yun_pelerin": ["Yün pelerin", "pelerin", 1, 90, 1.0, 4.0, "e_pelerin"],
	"kurk_pelerin": ["Kürk pelerin", "pelerin", 2, 400, 2.0, 7.0, "e_pelerin"],
	"soylu_pelerin": ["Soylu pelerini", "pelerin", 3, 1200, 2.0, 10.0, "e_pelerin"],
	"pasli_kilic": ["Paslı kılıç", "tek_el", 1, 60, 1.2, 1.0, "e_kilic"],
	"kilic": ["Kılıç", "tek_el", 2, 600, 1.3, 1.12, "e_kilic"],
	"usta_kilici": ["Usta kılıcı", "tek_el", 3, 1800, 1.2, 1.25, "e_kilic"],
	"efsanevi_kilic": ["Efsanevi kılıç", "tek_el", 4, 4500, 1.2, 1.4, "e_kilic"],
	"odun_baltasi": ["Odun baltası", "tek_el", 1, 50, 1.5, 0.98, "e_balta"],
	"savas_baltasi": ["Savaş baltası", "tek_el", 2, 550, 1.6, 1.12, "e_balta"],
	"sakalli_balta": ["Sakallı balta", "tek_el", 3, 1700, 1.7, 1.25, "e_balta"],
	"uzun_kilic": ["Uzun kılıç", "iki_el", 2, 900, 2.4, 1.15, "ikiel"],
	"agir_kilic": ["Ağır kılıç", "iki_el", 3, 2400, 3.0, 1.3, "ikiel"],
	"cellat_kilici": ["Cellat kılıcı", "iki_el", 4, 5200, 3.2, 1.45, "ikiel"],
	"av_mizragi": ["Av mızrağı", "mizrak", 1, 80, 2.0, 1.0, "mizrak"],
	"savas_mizragi": ["Savaş mızrağı", "mizrak", 2, 500, 2.5, 1.12, "mizrak"],
	"suvari_kargisi": ["Süvari kargısı", "mizrak", 3, 1500, 3.0, 1.25, "mizrak"],
	"tahta_kalkan": ["Tahta kalkan", "kalkan", 1, 70, 3.0, 60.0, "e_kalkan"],
	"demir_kalkan": ["Demir kenarlı kalkan", "kalkan", 2, 350, 4.0, 100.0, "e_kalkan"],
	"kusatma_kalkani": ["Kuşatma kalkanı", "kalkan", 3, 1100, 6.0, 150.0, "kalkan"],
	"av_yayi": ["Av yayı", "yay", 1, 90, 1.0, 1.0, "e_yay"],
	"uzun_yay": ["Uzun yay", "yay", 2, 600, 1.2, 1.15, "e_yay"],
	"bilesik_yay": ["Bileşik yay", "yay", 3, 1900, 1.1, 1.3, "yay"],
	"ok_sadagi": ["Ok sadağı", "ok", 1, 40, 0.8, 30.0, "e_ok"],
	"genis_ok": ["Geniş uçlu oklar", "ok", 2, 180, 0.9, 36.0, "e_ok"],
	"delici_ok": ["Delici oklar", "ok", 3, 500, 1.0, 42.0, "e_ok"],
	"yuk_beygiri": ["Yük beygiri", "at", 1, 150, 0.0, 1.0, "e_at"],
	"binek_ati": ["Binek atı", "at", 2, 500, 0.0, 1.08, "e_at"],
	"savas_ati": ["Savaş atı", "at", 3, 1500, 0.0, 1.16, "e_at"],
	"soylu_at": ["Soylu at", "at", 4, 4000, 0.0, 1.25, "at"],
	"sade_eyer": ["Sade eyer", "eyer", 1, 80, 0.0, 5.0, "e_eyer"],
	"zirhli_kosum": ["Zırhlı koşum", "eyer", 3, 1400, 0.0, 20.0, "e_eyer"],
}

## Katalog satırı; oyuncunun dövdüğü eşyalar (0.85) aynı biçimde okunur.
static func _satir(id: String) -> Array:
	return LISTE[id] if LISTE.has(id) else Kampanya.Demirci.satir(id)

static func var_mi(id: String) -> bool:
	return LISTE.has(id) or Kampanya.Demirci.ozel_mi(id)

static func ad(id: String) -> String:
	return _satir(id)[0]

static func tur(id: String) -> String:
	return _satir(id)[1]

static func kademe(id: String) -> int:
	return _satir(id)[2]

static func fiyat(id: String) -> int:
	return _satir(id)[3]

static func agirlik(id: String) -> float:
	return _satir(id)[4]

static func deger(id: String) -> float:
	return _satir(id)[5]

static func simge(id: String) -> String:
	return _satir(id)[6]

static func renk(id: String) -> Color:
	if Kampanya.Demirci.ozel_mi(id):
		return Kampanya.Demirci.NITELIK_RENK[Kampanya.Demirci.kayit(id)["nitelik"]]
	return KADEME_RENK[clampi(kademe(id), 0, 4)]

## Eşya bu yuvaya takılabilir mi?
static func yuvaya_uyar(id: String, yuva: String) -> bool:
	var t := tur(id)
	if yuva.begins_with("silah"):
		return t in SILAH_TURLERI
	return t == yuva

## Kısa değer açıklaması
static func aciklama(id: String) -> String:
	return _deger_yazisi(id) + (" · " + Kampanya.Demirci.aciklama(id) if Kampanya.Demirci.ozel_mi(id) else "")

static func _deger_yazisi(id: String) -> String:
	var t := tur(id)
	var d := deger(id)
	match t:
		"bas", "govde", "eldiven", "bacak", "pelerin": return "Zırh %d" % int(d)
		"tek_el", "iki_el", "mizrak": return "Hasar ×%.2f" % d
		"kalkan": return "Dayanıklılık %d" % int(d)
		"yay": return "Ok hasarı ×%.2f" % d
		"ok": return "%d ok" % int(d)
		"at": return "Hız ×%.2f, can %d" % [d, int(at_cani(kademe(id)))]
		"eyer": return "At zırhı %d (−%%%d hasar)" % [int(d), int(clampf(d * 0.015, 0.0, 0.4) * 100.0)]
	return ""

## Atın savaştaki canı (kademe 0 = atsız / yedek at)
static func at_cani(k: int) -> float:
	return 120.0 + 30.0 * k

## Rastgele bir eşya (kademe aralığında, isteğe bağlı tür süzgeci)
static func rastgele(en_az: int, en_cok: int, turler: Array = []) -> String:
	var adaylar := []
	for id in LISTE:
		var k: int = LISTE[id][2]
		if k >= en_az and k <= en_cok and (turler.is_empty() or LISTE[id][1] in turler):
			adaylar.append(id)
	return adaylar[randi() % adaylar.size()] if not adaylar.is_empty() else ""
