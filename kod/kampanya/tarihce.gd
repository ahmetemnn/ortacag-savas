extends RefCounted
## 0.83: haber sınıfları, dünyanın kalıcı tarihçesi ve metindeki adların bağlantıları.
## Kampanya.tarih: [[gün, tür, metin], ...] yeni en başta. Metin haberin kendisidir ("Gün N: " olmadan).
const AZAMI := {"krallik": 220, "savas": 160, "toprak": 160, "sen": 160}
const TURLER := [["", "Hepsi"], ["krallik", "Krallıklar"], ["savas", "Savaş ve barış"], ["toprak", "Topraklar"], ["sen", "Sen"], ["ekonomi", "Ekonomi"]]
const SIMGE := {"krallik": "krallik", "savas": "kilic", "toprak": "kale", "sen": "karakter", "ekonomi": "altin"}
## [tür, kalıcı mı, haberde geçen parçalar]; ilk uyan geçerlidir.
const KURALLAR := [
	["krallik", true, ["krallığı yıkıldı", "yeniden doğdu", "ç savaş", "son kalesini de yitirdi", "tahtı aldı", "beyliğini ilan etti", "krallığını ilan ettin", "tacın düştü", "sancaklarını yeniden birleştirdi", "ayaklanma çöktü", "krallığındaki ayaklanma bastırıldı", "krallık birleşti", "başkent", "tahtını geri istedin", "krallığın dağıldı", "yalnız senin sancağını tanıyor", "şehre taşındı"]],
	["savas", true, ["savaş ilan etti", "barış yaptı", "ile barıştın", "savunmasına katıldı", "savunma ittifakı", "saldırmazlık", "artık savaştasın"]],
	["toprak", true, ["ele geçir", "kapılarını", "kapıyı", "yağmaladın", "krallığına bağlandı", "krallığına geçti", "ordusunu püskürttün"]],
	["sen", true, ["ordusunu yendin", " seni yendi", "biat ettin", "turnuvasını kazandın", "büyük şampiyona", "bir çocuğun oldu", "evlendi", "yemin etti", "sana katıldı", "caret zafer", "kırık tahtın", "mihra sana", "seçimi kazandın", "esir düştü", "rakibi ilan etti", "elli yaşına", "yetişkin oldu", "hamisi seçti", "paralı asker olarak katıldın", "krallığından ayrıldın"]],
	["toprak", false, ["kuşat", "surları", "tımar", "ayaklandı", "ayaklanma"]],
	["savas", false, ["ordusunu yendi", "bozgun", "baskın"]],
	["ekonomi", false, ["altın", "kervan", "pazar", "yiyecek", "maaş", "hasat", "borc", "imtiyaz", "ocağı", "ambargo", "yağmalandı", "ok azaldı"]],
	["sen", false, ["görev", "yeni iş", "iş bitti", "iş yarım", "seviye atladın", "turnuva", "söz", "elçi", "yoldaş", "ordudan ayrıldı"]],
]

static func sinif(metin: String) -> Array:
	var k := metin.to_lower()
	for x in KURALLAR:
		for p in x[2]:
			if k.contains(p):
				return [x[0], x[1]]
	return ["", false]

static func gun(metin: String) -> int:
	return int(metin.get_slice(":", 0)) if metin.begins_with("Gün ") else 0

static func govde(metin: String) -> String:
	return metin.substr(metin.find(":") + 1).strip_edges() if metin.begins_with("Gün ") and metin.contains(":") else metin

## Her gün yinelenen haberler (açlık, moral) tek satırda toplanır; en yenisi görünür.
static func topla(l: Array) -> Array:
	var sonuc: Array = []
	var yer := {}
	var sayi := {}
	for m in l:
		var g := govde(m)
		if yer.has(g) and sonuc.size() - int(yer[g]) <= 4:
			sayi[g] += 1
			sonuc[yer[g]] = sonuc[yer[g]].get_slice(" (×", 0) + " (×%d)" % sayi[g]
			continue
		yer[g] = sonuc.size()
		sayi[g] = 1
		sonuc.append(m)
	return sonuc

static func yaz(metin: String) -> void:
	var s := sinif(metin)
	if not s[1]:
		return
	var K := Kampanya
	K.tarih.push_front([gun(metin) if gun(metin) > 0 else K.gun(), s[0], govde(metin)])
	# Eski fetihler, krallıkların doğuş ve yıkılışlarını listeden atmasın: her türün kendi sınırı var
	if K.tarih.size() % 20 == 0:
		_kirp()

static func _kirp() -> void:
	var sayi := {}
	Kampanya.tarih = Kampanya.tarih.filter(func(x):
		sayi[x[1]] = int(sayi.get(x[1], 0)) + 1
		return sayi[x[1]] <= AZAMI[x[1]])

static func dogrula(v, gunluk: Array) -> Array:
	var l: Array = []
	if v is Array:
		for x in v:
			if x is Array and x.size() == 3 and x[0] is int and AZAMI.has(x[1]) and x[2] is String and l.size() < 700:
				l.append([clampi(x[0], 0, Kampanya.gun()), x[1], x[2]])
	elif v == null:  # 0.82 ve öncesi: elde kalan günlükten kurulur
		for m in gunluk:
			if m is String and sinif(m)[1]:
				l.append([gun(m), sinif(m)[0], govde(m)])
	return l

# ---------------------------------------------------------------- adlar

static func _harf(c: String) -> bool:
	return c != "" and c.to_lower() != c.to_upper()

## Ad metinde tek başına geçiyor mu (ekler kesme işaretiyle ayrılır).
static func yeri(metin: String, ad: String) -> int:
	var i := metin.find(ad)
	while i >= 0:
		var son := i + ad.length()
		if (i == 0 or not _harf(metin[i - 1])) and (son >= metin.length() or not _harf(metin[son])):
			return i
		i = metin.find(ad, i + 1)
	return -1

## Bağlantı verilebilecek bütün adlar: [[ad, simge, sekme, anahtar], ...], uzun ad önce.
static func adlar() -> Array:
	var K := Kampanya
	var l: Array = []
	for y in K.yerlesimler:
		l.append([y["ad"], y["tur"], "yerlesim", y["ad"]])
	for o in K.ordular:
		if o["tur"] == "lord":
			l.append([o["ad"], "karakter", "lord", o["ad"]])
	for k in K.krallik_listesi():
		l.append([K.kr(k)["ad"], "krallik", "krallik", k])
	l.sort_custom(func(a, b): return a[0].length() > b[0].length())
	return l

static func baglar(metin: String, ad_listesi: Array, en_cok := 3) -> Array:
	var l: Array = []
	var kalan := metin
	for x in ad_listesi:
		var i := yeri(kalan, x[0])
		if i < 0:
			continue
		l.append([i, x])
		kalan = kalan.substr(0, i) + " ".repeat(x[0].length()) + kalan.substr(i + x[0].length())
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.slice(0, en_cok).map(func(x): return x[1])

## Bir adın geçtiği son tarih satırları.
static func gecmis(ad: String, en_cok := 6) -> Array:
	var l: Array = []
	for x in Kampanya.tarih:
		if yeri(x[2], ad) >= 0:
			l.append(x)
			if l.size() >= en_cok:
				break
	return l

static func konum(sekme: String, anahtar) -> Vector2:
	var K := Kampanya
	if sekme == "yerlesim":
		return K.yerlesim_bul(anahtar).get("konum", Vector2.INF)
	return Vector2.INF
