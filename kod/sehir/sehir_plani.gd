extends RefCounted
## 0.52 gezilebilir şehrin yerleşim planı: saf ve deterministik (şehir adı + kıyı yönü).
## Koordinatlar metre; x doğu, y güney. Kapı güneyde, saray kuzeyde, pazar meydanda.
## Sokaklar x/z = -27, 0, 27 eksenlerinde ve 8 m genişliktedir; binalar 4×4 hücreye oturur.

const YARI := 54.0            # surun ekseni
const SOKAK := 4.0            # sokak yarı genişliği
const EKSENLER := [-27.0, 0.0, 27.0]
const HUCRE := [Vector2(-50, -31), Vector2(-23, -4), Vector2(4, 23), Vector2(31, 50)]
const MEYDAN := Rect2(-23, -10, 46, 20)
const GIRIS := Vector2(0, 45)

## tür -> [görünen ad, simge, cephe genişliği, derinlik, yükseklik]
const MEKANLAR := {
	"kapi": ["Şehir kapısı", "kapi", 10.0, 3.0, 8.0],
	"pazar": ["Pazar", "pazar", 3.4, 2.2, 2.6],
	"silahci": ["Silahçı", "kilic", 9.0, 8.0, 4.2],
	"zirhci": ["Zırhçı", "zirh", 9.0, 8.0, 4.2],
	"demirci": ["Demirci", "demirci", 10.0, 8.0, 3.8],
	"han": ["Han", "taverna", 11.0, 9.0, 6.4],
	"ahir": ["Ahır", "at", 13.0, 8.0, 3.8],
	"arena": ["Arena", "kupa", 17.0, 17.0, 4.0],
	"saray": ["Saray", "krallik", 26.0, 13.0, 9.0],
	"kisla": ["Kışla", "asker", 14.0, 9.0, 4.6],
	"liman": ["Liman", "balik", 11.0, 8.0, 4.4],
	"yoksul": ["Yoksul mahalle", "el", 4.0, 4.0, 2.4],
	"zindan": ["Zindan", "kale", 10.0, 10.0, 5.0],
}

## kiyi: 1 doğuda deniz, -1 batıda deniz, 0 yok (liman kurulmaz).
## Döner: {"binalar": [{tur, ana, merkez, boyut, yon, h}], "kapilar": {tür: Vector2}, "tezgahlar": [...], "kiyi": int}
static func kur(ad: String, kiyi := 0) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("sehir:" + ad)
	kiyi = signi(kiyi)
	var binalar: Array = []
	var kapilar := {"kapi": Vector2(0, 49)}
	# Saray: ana sokağın kuzey ucu, güneye bakar
	_ekle(binalar, kapilar, "saray", Vector2(0, -40), Vector2(0, 1))
	# Dört iç hücre: ana sokağa bakan dükkânlar
	var ic := ["silahci", "zirhci", "demirci", "han"]
	_karistir(ic, r)
	for i in 4:
		var x := -1.0 if i % 2 == 0 else 1.0
		var z := -1.0 if i < 2 else 1.0
		_cephe(binalar, kapilar, ic[i], x * (SOKAK + 1.0), z * 16.0, Vector2(-x, 0))
	# Dış hücreler: iki yan sokağa bakar
	var yerler: Array = []  # [taraf, satır]
	for satir in 4:
		for taraf in [-1, 1]:
			yerler.append([taraf, satir])
	if kiyi != 0:
		_cephe(binalar, kapilar, "liman", kiyi * 32.0, _orta(1), Vector2(-kiyi, 0))
		yerler = yerler.filter(func(v): return not (v[0] == kiyi and v[1] == 1))
	var yoksul_yeri: Array = [-1 if r.randf() < 0.5 else 1, 3]
	yerler = yerler.filter(func(v): return v != yoksul_yeri)
	_karistir(yerler, r)
	for tur in ["kisla", "zindan", "ahir", "arena"]:
		var v: Array = yerler.pop_back()
		_cephe(binalar, kapilar, tur, v[0] * (31.0 if tur == "arena" else 32.0), _orta(v[1]), Vector2(-v[0], 0))
	# Yoksul mahalle: sıkışık barakalar, önünde küçük boşluk
	for i in 5:
		var m := Vector2(yoksul_yeri[0] * [36.5, 42.0, 47.0, 39.5, 45.5][i], _orta(3) + [-6.0, -6.8, -4.5, 6.0, 5.0][i])
		binalar.append({"tur": "yoksul", "ana": i == 0, "merkez": m, "boyut": Vector2(4, 4), "yon": Vector2(-yoksul_yeri[0], 0), "h": r.randf_range(2.1, 2.7)})
	kapilar["yoksul"] = Vector2(yoksul_yeri[0] * 34.0, _orta(3))
	# Pazar tezgâhları meydanda
	var tezgahlar: Array = []
	for x in [-19.0, -13.0, 13.0, 19.0]:
		for z in [-7.8, 7.8]:
			var t := {"tur": "pazar", "ana": false, "merkez": Vector2(x, z), "boyut": Vector2(3.4, 2.2), "yon": Vector2(0, -signf(z)), "h": 2.6}
			tezgahlar.append(t)
	kapilar["pazar"] = Vector2(-10.0, 5.0)
	# Çeşme
	binalar.append({"tur": "cesme", "ana": false, "merkez": Vector2.ZERO, "boyut": Vector2(3, 3), "yon": Vector2(0, 1), "h": 1.6})
	_evler(binalar, tezgahlar, kapilar, r)
	return {"binalar": binalar, "kapilar": kapilar, "tezgahlar": tezgahlar, "kiyi": kiyi, "koy": false,
		"mekanlar": MEKANLAR, "yari": YARI, "giris": GIRIS, "bakis": {"kapi": Vector2(0, -1), "pazar": Vector2(1, 0)}}

## 0.62: oyuncunun yapıları meydana en yakın evlerin arsasına kurulur. Her türün arsası sabittir;
## ölçü, sokak ve kapılar değişmez. Kışla, kervansaray (han) ve liman zaten şehirde: yükselir. Pazarın tezgâhları zenginleşir.
const ARSALI := ["ibadethane", "meydan", "mahkeme", "hazine", "lonca", "hamam", "medrese", "sifahane", "karakol",
	"firin", "kuyu", "ambar", "gozetleme", "hara", "degirmen"]
const EV_YAPISI := ["kisla", "han", "liman"]

static func yapilari_isle(plan: Dictionary, seviyeler: Dictionary, insaat: Dictionary) -> void:
	var evler: Array = plan["binalar"].filter(func(b): return b["tur"] == "ev")
	evler.sort_custom(func(a, c): return (a["merkez"] as Vector2).length_squared() < (c["merkez"] as Vector2).length_squared())
	# Önce cephesi açık arsalar: yapının kapısı komşu duvara bakmasın
	var acik := evler.filter(func(b): return _acik_yon(plan, b) != Vector2.ZERO)
	evler = acik + evler.filter(func(b): return not acik.has(b))
	plan["sur_sv"] = int(seviyeler.get("sur", 0))
	plan["insaat"] = insaat.get("tur", "")
	plan["seviyeler"] = seviyeler
	for t in plan["tezgahlar"]:
		t["seviye"] = int(seviyeler.get("pazar", 0))
	for i in mini(ARSALI.size(), evler.size()):
		var tur: String = ARSALI[i]
		var sv := int(seviyeler.get(tur, 0))
		var suren: bool = insaat.get("tur", "") == tur
		if sv > 0 or suren:
			evler[i].merge({"tur": "yapi", "yapi": tur, "seviye": sv, "insaat": suren, "h": 2.4 + 0.9 * maxi(1, sv)}, true)
			var yon := _acik_yon(plan, evler[i])
			if yon != Vector2.ZERO:
				evler[i]["yon"] = yon
	for b in plan["binalar"]:
		if b["tur"] in EV_YAPISI:
			b["h"] += 0.7 * int(seviyeler.get(b["tur"], 0))

## Binanın önü açık olan yönü; önce kendi cephesi. Hiçbiri açık değilse sıfır.
static func _acik_yon(plan: Dictionary, b: Dictionary) -> Vector2:
	var m: Vector2 = b["merkez"]
	for yon: Vector2 in [b["yon"], Vector2(0, -signf(m.y)), Vector2(0, signf(m.y)), -b["yon"]]:
		if yon == Vector2.ZERO:
			continue
		var on := Rect2(m - b["boyut"] * 0.4, b["boyut"] * 0.8)
		on.position += yon * (absf((b["boyut"] as Vector2).dot(yon)) + 1.0)
		if absf(m.y + yon.y * 9.0) < YARI - 2.0 and absf(m.x + yon.x * 9.0) < YARI - 2.0 \
				and not (plan["binalar"] + plan["tezgahlar"]).any(func(x): return on.intersects(alan(x))):
			return yon
	return Vector2.ZERO

static func _orta(satir: int) -> float:
	return (HUCRE[satir].x + HUCRE[satir].y) * 0.5

static func alan(b: Dictionary) -> Rect2:
	return Rect2(b["merkez"] - b["boyut"] * 0.5, b["boyut"])

## Ön yüzü x = on_x çizgisinde duran, x yönünde bakan bina.
static func _cephe(binalar: Array, kapilar: Dictionary, tur: String, on_x: float, z: float, yon: Vector2) -> void:
	_ekle(binalar, kapilar, tur, Vector2(on_x - yon.x * float(MEKANLAR[tur][3]) * 0.5, z), yon)

static func _ekle(binalar: Array, kapilar: Dictionary, tur: String, merkez: Vector2, yon: Vector2) -> void:
	var g: float = MEKANLAR[tur][2]
	var d: float = MEKANLAR[tur][3]
	var boyut := Vector2(d, g) if yon.x != 0.0 else Vector2(g, d)
	binalar.append({"tur": tur, "ana": true, "merkez": merkez, "boyut": boyut, "yon": yon, "h": MEKANLAR[tur][4]})
	kapilar[tur] = merkez + yon * (d * 0.5 + 1.6)

static func _evler(binalar: Array, tezgahlar: Array, kapilar: Dictionary, r: RandomNumberGenerator) -> void:
	for sx in HUCRE:
		for sz in HUCRE:
			var hucre := Rect2(sx.x, sz.x, sx.y - sx.x, sz.y - sz.x)
			var adet := 0
			for deneme in 90:
				if adet >= 5:
					break
				var b := Vector2(r.randf_range(5.0, 7.0), r.randf_range(5.0, 7.0))
				# Yarısı sokağa yaslansın ki sokak cephesi dolu görünsün
				var p := Vector2(r.randf_range(hucre.position.x, hucre.end.x - b.x), r.randf_range(hucre.position.y, hucre.end.y - b.y))
				if deneme % 2 == 0:
					p.x = hucre.position.x + 0.5 if hucre.get_center().x > 0.0 else hucre.end.x - b.x - 0.5
				var a := Rect2(p, b)
				var genis := a.grow(1.3)
				if genis.intersects(MEYDAN) or binalar.any(func(x): return genis.intersects(alan(x))):
					continue
				if kapilar.values().any(func(k): return a.grow(2.2).has_point(k)):
					continue
				var c := a.get_center()
				var yon := Vector2(-signf(c.x), 0)
				binalar.append({"tur": "ev", "ana": false, "merkez": c, "boyut": b, "yon": yon, "h": r.randf_range(2.8, 5.2)})
				adet += 1

static func _karistir(d: Array, r: RandomNumberGenerator) -> void:
	for i in range(d.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var g = d[i]
		d[i] = d[j]
		d[j] = g

## Halkın yürüdüğü sokak ağı: düğümler ve komşuları.
static func sokak_agi() -> Dictionary:
	var dugum: Array[Vector2] = []
	for z in EKSENLER:
		for x in EKSENLER:
			dugum.append(Vector2(x, z))
	dugum.append(Vector2(0, 44))
	dugum.append(Vector2(-27, 47))
	dugum.append(Vector2(27, 47))
	var komsu := {}
	for i in dugum.size():
		komsu[i] = []
	for cift in [[0, 1], [1, 2], [3, 4], [4, 5], [6, 7], [7, 8], [0, 3], [3, 6], [1, 4], [4, 7], [2, 5], [5, 8], [7, 9], [6, 10], [8, 11]]:
		komsu[cift[0]].append(cift[1])
		komsu[cift[1]].append(cift[0])
	return {"dugum": dugum, "komsu": komsu}
