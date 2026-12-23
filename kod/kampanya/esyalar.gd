class_name Esyalar
## Eşya kataloğu. Her eşya: ad, tür, kademe (1-4), fiyat, ağırlık, değer, simge.
## Değer türe göre: zırh parçalarında zırh puanı, silahlarda hasar çarpanı, kalkanda
## dayanıklılık, okta ok sayısı, atta hız çarpanı, eyerde at zırhı.

const YUVALAR := ["bas", "govde", "eldiven", "bacak", "pelerin", "silah1", "silah2", "silah3", "silah4", "at", "eyer", "yadigar"]
const YUVA_ADI := {"bas": "Baş", "govde": "Gövde", "eldiven": "Eldiven", "bacak": "Bacak", "pelerin": "Pelerin",
	"silah1": "Silah 1", "silah2": "Silah 2", "silah3": "Silah 3", "silah4": "Silah 4", "at": "At", "eyer": "Eyer", "yadigar": "Yadigâr"}
const YUVA_SIMGE := {"bas": "e_migfer", "govde": "e_govde", "eldiven": "e_eldiven", "bacak": "e_bacak", "pelerin": "e_pelerin",
	"silah1": "e_kilic", "silah2": "e_kalkan", "silah3": "e_yay", "silah4": "e_ok", "at": "e_at", "eyer": "e_eyer", "yadigar": "taki"}
const SILAH_TURLERI := ["tek_el", "iki_el", "mizrak", "kalkan", "yay", "ok"]
const TUR_ADI := {"bas": "Miğfer", "govde": "Gövde zırhı", "eldiven": "Eldiven", "bacak": "Bacak zırhı", "pelerin": "Pelerin",
	"tek_el": "Tek elli silah", "iki_el": "İki elli silah", "mizrak": "Mızrak", "kalkan": "Kalkan", "yay": "Yay", "ok": "Ok",
	"at": "At", "eyer": "Eyer", "yadigar": "Yadigâr"}
const KADEME_RENK := [Color(0.75, 0.72, 0.66), Color(0.55, 0.85, 0.5), Color(0.45, 0.7, 1.0), Color(0.85, 0.55, 1.0), Color(1.0, 0.72, 0.3)]

## 0.86: genişletilmiş katalog ve nitelikler. Nitelik kimliğin sonunda durur ("kilic#4"); eki olmayan eşya "İyi"dir.
const Katalog := preload("res://kod/kampanya/esya_katalogu.gd")
const Demirci := preload("res://kod/kampanya/demirci.gd")
const IYI := 2
const NITELIKSIZ := ["at", "ok", "yadigar"]
## Rastgele çıkan eşyanın nitelik ağırlıkları
const NITELIK_AGIRLIK := [16.0, 28.0, 34.0, 14.0, 6.5, 1.5]
const KADEME_YAZI := ["", "I", "II", "III", "IV"]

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
	if LISTE.has(id):
		return LISTE[id]
	if id.begins_with("ozel:"):
		return Demirci.satir(id)
	if _nitelikli.has(id):
		return _nitelikli[id]
	var t := _taban(kok(id)).duplicate()
	var n := nitelik(id)
	if n != IYI:
		var d := float(t[5])
		# Hasarda 1'in üstündeki pay, zırhta bütün değer ölçeklenir; küçük sabit pay ucuz silahta da fark yaratır.
		t[5] = snappedf(d + (maxf(d - 1.0, 0.0) + 0.12) * (Demirci.HASAR_PAYI[n] - 1.0), 0.01) if d < 2.0 else snappedf(d * Demirci.ZIRH_PAYI[n], 0.1)
		t[3] = roundi(t[3] * Demirci.FIYAT_PAYI[n])
	_nitelikli[id] = t
	return t

static var _nitelikli := {}

static func _taban(k: String) -> Array:
	if LISTE.has(k):
		return LISTE[k]
	if Katalog.LISTE.has(k):
		return Katalog.LISTE[k]
	var y: Array = Katalog.YADIGAR[k]
	return [y[0], "yadigar", 4, 0, 0.1, 0.0, "taki"]

## Nitelik eki atılmış katalog kimliği
static func kok(id: String) -> String:
	return id.get_slice("#", 0)

static func nitelik(id: String) -> int:
	if id.begins_with("ozel:"):
		return int(Demirci.kayit(id)["nitelik"])
	return int(id.get_slice("#", 1)) if "#" in id else IYI

static func nitelikli(k: String, n: int) -> String:
	return k if n == IYI or tur(k) in NITELIKSIZ else "%s#%d" % [k, n]

static func yadigar_mi(id: String) -> bool:
	return Katalog.YADIGAR.has(id)

## Haberlerde: "Ay eğrisi (Seçkin)"
static func tam_ad(id: String) -> String:
	return ad(id) + (" (%s)" % Demirci.NITELIK[nitelik(id)].to_lower() if "#" in id else "")

static func var_mi(id: String) -> bool:
	if LISTE.has(id) or Katalog.LISTE.has(id) or Katalog.YADIGAR.has(id):
		return true
	if "#" in id:
		var k := kok(id)
		var n := id.get_slice("#", 1)
		return (LISTE.has(k) or Katalog.LISTE.has(k)) and n in ["0", "1", "3", "4", "5"] and id.count("#") == 1 and not _taban(k)[1] in NITELIKSIZ
	return Demirci.ozel_mi(id)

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
	if not tur(id) in NITELIKSIZ:
		return Demirci.NITELIK_RENK[nitelik(id)]
	return KADEME_RENK[clampi(kademe(id), 0, 4)]

## Eşya bu yuvaya takılabilir mi?
static func yuvaya_uyar(id: String, yuva: String) -> bool:
	var t := tur(id)
	if yuva.begins_with("silah"):
		return t in SILAH_TURLERI
	return t == yuva

## Kısa değer açıklaması
static func aciklama(id: String) -> String:
	if yadigar_mi(id):
		return Katalog.YADIGAR[id][3]
	if Demirci.ozel_mi(id):
		return _deger_yazisi(id) + " · " + Demirci.aciklama(id)
	return "%s · %s%s" % [_deger_yazisi(id), Demirci.NITELIK[nitelik(id)] + ", " if not tur(id) in NITELIKSIZ else "", Ceviri.sec(KADEME_YAZI[kademe(id)] + ". kademe", "tier " + KADEME_YAZI[kademe(id)])]

static func _deger_yazisi(id: String) -> String:
	var t := tur(id)
	var d := deger(id)
	match t:
		"bas", "govde", "eldiven", "bacak", "pelerin": return "Zırh " + _sayi(d)
		"tek_el", "iki_el", "mizrak": return "Hasar ×%.2f" % d
		"kalkan": return Ceviri.sec("Dayanıklılık ", "Durability ") + _sayi(d)
		"yay": return "Ok hasarı ×%.2f" % d
		"ok": return "%d ok" % int(d)
		"at": return "Hız ×%.2f, can %d" % [d, int(at_cani(kademe(id)))]
		"eyer": return "At zırhı %s (−%%%d hasar)" % [_sayi(d), int(clampf(d * 0.015, 0.0, 0.4) * 100.0)]
	return ""

static func _sayi(d: float) -> String:
	return "%d" % int(d) if is_equal_approx(d, roundf(d)) else ("%.1f" % d).replace(".", ",")

## Atın savaştaki canı (kademe 0 = atsız / yedek at)
static func at_cani(k: int) -> float:
	return 120.0 + 30.0 * k

## Bütün katalog kimlikleri (nitelik eki ve yadigârlar hariç)
static func hepsi() -> Array:
	return LISTE.keys() + Katalog.LISTE.keys()

## Eşyanın geldiği kültür; -1: her yerde yapılır
static func kultur(id: String) -> int:
	return Katalog.LISTE[kok(id)][7] if Katalog.LISTE.has(kok(id)) else -1

## Rastgele bir eşya (kademe aralığında, isteğe bağlı tür süzgeci). kul >= 0 ise o kültürün işi öne çıkar,
## yabancı işi seyrek gelir. nit: niteliğe kayma (0 olağan, 1 belirgin daha iyi).
static func rastgele(en_az: int, en_cok: int, turler: Array = [], kul := -1, nit := 0.0) -> String:
	var adaylar := []
	var agirliklar := PackedFloat32Array()
	for id in hepsi():
		var r := _taban(id)
		if r[2] >= en_az and r[2] <= en_cok and (turler.is_empty() or r[1] in turler):
			adaylar.append(id)
			var k := kultur(id)
			# Türün payı sabit kalır: çeşidi çok olan tür atı, oku, pelerini boğmasın
			agirliklar.append(_tur_payi(r[1]) * (1.0 if kul < 0 or k < 0 else (2.5 if k == kul else 0.25)))
	if adaylar.is_empty():
		return ""
	return nitelikli(adaylar[_agirlikli(agirliklar)], nitelik_sec(nit))

static var _tur_paylari := {}

## Türün temel katalogdaki sayısı / bütün katalogdaki sayısı
static func _tur_payi(t: String) -> float:
	if _tur_paylari.is_empty():
		var hep := {}
		for id in hepsi():
			hep[_taban(id)[1]] = float(hep.get(_taban(id)[1], 0.0)) + 1.0
		for id in LISTE:
			_tur_paylari[LISTE[id][1]] = float(_tur_paylari.get(LISTE[id][1], 0.0)) + 1.0 / hep[LISTE[id][1]]
	return _tur_paylari[t]

static func nitelik_sec(kayma := 0.0) -> int:
	var l := PackedFloat32Array()
	for i in 6:
		l.append(NITELIK_AGIRLIK[i] * pow(1.7, kayma * (i - IYI)))
	return _agirlikli(l)

static func _agirlikli(l: PackedFloat32Array) -> int:
	var t := 0.0
	for x in l:
		t += x
	var r := randf() * t
	for i in l.size():
		r -= l[i]
		if r <= 0.0:
			return i
	return l.size() - 1

## Yadigârlar tektir ve satılmaz: yalnız henüz sende olmayan biri bulunur. Döner: haber satırı ya da "".
static func yadigar_bul(sans: float) -> String:
	if randf() >= sans:
		return ""
	var K := Kampanya
	var kalan := Katalog.YADIGAR.keys().filter(func(y): return not K.envanter.has(y) and K.kusanilan.get("yadigar", "") != y)
	if kalan.is_empty():
		return ""
	var id: String = kalan[randi() % kalan.size()]
	K.esya_ekle(id)
	return "Yadigâr buldun: %s. Envanterinden kuşanabilirsin." % ad(id)

## Kuşanılan yadigârın verdiği etki; Kampanya.perk() toplamına girer.
static func yadigar_etkisi(etki: String) -> float:
	var y: Array = Katalog.YADIGAR.get(Kampanya.kusanilan.get("yadigar", ""), [])
	if y.is_empty():
		return 0.0
	return float(y[2]) if y[1] == etki or (y[1] == "yakin" and etki in ["tek_el_hasar", "iki_el_hasar", "mizrak_hasar"]) else 0.0
